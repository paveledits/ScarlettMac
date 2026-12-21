#!/bin/bash
set -euo pipefail
[[ $# == 0 || ( $# == 1 && $1 == --check-only ) ]] || { echo "Usage: $0 [--check-only]" >&2; exit 2; }
root=$(cd "$(dirname "$0")/.." && pwd)
src="$HOME/Developer/WinMac-v0113"
pin=9f4adbb9ad80cb4bf98e7a32c2f9fc3ea7dedf98
target="$src/target"
wine="$target/wine-cx"
prefix="$target/wineprefix-play"
metal="$target/scarlettmac-metal"
converter="$wine/lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib"
renderer="$target/x86_64-pc-windows-gnullvm/release/winmac.exe"
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:/usr/bin:/bin:/usr/sbin:/sbin"
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_REPLACE_OBJECTS=1
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE CARGO_TARGET_DIR WINE WINEPREFIX WINELOADER WINESERVER WINEDLLPATH

fail() { printf '%s\n' "$*" >&2; exit 1; }

check_source() {
    [[ -e "$src/.git" && ! -L "$src" ]] || fail "Expected a WinMac checkout at $src."
    [[ $(git -C "$src" rev-parse --verify HEAD) == "$pin" ]] || fail "Different WinMac revision at $src. Move it aside before installing."
}

check_runtime() {
    for f in "$renderer" "$converter" "$prefix/system.reg" "$metal/ScarlettMac.hud" \
        "$metal/x86_64-windows/winmac_metal.dll" "$metal/x86_64-unix/winmac_metal.so" "$metal/arm64-unix/winmac_metal.dylib"; do
        [[ -f "$f" && -s "$f" ]] || fail "Missing or empty file at $f."
    done
    for f in "$wine/lib/wine/x86_64-unix/wine" "$wine/bin/wineserver" "$metal/x86_64-unix/winmac-msc-worker"; do
        [[ -f "$f" && -x "$f" ]] || fail "Missing executable at $f."
    done
    [[ -d "$prefix/drive_c" ]] || fail "Wine did not create $prefix/drive_c."
    [[ $(/usr/bin/file -bL "$renderer") == PE32+*x86-64* ]] || fail "Expected the x86-64 Windows build at $renderer."
    [[ $(cat "$metal/ScarlettMac.hud") == "$pin" ]] || fail "Rebuild the ScarlettMac bridge for WinMac 0.1.13."
    printf 'Runtime ready at %s\n' "$src"
}

xcode-select -p >/dev/null 2>&1 || fail "Install the Command Line Tools with xcode-select --install."
if [[ $# == 1 ]]; then
    check_source
    check_runtime
    exit 0
fi

if [[ -e "$src" || -L "$src" ]]; then
    check_source
    changes=$(git -C "$src" status --porcelain --untracked-files=normal)
    [[ -z "$changes" ]] || fail "There are local changes at $src. Save them or move the folder before installing."
fi
for dir in "$target" "$wine" "$prefix" "$metal"; do
    [[ ! -L "$dir" ]] || fail "Refusing to install through the symbolic link at $dir."
done
alias_path="$HOME/Library/Caches/winmac-macos/target"
[[ ! -e "$alias_path" || -L "$alias_path" ]] || fail "Keep $alias_path free for the WinMac build link."
arch -x86_64 /usr/bin/true 2>/dev/null || fail "Install Rosetta 2 before installing WinMac."
command -v brew >/dev/null || fail "Install Homebrew from https://brew.sh and try again."
if [[ ! -s "$converter" ]]; then
    if [[ -n ${GPTK_DMG:-} ]]; then
        [[ -f "$GPTK_DMG" ]] || fail "Cannot find the Game Porting Toolkit disk image at $GPTK_DMG."
    elif ! compgen -G "$HOME/Downloads/Game_Porting_Toolkit*.dmg" >/dev/null; then
        fail "Download Apple's Game Porting Toolkit disk image into Downloads, then retry."
    fi
fi
if [[ ! -d "$src" ]]; then
    printf 'Downloading WinMac 0.1.13 into %s\n' "$src"
    mkdir -p "$HOME/Developer"
    git clone --depth 1 --branch v0.1.13 --no-checkout https://github.com/sahib453/WinMac.git "$src"
    git -C "$src" checkout --detach "$pin"
    check_source
fi
printf 'Installing dependencies and building Wine and WinMac. This can take an hour.\n'
cd "$src"
export WINMAC_SKIP_LAUNCHER_BUILD=1 WINMAC_SAVES_FOLDER=0 WINMAC_WINE_ARM64=0 WINMAC_ARM64EC=0 WINMAC_DIAGNOSTICS=0
./setup.sh
printf 'Building the ScarlettMac Metal bridge.\n'
/bin/bash "$root/scripts/build-hud.sh" "$src"
check_runtime
