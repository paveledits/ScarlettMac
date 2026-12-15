<h1 align="center">ScarlettMac</h1>

<p align="center"><strong>Xbox Series X|S on Apple Silicon</strong></p>

<p align="center">
  <a href="#run-scarlettmac">Setup</a> ·
  <a href="#prologue-gameplay">Gameplay</a> ·
  <a href="#performance">Benchmarks</a> ·
  <a href="https://discord.gg/EJKCj64geW">Discord</a>
</p>

<a name="latest-captures"></a><a name="scarlettmac-direct-metal-preview"></a>

[![GTA VI Prologue running on ScarlettMac. Lucia turns toward the cell door as the guard objective appears.](assets/captures/scarlettmac-prologue-objective.jpg)](docs/measurements/2026-12-12-scarlettmac-prologue.md)

<p align="center"><sub>GTA VI Prologue · M3 Max · 720p · December 12, 2026</sub></p>

ScarlettMac is our experimental toolkit for running Xbox Series X|S games on Apple Silicon. The [launcher](scarlettmac.py) checks available memory and disk space, keeps your original save intact and records performance as you play.

**We reached the corridor gate in the GTA VI Prologue.** On our M3 Max, two experimental walks averaged **30.20 FPS** together. Our current Balanced preset averaged **26.76 FPS** from the prison room into the corridor. Frame generation was off for all three walks. We haven’t verified the full mission.

## Run ScarlettMac

You’ll need an Apple Silicon Mac, macOS 15 or later, arm64 Python 3.9 or later, and your own compatible game files. Keep the executable and data files together. The repository includes no game files, saves or runtime binaries.

**1. Clone the repository.**

```sh
git clone https://github.com/paveledits/ScarlettMac.git
cd ScarlettMac
```

**2. [Build the runtime](runtime-preview/DIRECT-METAL.md#build-the-runtime-once) and [save your paths](runtime-preview/DIRECT-METAL.md#save-your-paths).** Allow about an hour for the first build. To start in the Prologue, include your existing profile when you save the paths. If you skip the profile, each session starts fresh.

**3. Check your setup and play.**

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

## Prologue gameplay

At the window, the game prompts you to move. We used the keyboard to back away, turn the camera toward the bunks and follow the guard into the corridor. These captures come from the December 15 walk. Select an image to see the original counter.

<table>
<tr>
<td width="50%"><a href="assets/captures/scarlettmac-dec15-room.jpg"><img src="assets/captures/scarlettmac-dec15-room.jpg" alt="Lucia at the window with movement and camera prompts"></a><br><strong>151 s</strong> · Movement prompt</td>
<td width="50%"><a href="assets/captures/scarlettmac-dec15-bunks.jpg"><img src="assets/captures/scarlettmac-dec15-bunks.jpg" alt="View across the bunk beds after a camera turn"></a><br><strong>213 s</strong> · Camera turn</td>
</tr>
</table>

[![Lucia walking beside the guard in the prison corridor with 32.2 FPS on the live counter](assets/captures/scarlettmac-dec15-corridor.jpg)](assets/captures/scarlettmac-dec15-corridor.jpg)

<p align="center"><sub>266 s · Into the corridor · 32.2 FPS at the moment of capture</sub></p>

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

With a Prologue profile configured, run the timed test from the repository root.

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
