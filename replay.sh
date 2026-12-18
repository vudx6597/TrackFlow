#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
clang -Os -c Detector.c -o .build/Detector.o
src=${1:-.}
clang -Os -fblocks -I"$src" -c Tests/Replay.c -o .build/replay.o
swiftc -Osize -whole-module-optimization -module-cache-path .build/cache -import-objc-header "$src/Pad.h" Language.swift "$src/Motion.swift" Rules.swift HUD.swift "$src/TrackFlow.swift" Tests/Replay.swift .build/replay.o .build/Detector.o -o .build/replay
.build/replay
