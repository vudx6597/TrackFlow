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
  // Scrolling is blocked only while 3+ fingers that a rule uses are down.
  setInterest((1 << 3) | (1 << 4), 0);
  Touch t[4] = {0};
  for (int i = 0; i < 4; i++)
    t[i] = (Touch){.state = 4, .x = .3f + .1f * i, .y = .5f};
  receive(a, t, 2, 0, 0);
  assert(!padScrollBlocked());
  receive(a, t, 3, 0, 0);
  assert(padScrollBlocked());
  receive(a, t, 2, 0, 0);
  assert(!padScrollBlocked());
  receive(a, t, 4, 0, 0);
  assert(padScrollBlocked());
  receive(a, t, 0, 0, 0);
  assert(!padScrollBlocked());
  setInterest(1 << 4, 0);
  receive(a, t, 3, 0, 0);
  assert(!padScrollBlocked());
  receive(a, t, 4, 0, 0);
  setInterest(1 << 4, 0);
  assert(!padScrollBlocked());
  puts("PASS scroll blocking while three or more fingers rest");
}
