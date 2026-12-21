# ScarlettMac | Prologue movement on M3 Max

Three walks in the Prologue averaged **37.46 FPS** on an M3 Max with 48 GiB. The renderer counted 12,292 frames in 328.13 seconds. The earlier configuration averaged 30.18 FPS. The difference was 24.1% on this Mac.

| Run | Runtime | Frames | Seconds | Average FPS | Windows at 30 FPS or above | Slowest frame |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Baseline | 0.1.6 | 3,334 | 110.49 | 30.18 | 11 of 22 | 127 ms |
| Prepared cache | 0.1.13 | 4,083 | 110.32 | 37.01 | 22 of 22 | 347 ms |
| Repeat | 0.1.13 | 3,983 | 107.46 | 37.06 | 18 of 21 | 1,055 ms |
| Fewer captures | 0.1.13 | 4,226 | 110.35 | 38.30 | 21 of 22 | 272 ms |

The [measurement CSV](2026-12-20-scarlettmac-prologue.csv) contains one row per run. Each row aggregates the complete renderer intervals within 116 seconds of the first logged S input. Intervals lasted about five seconds. The time columns start when memory monitoring began. Average FPS divides the frame counter change by elapsed time. The combined rate uses the sum of frames divided by the sum of measured seconds. The renderer also records hitches of at least 100 ms and work skipped while pipelines were pending.

## Setup and limits

Both configurations used the Series S profile, a warm shader cache, Balanced temporal MetalFX from 736 × 416 to 1280 × 720, and no frame generation. The 0.1.13 preset uses a 0.7 draw scale, half crowd and traffic density, two omitted texture mip levels where supported and a 6 GiB resource budget. That budget covers managed graphics resources only. See the [runtime revisions and licenses](../../runtime-preview/SOURCE-NOTICES.md#direct-metal-preview).

A cold launch on 0.1.13 ended with exit code 5 before gameplay. A separate shader preparation took 350.5 seconds and reported 25,679 translated, 208 refused and two reused. Players can choose **Prepare shaders** in the launcher.

The keyboard route produced different camera angles. The baseline recorded extra inputs and used the graph overlay. The newer runs used the runtime's original counter. The fastest run took no screenshots during scoring. These differences limit attribution of the gain to any one change. Short pauses remain visible even when the average exceeds 30 FPS. The figures cover the opening room and nearby corridor only.
