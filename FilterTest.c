#include "Pad.c"
#include <assert.h>
void padBoundary(intptr_t id, int n, int peak, int code) {}
int main(void) {
  int mask = (1 << 1) | (1 << 3) | (1 << 4);
  setInterest(mask, 0);
  void *a = &mask, *b = &total;
  assert(!wanted(a, 1, .2, .3));
  assert(!wanted(a, 1, .95, .95));
  assert(!wanted(a, 2, 1, 1));
  assert(!wanted(a, 1, .95, .95));
  assert(!wanted(a, 0, 0, 0));
  assert(wanted(a, 1, .93, .92));
  assert(wanted(a, 0, 0, 0));
  assert(!wanted(a, 0, 0, 0));
  assert(!wanted(a, 2, 1, 1));
  assert(wanted(a, 3, 1, 1));
  assert(wanted(b, 4, 1, 1));
  assert(wanted(a, 2, 1, 1));
  assert(wanted(b, 1, .4, .2));
  assert(wanted(b, 0, 0, 0));
  assert(wanted(a, 0, 0, 0));
  setInterest(0, 0);
  assert(!wanted(a, 3, 1, 1));
  setInterest(0, 1);
  assert(wanted(a, 2, 1, 1));
  assert(wanted(a, 0, 0, 0));
  setInterest(1 << 2, 0);
  assert(wanted(a, 2, 1, 1));
  puts("PASS ordinary motion, corner, scroll, 3/4 fingers, tail, release, "
       "preview, custom rule");
}
