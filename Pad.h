#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef enum {
  TFNone,
  TFLeft,
  TFRight,
  TFUp,
  TFDown,
  TFTap,
  TFHold,
  TFPinch,
  TFSpread,
  TFCorner,
  TFTail
} TFMotion;

typedef struct {
  int peak;
  double start, x, y, radius, dx, dy, dr, travel;
  bool lifted, cancelled, single, tail;
  double released, sx, sy, st;
} TFDetector;

TFMotion detect(TFDetector *state, int count, double x, double y, double radius,
                double time, double threshold);
int listenPads(void);
void stopPads(void);
void setInterest(int mask, int preview);
void configurePad(int mask, int preview, double distance);
int padGeneration(void);
int padScrollBlocked(void);
void padConsume(intptr_t device, int count, double x, double y, double radius,
                double time, int epoch);
