#include "Pad.c"
void replayFrame(int fingers, int frame, double time) {
  static int fake;
  Touch pts[5] = {0};
  for (int i = 0; i < fingers; i++) {
    pts[i].state = 4;
    pts[i].x = .28f + i * .07f + frame * .005f;
    pts[i].y = .48f;
  }
  receive(&fake, pts, fingers, time, frame);
}
