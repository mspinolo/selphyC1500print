#!/bin/bash
# Builds "SELPHY CP1500 Print.app" from the SwiftPM executable.
# Usage: scripts/make-app.sh [output-dir]      (default: build-app)
# Env:   SIGN_IDENTITY  codesign identity; "-" (default) = ad-hoc signature.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$root/build-app}"
identity="${SIGN_IDENTITY:--}"
app="$out/SELPHY CP1500 Print.app"

cd "$root"
swift build -c release
bindir="$(swift build -c release --show-bin-path)"
bin="$bindir/SELPHYCP1500Print"
[ -x "$bin" ] || { echo "executable not found: $bin" >&2; exit 1; }
[ -x "$bindir/SELPHYShareExtension" ] || { echo "Share extension not found: $bindir/SELPHYShareExtension" >&2; exit 1; }

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/SELPHYCP1500Print"
cp Packaging/Info.plist "$app/Contents/Info.plist"
cp Packaging/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# About window credits, and the full licence text of the vendored LittleCMS (MIT: the notice must
# accompany every copy).
cp Packaging/Credits.rtf "$app/Contents/Resources/Credits.rtf"
mkdir -p "$app/Contents/Resources/Licenses"
cp Sources/CLittleCMS/LICENSE "$app/Contents/Resources/Licenses/LittleCMS-LICENSE.txt"
# The Farbenwerk printer profile, included with Farbenwerk's written permission (credit in Credits.rtf).
cp ICC-Profile165-CP1500c.icc "$app/Contents/Resources/ICC-Profile165-CP1500c.icc"
# The test pictures of the validation assistant, with their sources and licences.
mkdir -p "$app/Contents/Resources/TestPhotos"
cp Packaging/TestPhotos/*.png Packaging/TestPhotos/CREDITS.md "$app/Contents/Resources/TestPhotos/"
printf 'APPL????' > "$app/Contents/PkgInfo"
plutil -lint "$app/Contents/Info.plist"

# The Share extension (macOS Share menu), with the app's version. Signed first, with its own
# entitlements: signing the app afterwards seals it in.
appex="$app/Contents/PlugIns/SELPHYShare.appex"
mkdir -p "$appex/Contents/MacOS"
cp "$bindir/SELPHYShareExtension" "$appex/Contents/MacOS/SELPHYShareExtension"
cp Packaging/ShareExtension/Info.plist "$appex/Contents/Info.plist"
version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $version" "$appex/Contents/Info.plist"
plutil -lint "$appex/Contents/Info.plist"
codesign --force --options runtime --timestamp=none \
  --entitlements Packaging/ShareExtension/SELPHYShare.entitlements \
  --sign "$identity" "$appex"

# Hardened runtime is required for notarisation; harmless for ad-hoc signing.
codesign --force --options runtime --timestamp=none \
  --entitlements Packaging/SELPHYCP1500Print.entitlements \
  --sign "$identity" "$app"
codesign --verify --strict --verbose=2 "$app"
echo "$app"
