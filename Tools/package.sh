#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
git diff --quiet HEAD -- || { echo 'Commit changes before packaging.' >&2; exit 1; }
mkdir -p .build/releases
work=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$work"' EXIT
export TRACKFLOW_BUILD=$(git rev-list --count HEAD)
git archive HEAD | tar -xf - -C "$work"
out="$PWD/.build/releases"
cd "$work"
export COPYFILE_DISABLE=1
identity="${TRACKFLOW_SIGN_ID:-}"
if [ -z "$identity" ] && security find-identity -p codesigning 2>/dev/null | grep -q '"TrackFlow Local Signing"'; then
  identity="TrackFlow Local Signing"
fi
identity="${identity:--}"
TRACKFLOW_SIGN_ID="$identity" ./build.sh arm64 x86_64
app=TrackFlow.app
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
name="TrackFlow-$version-universal"
lipo "$app/Contents/MacOS/TrackFlow" -verify_arch arm64 x86_64
codesign --verify --strict --all-architectures "$app"
./test.sh --all
mkdir disk
ditto --norsrc "$app" "disk/$app"
ln -s /Applications disk/Applications
ditto -c -k --keepParent --norsrc "$app" "$name.zip"
hdiutil create -quiet -volname TrackFlow -fs HFS+ -srcfolder disk -format UDZO "$name.dmg"
codesign --force --sign "$identity" "$name.dmg"
codesign --verify --strict "$name.dmg"
hdiutil verify "$name.dmg"
unzip -tq "$name.zip"
shasum -a 256 "$name.dmg" "$name.zip" > SHA256SUMS.txt
mkdir -p "$out/$version"
cp "$name.dmg" "$name.zip" SHA256SUMS.txt "$out/$version/"
echo "$out/$version"
