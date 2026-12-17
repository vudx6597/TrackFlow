#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
src=${1:-.}
clang -Os -fblocks -I"$src" -c Tests/Replay.c -o .build/replay.o
swiftc -Osize -whole-module-optimization -module-cache-path .build/cache -import-objc-header "$src/Pad.h" Language.swift "$src/Motion.swift" "$src/TrackFlow.swift" Tests/Replay.swift .build/replay.o -o .build/replay
.build/replay
