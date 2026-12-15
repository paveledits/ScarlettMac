> **Bring your own game files.** I don’t condone piracy. I share ScarlettMac to document progress in the emulation community. To test it, use your own legally obtained game files. This project provides no game executable, game data, saves, decryption keys or links to download games.

# ScarlettMac Direct Metal Preview

ScarlettMac Direct Metal Preview integrates the WinMac Metal renderer with a launcher for Apple Silicon. Run it with your own compatible Xbox Series executable and its original data folder. [December 10 baseline](../docs/measurements/2026-12-10-direct-metal-preview.md) · [Source notices](SOURCE-NOTICES.md#direct-metal-preview)

## Run ScarlettMac with WinMac v0.1.6

The [root launcher](../scarlettmac.py) uses the [December 15 preset](../docs/measurements/2026-12-15-scarlettmac-prologue.md). It runs locally on Apple Silicon and needs a separately built WinMac runtime and your own compatible game files. The repository contains no game files, saves, Wine installation or renderer binary.

### Build the runtime once

Start in a ScarlettMac checkout. Use macOS 15 or later, arm64 Python 3.9 or later, Rosetta 2, Homebrew and the Xcode Command Line Tools. Download the [Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) disk image required by the [pinned setup guide](https://github.com/sahib453/WinMac/blob/781f76d0846a614112e3ac1c46ef5de3cf1ca09b/README.md) and leave it in Downloads. The first build can take about an hour. The upstream script checks for 15 GB free, installs build dependencies and prepares its own Wine prefix.

```sh
winmac_src="$HOME/Developer/WinMac-v016"
mkdir -p "$HOME/Developer"
git clone https://github.com/sahib453/WinMac.git "$winmac_src" &&
git -C "$winmac_src" checkout --detach 781f76d0846a614112e3ac1c46ef5de3cf1ca09b &&
(
  cd "$winmac_src" &&
  WINMAC_DIAGNOSTICS=1 WINMAC_SKIP_LAUNCHER_BUILD=1 ./setup.sh
) &&
./scripts/build-hud.sh "$winmac_src"
```

Keep the Git checkout. ScarlettMac checks its revision and reads the defaults from that commit. Build the renderer and Metal bridge together. The launcher checks file paths and the Git revision but cannot confirm the origin of a custom binary.

### Add the ScarlettMac window and graph to an existing build

With the game closed, run `./scripts/build-hud.sh "$HOME/Developer/WinMac-v016"` from this repository. Substitute your pinned source directory. The script uses Homebrew's `/opt/homebrew/bin/x86_64-w64-mingw32-gcc`. For LLVM-MinGW set `SCARLETT_WINDOWS_CC` to the absolute path of `x86_64-w64-mingw32-clang` first.

Run the bridge build again after a panel update, even if you already have the earlier graph. The bridge embeds the [ScarlettMac logo](../assets/brand/scarlettmac.png) and needs no image files at launch. The script applies the [window patch](hud/bridge.patch) and [panel](hud/ScarlettHUD.h) to a temporary copy. The result goes in `target/scarlettmac-metal`. Your checkout and original `target/metal` bridge stay intact. New setups prefer the ScarlettMac bridge. If you saved paths earlier, choose the new directory under **Setup > Metal bridge** and click **Save and check**. You can also pass `--bridge "$HOME/Developer/WinMac-v016/target/scarlettmac-metal"` to try it for one session. A saved bridge path takes precedence over automatic selection.

### Build the Mac app

From this repository run `./script/build_and_run.sh`. The script compiles and opens a locally signed arm64 app at `.build/ScarlettMac.app`. Use `./script/build_and_run.sh --build` to build without opening. Copy the app to Applications to keep it in the Dock. Rebuild and replace your copy after updating the launcher.

The app shares its path settings with the command line. In **Setup**, choose the runtime checkout, game executable and optional profile. Leave the bridge unset for automatic selection. If macOS asks, allow access to the volume holding these files. Choose **Interactive** for manual play or **Timed walk** for the scripted test. **Runs** opens the session folder. Use **Stop session** before quitting during play.

### Game window icon

The updated bridge titles the game window **Grand Theft Auto VI | ScarlettMac**. It requests **Grand Theft Auto VI** for that process in the Dock. This uses an optional, undocumented macOS LaunchServices call. If it is unavailable, the Dock may still say Wine. Other Wine sessions and the ScarlettMac launcher keep their own names.

To give the game its own Dock and title bar icon, save a square PNG locally and start a new session. The launcher and the in-game panel keep the ScarlettMac logo. The bridge fits the image inside the tile without stretching it. Move the PNG out of the settings folder to restore the default icon.

```sh
mkdir -p "$HOME/Library/Application Support/ScarlettMac"
cp -i "/path/to/your/icon.png" "$HOME/Library/Application Support/ScarlettMac/game-icon.png"
```

### Discord Rich Presence

1. Open Discord desktop on your Mac and choose who can see your activity.
2. In ScarlettMac, turn on **Setup > Discord Rich Presence**. Leave the custom ID blank for the shared ScarlettMac card with the GTA VI logo. Click **Save and check**.
3. Choose **Interactive > Play game**. To stop sharing on future launches, turn the switch off and save. In Terminal, `--discord` shares just that session.

Sharing starts when the updated bridge identifies the Grand Theft Auto VI window. The launcher sends the title, `PLaying GTA 6 on mac using scarlettmac`, a start time and the shared artwork key through [Discord's local RPC connection](https://docs.discord.com/developers/topics/rpc). Discord hosts the logo. Your local Dock icon stays on your Mac. ScarlettMac sends no screenshots, paths or saves. It asks Discord to clear the activity when play ends. [Discord controls the profile display](https://docs.discord.com/developers/discord-social-sdk/development-guides/setting-rich-presence). Setup checks, controller tests and benchmarks never share activity. If Discord is closed, you can keep playing.

Sharing defaults to off on new installations. The app preserves earlier opt-ins. If you use a different public [Application ID](https://discord.com/developers/applications), Discord uses that application's own branding. Never enter a token or secret.

### Save your paths

From the ScarlettMac repository root, replace the example executable path. Add `--profile "/path/to/your/profile"` to start each run from a copy of an existing profile. Without one, each run starts with a fresh profile.

```sh
python3 scarlettmac.py --save-paths \
  --source "$HOME/Developer/WinMac-v016" \
  --game "/path/to/your/game.exe"
```

This checks the local installation and saves paths in `~/Library/Application Support/ScarlettMac/direct-metal-v016.json`. It exits without launching. If it prints `Saved local paths` and then stops on a memory warning, rerun `python3 scarlettmac.py --check` after pressure drops. Repeat the setup command with all your desired paths to replace them. Supplying `--source` ignores existing saved paths. Other path options override individual settings for one session.

The default paths use `target/scarlettmac-metal` if built, otherwise `target/metal`, plus `target/wine-cx`, `target/wineprefix-play` and the release renderer in `target/x86_64-pc-windows-gnullvm/release`. Custom builds can pass `--bridge`, `--wine`, `--wineprefix`, `--msc` and `--renderer`. For LLVM-MinGW builds that import `libunwind.dll`, place it beside the renderer or specify `--libunwind`. The measured run used a custom LLVM-MinGW build and CrossOver Wine. The upstream build procedure uses its own Wine installation.

| Path option | What to select |
| --- | --- |
| `--source` | Pinned runtime checkout |
| `--game` | Your game executable |
| `--profile` | Starting profile to copy for each session |
| `--runs` | Folder for logs and session profiles |
| `--cache` | Existing shader cache directory |
| `--bridge` | Directory containing both Metal bridge builds |
| `--wine` | Wine loader in `lib/wine/x86_64-unix` |
| `--wineprefix` | Dedicated initialized Wine prefix |
| `--renderer` | Compiled renderer executable |
| `--libunwind` | Matching `libunwind.dll`, if required |
| `--msc` | Apple’s x86-64 `libmetalirconverter.dylib` |

### Controller setup

Build the latest bridge even if you already use the overlay. It includes the XInput test program. Connect the controller to macOS, choose **Interactive**, select your **Controller** profile and click **Test**. A button press, stick movement or trigger squeeze above the dead zone should end the check immediately. You can also run `python3 scarlettmac.py --controller ps5 --test-controller` after saving your paths. Replace `ps5` with `auto`, `ps4`, `ps3` or `xbox`. The test needs the configured runtime but starts no game. Exit 0 means connected, including idle. Exit 2 from the probe means no controller or a disconnect.

**Auto** uses your existing Wine settings. Physical pads and the keyboard feed one player. **Keys** ignores physical controllers. Timed walks and benchmarks ignore physical pads to keep scripted inputs repeatable. The Xbox and PlayStation profiles also request matching prompts on supported game builds. Connect a compatible controller using the [PlayStation](https://support.apple.com/en-us/111100) or [Xbox](https://support.apple.com/en-us/111101) instructions. PS3 is an experimental SDL2 profile for USB, outside Apple's published list. It depends on the Mac and the SDL driver recognizing your device.

**Use a dedicated Wine prefix.** The first Test or Play with a PS profile enables SDL2 routing for that prefix by setting the Wine bus DWORD `DisableHidraw` to `1` only if absent. This affects all devices in that prefix and persists after quitting. An existing conflicting setting is preserved and stops the PS profile. Auto and Xbox leave the prefix setting alone. To undo a setting ScarlettMac added, close the session and remove only that value under `HKEY_LOCAL_MACHINE\System\CurrentControlSet\Services\winebus` in the dedicated prefix using Wine's Registry Editor. [Runtime controller details](https://github.com/sahib453/WinMac/blob/781f76d0846a614112e3ac1c46ef5de3cf1ca09b/docs/macos.md#game-controllers)

If Test reports no controller, check the connection in macOS, close the Wine session and try again. If the probe is missing, rebuild the bridge and select `target/scarlettmac-metal` in Setup. If the controller connects but reads at rest, try pressing a face button during the next check. An input at the probe confirms XInput received it. Verify movement in the game separately.

### Play or repeat the walk

| Command | What happens |
| --- | --- |
| `python3 scarlettmac.py --check` | Check paths and current system headroom without starting the game. |
| `python3 scarlettmac.py` | Play with no timer or scripted input. Press Return to confirm, move with WASD and turn the camera with IJKL. |
| `python3 scarlettmac.py --hud graph` | Show eight seconds of FPS and frame times. This is the default with the ScarlettMac bridge. |
| `python3 scarlettmac.py --hud compact` | Show FPS and frame time on a single line. |
| `python3 scarlettmac.py --hud off` | Hide the panel for a clean recording. The title bar still identifies ScarlettMac. |
| `python3 scarlettmac.py --hud original` | Use the original counter. Older bridges use this for Graph and Compact as well. |
| `python3 scarlettmac.py --walk` | Run the 287-second Prologue test, including startup, using the selected profile. |
| `python3 scarlettmac.py --benchmark` | Run the 380-second camera and movement sequence. |
| `python3 scarlettmac.py --seconds 60` | Limit a session to 60 seconds including startup. |
| `python3 scarlettmac.py --controller xbox` | Combine the keyboard and gamepads with Xbox prompts. |
| `python3 scarlettmac.py --controller ps4 --test-controller` | Check a PS4 controller without launching the game. |
| `python3 scarlettmac.py --discord` | Share this interactive session with the ScarlettMac card and GTA VI logo. |
| `python3 scarlettmac.py --discord-id APP_ID` | Share using a different Discord application's public numeric ID. |
| `python3 scarlettmac.py --resolution 936p` | Choose 1664 × 936 output. The default is 720p. |
| `python3 scarlettmac.py --frame-hz 40` | Set the renderer clock to 30, 40 or 60 Hz. This does not guarantee the same FPS. |
| `python3 scarlettmac.py --render-scale quality` | Choose quality instead of the default balanced render scale. |
| `python3 scarlettmac.py --upscaler spatial` | Switch from temporal to spatial MetalFX. |
| `python3 scarlettmac.py --lighter-textures` | Skip one fine mip level. The current default already skips two, so this can use more memory. |
| `python3 scarlettmac.py --native-sampling` | Test native sampling. The first use rebuilds the shader cache. |
| `python3 scarlettmac.py --lighting compute` | Try experimental compute lighting. |
| `python3 scarlettmac.py --warning-grace 10` | Set the warning recovery time in seconds from 0 to 30. The default is 10. |
| `python3 scarlettmac.py --help` | Show options for output, timing, profiles, caches and runtime locations. |

The [panel](../README.md#live-performance-panel) updates five times a second when frames arrive. It samples up to half a second for the live FPS and uses individual frame intervals from the last eight seconds for P95 and MAX. The line caps at 60 FPS and the bars at 100 ms. Numeric readouts continue beyond the graph scales. Gaps in the line indicate missing samples. MTL reports the device’s allocated size in GiB.

The Series S preset uses Balanced temporal MetalFX with 720p output, a 60 Hz clock and frame generation off. It omits two fine texture levels where supported, stores shader containers on disk and retains up to 128 MiB of mip data. The governor starts evicting unused resources at 5.625 GiB, one sixteenth below its 6 GiB budget. Total process memory can exceed that budget.

The default cache is `~/Library/Caches/ScarlettMac/direct-metal-v016`. Use `--cache` with an existing directory to choose another volume. Keep the cache and run folders outside the game directory. Each run creates a profile under `~/ScarlettMac Direct Metal Runs` unless you specify `--runs`. To continue from that run, pass its `profile` folder with `--profile`.

Launch requires normal macOS memory pressure, a memory-free reading of at least 58%, 13.4 GiB available on the startup volume and 1 GiB free on the cache volume. A persistent memory warning stops the preset after 10 seconds. The hard memory and disk limits remain active.

The walk sends timed inputs, starting movement at 158 seconds. It summarizes complete renderer intervals starting at 160 seconds in `replay.txt`. Verify that gameplay is visible before using that summary. Slow loading can leave the camera on a black screen while the frame counter advances. Keep `game.log`, `settings.txt`, `memory.tsv` and `outcome.txt` local. They can include private paths.

## December 12 gameplay settings

The [ScarlettMac Prologue report](../docs/measurements/2026-12-12-scarlettmac-prologue.md) documents two completed gameplay walks averaging **30.20 FPS** together. The test used a separate release build of [WinMac 178b7a0](https://github.com/sahib453/WinMac/commit/178b7a067eecc0e4f1afe1c65a777ca56cfb83c8) and the existing Direct Metal bridge. The original launcher below uses the December 10 pin, `3dda229`. The December 12 result describes an experimental configuration.

| ScarlettMac test setting | Value |
| --- | --- |
| Display | 853 × 480 input, temporal MetalFX to 1280 × 720, frame generation off |
| Frame timing | 60 Hz renderer clock, 100 ms hitch threshold |
| Scene | Series S Prologue save, draw distance 0.7, crowd and traffic density 0.5 each |
| Materials and lighting | One less fine texture level where supported, estimated ambient light, selected ray passes skipped |
| Memory | Buffer view cache and bounds checks enabled, 10 seconds for warning pressure to recover |

Use a copy of the same profile for each attempt. Check the game window at the start and end of the walk. A timed script can move the camera differently if shaders are still compiling.

## Original December 10 setup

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

## Launch the original preview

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
