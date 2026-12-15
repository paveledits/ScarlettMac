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

## How to read the first graph

The mint line samples the live rate from up to half a second of recent frames. The dashed guide is 30 FPS. The bottom strip keeps the longest observed frame in each 200 ms bucket. Orange starts at 50 ms and pink at 100 ms. Peak shows the largest interval in the eight-second history. CPU covers the whole Mac. RAM tracks the process footprint, including Metal allocations.

We also checked **Compact** and **Off** in separate 23-second startup tests. Compact showed a single line with the ScarlettMac mark, FPS and frame time. Off removed the panel. These tests only covered the display modes during startup.

## Method

We used the [December 15 setup](2026-12-15-scarlettmac-prologue.md) with the [ScarlettMac window patch](../../runtime-preview/hud/bridge.patch) on the [pinned renderer](../../runtime-preview/SOURCE-NOTICES.md#direct-metal-preview). All runs used the same Prologue profile, the scripted walk, a 60 Hz renderer clock, a shared shader cache and a 10-second warning grace period. A used the bridge in a separate build directory. B used the saved bridge path. C used the app bundle's Python entry point from Terminal.

To repeat, [build the bridge](../../runtime-preview/DIRECT-METAL.md#build-the-runtime-once), save your paths and run `python3 scarlettmac.py --walk --hud graph`. The 287-second timer includes startup. Confirm the game world is visible before scoring. We divide the change in the frame counter by elapsed time across complete renderer intervals after 160 seconds. The calculation includes stalls and can include repeated images. Results from stopped runs do not establish sustained performance for the full walk.

## ScarlettMac technical overlay

[![Original palm logo with a live FPS trace and frame-time bars in the opening cinematic](../../assets/captures/scarlettmac-metal-graph.jpg)](../../assets/captures/scarlettmac-metal-graph.jpg)

At 80 seconds, the live reading was 30.2 FPS and 33.2 ms. The preceding eight seconds contained a 105 ms frame. The 95th percentile was 41.3 ms. The screenshot shows a cinematic. We excluded it from the gameplay measurements above.

We started the timed walk from the Mac app. Memory pressure stopped it after 88.1 seconds. A separate launch with a 30-second warning recovery window stopped after 106.5 seconds. For the capture above we also tried `WINMAC_METAL_RESIDENCY_DETACH=0`. That launch stopped at 104.5 seconds. None of these three tests reached the 160-second scoring point. The launcher still uses the original residency setting and 10-second warning window.

For a fourth test we restored the normal residency setting and kept the 30-second recovery window. We held the confirmation input during the Skip prompt and sent movement and camera inputs earlier. The [room was visible at 84 seconds](../../assets/captures/scarlettmac-palm-prologue.jpg). We captured a [camera turn](../../assets/captures/scarlettmac-palm-turn.jpg) and [the return to the window](../../assets/captures/scarlettmac-palm-window.jpg). These images come from a separate 133-second test script.

From 85.42 to 100.48 seconds, we counted 386 presentations in 15.06 seconds, averaging **25.63 FPS**. The [three complete intervals](2026-12-15-scarlettmac-palm.csv) ranged from 24.46 to 26.94 FPS. The renderer reported a 104 ms maximum frame and zero GPU errors. The largest sampled footprint was 13.52 GiB. Memory pressure stopped the run after 106.4 seconds. We excluded this short sample from the full-walk results.

The [updated panel](../../README.md#live-performance-panel) uses a gold FPS trace, violet bars and two frame-time readouts. P95 uses the nearest-rank percentile of individual frame intervals in the last eight seconds, up to 2,048 samples. MAX shows the longest interval. Each bar covers approximately 200 ms. The in-game panel and the launcher’s Dock icon use the [original ScarlettMac mark](../../assets/brand/scarlettmac.png).
