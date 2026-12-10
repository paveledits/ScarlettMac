# ScarlettMac

<p align="center">
  <a href="#tested-on-mac"><img src="https://img.shields.io/badge/macOS-Apple%20Silicon-0091FF" alt="macOS: Apple Silicon"></a>
  <a href="#tested-on-mac"><img src="https://img.shields.io/badge/Tested-M3%20Max-5832A8" alt="Tested on M3 Max"></a>
  <a href="#captured-on-mac"><img src="https://img.shields.io/badge/ScarlettMac-Prologue%20controls-04a519" alt="Verified Prologue controls"></a>
  <a href="https://discord.gg/EJKCj64geW"><img src="https://img.shields.io/badge/Discord-Join%20the%20community-5865F2?logo=discord&amp;logoColor=white" alt="Discord community"></a>
</p>

## ScarlettMac Direct Metal Preview

**December 10, 2026 · Apple M3 Max · 48 GiB unified memory · Series S profile**

ScarlettMac's new Direct Metal Preview reached the lit Prologue prison room and hallway. A scripted replay verified walking and camera response. In the measured gameplay window, reported renderer throughput was **23.6 to 30.0 FPS**, with a **27.8 FPS median**, across ten samples at 720p configured output with frame generation off.

![FPS samples from a Prologue replay on M3 Max. The highlighted gameplay window has a 27.8 FPS median.](docs/measurements/2026-12-10-direct-metal-preview.png)

| Run | Verified result |
| --- | --- |
| Prologue movement replay | 6m 03s from launch to intentional stop. Captures showed the camera turn, movement out of the room, and the guard in the hallway. |
| Longer play session | 18m 19s from launch to a normal window close. The last renderer sample reported 26.1 FPS at a 1728 × 969 drawable. |
| Memory-pressure trial | A macOS warning stopped the run at 8m 49s. The new launcher gives warnings a short recovery window and records the stop reason for each run. |

Direct Metal Preview integrates the pinned WinMac renderer with ScarlettMac's launcher and test reporting. The earlier 1 to 3 FPS Prologue result used the VIctory-macOS performance recipe through D3DMetal. These are separate configurations with different settings and cache states.

[Build and launch Direct Metal Preview](runtime-preview/DIRECT-METAL.md) · [Test results and measurements](docs/measurements/2026-12-10-direct-metal-preview.md)

<a name="captured-on-mac"></a>

<a name="latest-captures"></a>

## Prologue movement and camera on M3 Max

<p align="center">
  <img src="https://img.shields.io/badge/First%20movement%20and%20camera%20controls%20work-D1242F?style=for-the-badge" alt="First movement and camera controls work">
</p>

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

<p align="center">
  <sub>November 26, 2026</sub>
</p>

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

<sub>November 26, 2026 · MacBook Pro, Apple M3 Pro, 18 GB · CrossOver Wine + D3DMetal · 1280×720 output</sub>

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

These images are from tests that preceded the captures above. They are ordered from newer native-window tests down to the earliest XCL setup screens.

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

ScarlettMac is an experimental Xbox Series X|S compatibility project for Apple Silicon Macs. The XCL build and the VIctory-macOS Runtime Preview use D3DMetal through CrossOver. Direct Metal Preview uses WinMac’s Metal bridge with CrossOver Wine. [XCL](https://github.com/xcl-dev/xcl)

[Build and run XCL](#build-and-run) · [ScarlettMac Runtime Preview](runtime-preview/BUILD.md) · [Direct Metal Preview](runtime-preview/DIRECT-METAL.md) · [Compatibility results](docs/compatibility.md)

## GTA VI status

| Build tested on M3 Max | Latest verified result |
| --- | --- |
| ScarlettMac Direct Metal Preview | Verified Prologue movement and camera response, with 23.6 to 30.0 FPS in the measured gameplay window. |
| ScarlettMac XCL | First-run menus accepted controller input. The game reached world loading and read scene assets. |
| ScarlettMac Runtime Preview checkpoint | Confirmed the offline player picker from a launcher marker and reached story loading. The game stopped during a timing check. |
| ScarlettMac Runtime Preview performance build | Rendered the lit Prologue prison room, responded to camera and movement input, and advanced to the cellmate objective at roughly 1 to 3 fps. |
| Earlier ScarlettMac experiments | Rendered the overexposed Prologue yard. A separate Gone Fishing replay reached its first heavy 3D frame. |
| Local Cool Fox experiments | Rendered a lit street and a character close-up during the opening. Later trials hit a D3DMetal read fault. |

[Latest native-window tests](docs/compatibility.md#november-27-in-world-controls) · [Runtime checkpoint](docs/compatibility.md#scarlettmac-runtime-preview-checkpoint) · [Cool Fox graphics tests](docs/compatibility.md#cool-fox-graphics-experiments)

### XCL launch milestones

<picture>
  <source media="(max-width: 480px) and (prefers-color-scheme: dark)" srcset="assets/gta-launch-milestones-mobile-dark.svg">
  <source media="(max-width: 480px) and (prefers-color-scheme: light)" srcset="assets/gta-launch-milestones-mobile-light.svg">
  <source media="(prefers-color-scheme: dark)" srcset="assets/gta-launch-milestones-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/gta-launch-milestones-light.svg">
  <img alt="ScarlettMac XCL launch milestones on M3 Max. Offline boot, intro graphics, and menus with controller input at about 30 FPS are verified. Loading artwork and asset reads were observed. In-world graphics and controls are open for XCL." src="assets/gta-launch-milestones-dark.svg">
</picture>

[Compatibility measurements and reproduction steps](docs/compatibility.md)

## Contribute

Join the [ScarlettMac Discord](https://discord.gg/EJKCj64geW) to share progress, compare test results, and chat with contributors.

> [!IMPORTANT]
> Help test ScarlettMac on more Apple Silicon Macs. You can run the synthetic Xbox test title, report a compatibility result, or improve the setup instructions. [Contributor guide](CONTRIBUTING.md) · [Open a report](https://github.com/paveledits/ScarlettMac/issues/new/choose)

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/compatibility-flow-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/compatibility-flow-light.svg">
  <img alt="An Xbox Series game runs through ScarlettMac and XCL. Rosetta 2 runs the x64 code, and D3DMetal runs the graphics on the Mac GPU." src="assets/compatibility-flow-dark.svg">
</picture>

XCL supplies Xbox system services. Rosetta 2 runs the game’s x64 code, and D3DMetal runs the translated graphics on the Mac GPU.

## Tested on Mac

Earlier XCL and D3DMetal results through November 27, 2026. Community game results are contributor reports. FPS depends on the scene, build, and settings in each report.

| Mac | Date | Game result | XCL synthetic system checks |
| --- | --- | --- | --- |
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

This project builds on XCL by ivall and the macOS work by utkarshxdev. [ivall/xcl](https://github.com/ivall/xcl), [utkarshxdev/xcl-mac](https://github.com/utkarshxdev/xcl-mac)

The XCL-derived patches use [GPL-2.0-only](LICENSE). ScarlettMac Runtime Preview uses [GPL-3.0-or-later](runtime-preview/LICENSE) and credits [VIctory-macOS](https://github.com/pragyaangaur/VIctory-macOS).
