# ScarlettMac | GTA VI Prologue on Apple Silicon

**December 12, 2026** · ScarlettMac Direct Metal Preview · M3 Max with 40 GPU cores and 48 GiB · Xbox Series S profile · 720p output

**30.20 FPS across two completed gameplay walks.** The updated build presented 7,578 frames over 250.92 seconds between the prison cell and corridor. With frame generation off, the first walk averaged **29.75 FPS** and the warm repeat averaged **30.65 FPS**. Only 20 of the 50 five-second windows reached 30 FPS. We have verified this segment through the gate approach. Full mission completion remains untested.

[![ScarlettMac Prologue gameplay on M3 Max with dialogue and the original 30.0 FPS overlay](../../assets/captures/scarlettmac-prologue-dialogue.jpg)](../../assets/captures/scarlettmac-prologue-dialogue.jpg)

<sub>ScarlettMac Direct Metal Preview · 238 seconds into the warm repeat · 30.0 FPS and 33.3 ms on the live counter</sub>

[ScarlettMac gameplay PDF](ScarlettMac-Prologue.pdf) · [All 150 measurement windows](2026-12-12-scarlettmac-prologue.csv)

## ScarlettMac gameplay captures

Each image opens at full size. The counter in the corner shows frame rate at capture time. The two walk averages come from the renderer logs.

<table>
<tr>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-window.jpg"><img src="../../assets/captures/scarlettmac-prologue-window.jpg" alt="ScarlettMac at the prison window before the walk"></a><br><strong>158 s · Starting view</strong><br>Lucia faces the window just before scoring begins.</td>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-cell.jpg"><img src="../../assets/captures/scarlettmac-prologue-cell.jpg" alt="ScarlettMac camera facing the desk in the prison room"></a><br><strong>190 s · After the first turn</strong><br>The camera now faces the desk. The overlay reads 44.4 FPS.</td>
</tr>
<tr>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-turn.jpg"><img src="../../assets/captures/scarlettmac-prologue-turn.jpg" alt="ScarlettMac camera looking across the shared room"></a><br><strong>201 s · Across the room</strong><br>The bunks and the table come into view at 32.4 FPS.</td>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-objective.jpg"><img src="../../assets/captures/scarlettmac-prologue-objective.jpg" alt="ScarlettMac shows the prison guard objective"></a><br><strong>213 s · New objective</strong><br>“Go with the prison guard” appears at 31.0 FPS.</td>
</tr>
<tr>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-corridor.jpg"><img src="../../assets/captures/scarlettmac-prologue-corridor.jpg" alt="ScarlettMac corridor view with the gate in the distance"></a><br><strong>266 s · In the corridor</strong><br>Lucia faces the gate at 27.6 FPS.</td>
<td width="50%"><a href="../../assets/captures/scarlettmac-prologue-gate.jpg"><img src="../../assets/captures/scarlettmac-prologue-gate.jpg" alt="ScarlettMac at the gate with people on the other side"></a><br><strong>281 s · At the gate</strong><br>The gate fills the view at 27.0 FPS.</td>
</tr>
</table>

## Six completed walks

All six used a 60 Hz renderer clock. Times exclude startup, loading and menus. Each sample contains 25 complete intervals lasting about five seconds each. The low is the slowest interval. The worst frame is the longest individual gap between presentations.

| Walk | Build and settings | Frames | Mean FPS | Low FPS | At 30+ | Worst frame | Peak memory |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Original, compiling | 3,419 | 27.24 | 15.34 | 3/25 | 307 ms | 14.10 GiB |
| 2 | Original, warm | 3,655 | 29.13 | 24.13 | 5/25 | 996 ms | 14.58 GiB |
| 3 | Original, spatial MetalFX | 3,716 | 29.61 | 22.22 | 8/25 | 411 ms | 13.81 GiB |
| 4 | Original, lighter textures | 3,753 | 29.90 | 21.43 | 11/25 | 130 ms | 13.81 GiB |
| 5 | Updated, lighter textures | 3,733 | 29.75 | 21.89 | 8/25 | 118 ms | 14.83 GiB |
| 6 | Updated, lighter textures, warm repeat | 3,845 | **30.65** | 23.22 | **12/25** | 123 ms | 13.84 GiB |

