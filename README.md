> **Bring your own game files.** I don’t condone piracy. ScarlettMac documents progress in the emulation community. Use only your own legally obtained game files. This project provides no game executable, game data, saves, keys or links to download games.

<h1 align="center"><img src="assets/brand/scarlettmac.png" alt="ScarlettMac" width="116"></h1>

<p align="center"><strong>ScarlettMac 0.2.0 for Apple Silicon</strong><br>
<a href="https://github.com/paveledits/ScarlettMac/releases/download/v0.2.0/ScarlettMac-0.2.0-arm64.zip"><strong>Download the Mac app</strong></a> ·
<a href="https://github.com/paveledits/ScarlettMac/releases/tag/v0.2.0">Release notes and checksum</a></p>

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

![Grand Theft Auto VI Prologue opening with the ScarlettMac graph and title bar](assets/captures/scarlettmac-020-yard.jpg)

<p align="center"><sub>Prologue opening on M3 Max, captured from the installed app. The overlay shows a momentary reading.</sub></p>

ScarlettMac launches compatible Xbox Series games on Apple Silicon through Direct Metal. Choose your game, set the display and click **Play game**. The app remembers your settings and reuses a local save folder. You can play without a time limit and hide the overlay entirely.

**37.46 FPS** across three short Prologue walks on an M3 Max, up from 30.18 FPS on the previous configuration. Both used 720p output and disabled frame generation. [See the measured results and limits](#performance).

## Run ScarlettMac

[Download the arm64 ZIP](https://github.com/paveledits/ScarlettMac/releases/download/v0.2.0/ScarlettMac-0.2.0-arm64.zip), unzip it and move **ScarlettMac.app** to Applications. This build is ad hoc signed and has no Apple notarization. The [source build instructions](runtime-preview/DIRECT-METAL.md#build-the-mac-app) are available if you prefer to build locally.

<p align="center"><a href="assets/captures/scarlettmac-020.png"><img src="assets/captures/scarlettmac-020.png" width="510" alt="ScarlettMac launcher with 720p Balanced, Auto controller and Graph selected"></a></p>

### First setup

You need an Apple Silicon Mac with macOS 15 or newer, Rosetta 2, Xcode Command Line Tools, Homebrew and arm64 Python 3.9 or later. Leave the [Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 3 or newer disk image in Downloads. Allow 15 GiB for the build plus room for shaders and saves.

1. Choose **Setup > Install runtime**. The app downloads and builds the pinned runtime and ScarlettMac graphics bridge. Keep the launcher open and allow about an hour. If you have a matching build, choose its folder under **Runtime source**.
2. Select your **Game executable** with the original data beside it. **Import save** is optional. Select a profile folder to copy once, then choose **Save and check**.
3. For GTA VI, click **Prepare shaders** before the first launch. This reads the local `shaders.rpf` and can take several minutes. Some pipelines still compile during play.
4. Choose **720p** and **Balanced**, then **Play game**. Click the game window and press Return at the account prompt, even if it looks dark. With a Prologue profile, **Auto Return during intro** can send the seven confirmations for you. It stops sending keys after 146 seconds.

**Upgrading from 0.1.0?** This release needs a separate 0.1.13 runtime. Keep your old installation, select the new runtime and choose your game and starting profile again. [Runtime setup and requirements](runtime-preview/DIRECT-METAL.md#install-from-the-app)

### Continue playing

Use the in-game save system where available. Wait for writes to finish before choosing **Stop session**. The same game and import paths reopen the same local save directory. **Saves** reveals it in Finder. The launcher leaves the original import untouched. Changing either path selects a different save folder.

If the game window does not open, check whether macOS is asking for access to the game drive or Documents. Check that the drive is connected and close memory-heavy apps. **Play when ready** waits up to three minutes for memory. If startup stalls with no new entries in **Logs**, choose **Stop session**, let the runtime close and click **Play game** again. Logs can contain private paths.

## Commands

All ordinary play controls are available in the app. For Terminal, run the commands below from a [source checkout](runtime-preview/DIRECT-METAL.md#save-your-paths) after Setup.

| What you want | In the app | Terminal |
| --- | --- | --- |
| Start the game | Play game | `python3 scarlettmac.py` |
| Prepare the first launch | Prepare shaders | `python3 scarlettmac.py --prepare-shaders` |
| Confirm intro prompts | Auto Return during intro | `python3 scarlettmac.py --intro` |
| Wait for memory | Play when ready | `python3 scarlettmac.py --wait-for-memory` |
| Favor performance | 720p and Balanced | `python3 scarlettmac.py --resolution 720p --render-scale balanced` |
| Favor detail | 936p and Quality | `python3 scarlettmac.py --resolution 936p --render-scale quality` |
| Show live graphs | Graph | `python3 scarlettmac.py --hud graph` |
| Show just FPS and frame time | Compact | `python3 scarlettmac.py --hud compact` |
| Hide the overlay | Off | `python3 scarlettmac.py --hud off` |
| Find your progress | Saves | `python3 scarlettmac.py --show-saves` |
| Share activity | Setup > Discord Rich Presence | `python3 scarlettmac.py --discord` |

## Controllers

Connect your controller before launching. Start with **Auto**. If prompts or mapping seem wrong, choose the matching profile. Select **Keys** to ignore physical controllers.

| Selection | Connection | Terminal option |
| --- | --- | --- |
| Auto | Current input settings | `--controller auto` |
| Xbox | Compatible wired or Bluetooth controller | `--controller xbox` |
| PS5 | DualSense over USB or Bluetooth | `--controller ps5` |
| PS4 | DualShock 4 over USB or Bluetooth | `--controller ps4` |
| PS3 | DualShock 3 over USB, experimental | `--controller ps3` |
| Keys | Keyboard | `--controller keyboard` |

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

Open Discord desktop and enable **Setup > Discord Rich Presence**. Leave the custom ID blank to use the ScarlettMac card and click **Save and check**. Sharing is off by default. When enabled, the card shows the game title, artwork and elapsed time. Discord's activity settings control visibility. [Sharing details](runtime-preview/DIRECT-METAL.md#discord-rich-presence)

## Live performance panel

**Graph** shows eight seconds of FPS and frame times. The orange line tracks frame rate. Tall bars mark longer frames. P95 shows the frame time that 95% of recent frames met or beat. MAX shows the longest frame. The lower row also reports CPU use, RAM and Metal allocations. Choose **Compact** for a single line or **Off** for a clean screen.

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

The December 20 comparison used a separate scripted route through the Prologue.

| Configuration on M3 Max with 48 GiB | Measured time | Frames | Average FPS |
| --- | ---: | ---: | ---: |
| Previous configuration, one walk | 110.49 s | 3,334 | 30.18 |
| Current configuration, three walks | 328.13 s | 12,292 | **37.46** |

The three warm-cache walks averaged **37.01**, **37.06** and **38.30 FPS**. Each used the Series S profile and Balanced temporal upscaling from 736 × 416 to 1280 × 720, with frame generation off. The newer runs used the original counter. Camera angles, capture frequency and overlay settings differed between runs.

**What to expect.** 61 of 65 measured intervals averaged at least 30 FPS. The slowest frame lasted 1,055 ms. Stutters, missing effects and startup delays can occur. These results cover a short Prologue route. Full campaign progression and sustained 30 FPS remain unverified.

[Measurements and method](docs/measurements/2026-12-20-scarlettmac-prologue.md) · [Download CSV](docs/measurements/2026-12-20-scarlettmac-prologue.csv) · [Compatibility history](docs/compatibility.md)

## Credits and licenses

The ScarlettMac launcher and graphics bridge use [GPL-3.0-or-later](runtime-preview/LICENSE). The compatibility patches use [GPL-2.0-only](LICENSE). See [runtime sources and credits](runtime-preview/SOURCE-NOTICES.md#direct-metal-preview) and [source notices](SOURCE-NOTICES.md) for the contributors, revisions and license terms.
