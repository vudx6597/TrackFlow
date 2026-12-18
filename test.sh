#!/bin/bash
# ./test.sh [--settings | --stream | --all | --browser]
set -eu
cd "$(dirname "$0")"
mkdir -p .build
core=(Language.swift Motion.swift Rules.swift HUD.swift TrackFlow.swift)
clang -Os -c Detector.c -o .build/Detector.o
clang -Os -fblocks -I. Tests/FilterTest.c Detector.c -framework CoreFoundation -o .build/filtertest
.build/filtertest
clang -Os -fblocks -c Pad.c -o .build/Pad.o
flags=(-module-cache-path .build/cache -import-objc-header Pad.h "${core[@]}" Tests/Expect.swift .build/Pad.o .build/Detector.o)
swiftc "${flags[@]}" Tests/Check.swift -o .build/check
.build/check
mode=${1:-}
if [[ $mode == --settings || $mode == --all ]]; then
  swiftc "${flags[@]}" Settings.swift Tests/SettingsCheck.swift -o .build/settingsTest
  .build/settingsTest
fi
if [[ $mode == --stream || $mode == --all ]]; then
  swiftc "${flags[@]}" Tests/StreamCheck.swift -o .build/streamCheck
  .build/streamCheck
fi
# Drives a throwaway Chrome profile with real key events. Needs Accessibility.
if [[ $mode == --browser ]]; then
  swiftc "${flags[@]}" Tools/BrowserCheck.swift -o .build/browserCheck
  .build/browserCheck
fi