[ScarlettMac interval data](2026-12-12-scarlettmac-prologue.csv) contains all 150 windows. Sum frames for a walk and divide by the sum of its interval durations. The headline combines walks 5 and 6 only. Both used the same build, settings, profile and timed input. Each reported zero skipped pipelines and zero GPU errors during scoring. The frame counter measures presentations, which can include repeated images.

### Why the corridor matters

The warm repeat ran above 40 FPS looking at the desk. The final 35 seconds averaged **26.60 FPS** on the way to the gate. The slowest five seconds averaged 23.22 FPS, with 42 ms of GPU work per frame. That exceeds the 33.3 ms frame budget for 30 FPS by 8.7 ms. The renderer skipped no pipelines in that interval.

## How ScarlettMac measured gameplay

The launcher started each walk with a copy of the same Prologue save from game build 1.0.2.1. Each timer ran for 287 seconds. The sequence backed away from the window at 158 seconds, turned the camera and moved through the room. Screenshots confirm the objective, corridor and gate. The camera and character position varied slightly with loading and compilation.

Scoring began at the first renderer summary at or after 160 seconds. We divided the difference between consecutive presentation counters by elapsed time and kept stalls. The last full window in the warm run ended at 285.71 seconds. Memory figures cover each entire launch. The first run still had pipeline compilation in progress, with 67,045 skipped pipeline uses during gameplay.

[ScarlettMac Direct Metal settings](../../runtime-preview/DIRECT-METAL.md#december-12-gameplay-settings) · [Source and credits](../../runtime-preview/SOURCE-NOTICES.md#direct-metal-preview)

| Component | Measured configuration |
| --- | --- |
| Renderer | WinMac `3dda229` for walks 1 to 4 and `178b7a0` for walks 5 and 6. Both used the existing Direct Metal bridge with bounds checks. |
| Image | Temporal MetalFX except for walk 3. The updated build upscaled 853 × 480 to 1280 × 720. The window drawable was 1272 × 686. |
| Detail | Walks 4 to 6 omitted the finest level of eligible textures. The update also set draw distance to 0.7 and crowd and traffic density to 0.5. Some textures look softer. |
| Lighting | Estimated ambient light with selected ray passes skipped. Bright windows and lighting differences remain visible. |

### Tests excluded from the average

Two native-sampling attempts triggered the macOS memory guard. The first recorded 31.25 FPS over only 65.6 seconds before the guard stopped it at 231.2 seconds. The retry stopped at 105.9 seconds, before scoring. Both missed the corridor. Separate scaling probes still produced 720p output, including a request for 960 × 540. Neither provided a lower-resolution comparison.

## Earlier ScarlettMac tests

- **November 27.** ScarlettMac Runtime Preview through D3DMetal reached the cellmate prompt and measured a 2.8 FPS median during movement.
- **December 10.** The original Direct Metal Preview reached the hallway. Ten gameplay samples had a 27.8 FPS median. A different session closed normally after 18 minutes and 19 seconds, including startup.
- **December 12, before the six walks.** A warmed 720p run in the cell averaged 27.60 FPS. A separate 936p walk averaged 26.66 FPS. The routes differed, so resolution alone cannot explain the difference.

Other renderer trials on the same Mac gave us less gameplay evidence. Forjavi reached a lit cell at 5.35 FPS in a cold test. MacBox SRT reached the room once and froze during a repeat. VIne, MetalX and Larp for Mac reached menus or loading. The 18 Windows launch attempts in the Portwatch retry stopped in Rosetta before a game frame. Two Linux guest routes launched Proton with CPU graphics and only the executable staged. Neither produced a game frame. These startup trials have no gameplay score.

[ScarlettMac compatibility history](../compatibility.md) · [December 10 report](2026-12-10-direct-metal-preview.md) · [ScarlettMac home](../../README.md)
