# ScarlettMac Prologue results, December 27

**37.71 base FPS** was the best fully timed walk with clear gameplay visible on both sides of the measurement. The test used [WinMac 0.1.17](https://github.com/sahib453/WinMac/commit/64aace3a5c5c66d553162e620e1ed1362d574af8), Quality, a warm shader cache and 720p output on an M3 Max with 48 GiB. One five-second interval fell to 26.6 FPS. The run did not hold 30 FPS throughout.

The source launcher and the published 0.2.0 app still target WinMac 0.1.13. The 0.1.17 comparison ran in a separate development setup with a matching instrumented bridge. The results below describe those sessions. A longer repeat is needed before changing the default.

| Before movement, inside the cell | After movement, in the corridor |
| --- | --- |
| [![Quality view before timing](../../assets/captures/scarlettmac-027-cell.jpg)](../../assets/captures/scarlettmac-027-cell.jpg) | [![Quality view after timing](../../assets/captures/scarlettmac-027-corridor.jpg)](../../assets/captures/scarlettmac-027-corridor.jpg) |

## What the two walks showed

![Average FPS and 95th percentile frame times in five-second intervals](2026-12-27-scarlettmac.svg)

| Metric | Quality | Balanced |
| --- | ---: | ---: |
| Scene | Cell to corridor | Cell and bunks |
| Internal resolution | 853 × 480 | 736 × 416 |
| Output | 1280 × 720 | 1280 × 720 |
| Draw scale | 1.0 | 0.7 |
| Texture mip levels omitted | 0 | 2 |
| Frames in 95 s | 3,582 | 3,015 |
| Average base FPS | 37.71 | 31.74 |
| Five-second windows at or above 30 FPS | 18 of 19 | 10 of 19 |
| Lowest five-second average | 26.6 FPS | 26.4 FPS |
| Median frame time | 25.69 ms | 31.20 ms |
| P95 / P99 | 36.82 / 42.72 ms | 40.52 / 47.15 ms |
| Longest frame | 54.42 ms | 98.97 ms |
| Frames within 33.33 ms | 89.36% | 62.92% |
| Frames of at least 100 ms | 0 | 0 |
| Median GPU time from log samples | 24.55 ms | 31.50 ms |
| Peak process footprint during timing | 14.19 GiB | 12.63 GiB |
| Pipeline skips in sampled intervals | 0 | 12 |
| GPU errors during timing | 0 | 0 |

Quality kept finer texture levels and rendered more pixels. The two walks saw different scenery and had different memory budgets. This comparison cannot isolate the speed effect of selecting Quality. The 936p Quality attempt hit the host memory guard before a full walk.

The Quality window ended 397.6 seconds after launch. The memory guard stopped that session around 443 seconds, after a separate Linux check began. The cause of the warning is uncertain. Balanced stopped at the planned end of the session. Neither measurement establishes sustained outdoor performance or long-session stability.

## How to read the data

Both runs used the Series S profile, Direct Metal, MetalFX temporal scaling, the 60 Hz setting, keyboard movement, a cloned prefix and frame generation off. The machine ran macOS 27.0.1. Each version had its own cache and temporary profile. The comparison used the CrossOver Preview loader. Apple CrossArchitecture was tested separately.

The replay sent S, L, W, J, D, W, S and L for movement and camera control. Each 95-second window starts at the first S of the measured pass. Screenshots were taken outside the window. The Quality images bracket it by about six seconds before and four seconds after. Earlier input, loading and cache preparation were excluded. Short scripted walks do not establish controller compatibility or completion of the mission.

The bridge recorded frame intervals using a monotonic clock. Base FPS counts frames that reached the bridge divided by elapsed time. It does not measure panel scanout. P95 and P99 use the nearest rank across all frame times. The chart recomputes P95 within each five-second interval. A 30 FPS average can still include frames longer than 33.33 ms. The GPU and memory figures come from separate runtime and host samples.

- [6,597 frame times relative to the start of each walk](2026-12-27-scarlettmac-frames.csv)
- [38 five-second intervals with pacing and memory](2026-12-27-scarlettmac-intervals.csv)
- [233 checks across Mac, Windows and Linux](2026-12-27-scarlettmac-checks.csv)

## Other versions and routes

The inventory counts launch attempts, repeat configurations and utility checks. It is a partial survey. Only the two walks above met the requirements for a complete frame trace, visible gameplay before and after, and a 95-second movement window.

| Route | Observed result |
| --- | --- |
| WinMac 0.1.13 | One movement session averaged about 33.4 FPS over 121 seconds from interval logs. Other attempts stopped early or reached a controller prompt. Different timing method. |
| WinMac 0.1.14 | A 55.3 FPS run had missing cell walls and floor. Quality restored the room but the game exited during the walk. |
| WinMac 0.1.15 and 0.1.16 | 0.1.15 stopped during startup. The 0.1.16 trial used conservative M3 memory settings and was still loading at the cutoff. |
| WinMac 0.1.17 | The two verified walks are shown above. The cold run had serious rendering faults. |
| WinMac 0.1.18 | Reached the cell with visible camera movement. About 36.5 FPS from interval summaries. A later launcher process check timed out. |
| WinMac 0.1.19 | A 44.5 FPS window followed a diner cinematic. Gameplay at the start was unconfirmed. Excluded. |
| 0.1.19 with CrossArchitecture | A 38.7 FPS pass ended with the room visible, but walls were missing before timing. Earlier trials had pipeline skips or included cinematics. |
| HybridMac, December 26 revision 6 | Apple Game Porting Toolkit 4 beta 4 passed setup. Rendering stalled during loading, then the process exited with code 5 around 447 seconds. |
| Vodka macOS, revision 1fb9306d | CrossOver reached an opening street cinematic with beta 4. A memory warning stopped it around 546 seconds. Three additional GPU checks passed, including ARM64EC setup. Those checks did not run gameplay. |
| Vodka Continued 1.1.2 for Windows | Standard CrossOver runs encountered Rosetta exceptions. The alternate Wine routes encountered loader or D3D12 initialization failures. No gameplay recorded. |
| Windows sweep | 77 attempts across 61 of 304 staged entries. These include alternate modes and helper executables. 60 attempts reported a Rosetta exception. No verified gameplay. |
| Linux sweep | 25 engine packages through Wine and Proton with two Mesa versions, plus 11 wrapper runs. The guest exposed software Vulkan. No verified gameplay. Four Nyxia Vulkan checks and seven launcher help checks were separate. |

The remaining Windows entries, PengVIn gameplay, the full Florida and SebMac runs, BareMetalVI gameplay and additional Vodka branches were unfinished at the cutoff. There is no performance score for those builds. This measures compatibility on one Mac and its Linux guest. A native Windows PC or a Linux PC with a supported GPU would be a different test.

## Launcher changes in source

The launcher shows shader preparation progress and shares a persistent cache between preparation and play. The graph reports frame-time percentiles, misses and host memory alongside FPS. An intermittent process-list timeout now triggers a second check before startup fails. Replay summaries require sign-in, input and rendering activity, and still need visual confirmation.

Only measurements and cropped-to-window captures are included here. Bring your own lawfully obtained files. No game executable, game data, saves, keys, compiled shaders or third-party runtime archives are distributed.
