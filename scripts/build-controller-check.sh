#!/bin/bash
set -euo pipefail
src=${1:?Usage: scripts/build-controller-check.sh WINMAC_SOURCE [OUTPUT]}
root=$(cd "$(dirname "$0")/.." && pwd)
out=${2:-"$src/target/scarlettmac-metal"}
cc=${SCARLETT_WINDOWS_CC:-/opt/homebrew/bin/x86_64-w64-mingw32-gcc}
[[ -f "$out/ScarlettMac.hud" ]] || { echo "Build the ScarlettMac bridge first." >&2; exit 1; }
"$cc" -Os -s "$root/runtime-preview/hud/controller-check.c" -o "$out/x86_64-windows/controller-check.exe" -lxinput1_4
