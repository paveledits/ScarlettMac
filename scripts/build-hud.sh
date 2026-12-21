#!/bin/bash
set -euo pipefail
src=${1:?Usage: scripts/build-hud.sh WINMAC_SOURCE [OUTPUT]}
root=$(cd "$(dirname "$0")/.." && pwd)
pin=9f4adbb9ad80cb4bf98e7a32c2f9fc3ea7dedf98
out=${2:-"$src/target/scarlettmac-metal"}
cc=${SCARLETT_WINDOWS_CC:-/opt/homebrew/bin/x86_64-w64-mingw32-gcc}
if [[ "$(git -C "$src" rev-parse HEAD)" != "$pin" ]]; then
    echo "Use the WinMac checkout specified in runtime-preview/DIRECT-METAL.md." >&2
    exit 1
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/scarlettmac.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
git -C "$src" archive "$pin" tools/macos/metal-bridge.sh tools/metal/frame-replay tools/metal/fg-projection/projected.h tools/metal/bridge | tar -xf - -C "$tmp"
patch -s -d "$tmp" -p1 < "$root/runtime-preview/hud/bridge.patch"
cp "$root/runtime-preview/hud/ScarlettHUD.h" "$tmp/tools/metal/bridge/"
/usr/bin/xxd -i < "$root/assets/brand/scarlettmac.png" > "$tmp/tools/metal/bridge/ScarlettLogo.inc"
export SDKROOT=$(xcrun --sdk macosx --show-sdk-path)
WINMAC_BRIDGE_ARCH=x86_64 WINMAC_BUILD_FSR4=0 sh "$tmp/tools/macos/metal-bridge.sh" "$tmp/out" "$cc"
mkdir -p "$out"
cp -R "$tmp/out/x86_64-windows" "$tmp/out/x86_64-unix" "$tmp/out/arm64-unix" "$out/"
cp "$tmp/out/gpu-family" "$out/"
printf '%s\n' "$pin" > "$out/ScarlettMac.hud"
printf 'ScarlettMac Metal bridge ready at %s\n' "$out"
