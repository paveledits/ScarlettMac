# ScarlettMac

**Xbox Series X|S compatibility for Apple Silicon** · [Direct Metal setup](runtime-preview/DIRECT-METAL.md) · [Compatibility](docs/compatibility.md) · [ScarlettMac Discord](https://discord.gg/EJKCj64geW)

<a name="captured-on-mac"></a>
<a name="latest-captures"></a>
<a name="scarlettmac-direct-metal-preview"></a>

## GTA VI Prologue on M3 Max

[ScarlettMac’s Python launcher](scarlettmac.py) now opens the lower-memory WinMac v0.1.6 preset. On a 48 GiB M3 Max, the walk from the prison room into the corridor averaged **26.76 FPS over 125.47 seconds**. The final 30 seconds averaged **30.61 FPS**. Frame generation was off.

[![Prologue corridor on an M3 Max. The live counter shows 32.2 FPS.](assets/captures/scarlettmac-dec15-corridor.jpg)](docs/measurements/2026-12-15-scarlettmac-prologue.md)

<sub>December 15, 2026 · ScarlettMac Direct Metal · Series S profile · 736 × 416 upscaled to 1280 × 720 · Live counter at 266 seconds</sub>

Five of 25 intervals reached 30 FPS. The slowest five seconds averaged 22.95 FPS. The timer ended this run with zero GPU errors. An earlier attempt with the same settings stopped on a memory warning after 139 seconds.

[Gameplay screenshots and results](docs/measurements/2026-12-15-scarlettmac-prologue.md) · [All 25 intervals](docs/measurements/2026-12-15-scarlettmac-prologue.csv) · [Setup guide](runtime-preview/DIRECT-METAL.md#run-scarlettmac-with-winmac-v016)

### Play on your Mac

Use the [one-time setup](runtime-preview/DIRECT-METAL.md#build-the-runtime-once) to build WinMac and save the paths to your own game and runtime. Then run these commands from the ScarlettMac folder.

```sh
python3 scarlettmac.py --check
python3 scarlettmac.py
```

For the timed walk, use `python3 scarlettmac.py --walk` with a Prologue profile. For manual play, press Return to confirm, use WASD to move and IJKL to turn the camera.

### December 12 gameplay comparison

An experimental build of ScarlettMac Direct Metal Preview averaged **30.20 FPS** across two scripted gameplay walks from the prison cell into the corridor. The first averaged **29.75 FPS** and the warm repeat reached **30.65 FPS**. Both ran at 720p output with frame generation off.

[![ScarlettMac Direct Metal gameplay on M3 Max. Lucia receives the objective to go with the prison guard. The in-game overlay reads 31.0 FPS.](assets/captures/scarlettmac-prologue-objective.jpg)](assets/captures/scarlettmac-prologue-objective.jpg)

<sub><strong>ScarlettMac Direct Metal Preview</strong> · December 12, 2026 · Apple M3 Max, 48 GiB · Series S · 213 seconds after launch</sub>

The camera turns, Lucia crosses the room and the objective changes to “Go with the prison guard.” In the corridor, the warm run averaged **26.60 FPS over its final 35 seconds**. Across both walks, 20 of 50 five-second intervals reached 30 FPS. The frame rate still varies with the view.

<table>
<tr>
<td width="50%"><a href="assets/captures/scarlettmac-prologue-turn.jpg"><img src="assets/captures/scarlettmac-prologue-turn.jpg" alt="ScarlettMac camera turn across the prison room at 32.4 FPS"></a><br><strong>Inside the cell</strong> · 32.4 FPS</td>
<td width="50%"><a href="assets/captures/scarlettmac-prologue-dialogue.jpg"><img src="assets/captures/scarlettmac-prologue-dialogue.jpg" alt="ScarlettMac shows Lucia and subtitled dialogue at 30.0 FPS"></a><br><strong>Dialogue with the guard</strong> · 30.0 FPS</td>
</tr>
<tr>
<td width="50%"><a href="assets/captures/scarlettmac-prologue-corridor.jpg"><img src="assets/captures/scarlettmac-prologue-corridor.jpg" alt="ScarlettMac shows Lucia walking down the corridor at 27.6 FPS"></a><br><strong>Leaving the room</strong> · 27.6 FPS</td>
<td width="50%"><a href="assets/captures/scarlettmac-prologue-gate.jpg"><img src="assets/captures/scarlettmac-prologue-gate.jpg" alt="ScarlettMac shows Lucia at the barred gate at 27.0 FPS"></a><br><strong>At the gate</strong> · 27.0 FPS</td>
</tr>
</table>

The screenshots retain the live counter. The averages use 7,578 renderer presentations over 250.92 seconds of gameplay, excluding startup and menus. The test used lighter textures, shorter draw distance and lower crowd and traffic density. The full mission remains unverified.

[ScarlettMac gameplay PDF](docs/measurements/ScarlettMac-Prologue.pdf) · [Six-walk comparison](docs/measurements/2026-12-12-scarlettmac-prologue.md) · [Raw measurements](docs/measurements/2026-12-12-scarlettmac-prologue.csv) · [See the test settings](runtime-preview/DIRECT-METAL.md#december-12-gameplay-settings)

## ScarlettMac progress

| Date | Configuration | What we saw on M3 Max |
| --- | --- | --- |
| [December 15](docs/measurements/2026-12-15-scarlettmac-prologue.md) | ScarlettMac with WinMac v0.1.6 Balanced | The full walk averaged 26.76 FPS. The final 30 seconds averaged 30.61 FPS. |
| [December 12](docs/measurements/2026-12-12-scarlettmac-prologue.md) | ScarlettMac Direct Metal Preview, updated renderer | The two walks averaged 30.20 FPS together. Both reached the hallway. |
| [December 10](docs/measurements/2026-12-10-direct-metal-preview.md) | ScarlettMac Direct Metal Preview, original renderer | A different replay reached the guard in the hallway. Ten samples had a median of 27.8 FPS. |
| [November 27](docs/compatibility.md#november-27-in-world-controls) | ScarlettMac Runtime Preview, D3DMetal | The first camera and movement test reached the cellmate prompt. Movement had a median of 2.8 FPS. |

The routes, renderer revisions and measurement windows changed between dates. ScarlettMac supplies the launcher, resource checks and measurement tools. [WinMac](runtime-preview/SOURCE-NOTICES.md#direct-metal-preview) supplies the Direct Metal renderer and bridge.

<details>
<summary><strong>ScarlettMac capture archive</strong> · Earlier controls, lighting, cinematics and menus</summary>

## Prologue movement and camera on M3 Max

<sub>ScarlettMac Runtime Preview · November 27, 2026</sub>

ScarlettMac rendered the prison room and responded to movement and camera input. Opposite camera inputs turned the view in opposite directions, with a steady view between them. Movement input walked Lucia away from the window and across the room. The tutorial advanced to the prompt to approach a cellmate.

<table>
  <tr>
    <td width="50%" align="center">
      <a href="assets/captures/prologue-prison-controls.jpg"><img src="assets/captures/prologue-prison-controls.jpg" width="520" alt="ScarlettMac shows Lucia at the prison window with movement and camera prompts"></a>
    </td>
    <td width="50%" align="center">
      <a href="assets/captures/prologue-prison-room.jpg"><img src="assets/captures/prologue-prison-room.jpg" width="520" alt="A side view of Lucia beside the prison bunks with a dialogue subtitle"></a>
    </td>
  </tr>
  <tr>
    <td align="center"><strong>Movement and camera tutorial</strong></td>
    <td align="center"><strong>Prison room during the movement test</strong></td>
  </tr>
</table>

In the November 27 D3DMetal room test, frame rate was roughly 1 to 3 FPS. Part of the opening showed subtitles over a black picture, and rendering artifacts remained visible. The test ended at the cellmate prompt. [Runtime Preview build and settings](runtime-preview/BUILD.md#november-27-prologue-controls-trial)

## Earlier opening captures

<sub>ScarlettMac · November 26, 2026</sub>

<table>
  <tr>
    <td width="50%" align="center">
      <a href="assets/captures/prologue-character-close-up.png"><img src="assets/captures/prologue-character-close-up.png" width="400" alt="Warm-lit character close-up during the opening"></a>
    </td>
    <td width="50%" align="center">
      <a href="assets/captures/night-street-scene.png"><img src="assets/captures/night-street-scene.png" width="400" alt="Third-person view of a character beside a car on a night street with a brightly lit building"></a>
    </td>
  </tr>
  <tr>
    <td align="center"><strong>Opening character close-up</strong><br>Series S opening rendered on an M3 Max MacBook Pro.</td>
    <td align="center"><strong>Night street scene</strong><br>Third-person view of the character, car, and street lighting.</td>
  </tr>
</table>

[Prologue test details](docs/compatibility.md#prologue-rendering-breakthroughs)

## Lit world on an 18 GB M3 Pro with the checkpoint runtime

<sub>ScarlettMac Runtime Preview · November 26, 2026 · MacBook Pro, Apple M3 Pro, 18 GB · CrossOver Wine + D3DMetal · 1280×720 output</sub>

The contributor traced missing lighting to compute shaders written for the console’s 64-lane waves. The November 26 checkpoint adds opt-in translation for supported wave reductions, first-lane reads and cross-half lane reads on the Mac’s 32-lane GPU (`VICTORY_WAVE64_REDUCE=1`). The contributor reported 50 distinct dropped compute shaders before the change and 28 with it enabled. [Checkpoint settings](runtime-preview/BUILD.md#november-26-source-checkpoint) · [Contributor’s measurements](https://github.com/paveledits/ScarlettMac/pull/6)

<table>
  <tr>
    <td width="33%" align="center">
      <a href="assets/captures/m3pro-before-wave64-black-geometry.png"><img src="assets/captures/m3pro-before-wave64-black-geometry.png" width="260" alt="Before: the opening's skyline with the character and buildings as near-black silhouettes"></a>
    </td>
    <td width="33%" align="center">
      <a href="assets/captures/m3pro-lit-car-wave64.png"><img src="assets/captures/m3pro-lit-car-wave64.png" width="260" alt="After: a red car at night with reflections on the paint and a lit street lamp"></a>
    </td>
    <td width="33%" align="center">
      <a href="assets/captures/m3pro-lit-street-wave64.png"><img src="assets/captures/m3pro-lit-street-wave64.png" width="260" alt="After: third-person view of the character on a night street beside the car, lamp light on a building"></a>
    </td>
  </tr>
  <tr>
    <td align="center"><strong>Before</strong><br>Lighting passes refused: black geometry.</td>
    <td align="center"><strong>After</strong><br>Shaded car, paint reflections, street lamp.</td>
    <td align="center"><strong>After</strong><br>Third-person street view, 400 s into the run.</td>
  </tr>
</table>

In the contributor’s 18 GB tests, the title reached about 14 GB of memory footprint, system swap reached 7 to 9 GB, and world frames took 2 to 30 seconds. Those tests measured rendering. See the [measurement guide](docs/runbook.md) for comparing runtime logs.

## Earlier captures

ScarlettMac’s early window captures show progress from the XCL setup screens to the 3D opening. The newest captures appear first.

<table>
  <tr>
    <td><a href="assets/captures/development-skyline.png"><img src="assets/captures/development-skyline.png" width="360" alt="Partially rendered skyline with broken lighting and geometry"></a><br><strong>Skyline after shader fixes</strong><br>An earlier native-window run drew part of the skyline after shader fixes. Lighting and geometry artifacts were still severe.</td>
    <td><a href="assets/captures/development-pause-menu.png"><img src="assets/captures/development-pause-menu.png" width="360" alt="The GTA VI pause menu open over the opening cinematic"></a><br><strong>Pause menu during the opening</strong><br>An earlier test opened the pause menu over the live opening. Closing the menu resumed the scene.</td>
  </tr>
  <tr>
    <td><a href="assets/captures/opening-cinematic.png"><img src="assets/captures/opening-cinematic.png" width="360" alt="A car and driver silhouetted against the sky in the rendered opening cinematic"></a><br><strong>Rendered 3D opening</strong><br>An earlier experimental run rendered a car and driver silhouetted against the sky during the opening replay.</td>
    <td><a href="assets/captures/opening-title-card.png"><img src="assets/captures/opening-title-card.png" width="360" alt="GTA VI title card reading Vice City, Two Years Ago"></a><br><strong>Opening title card</strong><br>The title card appeared after the experimental renderer moved past the loading artwork.</td>
  </tr>
  <tr>
    <td><a href="assets/captures/xcl-loading-artwork.png"><img src="assets/captures/xcl-loading-artwork.png" width="360" alt="Illustrated GTA VI loading screen captured through XCL"></a><br><strong>World loading</strong><br>The earlier XCL build reached world loading, displayed the artwork, and read scene assets.</td>
    <td><a href="assets/captures/setup-menu.png"><img src="assets/captures/setup-menu.png" width="360" alt="GTA VI Finish Setup menu with Settings, Continue, and Back controls"></a><br><strong>Finish Setup</strong><br>The earlier XCL run reached the end of first-run setup, with Settings, Continue, and Back visible.</td>
  </tr>
  <tr>
    <td><a href="assets/captures/subtitles-menu.png"><img src="assets/captures/subtitles-menu.png" width="360" alt="GTA VI Subtitles menu with Medium selected"></a><br><strong>Subtitle settings</strong><br>The earlier XCL setup displayed subtitle settings with Medium selected.</td>
    <td><a href="assets/captures/navigation-menu.png"><img src="assets/captures/navigation-menu.png" width="360" alt="GTA VI Navigation Experience menu with Minimap set to Dynamic"></a><br><strong>Navigation settings</strong><br>The early XCL setup displayed Navigation Experience with the Dynamic minimap selected.</td>
  </tr>
</table>

[Replay details](docs/compatibility.md#scarlettmac-opening-cinematic) · [Development test results](docs/compatibility.md#earlier-development-tests)

</details>

ScarlettMac is an experimental Xbox Series X|S compatibility project for Apple Silicon Macs. The XCL build and the VIctory-macOS Runtime Preview use D3DMetal through CrossOver. Direct Metal Preview uses WinMac’s Metal bridge with CrossOver Wine. [XCL](https://github.com/xcl-dev/xcl)

[Build and run XCL](#build-and-run) · [ScarlettMac Runtime Preview](runtime-preview/BUILD.md) · [Direct Metal Preview](runtime-preview/DIRECT-METAL.md) · [Compatibility results](docs/compatibility.md)

## GTA VI status

| Build tested on M3 Max | Latest verified result |
| --- | --- |
| ScarlettMac Direct Metal Preview | [26.76 FPS with the December 15 preset](docs/measurements/2026-12-15-scarlettmac-prologue.md). [30.20 FPS across two updated Prologue walks](docs/measurements/2026-12-12-scarlettmac-prologue.md), with camera input, the guard objective and movement into the corridor. |
| ScarlettMac XCL | First-run menus accepted controller input. The game reached world loading and read scene assets. |
| ScarlettMac Runtime Preview checkpoint | Confirmed the offline player picker from a launcher marker and reached story loading. The game stopped during a timing check. |
| ScarlettMac Runtime Preview performance build | Rendered the lit Prologue prison room, responded to camera and movement input, and advanced to the cellmate objective at roughly 1 to 3 fps. |
| Earlier ScarlettMac experiments | Rendered the overexposed Prologue yard. A separate Gone Fishing replay reached its first heavy 3D frame. |
| Local Cool Fox experiments | Rendered a lit street and a character close-up during the opening. Later trials hit a D3DMetal read fault. |

[ScarlettMac Direct Metal tests](docs/compatibility.md#december-15-scarlettmac-direct-metal) · [Runtime checkpoint](docs/compatibility.md#scarlettmac-runtime-preview-checkpoint) · [Cool Fox graphics tests](docs/compatibility.md#cool-fox-graphics-experiments)

### XCL launch milestones

ScarlettMac XCL reached offline boot, the opening graphics, controller input in menus and the world loading screen. The gameplay captures above used ScarlettMac Direct Metal Preview. [XCL measurements and reproduction steps](docs/compatibility.md#gta-vi-verification)

## Contribute

Join the [ScarlettMac Discord](https://discord.gg/EJKCj64geW) to share progress, compare test results, and chat with contributors.

> [!IMPORTANT]
> Help test ScarlettMac on more Apple Silicon Macs. You can run the synthetic Xbox test title, report a compatibility result, or improve the setup instructions. [Contributor guide](CONTRIBUTING.md) · [Open a report](https://github.com/paveledits/ScarlettMac/issues/new/choose)

## How it works

ScarlettMac runs x86-64 code through Wine and Rosetta on Apple Silicon. The Direct Metal Preview uses WinMac’s bridge to submit graphics work to Metal. The XCL and VIctory-macOS builds use D3DMetal through CrossOver. Each has its own build guide and test results.

## Tested on Mac

ScarlettMac results through December 12, 2026. Community game results are contributor reports. FPS depends on the scene, build, and settings in each report.

| Mac | Date | Game result | XCL synthetic system checks |
| --- | --- | --- | --- |
| MacBook Pro, M3 Max, 48 GiB | Dec 15 | [WinMac v0.1.6 with ScarlettMac](docs/measurements/2026-12-15-scarlettmac-prologue.md) completed the room and corridor walk at 26.76 FPS. | Separate from XCL |
| MacBook Pro, M3 Max, 48 GiB | Dec 12 | [ScarlettMac Direct Metal Preview](docs/measurements/2026-12-12-scarlettmac-prologue.md) averaged 29.75 and 30.65 FPS in two 720p walks through the Prologue. | Separate from XCL |
| MacBook Pro, M3 Max, 48 GB | Nov 27 | ScarlettMac rendered the lit Prologue prison room. Movement and camera response were verified at roughly 1 to 3 FPS. Part of the opening showed subtitles over black. [Controls trial](docs/compatibility.md#november-27-in-world-controls) | 44/50 on CrossOver Preview with D3DMetal 4.0 beta 3. 47/50 on CrossOver 26.3 with D3DMetal 3.0. [System checks](docs/compatibility.md#november-27-follow-up) |
| MacBook Pro, M3 Pro, 18 GB | Nov 26 | The Series S checkpoint with wave64 changes rendered a lit street and character. Frames took 2 to 30 seconds. [Contributor test](https://github.com/paveledits/ScarlettMac/pull/6) | |
| M4 Pro, 24 GB | Nov 27 | A Discord tester reported finishing the intro. The exact game build is unspecified. [Discord report](https://discord.com/channels/1575463431388135525/1575463432075874447/1575847149382406155) | 44/50. [System checks](https://github.com/paveledits/ScarlettMac/issues/10) |
| M5 Pro, 24 GB | Nov 26 to 27 | The Series S performance recipe rendered the intro world at about 4 FPS. The opening video was green, and some periods dropped to about 1 FPS as swap grew. [Contributor test](https://github.com/paveledits/ScarlettMac/pull/11) | CrossOver 26.3 and D3DMetal 3.0 reached 47/50 on the retest. Check 35 passed without the earlier timeout. [System check retest](https://github.com/paveledits/ScarlettMac/issues/5#issuecomment-7225782573) |
| M5 Max, 128 GB | Nov 27 | Warm world medians were 3.9 to 4.1 FPS on Series S and 3.2 to 3.6 FPS on Series X. The opening stayed black. [Contributor test](https://github.com/paveledits/ScarlettMac/pull/14) | 44/50. [System checks](https://github.com/paveledits/ScarlettMac/issues/12) |

The M3 Max also passed the scripted TuxBox Lanes replay on November 24, including input and rendered-board checks. [Replay procedure](docs/compatibility.md#reproduce-the-tuxbox-lanes-replay)

### Other community runtimes

| Mac | Date | Reported result |
| --- | --- | --- |
| M1 Max, 64 GB | Nov 27 | A community XCL fork showed the minimap and spawned Lucia in the game world. [Discord report](https://discord.com/channels/1575463431388135525/1575463432075874447/1575840872954728478) |
| M2 Pro, 32 GB | Nov 27 | The same tester reported better results than on their M1 Max in their own XCL tests. FPS and scene details are unspecified. [Discord report](https://discord.com/channels/1575463431388135525/1575463432075874447/1575688832702095361) |
| MacBook Air, M4, 16 GB | Nov 26 | Native-Victory-macOS played intermittent opening audio over a black picture and later crashed. [Native runtime report](https://github.com/LakshanSivakumar/Native-Victory-macOS/issues/140) |
| MacBook Pro, M5, 24 GB | Nov 26 | A native Series X build reached opening audio over a black picture after loading. [Discord report](https://discord.com/channels/1575463431388135525/1575463432075874447/1575643988923384018) |

[Measurements, known issues, and reproduction steps](docs/compatibility.md)

## Build and run

For the Metal renderer, start with [ScarlettMac Direct Metal Preview](runtime-preview/DIRECT-METAL.md). The guide covers the v0.1.6 launcher and earlier benchmarks.

### ScarlettMac XCL

Use an Apple Silicon Mac with CrossOver Preview and create a dedicated Windows 11 64-bit bottle named `ScarlettLab` with D3DMetal enabled. Keep the executable and accompanying unpacked game files together in their original directory structure. [CrossOver](https://www.codeweavers.com/crossover)

Install Rust through rustup, extract LLVM-MinGW 20261117 for macOS, and extract the x64 DLLs from a DirectX Shader Compiler release. The reported build used Rust 1.92.0. [Rust](https://rustup.rs/) · [LLVM-MinGW](https://github.com/mstorsjo/llvm-mingw/releases/tag/20261117) · [DXC](https://github.com/microsoft/DirectXShaderCompiler/releases)

```sh
rustup target add --toolchain stable x86_64-pc-windows-gnullvm
export SCARLETT_LLVM_MINGW=/path/to/llvm-mingw
export SCARLETT_DXC_DIR=/path/to/dxc/bin/x64
scripts/build.sh
scripts/run.sh --inspect /path/to/unpacked/game.exe
scripts/run.sh /path/to/unpacked/game.exe
```

Set `SCARLETT_BOTTLE_DIR` to use a dedicated bottle in another location. Set `SCARLETT_OPUS_DLL` to an x64 `libopus-0.dll` to enable the Opus decoder. The launcher stores local data in the bottle under `C:\scarlett-lab-data` and runs with outbound IP traffic disabled.

Set `SCARLETT_CROSSOVER_APP` to select a different CrossOver app bundle. The launcher accepts an absolute path or a path relative to the directory you run it from. [Launcher fix](https://github.com/paveledits/ScarlettMac/pull/2)

The repository distributes project source, patches, and launcher scripts. Supply your own unpacked game files. [Source provenance](SOURCE-NOTICES.md)

## ScarlettMac Runtime Preview

The preview builds from pinned VIctory-macOS source. The November 26 checkpoint accepts an offline-picker confirmation marker, checks mesh pipelines against Metal’s output limit, and offers an input trace for testing in-world controls. The November 27 performance recipe reached and verified movement and camera response in the lit Series S Prologue room on an M3 Max, at about 1 to 3 fps. The recipe contributor reported about 4 fps on a 24 GB M5 Pro. [Build and verify ScarlettMac Runtime Preview](runtime-preview/BUILD.md)

## Credits and license

ScarlettMac Direct Metal Preview integrates [WinMac](https://github.com/sahib453/WinMac) under GPL-3.0-or-later. [Renderer revisions, authors and notices](runtime-preview/SOURCE-NOTICES.md#direct-metal-preview)

This project builds on XCL by ivall and the macOS work by utkarshxdev. [ivall/xcl](https://github.com/ivall/xcl), [utkarshxdev/xcl-mac](https://github.com/utkarshxdev/xcl-mac)

The XCL-derived patches use [GPL-2.0-only](LICENSE). ScarlettMac Runtime Preview uses [GPL-3.0-or-later](runtime-preview/LICENSE) and credits [VIctory-macOS](https://github.com/pragyaangaur/VIctory-macOS).
