# ScarlettMac | Grand Theft Auto VI Prologue preview

**December 15, 2026** · Apple M3 Max · 48 GiB · Series S · Balanced · Frame generation off

The opening dialogue and camera turns averaged **31.23 FPS over 20.08 seconds**. Only two of four intervals reached 30 FPS. The slowest averaged **24.59 FPS**. The fastest averaged **42.08 FPS** with the camera facing the wall. For a longer test, the [completed walk into the corridor](2026-12-15-scarlettmac-prologue.md) averaged **26.76 FPS over 125.47 seconds**.

| Prologue title | Camera turn |
| --- | --- |
| [![Prologue title over the prison room](../../assets/captures/scarlettmac-preview-prologue.jpg)](../../assets/captures/scarlettmac-preview-prologue.jpg) | [![Camera turning toward the bunks](../../assets/captures/scarlettmac-preview-turn.jpg)](../../assets/captures/scarlettmac-preview-turn.jpg) |
| **Facing the wall** | **Back in the room** |
| [![Light on the wall during the fastest interval](../../assets/captures/scarlettmac-preview-wall.jpg)](../../assets/captures/scarlettmac-preview-wall.jpg) | [![Cellmate prompt and the door](../../assets/captures/scarlettmac-preview-room.jpg)](../../assets/captures/scarlettmac-preview-room.jpg) |

## Measured intervals

| Run | Scene | Presentations | Duration | Mean FPS | Longest frame | Peak footprint | Guard stop |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Auto | Title and dialogue | 257 | 10.05 s | 25.58 | 87 ms | 13.56 GiB | 97.1 s |
| Xbox | Dialogue and camera turns | 627 | 20.08 s | 31.23 | 155 ms | 13.28 GiB | 112.3 s |
| Window | New game title and Discord test | 428 | 15.05 s | 28.43 | 124 ms | 13.45 GiB | 105.1 s |

We counted every complete renderer interval after the first capture showing the room at 80.87 s for Auto and 82.56 s for Xbox. The Xbox interval from 80.09 to 85.10 s included the fade, so scoring began at 85.10 s. The presentation counter rose from 3,412 to 4,039 over 20.07738 seconds. Auto covered 10.04765 seconds. The counts include repeated images and elapsed time includes stalls. Both samples had zero pipeline skips and zero GPU errors.

We calculated FPS for [all nine intervals (CSV)](2026-12-15-scarlettmac-preview.csv) before rounding renderer timestamps. The live overlay covers a shorter period. For example, it reads 45.3 FPS in the wall capture, while that interval averaged 42.08 FPS. Peak process memory and guard stop times cover the entire session.

We planned 133 seconds for each run. All three stopped early after macOS reported sustained memory pressure. The warning lasted 30.4 seconds on Auto, 30.7 seconds on Xbox and 30.1 seconds on Window. We allowed 30 seconds of warning time for these tests. The launcher default remains 10 seconds.

## Window and Discord check

The final run used the Xbox profile and the updated window title. The [Prologue was visible at 80.37 seconds](../../assets/captures/scarlettmac-window-title.jpg). We counted all three complete intervals from 81.17 to 96.22 seconds, including [a turn toward the bunks](../../assets/captures/scarlettmac-window-bunks.jpg). The renderer reported 14 skips in the last interval and zero GPU errors. None of the three intervals averaged 30 FPS.

macOS reported the running game as **Grand Theft Auto VI**. A local test receiver recorded the activity when the game window opened and the clear request on shutdown. In a separate interactive session, we verified that Discord desktop showed the activity on the player's profile and removed it after shutdown. The launcher tests also cover an absent Discord client and reconnects.

## Test setup

We used macOS 27.0.1, CrossOver Wine and the [Direct Metal runtime](../../runtime-preview/SOURCE-NOTICES.md#direct-metal-preview) at [v0.1.6, revision 781f76d](https://github.com/sahib453/WinMac/commit/781f76d0846a614112e3ac1c46ef5de3cf1ca09b). All three sessions shared a shader cache and used a 60 Hz clock with temporal MetalFX upscaling from 736 × 416 to 1280 × 720.

All runs used the same scripted keyboard sequence for early input. The sessions covered different views, so the difference in FPS cannot be attributed to selecting Xbox. The [controller checks](../../README.md#controllers) used simulated stick and button input and tested Wine with no controller connected. Physical controller input remains unverified.

```text
WINMAC_KEYS=20:Enter,35:Enter,55:Enter:1,62:Enter:5,71:Enter:5,80:S:3,84:L:3,88:W:3,93:J:3,100:D:3,106:L:3,112:W:5,121:J:3
```

The sequence above was specific to these tests. [Repeat the standard timed walk](../runbook.md#scarlettmac-direct-metal-gameplay) for a longer comparison.
