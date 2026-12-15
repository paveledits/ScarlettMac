> **Bring your own game files.** I don’t condone piracy. I share ScarlettMac to document progress in the emulation community. To test it, use your own legally obtained game files. This project provides no game executable, game data, saves, decryption keys or links to download games.

<h1 align="center"><img src="assets/brand/scarlettmac.png" alt="ScarlettMac" width="116"></h1>

<p align="center"><strong>Xbox Series X|S on Apple Silicon</strong></p>

<p align="center">
  <a href="https://github.com/paveledits/ScarlettMac/releases">Releases</a> ·
  <a href="#run-scarlettmac">Setup</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#controllers">Controllers</a> ·
  <a href="#discord-rich-presence">Rich Presence</a> ·
  <a href="#live-performance-panel">Graph</a> ·
  <a href="#prologue-gameplay">Gameplay</a> ·
  <a href="#performance">Results</a> ·
  <a href="https://discord.gg/EJKCj64geW">Discord</a>
</p>

<a name="latest-captures"></a><a name="scarlettmac-direct-metal-preview"></a>

[![Grand Theft Auto VI on ScarlettMac at the start of the Prologue](assets/captures/scarlettmac-window-title.jpg)](assets/captures/scarlettmac-window-title.jpg)

<p align="center"><sub>GTA VI Prologue · Apple M3 Max · 720p · December 15, 2026</sub></p>

ScarlettMac is our experimental launcher and performance toolkit for Xbox Series X|S games on Apple Silicon. Pick a profile, check your Mac and start a session from the Dock. The game window shows how the frame rate changes as you move. Every run gets its own copy of your starting profile.

**How far have we played?** We followed the guard to the corridor gate in the GTA VI Prologue. On our M3 Max, the Balanced preset averaged **26.76 FPS** across a completed walk. Two earlier experimental walks averaged **30.20 FPS** together. All three ran with frame generation off. We haven’t verified the full mission.

## Run ScarlettMac

You’ll need an Apple Silicon Mac, macOS 15 or later, arm64 Python 3.9 or later, and your own compatible game files. Keep the executable and data files together. The repository includes no game files, saves or runtime binaries.

**1. Clone the repository.**

```sh
git clone https://github.com/paveledits/ScarlettMac.git
cd ScarlettMac
```

