# ScarlettMac Direct Metal Preview measurements

The December 10, 2026 replay reached the lit Series S Prologue prison room, responded to keyboard movement and camera inputs, and advanced to the hallway with the guard. Ten renderer samples after the previous 305-second benchmark cutoff measured **23.59 to 30.01 FPS**, with a **27.80 FPS median** and zero reported GPU errors. The tester stopped the run at 363.2 seconds.

## Test setup

The test ran on an Apple M3 Max with 48 GiB of unified memory and macOS 27.0.1. The tested Xbox build was 1.0.2.1. The Xbox Series S profile requested a 1280 × 720 game output. The measured window drawable was 1272 × 686. The replay used a warm shader cache, the legacy keyboard layout and the default lighting path. Frame generation and texture mip dropping were disabled. The log confirmed the Direct Metal backend. Wine and Rosetta ran the x86-64 title code.

ScarlettMac supplies the launch modes, host guards and test reporting. The Direct Metal renderer is upstream WinMac, tested at revision `3dda22994ee76490dfd13c82a38aae094c140c37` under GPL-3.0-or-later. The revision includes the original contributor and third-party notices. [Upstream revision](https://github.com/sahib453/WinMac/commit/3dda22994ee76490dfd13c82a38aae094c140c37) · [Upstream notices](https://raw.githubusercontent.com/sahib453/WinMac/3dda22994ee76490dfd13c82a38aae094c140c37/NOTICE)

## Picture, input and frame rate

For gameplay screenshots from the later build, see [ScarlettMac’s December 12 Prologue walks](2026-12-12-scarlettmac-prologue.md). The measurements below cover the December 10 build.

Window captures showed sunlit interior surfaces, character shading, movement prompts and changes in camera angle and character position during the replay. The input log recorded the scripted movement and camera keys. Later frames showed both the character and the guard in the hallway. The on-screen overlay displayed FPS, frame time, CPU and RAM during gameplay.

The [sample CSV](2026-12-10-direct-metal-preview.csv) contains all 67 renderer summaries from the captured replay and the last renderer summary from each follow-up session. The headline interval uses the ten reports from 308.66 to 353.83 seconds after launch. These are approximately five-second renderer samples. Startup reached as low as 5.8 FPS. The replay establishes rendered movement in this part of the Prologue. Shader parity, full mission completion and sustained performance in other areas remain unverified.

Separate fixture logs for the same revision recorded 67 format tests and 37 GPU tests passing. Nine format tests and one GPU test were ignored.

The [November 27 controls trial](../compatibility.md#november-27-in-world-controls) measured a 2.8 FPS median during movement on an M3 Max. December used a different renderer, cache state, camera route and sampled interval. The two results document progress across test configurations. A matched comparison would need the same route, cache state and measurement window.

## Session stability

| Session | Duration | Peak footprint | Result |
| --- | ---: | ---: | --- |
| Captured Prologue replay | 363.2 s | 14.23 GiB | Intentional stop after verifying the room and hallway beyond the old cutoff. |
| Separate play session | 1,098.8 s | 15.39 GiB | Closed normally with exit code 0. Final sample recorded 26.10 FPS and zero GPU errors at 1728 × 969. |
| Memory-warning session | 529.5 s | 13.95 GiB | Launcher sent SIGTERM after a macOS memory-pressure warning. Final sample recorded 30.00 FPS and zero GPU errors. |

The second and third sessions have renderer logs only. The durations describe the processes' lifetimes. In the memory-warning session, the footprint rose from 7.61 GiB at 490 seconds to 13.95 GiB when the launcher stopped it. macOS first reported warning pressure at 527 seconds, then again at 529 seconds. The guard terminated the process under the one-second warning grace used that day. The logs establish why the launcher exited. The precise source of the system-wide warning remains unknown.

The longer session stayed at normal pressure despite a higher peak renderer footprint. An extended warning grace passed launch preflight on the test host. A later run under the same warning conditions is needed to measure recovery. [Direct Metal launch guide](../../runtime-preview/DIRECT-METAL.md)

## Published launcher verification

The published launcher completed a separate untimed replay on the same Mac. It rendered the prison room, responded to scripted camera input and was stopped intentionally at 341.4 seconds. Seven renderer samples beyond 305 seconds ranged from 27.09 to 28.31 FPS with zero GPU errors. Peak footprint was 14.04 GiB and memory pressure stayed normal. Guard tests replayed the previous brief warning values and checked the persistent warning and hard-stop paths.

An earlier integration attempt exited during Wine XInput device initialization. The successful replay preserved the configured Wine loader path and used the same pinned renderer, bridge and cache. The source of the initial XInput failure remains open.
