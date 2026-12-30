> **Bring your own game files.** I don’t condone piracy. ScarlettMac documents progress in the emulation community. Use only your own legally obtained game files. This project provides no game executable, game data, saves, keys or links to download games.

<h1 align="center"><img src="assets/brand/scarlettmac.png" alt="ScarlettMac" width="116"></h1>

<p align="center"><strong>ScarlettMac for Apple Silicon</strong><br>
<a href="https://github.com/paveledits/ScarlettMac/releases/download/v0.2.0/ScarlettMac-0.2.0-arm64.zip"><strong>Download 0.2.0</strong></a> ·
<a href="https://github.com/paveledits/ScarlettMac/releases/tag/v0.2.0">Release notes and checksum</a></p>

<p align="center">
  <a href="https://github.com/paveledits/ScarlettMac/releases">Releases</a> ·
  <a href="#run-scarlettmac">Setup</a> ·
  <a href="#inside-the-launcher">Launcher</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#controllers">Controllers</a> ·
  <a href="#discord-rich-presence">Rich Presence</a> ·
  <a href="#live-performance-panel">Graph</a> ·
  <a href="#prologue-gameplay">Gameplay</a> ·
  <a href="#performance">Results</a> ·
  <a href="https://discord.gg/EJKCj64geW">Discord</a>
</p>

<a name="latest-captures"></a><a name="scarlettmac-direct-metal-preview"></a>

![Prologue corridor on the M3 Max with the ScarlettMac frame-time graph](assets/captures/scarlettmac-027-corridor.jpg)

<p align="center"><sub>After the December 27 Quality walk on an M3 Max. The HUD shows a momentary reading from a development build.</sub></p>

ScarlettMac launches compatible Xbox Series games on Apple Silicon through Direct Metal. Choose your game, set the display and click **Play game**. The app remembers your settings and reuses a local save folder. You can play without a time limit and hide the overlay entirely.

**37.71 FPS over 95 seconds of Prologue movement** on an M3 Max with WinMac 0.1.17, 720p Quality and frame generation off. Eighteen of nineteen five-second windows reached 30 FPS. The lowest averaged 26.6 FPS. [See the captures, frame times and test coverage](docs/measurements/2026-12-27-scarlettmac.md).

This was an isolated development run. The downloadable 0.2.0 app and source installer still pin WinMac 0.1.13. The 0.3.0 source build adds native Liquid Glass navigation and controls, graphics profiles, shader progress, save backups and session comparison.

## Run ScarlettMac

