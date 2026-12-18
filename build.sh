#!/bin/bash
# Environment:
#   TRACKFLOW_SIGN_ID        signing identity. Default: "TrackFlow Local Signing" if
#                            that self-signed identity is in the keychain (keeps
#                            Accessibility access across rebuilds), otherwise ad hoc "-"
#   TRACKFLOW_BUNDLE_ID      bundle identifier
#   TRACKFLOW_VERSION        version; otherwise a v* tag on HEAD, otherwise VERSION
#   TRACKFLOW_NOTARY_PROFILE notarytool keychain profile; notarizes and staples
#                            the app and writes TrackFlow.zip (needs a Developer ID)
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
local_id="TrackFlow Local Signing"
if [[ -z ${TRACKFLOW_SIGN_ID:-} ]] && security find-identity -p codesigning 2>/dev/null | grep -q "\"$local_id\""; then
  sign=$local_id
else
  sign=${TRACKFLOW_SIGN_ID:--}
fi
tag=$(git describe --tags --exact-match --match 'v*' 2>/dev/null || true)
version=${TRACKFLOW_VERSION:-${tag#v}}
version=${version:-$(cat VERSION)}
build=${TRACKFLOW_BUILD:-$(git rev-list --count HEAD 2>/dev/null || echo 1)}
mkdir -p .build TrackFlow.app/Contents/{MacOS,Resources}
app=TrackFlow.app/Contents
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>TrackFlow</string>
<key>CFBundleExecutable</key><string>TrackFlow</string>
<key>CFBundleIdentifier</key><string>${TRACKFLOW_BUNDLE_ID:-io.github.vudx6597.TrackFlow}</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>${build}</string>
<key>CFBundleShortVersionString</key><string>${version}</string>
<key>CFBundleIconFile</key><string>TrackFlow</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>vi</string><string>zh-Hans</string><string>ja</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
mkdir -p .build/TrackFlow.iconset
swift -module-cache-path .build/cache Icon.swift
iconutil -c icns .build/TrackFlow.iconset -o "$app/Resources/TrackFlow.icns"
archs=("$@")
if [ "$#" -eq 0 ]; then archs=("$(uname -m)"); fi
bins=()
for arch in "${archs[@]}"; do
  case "$arch" in arm64|x86_64) ;; *) echo "Expected arm64 or x86_64"; exit 2 ;; esac
  target="$arch-apple-macosx14.0"
  clang -target "$target" -Os -c Detector.c -o ".build/Detector-$arch.o"
  clang -target "$target" -Os -fblocks -c Pad.c -o ".build/Pad-$arch.o"
  swiftc -target "$target" -Osize -whole-module-optimization -module-cache-path .build/cache -import-objc-header Pad.h \
    Language.swift Motion.swift Rules.swift HUD.swift TrackFlow.swift Settings.swift Channel.swift Panel.swift \
    ".build/Pad-$arch.o" ".build/Detector-$arch.o" -o ".build/TrackFlow-$arch"
  bins+=(".build/TrackFlow-$arch")
done
lipo -create "${bins[@]}" -output "$app/MacOS/TrackFlow"
if [[ $sign == "Developer ID Application:"* ]]; then
  codesign --force --options runtime --timestamp --sign "$sign" TrackFlow.app
else
  codesign --force --sign "$sign" TrackFlow.app
fi
codesign --verify --strict TrackFlow.app
echo "TrackFlow $version ($build) · signed with: $sign"
if [[ -n ${TRACKFLOW_NOTARY_PROFILE:-} ]]; then
  [[ $sign == "Developer ID Application:"* ]] || { echo "Notarization needs TRACKFLOW_SIGN_ID set to a Developer ID" >&2; exit 1; }
  ditto -c -k --keepParent TrackFlow.app .build/notarize.zip
  xcrun notarytool submit .build/notarize.zip --keychain-profile "$TRACKFLOW_NOTARY_PROFILE" --wait
  xcrun stapler staple TrackFlow.app
  ditto -c -k --keepParent TrackFlow.app TrackFlow.zip
  echo "Notarized: TrackFlow.zip"
fi
