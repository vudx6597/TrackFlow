#include "Pad.h"
#include <math.h>

// Normalized coordinates, with the origin at the lower-left corner.
// Commit once on release. An interrupted transition must not become a tap.
static TFMotion finish(const TFDetector *d, double time, double threshold) {
  double duration = time - d->start;
  if (d->cancelled || duration < 0)
    return TFNone;
  if (d->peak == 1 && d->x >= .82 && d->y >= .80 && d->travel < .022 &&
      duration >= .035 && duration <= .27)
    return TFCorner;
  if (d->peak == 4 && d->tail && duration < 2)
    return TFTail;
  if (d->peak < 2 || d->peak > 5 || duration < .035 || duration >= 2.5)
    return TFNone;
  if (d->travel < .022 && (!d->lifted || time - d->released < .14)) {
    if (duration <= .27)
      return TFTap;
    if (duration >= .55)
      return TFHold;
  }
  if (duration > 1.3)
    return TFNone;
  double x = fabs(d->dx), y = fabs(d->dy);
  if (fabs(d->dr) > threshold * .55 && fabs(d->dr) > fmax(x, y) * .8)
    return d->dr < 0 ? TFPinch : TFSpread;
  if (x >= threshold && x > y * 1.45)
    return d->dx < 0 ? TFLeft : TFRight;
  if (y >= threshold && y > x * 1.45)
    return d->dy < 0 ? TFDown : TFUp;
  return TFNone;
}

TFMotion detect(TFDetector *d, int n, double x, double y, double r, double time,
                double threshold) {
  if (!n) {
    TFMotion result = finish(d, time, threshold);
    *d = (TFDetector){0};
    return result;
  }
  if (d->lifted && n >= d->peak) {
    d->cancelled = true;
  } else if (n > d->peak) {
    *d = (TFDetector){.peak = n, .start = time, .x = x, .y = y, .radius = r};
  } else if (n < d->peak) {
    if (!d->lifted)
      d->released = time;
    d->lifted = true;
    if (d->single && n != 1)
      d->cancelled = true;
    if (d->peak == 4 && n == 1 && d->travel < .04) {
      if (!d->single) {
        d->single = true;
        d->sx = x;
        d->sy = y;
        d->st = time;
      } else {
        double distance = d->sy - y;
        d->tail = time - d->st < 1.1 && distance >= threshold &&
                  distance > fabs(x - d->sx) * 1.45;
        if (hypot(x - d->sx, y - d->sy) > .025)
          d->travel = .03;
      }
    }
  } else if (!d->lifted) {
    d->dx = x - d->x;
    d->dy = y - d->y;
    d->dr = r - d->radius;
    d->travel = fmax(d->travel, fmax(hypot(d->dx, d->dy), fabs(d->dr)));
  }
  return TFNone;
}