**2. [Build the runtime and ScarlettMac bridge](runtime-preview/DIRECT-METAL.md#build-the-runtime-once).** Allow about an hour for the first build. Already have the December 15 runtime? [Rebuild the bridge](runtime-preview/DIRECT-METAL.md#add-the-scarlettmac-window-and-graph-to-an-existing-build) for the new window title, controller check and Discord support. You can keep your renderer.

**3. Build and open the Mac app.** The [release](https://github.com/paveledits/ScarlettMac/releases) also includes a launcher for Apple Silicon. It is ad hoc signed and has no Apple notarization. If macOS blocks it, build locally from the matching source with the command below. Both options need the runtime and bridge from step 2.

```sh
./script/build_and_run.sh
```

<p align="center"><a href="assets/captures/scarlettmac-launcher.png"><img src="assets/captures/scarlettmac-launcher.png" width="584" alt="ScarlettMac launcher with the original palm logo, Interactive mode and the Graph overlay selected"></a></p>

In **Setup**, select the runtime source folder, game executable and an existing profile to resume the Prologue. Without a profile you start fresh. Click **Save and check**, choose **Interactive**, then **Play game**. Allow access to your external drive if macOS asks. Copy `.build/ScarlettMac.app` to Applications to open it from the Dock next time.

Prefer Terminal? [Save your paths](runtime-preview/DIRECT-METAL.md#save-your-paths) once, then run the same preset.

```sh
python3 scarlettmac.py --check && python3 scarlettmac.py
```

## Commands

Run these from the ScarlettMac folder. After setup you can use either the app or Terminal. Click the game window to give it keyboard focus.

| In the app | Terminal command |
| --- | --- |
| **Build**<br>[Install the app](#run-scarlettmac) | `./script/build_and_run.sh` |
| **Configure paths**<br>Setup > Save and check | [Save paths once](runtime-preview/DIRECT-METAL.md#save-your-paths) |
| **Verify setup**<br>Check | `python3 scarlettmac.py --check` |
| **Play without a timer**<br>Interactive > Play game | `python3 scarlettmac.py` |
| **Check a controller**<br>Controller > Test | `python3 scarlettmac.py --test-controller` |
| **Share activity**<br>Setup > Discord Rich Presence | `python3 scarlettmac.py --discord-id APP_ID` |
| **Game icon**<br>Use a local PNG | [Copy the PNG](runtime-preview/DIRECT-METAL.md#game-window-icon) |
| **Show the full panel**<br>Graph > Play game | `python3 scarlettmac.py --hud graph` |
| **Show one line**<br>Compact > Play game | `python3 scarlettmac.py --hud compact` |
| **Record without stats**<br>Off > Play game | `python3 scarlettmac.py --hud off` |
| **Run the 287-second test**<br>Timed walk > Start walk | `python3 scarlettmac.py --walk` |
| **Run the 380-second test**<br>Terminal only | `python3 scarlettmac.py --benchmark` |
| **Stop a session**<br>Stop session | Control + C |
| **Inspect results**<br>Runs | Open the folder printed at launch |
| **See every option**<br>[Command reference](runtime-preview/DIRECT-METAL.md#play-or-repeat-the-walk) | `python3 scarlettmac.py --help` |

## Discord Rich Presence

Sharing is off by default. Open Discord desktop, then go to **Setup > Discord Rich Presence** in ScarlettMac. Paste the public **Application ID** from the [Discord Developer Portal](https://discord.com/developers/applications) and click **Save and check**. Choose **Interactive > Play game**. Clear the field and save to switch it off. Never enter a token or secret.

Once the Grand Theft Auto VI window opens, ScarlettMac sends the game title, `ScarlettMac | Direct Metal` and a start time for the elapsed timer. Visibility depends on your Discord activity settings. [Setup and privacy](runtime-preview/DIRECT-METAL.md#discord-rich-presence)

## Controllers

Connect a controller to your Mac, select **Interactive**, choose a profile and click **Test**. Move a stick or press a button within 12 seconds. A detected input confirms the controller reached XInput. An idle connection confirms only that the device was found. Then choose **Play game**.

| Controller and connection | Launch command |
| --- | --- |
| **Auto**<br>Use the current Wine input settings | `python3 scarlettmac.py --controller auto` |
| **Xbox**<br>[Pair a supported Xbox controller](https://support.apple.com/en-us/111101) | `python3 scarlettmac.py --controller xbox` |
| **PS5**<br>[DualSense over USB or Bluetooth](https://support.apple.com/en-us/111100) | `python3 scarlettmac.py --controller ps5` |
| **PS4**<br>[DualShock 4 over USB or Bluetooth](https://support.apple.com/en-us/111100) | `python3 scarlettmac.py --controller ps4` |
| **PS3**<br>Try a DualShock 3 with a USB data cable (experimental) | `python3 scarlettmac.py --controller ps3` |
| **Keys**<br>Ignore physical gamepads | `python3 scarlettmac.py --controller keyboard` |

**Testing status.** We tested the input profiles, simulated button and stick readings, and the no-controller path through Wine. We haven’t verified these profiles with physical controllers on this Mac. PS3 is experimental. [PlayStation profiles can change the input setting in your dedicated Wine prefix](runtime-preview/DIRECT-METAL.md#controller-setup).

### Controls

| Action | Keys | Xbox | PS |
| --- | --- | --- | --- |
| Move | W A S D | Left stick | Left stick |
| Look around | I J K L | Right stick | Right stick |
| Confirm / back | Return / Delete | A / B | Cross / Circle |
| Navigate | Arrow keys | D-pad | D-pad |
| Other face buttons | X / Y | X / Y | Square / Triangle |
| Shoulders | Q / E | LB / RB | L1 / R1 |
| Triggers | Z / C | LT / RT | L2 / R2 |
| Stick clicks | F / H | LS / RS | L3 / R3 |
| Menu | Escape | Menu | Options or Start |
| View | Tab | View | Share, Create or Select |

Click inside the game window to capture the mouse. F6 toggles capture and Option + Escape releases it. Button assignments can vary with the game and controller driver.

<details>
<summary><strong>Continue a save, change settings or troubleshoot startup</strong></summary>

- **Continue a save.** ScarlettMac prints a new session folder at launch. Pass its profile on your next run with `python3 scarlettmac.py --profile "/path/to/session/profile"`. Your starting profile stays untouched.
- **Change settings.** Run `python3 scarlettmac.py --help` for resolution, render scale, lighting and cache options. The default uses Balanced temporal upscaling at 720p with frame generation off.
- **Black screen.** The first launch can spend several minutes compiling shaders. Check `game.log` in the session folder. The FPS counter can advance while the window is black.
- **Unexpected stop.** Read `outcome.txt` for the stop reason and `memory.tsv` for memory samples. If macOS reports pressure, close unused apps and rerun `python3 scarlettmac.py --check`. The [setup guide](runtime-preview/DIRECT-METAL.md#play-or-repeat-the-walk) lists the memory and disk thresholds.

</details>

## Live performance panel

**Graph** shows eight seconds of frame pacing. The gold line follows FPS. The bars show the longest frame in each 200 ms interval. At 30 FPS, each frame has 33.3 ms to finish. Use the dashed lines to see when the game falls behind. A coral bar marks 50 ms or more and a pink bar marks 100 ms or more.

| Readout | What to look for |
| --- | --- |
| **P95 ms** | 95% of recent frames took this long or less. If P95 stays above 33.3 ms, the game frequently misses the 30 FPS target. |
| **MAX ms** | The single longest frame in the same window. A high MAX with a low P95 points to an isolated hitch. |
| **CPU %** | Activity across all CPU cores on the Mac. |
| **RAM GiB** and **MTL GiB** | The game process’s physical footprint and Metal’s allocated memory. They can overlap on Apple Silicon, so don’t add them together. |

In the [window shot](assets/captures/scarlettmac-palm-window.jpg), the counter is back at **30.1 FPS**, but the graph still shows a **104 ms** frame. The 95th percentile was **55.9 ms**. The graph lets you spot that hitch even after the frame rate recovers.

The header shows live FPS, frame time and the configured output size. A progress bar appears while pipelines compile. Select **Compact** for a single line with the original ScarlettMac logo, FPS and frame time. Choose **Off** for a clean recording. In Terminal, use `--hud graph`, `--hud compact` or `--hud off`.

## Prologue gameplay

**The latest window and Discord test averaged 28.43 FPS over 15.05 seconds** of visible Prologue footage. The [camera turned toward the bunks](assets/captures/scarlettmac-window-bunks.jpg) during the opening dialogue. A local test receiver confirmed the activity and clear requests. We haven’t verified a live Discord profile.

An earlier sample averaged **31.23 FPS over 20.08 seconds**. Only two of four intervals reached 30 FPS. The slowest averaged 24.59 FPS and the fastest averaged 42.08 FPS while facing a wall. Memory pressure stopped both sessions early. See [captures and measurements](docs/measurements/2026-12-15-scarlettmac-preview.md) for the short runs and [completed walks](#performance) for longer tests.

In an earlier test, we used the in-game Skip prompt to reach the prison room early, then sent movement and camera inputs. Select either unedited capture to see that version of the overlay at full size.

<table>
<tr>
<td width="50%"><a href="assets/captures/scarlettmac-palm-turn.jpg"><img src="assets/captures/scarlettmac-palm-turn.jpg" alt="Lucia turning toward her cellmate and the door"></a><br><strong>92 s</strong> · Turning toward the door</td>
<td width="50%"><a href="assets/captures/scarlettmac-palm-window.jpg"><img src="assets/captures/scarlettmac-palm-window.jpg" alt="Lucia at the cell window with a 104 ms frame highlighted"></a><br><strong>96 s</strong> · Back at the window</td>
</tr>
</table>

That [room sample](docs/measurements/2026-12-15-scarlettmac-hud.md#scarlettmac-technical-overlay) measured **25.63 FPS over 15.06 seconds** before a memory warning stopped the session. The completed walks below used an earlier counter.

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
