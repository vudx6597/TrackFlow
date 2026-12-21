#include "Pad.h"
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <math.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <string.h>

typedef struct {
  int frame;
  double timestamp;
  int id, state, unknown[2];
  float x, y, dx, dy, size;
  int extra;
  float angle, major, minor, other[4];
  int padding[2];
  float density;
} Touch;
_Static_assert(sizeof(Touch) == 96, "ABI");
#include <dispatch/dispatch.h>
#include <os/lock.h>

extern void padBoundary(intptr_t, int, int, int);
static os_unfair_lock streamLock = OS_UNFAIR_LOCK_INIT;
static double threshold = .105;
static bool previewEnabled;
static struct {
  intptr_t device;
  int count;
  TFDetector detector;
} streams[8];

// Eight device slots, no allocation or Swift calls on steady-state samples.
void padConsume(intptr_t device, int count, double x, double y, double radius,
                double time, int epoch) {
  if (!device || count < 0 || count > 16)
    return;
  os_unfair_lock_lock(&streamLock);
  if (epoch != padGeneration())
    goto done;
  int slot = -1;
  for (int i = 0; i < 8; i++) {
    if (streams[i].device == device) {
      slot = i;
      break;
    }
    if (!streams[i].device && slot < 0)
      slot = i;
  }
  if (slot < 0)
    goto done;
  streams[slot].device = device;
  int previous = streams[slot].count;
  int peak = streams[slot].detector.peak;
  int gesture =
      detect(&streams[slot].detector, count, x, y, radius, time, threshold);
  streams[slot].count = count;
  if (previous != count && (!previous || !count || previewEnabled)) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (epoch == padGeneration())
        padBoundary(device, count, peak, gesture);
    });
  }
done:
  os_unfair_lock_unlock(&streamLock);
}

typedef int (*Callback)(void *, Touch *, int, double, int);
// Filter ordinary cursor motion and scrolling before dispatch to AppKit.
static atomic_int interest = -1;
static atomic_int generation;
int padGeneration(void) { return atomic_load(&generation); }
// 1 while three or more fingers that a rule (or the preview) uses rest on a
// trackpad. Read by the scroll filter so that swipe does not also scroll.
static atomic_int scrollBlock;
int padScrollBlocked(void) { return atomic_load(&scrollBlock); }
static _Atomic(void *) tracking[8];
static atomic_int sequence[8];
static bool wanted(void *device, int count, double x, double y) {
  int mask = atomic_load(&interest);
  if (mask == 0)
    return false;
  int slot = -1;
  for (int i = 0; i < 8; i++) {
    if (atomic_load(&tracking[i]) == device) {
      slot = i;
      break;
    }
  }
  if (slot < 0) {
    if (count == 0)
      return false;
    for (int i = 0; i < 8; i++) {
      void *empty = NULL;
      if (atomic_compare_exchange_strong(&tracking[i], &empty, device)) {
        slot = i;
        break;
      }
    }
    if (slot < 0)
      return false;
  }
  // 0 = idle, 1...16 = largest ignored contact count, 17 = forwarding until
  // release.
  int peak = atomic_load(&sequence[slot]);
  if (!count) {
    atomic_store(&sequence[slot], 0);
    return peak == 17;
  }
  if (peak == 17)
    return true;
  if (count <= peak)
    return false;
  if (!(mask & (1 << count)) ||
      (mask != -1 && count == 1 && (x < 0.82 || y < 0.80))) {
    atomic_store(&sequence[slot], count);
    return false;
  }
  atomic_store(&sequence[slot], 17);
  return true;
}
// Keeps the current swipe distance.
void setInterest(int mask, int preview) {
  configurePad(mask, preview, threshold);
}
void configurePad(int mask, int preview, double distance) {
  os_unfair_lock_lock(&streamLock);
  threshold = distance;
  previewEnabled = preview != 0;
  memset(streams, 0, sizeof streams);
  int next = preview ? -1 : mask;
  atomic_store(&interest, next);
  atomic_store(&scrollBlock, 0);
  atomic_fetch_add(&generation, 1);
  for (int i = 0; i < 8; i++)
    atomic_store(&sequence[i], 0);
  os_unfair_lock_unlock(&streamLock);
}
static int receive(void *device, Touch *points, int n, double stamp,
                   int frame) {
  int epoch = padGeneration();
  if (n < 0 || n > 16 || (n && !points) || !atomic_load(&interest))
    return 0;
  double x = 0, y = 0, r = 0;
  int count = 0;
  for (int i = 0; i < n; i++) {
    Touch p = points[i];
    if (p.state != 3 && p.state != 4)
      continue;
    if (!(p.x >= 0 && p.x <= 1 && p.y >= 0 && p.y <= 1))
      return 0;
    x += p.x;
    y += p.y;
    r += p.x * p.x + p.y * p.y;
    count++;
  }
  int mask = atomic_load(&interest);
  atomic_store(&scrollBlock, count >= 3 && (mask & (1 << count)) ? 1 : 0);
  if (!wanted(device, count, x, y))
    return 0;

  if (count) {
    x /= count;
    y /= count;
    r = sqrt(fmax(0, r / count - x * x - y * y));
  }
  padConsume((intptr_t)device, count, x, y, r, stamp, epoch);
  return 0;
}
static CFArrayRef devices;
static void *active[8];
static int total;
static void (*unreg)(void *, Callback);
static int (*stop)(void *);
void stopPads(void) {
  for (int i = 0; i < total; i++) {
    unreg(active[i], receive);
    stop(active[i]);
  }
  if (devices)
    CFRelease(devices);
  os_unfair_lock_lock(&streamLock);
  memset(streams, 0, sizeof streams);
  atomic_store(&scrollBlock, 0);
  atomic_fetch_add(&generation, 1);
  for (int i = 0; i < 8; i++) {
    atomic_store(&tracking[i], NULL);
    atomic_store(&sequence[i], 0);
  }
  devices = NULL;
  total = 0;
  os_unfair_lock_unlock(&streamLock);
}
int listenPads(void) {
  stopPads();
  static void *h;
  if (!h)
    h = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/"
               "MultitouchSupport",
               RTLD_NOW);
  if (!h)
    return -1;
  CFArrayRef (*list)(void) = dlsym(h, "MTDeviceCreateList");
  int (*dim)(void *, int *, int *) =
      dlsym(h, "MTDeviceGetSensorSurfaceDimensions");
  void (*reg)(void *, Callback) = dlsym(h, "MTRegisterContactFrameCallback");
  unreg = dlsym(h, "MTUnregisterContactFrameCallback");
  int (*start)(void *, int) = dlsym(h, "MTDeviceStart");
  stop = dlsym(h, "MTDeviceStop");
  if (!list || !dim || !reg || !unreg || !start || !stop)
    return -1;
  devices = list();
  for (int i = 0; devices && i < CFArrayGetCount(devices) && total < 8; i++) {
    void *d = (void *)CFArrayGetValueAtIndex(devices, i);
    int w = 0, y = 0;
    dim(d, &w, &y);
    if (w < 9000 || y < 5500 || w > 3 * y)
      continue;
    reg(d, receive);
    int status = start(d, 0);
    if (status == 0)
      active[total++] = d;
    else
      unreg(d, receive);
  }
  return total;
}
