#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-run}"
case "$mode" in
  run|--build|--verify) ;;
  *) printf 'Usage: %s [run|--build|--verify]\n' "$0" >&2; exit 2 ;;
esac
app="$PWD/.build/ScarlettMac.app"
if [[ "$mode" != --build ]] && /usr/bin/pgrep -x ScarlettMac >/dev/null; then
  APP_PATH="$app" /usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSRunningApplication.runningApplicationsWithBundleIdentifier("com.paveledits.ScarlettMac").js.forEach(a => { if (a.bundleURL.path.js === ObjC.unwrap($.NSProcessInfo.processInfo.environment.objectForKey("APP_PATH"))) a.terminate })' || true
  sleep 1
  if /usr/bin/pgrep -x ScarlettMac >/dev/null; then
    printf 'Close ScarlettMac after your session ends, then try again.\n' >&2
    exit 1
  fi
fi
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
mkdir -p .build/launcher-cache
stage="$(mktemp -d "$PWD/.build/launcher.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/ScarlettMac.app"
resources="$bundle/Contents/Resources"
mkdir -p "$bundle/Contents/MacOS" "$resources" "$stage/App.iconset"
flags=(-sdk "$SDKROOT" -target arm64-apple-macosx15.0 -module-cache-path .build/launcher-cache)
xcrun swiftc "${flags[@]}" -parse-as-library launcher/ScarlettMac.swift launcher/Services/*.swift launcher/Views/*.swift -o "$bundle/Contents/MacOS/ScarlettMac"
xcrun swiftc "${flags[@]}" launcher/Icon.swift -o "$stage/icon"
mkdir -p "$resources/scripts" "$resources/assets/brand" "$resources/runtime-preview/hud"
cp assets/brand/{scarlettmac,bay}.png "$resources/assets/brand/"
cp scripts/{install-runtime,build-hud}.sh "$resources/scripts/"
cp runtime-preview/hud/{bridge.patch,ScarlettHUD.h} "$resources/runtime-preview/hud/"
"$stage/icon" "$stage/App.iconset" "$resources/assets/brand/scarlettmac.png"
/usr/bin/iconutil -c icns "$stage/App.iconset" -o "$resources/ScarlettMac.icns"
cp scarlettmac.py scarlett_presence.py launcher/Play.txt runtime-preview/{SOURCE-NOTICES.md,LICENSE} "$resources/"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ScarlettMac</string>
<key>CFBundleName</key><string>ScarlettMac</string>
<key>CFBundleIconFile</key><string>ScarlettMac.icns</string>
<key>CFBundleIdentifier</key><string>com.paveledits.ScarlettMac</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>12</string>
<key>CFBundleShortVersionString</key><string>0.3.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSRemovableVolumesUsageDescription</key><string>Read the game and runtime you selected, and save session logs on your drive.</string>
</dict></plist>
PLIST
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
if [[ -d "$app" ]]; then mv "$app" "$stage/old.app"; fi
mv "$bundle" "$app"
printf '%s\n' "$app"
if [[ "$mode" == --verify ]]; then
  /usr/bin/open -g -n "$app" --args --no-preflight
  sleep 2
  /usr/bin/pgrep -x ScarlettMac
elif [[ "$mode" == run ]]; then
  /usr/bin/open -n "$app"
fi
