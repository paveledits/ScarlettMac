<h1 align="center">ScarlettMac</h1>

<p align="center"><strong>Xbox Series X|S on Apple Silicon</strong></p>

<p align="center">
  <a href="#run-scarlettmac">Setup</a> ·
  <a href="#live-performance-panel">Graph</a> ·
  <a href="#prologue-gameplay">Gameplay</a> ·
  <a href="#performance">Results</a> ·
  <a href="https://discord.gg/EJKCj64geW">Discord</a>
</p>

<a name="latest-captures"></a><a name="scarlettmac-direct-metal-preview"></a>

[![ScarlettMac running the GTA VI Prologue with a live FPS trace and frame-time bars in the top right](assets/captures/scarlettmac-hud-turn.jpg)](assets/captures/scarlettmac-hud-turn.jpg)

<p align="center"><sub>GTA VI Prologue · Apple M3 Max · 720p · December 15, 2026 · Live counter at the instant of capture</sub></p>

ScarlettMac is our experimental launcher and performance toolkit for Xbox Series X|S games on Apple Silicon. Pick a profile, check your Mac and start a session from the Dock. The game window shows how the frame rate changes as you move. Every run gets its own copy of your starting profile.

**How far have we played?** We followed the guard to the corridor gate in the GTA VI Prologue. On our M3 Max, the Balanced preset averaged **26.76 FPS** across a completed walk. Two earlier experimental walks averaged **30.20 FPS** together. All three ran with frame generation off. We haven’t verified the full mission.

## Run ScarlettMac

You’ll need an Apple Silicon Mac, macOS 15 or later, arm64 Python 3.9 or later, and your own compatible game files. Keep the executable and data files together. The repository includes no game files, saves or runtime binaries.

**1. Clone the repository.**

```sh
git clone https://github.com/paveledits/ScarlettMac.git
cd ScarlettMac
```

