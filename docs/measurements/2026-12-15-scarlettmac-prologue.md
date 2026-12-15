# ScarlettMac | GTA VI Prologue with the lower-memory preset

**December 15, 2026** · Apple M3 Max · 48 GiB · Xbox Series S profile · 720p output · Frame generation off

ScarlettMac averaged **26.76 FPS** walking from the prison room into the corridor. The last 30 seconds averaged **30.61 FPS**. Five of the 25 intervals reached 30 FPS, all near the end of the walk.

[![Lucia and the guard in the corridor at 266 seconds, with the live counter at 32.2 FPS](../../assets/captures/scarlettmac-dec15-corridor.jpg)](../../assets/captures/scarlettmac-dec15-corridor.jpg)

| Gameplay sample | Frames | Duration | Mean FPS | Lowest 5 s average | Intervals at 30+ FPS |
| --- | ---: | ---: | ---: | ---: | ---: |
| Full walk | 3,357 | 125.47 s | 26.76 | 22.95 | 5 of 25 |
| Final six intervals of that walk | 920 | 30.06 s | 30.61 | 29.15 | 5 of 6 |

[All 25 intervals (CSV)](2026-12-15-scarlettmac-prologue.csv) · [Movement prompt at 151 s](../../assets/captures/scarlettmac-dec15-room.jpg) · [Camera facing the bunks at 213 s](../../assets/captures/scarlettmac-dec15-bunks.jpg)

The room was visible before scoring began. We divided the increase in the renderer's presentation counter by elapsed time from 162.28 to 287.75 seconds, including stalls. Presentations can include repeated images. The screenshot counter shows the live rate at capture time.

The median GPU time across intervals was 36.7 ms. The renderer reported six hitches, a worst frame of 129 ms, 857 pipeline skips and zero GPU errors. The benchmark timer ended the run. A separate attempt with the same settings stopped on a macOS memory warning after 139 seconds. Full mission completion and sustained 30 FPS remain unverified.

## Repeat the walk

After [configuring Direct Metal](../../runtime-preview/DIRECT-METAL.md) with a local copy of the game and a Prologue profile, run this from the ScarlettMac repository root.

```sh
python3 scarlettmac.py --walk
```

The 287-second test schedules movement at 158 seconds and then turns the camera. This run also registered keyboard input before the scheduled walk. Input and load times can change the route.

| Component | Measured setup |
| --- | --- |
| Host | macOS 27.0.1, CrossOver 26.3.0 Wine, Direct Metal |
| Runtime | [WinMac v0.1.6 at 781f76d](https://github.com/sahib453/WinMac/commit/781f76d0846a614112e3ac1c46ef5de3cf1ca09b), game build 1.0.2.1, reused shader cache |
| Rendering | Balanced, temporal MetalFX from 736 × 416 to 1280 × 720, 60 Hz clock |
| Detail | Two finest texture levels omitted where eligible, draw distance scale 0.7, crowd and traffic density 0.5. Textures can look softer. |
| Memory | 6 GiB governor budget, 128 MiB retained mip levels, shader containers on disk. Process footprint peaked at 13.50 GiB. The budget controls eviction and allows allocations above the target. |

[ScarlettMac home](../../README.md) · [December 12 measurements](2026-12-12-scarlettmac-prologue.md)