**From this checkout** run `./script/build_and_run.sh` to build and open the 0.3.0 launcher. The app is in `.build/ScarlettMac.app`. Build with the macOS 26 SDK or newer to enable Liquid Glass on macOS 26 and later. Earlier systems use standard materials. The launcher respects Reduce Motion and Reduce Transparency. [Build requirements](runtime-preview/DIRECT-METAL.md#build-the-mac-app)

**Published download** [ScarlettMac 0.2.0 for arm64](https://github.com/paveledits/ScarlettMac/releases/download/v0.2.0/ScarlettMac-0.2.0-arm64.zip) has the earlier interface. Unzip it and move **ScarlettMac.app** to Applications. These builds are ad hoc signed and lack Apple notarization.

<p align="center"><a href="assets/captures/scarlettmac-030-home.png"><img src="assets/captures/scarlettmac-030-home.png" width="900" alt="ScarlettMac with the macOS toolbar and four Liquid Glass shortcuts over a sunset"></a></p>

### Inside the launcher

Use the Mac toolbar or **Command + 1** through **6** to switch pages. On macOS 26 or later, **Settings > Liquid Glass** changes the Home shortcuts immediately. **Clear** lets the artwork show through. **Regular** softens it for easier reading. Increase Contrast selects Regular, and Reduce Transparency makes the shortcuts opaque.

| Page | Shortcut | What you can do |
| --- | --- | --- |
| Home | Command + 1 | Launch, queue a start, cancel a wait or stop a game after saving. |
| Sessions | Command + 2 | Inspect timing, FPS and memory, compare two runs, or export a summary or CSV without local paths. |
| Graphics | Command + 3 | Set resolution, MetalFX, sharpening, texture detail, lighting and frame clock. Save named profiles to switch configurations. |
| Controls | Command + 4 | Choose a controller, see connected devices, review bindings and set Auto Return. |
| Library | Command + 5 | Set up the game, prepare shaders, back up progress and restore saves. |
| Settings | Command + 6 | Adjust Liquid Glass, choose an overlay, manage Discord, check memory and storage, and look for updates. |

Command + Return starts a game. Command + R checks the system. If memory is low, **Play when ready** waits up to three minutes. Connected controllers still need to be tested in the game.

| Graphics profiles | Session comparison |
| --- | --- |
| ![Output, MetalFX and graphics profiles](assets/captures/scarlettmac-030-graphics.png) | ![Two local sessions compared by frame rate, timing and memory](assets/captures/scarlettmac-030-compare.png) |

These images show the 0.3.0 interface. Session comparison uses saved December 21 logs. The averages can include menus and loading. See [Performance](#performance) for timed gameplay.

### First setup

You need an Apple Silicon Mac with macOS 15 or newer, Rosetta 2, Xcode Command Line Tools, Homebrew and arm64 Python 3.9 or later. Leave the [Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 3 or newer disk image in Downloads. Allow 15 GiB for the build plus room for shaders and saves.

1. Choose **Library > Setup > Install runtime**. The app downloads and builds the pinned runtime and ScarlettMac graphics bridge. Keep the launcher open and allow about an hour. If you have a matching build, choose its folder under **Runtime source**.
2. Select your **Game executable** with the original data beside it. **Import save** is optional. Select a profile folder to copy once, then choose **Save and check**.
3. For GTA VI, click **Library > Prepare shaders** before the first launch. This reads the local `shaders.rpf` and can take several minutes. Some pipelines still compile during play.
4. Choose **720p** and **Balanced**, then **Play game**. Click the game window and press Return at the account prompt, even if it looks dark. With a Prologue profile, **Controls > Auto Return** can send the seven confirmations for you. It stops sending keys after 146 seconds.

**Upgrading from 0.1.0?** This release needs a separate 0.1.13 runtime. Keep your old installation, select the new runtime and choose your game and starting profile again. [Runtime setup and requirements](runtime-preview/DIRECT-METAL.md#install-from-the-app)

### Continue playing

Use the in-game save system where available. Wait for writes to finish before choosing **Stop game**. The same game and import paths reopen the same local save directory. **Library > Open saves** reveals it in Finder. The launcher leaves the original import untouched. Changing either path selects a different save folder.

After closing the game, use **Library > Backups > Back up now**. Select **Restore** to return to a saved point. ScarlettMac verifies each file and keeps your previous progress under **Before restore**. Backups stay on this Mac, so copy any you want to keep on another drive via **Show in Finder**.

If the game window does not open, check whether macOS is asking for access to the game drive or Documents. Check that the drive is connected and close memory-heavy apps. **Play when ready** waits up to three minutes for memory. If startup stalls with no new entries in **Sessions > Open logs**, choose **Stop game**, let the runtime close and click **Play game** again. Logs can contain private paths.

## Commands

All ordinary play controls are available in the app. For Terminal, run the commands below from a [source checkout](runtime-preview/DIRECT-METAL.md#save-your-paths) after Setup.

| What you want | In the app | Terminal |
| --- | --- | --- |
| Start the game | Play game | `python3 scarlettmac.py` |
| Check the setup and system | Settings > Check system | `python3 scarlettmac.py --check` |
| Prepare the first launch | Library > Prepare shaders | `python3 scarlettmac.py --prepare-shaders` |
| Confirm intro prompts | Controls > Auto Return | `python3 scarlettmac.py --intro` |
| Wait for memory | Play when ready | `python3 scarlettmac.py --wait-for-memory` |
| Favor performance | 720p and Balanced | `python3 scarlettmac.py --resolution 720p --render-scale balanced` |
| Quality at 720p | 720p and Quality | `python3 scarlettmac.py --resolution 720p --render-scale quality --hud graph` |
| Favor detail | 936p and Quality | `python3 scarlettmac.py --resolution 936p --render-scale quality` |
| Adjust sharpening | Graphics > Sharpness, 55% | `python3 scarlettmac.py --sharpness 0.55` |
| Try a different frame clock | Graphics > Frame clock | `python3 scarlettmac.py --frame-hz 40` |
| Try spatial upscaling | Graphics > MetalFX | `python3 scarlettmac.py --upscaler spatial` |
| Reduce texture memory | Graphics > Advanced graphics | `python3 scarlettmac.py --render-scale quality --lighter-textures` |
| Try the compatibility queue | Settings > Metal compatibility mode | `python3 scarlettmac.py --compat-queue` |
| Show live graphs | Settings > Graph | `python3 scarlettmac.py --hud graph` |
| Show just FPS and frame time | Compact | `python3 scarlettmac.py --hud compact` |
| Hide the overlay | Off | `python3 scarlettmac.py --hud off` |
| Find your progress | Library > Open saves | `python3 scarlettmac.py --show-saves` |
| Share activity | Settings > Discord Rich Presence | `python3 scarlettmac.py --discord` |

## Controllers

Connect your controller before launching. Start with **Auto**. If prompts or mapping seem wrong, choose the matching profile. Select **Keys** to ignore physical controllers.

| Selection | Connection | Terminal option |
| --- | --- | --- |
| Auto | Current input settings | `--controller auto` |
| Xbox | Compatible wired or Bluetooth controller | `--controller xbox` |
| PS5 | DualSense over USB or Bluetooth | `--controller ps5` |
| PS4 | DualShock 4 over USB or Bluetooth | `--controller ps4` |
| PS3 | DualShock 3 over USB, experimental | `--controller ps3` |
| Keyboard | Keyboard | `--controller keyboard` |

Keyboard movement was observed in the Prologue. Physical controller support remains unverified on this Mac. The PlayStation profiles can change the input driver setting in the dedicated runtime prefix. [Controller setup and how to undo that setting](runtime-preview/DIRECT-METAL.md#controller-setup)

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

## Discord Rich Presence

Open Discord desktop and enable **Settings > Discord Rich Presence**. Leave the custom ID blank to use the ScarlettMac card. The setting saves automatically. Sharing is off by default. When enabled, the card shows the game title, artwork and elapsed time. Discord's activity settings control visibility. [Sharing details](runtime-preview/DIRECT-METAL.md#discord-rich-presence)

## Live performance panel

The in-game panel uses the ScarlettMac graphics bridge. [Rebuild the bridge](runtime-preview/DIRECT-METAL.md) to use it.

**Graph** shows the last eight seconds. The orange line tracks the base frame rate. Each bar shows the slowest frame in 200 ms, so a brief hitch stays visible. The dotted lines mark 30 FPS and its 33.3 ms frame budget. The footer shows how many frames met that budget and how many took at least 100 ms.

**P95** and **P99** show the frame times that 95% and 99% of recent frames met or beat. **MAX** is the longest frame. The panel also reports CPU use, RAM and Metal allocations. Choose **Compact** for a single line or **Off** for a clean screen.

### Reviewing a session

![Frame time and GPU time plotted for a saved session](assets/captures/scarlettmac-030-timing.png)

**Sessions** reads local renderer logs. Select the display label under a chart to reuse that run’s resolution, preset, MetalFX mode and frame clock for your next launch. Other settings stay as they are. The chart keeps up to 60 renderer summaries or 300 memory samples. Switch between Timing, FPS and Memory. When a large spike would flatten the rest of the chart, select **Show full scale** to see it. **Compare** reports the 95th percentile of interval averages. Use the in-game graph for individual frame times.

**Export > Save chart data** captures both chart series, including any spikes above the visible scale. Each uses seconds relative to its own last sample. Renderer rows include frame number, FPS, frame time, GPU time and error count. Memory rows include footprint, system free percentage and pressure. **Export > Copy summary** gives you a shorter text version.

## Prologue gameplay

<a name="captured-on-mac"></a>

| Facing the door | Near the lockers |
| --- | --- |
| ![Turning past the bunks during the Prologue](assets/captures/scarlettmac-020-room.jpg) | ![The player near the door with the frame-time panel visible](assets/captures/scarlettmac-020-door.jpg) |

| Following the guard | Office scene |
| --- | --- |
| ![Following the guard down the corridor](assets/captures/scarlettmac-020-corridor.jpg) | ![The later office scene with ScarlettMac active](assets/captures/scarlettmac-020-office.jpg) |

**From the installed app on December 21.** Play game reached the Prologue, accepted keyboard movement and continued through the corridor to the office. The first launch stalled before opening a window. A retry used the same save folder and settings. With the graph visible, 3,490 frames over 110.27 seconds averaged **31.65 FPS**. This span included time standing at the door. [See the 22 intervals](docs/measurements/2026-12-21-scarlettmac-play.csv)

## Performance

### December 27 Prologue walks

On the 720p Quality walk, 95% of frames took at most 36.82 ms. The slowest took 54.42 ms. Memory peaked at 14.19 GiB during measurement. A memory warning stopped the run about 45 seconds after the walk, so longer sessions still need verification.

![Average FPS and P95 frame time in five-second windows](docs/measurements/2026-12-27-scarlettmac.svg)

[Compare both walks and review the 233 compatibility checks](docs/measurements/2026-12-27-scarlettmac.md).

### December 20 Prologue walks

The December 20 comparison used a separate scripted route through the Prologue.

| Configuration on M3 Max with 48 GiB | Measured time | Frames | Average FPS |
| --- | ---: | ---: | ---: |
| Previous configuration, one walk | 110.49 s | 3,334 | 30.18 |
| December 20 configuration, three walks | 328.13 s | 12,292 | **37.46** |

The three warm-cache walks averaged **37.01**, **37.06** and **38.30 FPS**. Each used the Series S profile and Balanced temporal upscaling from 736 × 416 to 1280 × 720, with frame generation off. The newer runs used the original counter. Camera angles, capture frequency and overlay settings differed between runs.

**What to expect.** 61 of 65 measured intervals averaged at least 30 FPS. The slowest frame lasted 1,055 ms. Stutters, missing effects and startup delays can occur. These results cover a short Prologue route. Full campaign progression and sustained 30 FPS remain unverified.

[Measurements and method](docs/measurements/2026-12-20-scarlettmac-prologue.md) · [Download CSV](docs/measurements/2026-12-20-scarlettmac-prologue.csv) · [Compatibility history](docs/compatibility.md)

## Credits and licenses

The ScarlettMac launcher and graphics bridge use [GPL-3.0-or-later](runtime-preview/LICENSE). The compatibility patches use [GPL-2.0-only](LICENSE). See [runtime sources and credits](runtime-preview/SOURCE-NOTICES.md#direct-metal-preview) and [source notices](SOURCE-NOTICES.md) for the contributors, revisions and license terms.