**2. [Build the runtime and ScarlettMac bridge](runtime-preview/DIRECT-METAL.md#build-the-runtime-once).** Allow about an hour for the first build. Already have the December 15 runtime? [Add the new window and graph](runtime-preview/DIRECT-METAL.md#add-the-scarlettmac-window-and-graph-to-an-existing-build) without rebuilding the renderer.

**3. Build and open the Mac app.**

```sh
./script/build_and_run.sh
```

<p align="center"><a href="assets/captures/scarlettmac-launcher.png"><img src="assets/captures/scarlettmac-launcher.png" width="584" alt="ScarlettMac launcher with Interactive mode and the Graph overlay selected"></a></p>

In **Setup**, select the runtime source folder, game executable and an existing profile to resume the Prologue. Without a profile you start fresh. Click **Save and check**, choose **Interactive**, then **Play game**. Allow access to your external drive if macOS asks. Copy `.build/ScarlettMac.app` to Applications to open it from the Dock next time.

Prefer Terminal? [Save your paths](runtime-preview/DIRECT-METAL.md#save-your-paths) once, then run the same preset.

```sh
python3 scarlettmac.py --check && python3 scarlettmac.py
```

Click the game window to give it keyboard focus. You can play without a timer.

| Confirm | Move | Turn the camera |
| :---: | :---: | :---: |
| <kbd>Return</kbd> | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> | <kbd>I</kbd> <kbd>J</kbd> <kbd>K</kbd> <kbd>L</kbd> |

<details>
<summary><strong>Continue a save, change settings or troubleshoot startup</strong></summary>

- **Continue a save.** ScarlettMac prints a new session folder at launch. Pass its profile on your next run with `python3 scarlettmac.py --profile "/path/to/session/profile"`. Your starting profile stays untouched.
- **Change settings.** Run `python3 scarlettmac.py --help` for resolution, render scale, lighting and cache options. The default uses Balanced temporal upscaling at 720p with frame generation off.
- **Black screen.** The first launch can spend several minutes compiling shaders. Check `game.log` in the session folder. The FPS counter can advance while the window is black.
- **Unexpected stop.** Read `outcome.txt` for the stop reason and `memory.tsv` for memory samples. If macOS reports pressure, close unused apps and rerun `python3 scarlettmac.py --check`. The [setup guide](runtime-preview/DIRECT-METAL.md#play-or-repeat-the-walk) lists the memory and disk thresholds.

</details>

## Live performance panel

**Graph** shows the last eight seconds. The mint line tracks FPS against a dashed 30 FPS reference. Each bar below it shows the slowest frame in a 200 ms interval. Orange marks at least 50 ms and pink marks at least 100 ms. **Peak** keeps the longest frame visible even after the rate recovers.

In the [opening screenshot](assets/captures/scarlettmac-hud-turn.jpg), the live reading has recovered to **42.9 FPS** while **Peak** still shows a **133 ms** pause. The bottom row also shows CPU use across the Mac and the game process’s memory footprint. A progress bar appears while pipelines compile.

For video, record the game window with **Graph** to show pacing, **Compact** for just FPS and milliseconds, or **Off** for an unobstructed shot. In Terminal, use `--hud graph`, `--hud compact` or `--hud off`.

## Prologue gameplay

These are unedited captures of the game window during a scripted walk. The movement prompts stay visible on the left as the camera turns. Select a frame for the full-size capture.

<table>
<tr>
<td width="50%"><a href="assets/captures/scarlettmac-hud-window.jpg"><img src="assets/captures/scarlettmac-hud-window.jpg" alt="Movement and camera prompts beside the sunlit prison window"></a><br><strong>150 s</strong> · Movement prompt</td>
<td width="50%"><a href="assets/captures/scarlettmac-hud-cell.jpg"><img src="assets/captures/scarlettmac-hud-cell.jpg" alt="Camera looking past the bunks toward the cell door with the interaction tip visible"></a><br><strong>182 s</strong> · Looking toward the door</td>
</tr>
</table>

The [new panel test](docs/measurements/2026-12-15-scarlettmac-hud.md) recorded **31.67 FPS** across 30.12 seconds in the room before a memory warning stopped that attempt. Only two of six intervals reached 30 FPS. The longer walks below used the earlier counter.

[Earlier walk into the corridor](assets/captures/scarlettmac-dec15-corridor.jpg) · [Guard objective](assets/captures/scarlettmac-prologue-objective.jpg) · [At the gate](assets/captures/scarlettmac-prologue-gate.jpg)

## Performance

We tested the Series S profile at 1280 × 720 output on a 48 GiB M3 Max. The December 12 walks used the same experimental build. The second walk reused its shader cache. Each walk covers about 125 seconds. The low is the slowest five-second average. Peak memory covers the entire launch.

| Walk | Avg FPS | Low FPS | Peak GiB |
| :--- | ---: | ---: | ---: |
| [Dec 15 · Balanced](docs/measurements/2026-12-15-scarlettmac-prologue.md) | **26.76** | 22.95 | 13.50 |
| [Dec 12 · First run](docs/measurements/2026-12-12-scarlettmac-prologue.md#six-completed-walks) | 29.75 | 21.89 | 14.83 |
| [Dec 12 · Warm repeat](docs/measurements/2026-12-12-scarlettmac-prologue.md#six-completed-walks) | **30.65** | 23.22 | 13.84 |

**How steady was it?** Balanced averaged **30.61 FPS over the last 30 seconds**. Only 5 of 25 intervals reached 30 FPS across the walk. The renderer reported zero GPU errors and six hitches. A separate attempt stopped on a memory warning after 139 seconds.

Balanced renders at 736 × 416 before upscaling and skips two levels of texture detail where supported. The December 12 build rendered at 853 × 480. The builds and camera paths differ, so these runs can’t tell us how much any one setting changed performance.

[December 15 data](docs/measurements/2026-12-15-scarlettmac-prologue.csv) · [All six December 12 walks](docs/measurements/2026-12-12-scarlettmac-prologue.csv) · [Gameplay report (PDF)](docs/measurements/ScarlettMac-Prologue.pdf)

### Repeat the walk

With a Prologue profile configured, choose **Timed walk** and **Start walk** in the Mac app, or run this from the repository root.

```sh
python3 scarlettmac.py --walk
```

The test runs for 287 seconds including startup. Movement starts at 158 seconds. ScarlettMac writes a summary to `replay.txt` using complete intervals from 160 seconds onward. Check that the room is visible when scoring begins. If loading takes longer, exclude those intervals. We count frame presentations over elapsed time, including stalls and any repeated frames. [Measurement guide](docs/runbook.md#scarlettmac-direct-metal-gameplay)

## ScarlettMac progress

See the [compatibility log](docs/compatibility.md) for build details, test conditions and known issues.

<a name="captured-on-mac"></a>

| Milestone | What we verified |
| --- | --- |
| [Setup and loading](docs/compatibility.md#gta-vi-verification) | Controller input worked in the [setup menus](assets/captures/setup-menu.png) and the game reached [world loading](assets/captures/xcl-loading-artwork.png). |
| [Opening scene](docs/compatibility.md#prologue-rendering-breakthroughs) | We captured the [night street](assets/captures/night-street-scene.png) and [character close-up](assets/captures/prologue-character-close-up.png). |
| [First controls](docs/compatibility.md#november-27-in-world-controls) | On November 27, we could turn the camera and walk to the cellmate prompt at roughly 1 to 3 FPS. |
| [Corridor gate](docs/measurements/2026-12-12-scarlettmac-prologue.md#scarlettmac-gameplay-captures) | On December 12, the objective changed and we followed the guard to the [gate](assets/captures/scarlettmac-prologue-gate.jpg). |
| [Balanced preset](docs/measurements/2026-12-15-scarlettmac-prologue.md) | On December 15, the lower-memory settings completed the timed walk into the corridor. |

<details>
<summary><strong>Earlier Mac tests and captures</strong></summary>

These November tests used earlier configurations. The December performance figures above apply to the M3 Max.

| Mac | What testers reported |
| --- | --- |
| M3 Pro · 18 GB | Lighting changes brought back [car reflections](assets/captures/m3pro-lit-car-wave64.png) and [street lighting](assets/captures/m3pro-lit-street-wave64.png). [Test notes](https://github.com/paveledits/ScarlettMac/pull/6) |
| M4 Pro · 24 GB | A tester reported finishing the intro. The exact build was unspecified. [Community report](https://discord.com/channels/1575463431388135525/1575463432075874447/1575847149382406155) |
| M5 Pro · 24 GB | The opening ran at about 4 FPS and slowed as swap grew. [Test notes](https://github.com/paveledits/ScarlettMac/pull/11) |
| M5 Max · 128 GB | The Series S world test recorded median rates of 3.9 to 4.1 FPS. The opening remained black. [Test notes](https://github.com/paveledits/ScarlettMac/pull/14) |

[Opening cinematic](assets/captures/opening-cinematic.png) · [First movement test](assets/captures/prologue-prison-controls.jpg) · [Room lighting](assets/captures/prologue-prison-room.jpg) · [System checks](docs/compatibility.md#xbox-system-checks)

</details>

## Build and run

For the current gameplay preset, use the [Direct Metal setup](runtime-preview/DIRECT-METAL.md). ScarlettMac also includes a [Runtime Preview build guide](runtime-preview/BUILD.md) for the earlier experiments and a synthetic test for contributors who want to check Xbox system services without a retail game.

<details>
<summary><strong>Build the compatibility tests and run the synthetic title</strong></summary>

Create a dedicated Windows 11 64-bit bottle named `ScarlettLab` with D3DMetal enabled in [CrossOver Preview](https://www.codeweavers.com/crossover). Install [Rust](https://rustup.rs/), extract [LLVM-MinGW for macOS](https://github.com/mstorsjo/llvm-mingw/releases/tag/20261117) and locate the x64 DLLs from the [DirectX Shader Compiler](https://github.com/microsoft/DirectXShaderCompiler/releases).

Set both paths to match your installation, then run the test.

```sh
rustup target add --toolchain stable x86_64-pc-windows-gnullvm
export SCARLETT_LLVM_MINGW="/path/to/llvm-mingw"
export SCARLETT_DXC_DIR="/path/to/dxc/bin/x64"
scripts/build.sh --test-title
scripts/run.sh --test-title
```

To inspect and launch a compatible executable with this build, keep its data files together and run the following commands.

```sh
scripts/build.sh
scripts/run.sh --inspect "/path/to/game.exe"
scripts/run.sh "/path/to/game.exe"
```

Set `SCARLETT_BOTTLE_DIR` for a different bottle, `SCARLETT_CROSSOVER_APP` for a different app bundle or `SCARLETT_OPUS_DLL` for an x64 Opus decoder. This launcher disables outbound IP traffic and stores session data under `C:\scarlett-lab-data` inside the bottle.

[Reproduction steps](docs/compatibility.md#reproduce-the-compatibility-checks) · [Scripted board replay](docs/compatibility.md#reproduce-the-tuxbox-lanes-replay)

</details>

## Test on your Mac

We’re looking for runs on more Apple Silicon models. Include your chip, memory, macOS version, preset and the furthest point you reached. For a gameplay report, include the length of the clip and keep the FPS counter visible. Remove personal paths from logs and leave out game files, saves and keys.

[Join ScarlettMac on Discord](https://discord.gg/EJKCj64geW) · [Report a result](https://github.com/paveledits/ScarlettMac/issues/new/choose) · [Contribute](CONTRIBUTING.md)

## Credits and licenses

The ScarlettMac launcher and Runtime Preview use [GPL-3.0-or-later](runtime-preview/LICENSE). The compatibility patches use [GPL-2.0-only](LICENSE). See the [renderer and runtime credits](runtime-preview/SOURCE-NOTICES.md#direct-metal-preview) and [source notices](SOURCE-NOTICES.md) for authors, revisions and license terms.
