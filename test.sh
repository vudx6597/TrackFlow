#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
clang -Os -c Detector.c -o .build/Detector.o
clang -Os -fblocks FilterTest.c Detector.c -framework CoreFoundation -o .build/filtertest
.build/filtertest
clang -Os -fblocks -c Pad.c -o .build/Pad.o
flags=(-module-cache-path .build/cache -import-objc-header Pad.h Language.swift Motion.swift TrackFlow.swift .build/Pad.o .build/Detector.o)
swiftc "${flags[@]}" Check.swift -o .build/check
.build/check
if [[ "${1:-}" == --settings ]]; then
  swiftc "${flags[@]}" Settings.swift Tests/SettingsCheck.swift -o .build/settingsTest
  .build/settingsTest
fi
if [[ "${1:-}" == --stream ]]; then
    swiftc "${flags[@]}" Tests/StreamCheck.swift -o .build/streamCheck
    .build/streamCheck
fi
