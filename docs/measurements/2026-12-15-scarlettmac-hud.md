# ScarlettMac | Live panel in the GTA VI Prologue

**December 15, 2026** · M3 Max · 48 GiB · Series S · 1280 × 720 · Balanced · Frame generation off

We checked the new window title, the position of the panel during movement prompts and whether its history kept a stall visible through a camera turn. The game window was captured directly on macOS with no compositing or added graphics.

[![ScarlettMac's live reading after a camera turn, with a recent 133 ms frame still highlighted](../../assets/captures/scarlettmac-hud-turn.jpg)](../../assets/captures/scarlettmac-hud-turn.jpg)

At 184 seconds in run A, the live counter read **42.9 FPS**. The graph still showed a **133 ms** frame. The renderer logged the same 133 ms maximum between 180.97 and 185.98 seconds. That five-second interval averaged **35.11 FPS**. You can see why a single live reading gives only part of the picture.

[Movement prompt at 150 s](../../assets/captures/scarlettmac-hud-window.jpg) · [Interaction prompt at 182 s](../../assets/captures/scarlettmac-hud-cell.jpg) · [All measured intervals](2026-12-15-scarlettmac-hud.csv)

## Timed tests

| Run | Measured gameplay | Average FPS | Slowest interval | Intervals at 30+ FPS | Outcome |
| --- | ---: | ---: | ---: | ---: | --- |
| A · New bridge | 30.12 s | 31.67 | 26.27 | 2 of 6 | Memory guard at 194.0 s |
| B · Saved setup | None | N/A | N/A | N/A | Memory guard at 128.0 s |
| C · Bundled script | None | N/A | N/A | N/A | Memory guard at 142.3 s |

Run A covered 954 presentations from 160.89 to 191.01 seconds. The room was visible before the first scored interval. This short section included three hitches of at least 100 ms, six pipeline skips and zero GPU errors. The largest sampled process footprint was 13.43 GiB. Run B stopped before the scoring period. C also stopped on a persistent macOS memory warning before scoring. All three attempts ended under the normal memory guard. The earlier [completed walk](2026-12-15-scarlettmac-prologue.md) is a better reference for performance across the room and corridor.

## How to read the graph

The mint line samples the live rate from up to half a second of recent frames. The dashed guide is 30 FPS. The bottom strip keeps the longest observed frame in each 200 ms bucket. Orange starts at 50 ms and pink at 100 ms. Peak shows the largest interval in the eight-second history. CPU covers the whole Mac. RAM tracks the process footprint, including Metal allocations.

We also checked **Compact** and **Off** in separate 23-second startup tests. Compact showed a single line with the ScarlettMac mark, FPS and frame time. Off removed the panel. These tests only covered the display modes during startup.

## Method

We used the [December 15 setup](2026-12-15-scarlettmac-prologue.md) with the [ScarlettMac window patch](../../runtime-preview/hud/bridge.patch) on the [pinned renderer](../../runtime-preview/SOURCE-NOTICES.md#direct-metal-preview). All runs used the same Prologue profile, the scripted walk, a 60 Hz renderer clock, a shared shader cache and a 10-second warning grace period. A used the bridge in a separate build directory. B used the saved bridge path. C used the app bundle's Python entry point from Terminal.

To repeat, [build the bridge](../../runtime-preview/DIRECT-METAL.md#build-the-runtime-once), save your paths and run `python3 scarlettmac.py --walk --hud graph`. The 287-second timer includes startup. Confirm the game world is visible before scoring. We divide the change in the frame counter by elapsed time across complete renderer intervals after 160 seconds. The calculation includes stalls and can include repeated images. Results from stopped runs do not establish sustained performance for the full walk.
