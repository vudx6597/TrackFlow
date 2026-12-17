#!/bin/bash
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p .build TrackFlow.app/Contents/{MacOS,Resources}
app=TrackFlow.app/Contents
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>TrackFlow</string>
<key>CFBundleExecutable</key><string>TrackFlow</string>
<key>CFBundleIdentifier</key><string>${TRACKFLOW_BUNDLE_ID:-io.github.vudx6597.TrackFlow}</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleShortVersionString</key><string>1.1.0</string>
<key>CFBundleIconFile</key><string>TrackFlow</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>vi</string><string>zh-Hans</string><string>ja</string></array>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
mkdir -p .build/TrackFlow.iconset
swift -module-cache-path .build/cache Icon.swift
iconutil -c icns .build/TrackFlow.iconset -o "$app/Resources/TrackFlow.icns"
clang -Os -c Detector.c -o .build/Detector.o
clang -Os -fblocks -c Pad.c -o .build/Pad.o
swiftc -module-cache-path .build/cache -import-objc-header Pad.h Language.swift Motion.swift TrackFlow.swift Check.swift .build/Pad.o .build/Detector.o -o .build/check
swiftc -target "$(uname -m)-apple-macosx14.0" -Osize -whole-module-optimization -module-cache-path .build/cache -import-objc-header Pad.h Language.swift Motion.swift TrackFlow.swift Settings.swift Channel.swift Panel.swift .build/Pad.o .build/Detector.o -o "$app/MacOS/TrackFlow"
codesign --force --sign "${TRACKFLOW_SIGN_ID:--}" TrackFlow.app
codesign --verify --strict TrackFlow.app
