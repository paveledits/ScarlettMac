# ScarlettMac Direct Metal Preview

ScarlettMac Direct Metal Preview integrates the WinMac Metal renderer with a launcher for Apple Silicon. Run it with your own compatible Xbox Series executable and its original data folder. [December 10 baseline](../docs/measurements/2026-12-10-direct-metal-preview.md) · [Source notices](SOURCE-NOTICES.md#direct-metal-preview)

## December 12 gameplay settings

The [ScarlettMac Prologue report](../docs/measurements/2026-12-12-scarlettmac-prologue.md) documents two completed gameplay walks averaging **30.20 FPS** together. The test used a separate release build of [WinMac 178b7a0](https://github.com/sahib453/WinMac/commit/178b7a067eecc0e4f1afe1c65a777ca56cfb83c8) and the existing Direct Metal bridge. The setup below still uses the December 10 pin, `3dda229`. Its launcher checks that revision. The December 12 result describes an experimental configuration.

| ScarlettMac test setting | Value |
| --- | --- |
| Display | 853 × 480 input, temporal MetalFX to 1280 × 720, frame generation off |
| Frame timing | 60 Hz renderer clock, 100 ms hitch threshold |
| Scene | Series S Prologue save, draw distance 0.7, crowd and traffic density 0.5 each |
| Materials and lighting | One less fine texture level where supported, estimated ambient light, selected ray passes skipped |
| Memory | Buffer view cache and bounds checks enabled, 10 seconds for warning pressure to recover |

Use a copy of the same profile for each attempt. Check the game window at the start and end of the walk. A timed script can move the camera differently if shaders are still compiling.

## Prepare the runtime

Use an Apple Silicon Mac with arm64 Python 3.9 or later, Rosetta, Xcode Command Line Tools and the dependencies in the pinned upstream guide. Obtain Apple’s Game Porting Toolkit from Apple. Upstream setup builds Wine, the Windows runtime and the two halves of the Metal bridge. Allow time and disk space for the first build. [Upstream requirements](https://github.com/sahib453/WinMac/blob/3dda22994ee76490dfd13c82a38aae094c140c37/README.md#requirements) · [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/)

From a ScarlettMac checkout, prepare a separate directory for upstream source and build products.

```sh
scarlettmac="$PWD"
winmac_src="$HOME/Developer/scarlettmac-winmac"
mkdir -p "$(dirname "$winmac_src")"
git clone https://github.com/sahib453/WinMac.git "$winmac_src"
git -C "$winmac_src" checkout --detach 3dda22994ee76490dfd13c82a38aae094c140c37
(
  cd "$winmac_src" &&
  ./setup.sh &&
  WINMAC_DIAGNOSTICS=1 tools/macos/winmac.sh --version
)
```

The tested Windows runtime used a release build with diagnostics, the paired x86-64 Unix library and Windows DLL from `tools/macos/metal-bridge.sh`, and the Metal IR converter from Game Porting Toolkit. Choose the x86-64 `libunwind.dll` from your LLVM-MinGW installation if the build has not placed it beside `winmac.exe`.

## Launch

Create a dedicated Wine prefix. Replace the two example paths with your own game executable and compiler runtime.

```sh
wine_root="$winmac_src/target/wine-cx"
preview_prefix="$HOME/Library/Application Support/ScarlettMac/direct-metal-prefix"
game="/path/to/your/game.exe"
shader_cache="$HOME/Library/Caches/ScarlettMac/direct-metal"
mkdir -p "$shader_cache" "$(dirname "$preview_prefix")"
libunwind="/path/to/llvm-mingw/x86_64-w64-mingw32/bin/libunwind.dll"

WINEPREFIX="$preview_prefix" /usr/bin/arch -x86_64 "$wine_root/bin/wine" wineboot -u

scarlettmac_direct_metal() {
  python3 "$scarlettmac/runtime-preview/direct-metal.py" \
    --source "$winmac_src" \
    --renderer "$winmac_src/target/x86_64-pc-windows-gnullvm/release/winmac.exe" \
    --bridge "$winmac_src/target/metal" \
    --wine "$wine_root/lib/wine/x86_64-unix/wine" \
    --wineprefix "$preview_prefix" \
    --msc "$wine_root/lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib" \
    --libunwind "$libunwind" \
    --cache "$shader_cache" \
    --game "$game" "$@"
}

scarlettmac_direct_metal --check
scarlettmac_direct_metal
```

Click the game window and use Enter to confirm the starting screens. WASD moves the character and IJKL controls the camera with the default legacy layout. The first run may spend several minutes translating shaders. Use a warmed cache and a known scene when comparing runs. The launcher requests the Series S profile, defaults to 1280 × 720 and requests frame generation off. An imported profile can override saved display settings. See the upstream guide for settings and controller support. [Upstream macOS reference](https://github.com/sahib453/WinMac/blob/3dda22994ee76490dfd13c82a38aae094c140c37/docs/macos.md)

## Session controls and diagnostics

Normal play continues until the window closes, the player stops it, or a host guard trips. Pass `--seconds 305` for a timed benchmark. Pass `--profile /path/to/profile` to replay with a local profile. Saves from a session are in that run’s `profile` directory. To pick them up on the next launch, pass that directory to `--profile`. Remove the `--cache` line from the function to use a fresh cache for a cold-cache comparison. The runtime has an FPS and frame-time overlay. Each run records `game.log`, `memory.tsv` and `outcome.txt` in the printed run directory.

Interactive play gives warning-level memory pressure ten seconds to recover by default. Use `--warning-grace N` to choose a different warning window. Critical pressure and hard resource limits can still stop the game immediately. The prior exit report shows why the warning and game errors need separate tracking. [Memory-warning measurements](../docs/measurements/2026-12-10-direct-metal-preview.md#session-stability)

```sh
python3 tools/fps-report.py /path/to/run/game.log
```

The report includes the renderer’s sampled FPS, frame time, GPU time and error count. Align these samples with a visible gameplay interval before comparing frame rates.
