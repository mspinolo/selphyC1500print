#!/bin/bash
# Checks a bundle built by make-app.sh: plist, signature, sandbox entitlements.
# Usage: scripts/verify-app.sh "<path to .app>"
set -euo pipefail
app="$1"
plutil -lint "$app/Contents/Info.plist"
icon=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIconFile" "$app/Contents/Info.plist")
[ -s "$app/Contents/Resources/$icon.icns" ] || { echo "::error::missing icon $icon.icns"; exit 1; }
sips -g pixelWidth "$app/Contents/Resources/$icon.icns" >/dev/null || { echo "::error::unreadable icon"; exit 1; }
[ -s "$app/Contents/Resources/Credits.rtf" ] || { echo "::error::missing Credits.rtf"; exit 1; }
grep -q "Permission is hereby granted" "$app/Contents/Resources/Licenses/LittleCMS-LICENSE.txt" \
  || { echo "::error::missing LittleCMS licence text"; exit 1; }
cmp -s "$app/Contents/Resources/ICC-Profile165-CP1500c.icc" "$(dirname "$0")/../ICC-Profile165-CP1500c.icc" \
  || { echo "::error::missing or different built-in Farbenwerk profile"; exit 1; }
grep -q "farbenwerk.com" "$app/Contents/Resources/Credits.rtf" || { echo "::error::missing Farbenwerk credit"; exit 1; }
for photo in portrait-leaves:667 portrait-flowers:1800 landscape:1800 market:1800 pattern:1800; do
  sips -g pixelWidth "$app/Contents/Resources/TestPhotos/${photo%%:*}.png" 2>/dev/null | grep -q "pixelWidth: ${photo##*:}$" \
    || { echo "::error::missing or wrong test picture ${photo%%:*}.png"; exit 1; }
done
grep -q "Martin Falbisoner" "$app/Contents/Resources/TestPhotos/CREDITS.md" \
  || { echo "::error::missing credits of the test pictures"; exit 1; }
codesign --verify --strict --deep "$app"
ent=$(codesign -d --entitlements - --xml "$app" 2>/dev/null || codesign -d --entitlements :- "$app")
for k in com.apple.security.app-sandbox com.apple.security.files.user-selected.read-write com.apple.security.files.bookmarks.app-scope com.apple.security.print com.apple.security.network.client com.apple.security.files.downloads.read-write; do
  echo "$ent" | grep -q "$k" || { echo "::error::missing entitlement $k"; exit 1; }
done
# Photos can be opened with the app (Finder's Open With, Dock icon, AirDrop).
types=$(/usr/libexec/PlistBuddy -c "Print :CFBundleDocumentTypes:0:LSItemContentTypes" "$app/Contents/Info.plist")
for t in public.heic public.jpeg public.png public.tiff; do
  grep -q "$t" <<< "$types" || { echo "::error::document type $t not declared"; exit 1; }
done
# The Share extension: in place, signed, sandboxed, same version as the app, entry point and
# principal class present.
appex="$app/Contents/PlugIns/SELPHYShare.appex"
plist="$appex/Contents/Info.plist"
plutil -lint "$plist"
[ "$(/usr/libexec/PlistBuddy -c "Print :NSExtension:NSExtensionPointIdentifier" "$plist")" = com.apple.share-services ] \
  || { echo "::error::Share extension: wrong extension point"; exit 1; }
[ "$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$plist")" = \
  "$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")" ] \
  || { echo "::error::Share extension: version differs from the app's"; exit 1; }
exe="$appex/Contents/MacOS/$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$plist")"
[ -x "$exe" ] || { echo "::error::Share extension: executable missing"; exit 1; }
principal=$(/usr/libexec/PlistBuddy -c "Print :NSExtension:NSExtensionPrincipalClass" "$plist")
strings "$exe" | grep -q "$principal" || { echo "::error::Share extension: class $principal not in the executable"; exit 1; }
nm -u "$exe" | grep -q "_NSExtensionMain" || { echo "::error::Share extension: does not start in NSExtensionMain"; exit 1; }
codesign --verify --strict "$appex"
appex_ent=$(codesign -d --entitlements - --xml "$appex" 2>/dev/null || codesign -d --entitlements :- "$appex")
echo "$appex_ent" | grep -q com.apple.security.app-sandbox || { echo "::error::Share extension: not sandboxed"; exit 1; }
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist"
