# Comparing ScarlettMac runtime runs

Use the [Runtime Preview instructions](../runtime-preview/BUILD.md) for the
pinned source, build, and Wine launcher. Record the prepared revision, Mac
model, memory, Wine and graphics backend versions, game profile, cache state,
and runtime flags for each test. Capture a visible frame at the point being
compared and save the runtime log.

## ScarlettMac Direct Metal gameplay

Development commands live in the source checkout. The downloadable app contains only the player. After [one-time setup](../runtime-preview/DIRECT-METAL.md), run `python3 scarlettmac.py --check` and then `python3 scarlettmac.py --walk` with a copied Prologue profile. The developer module isolates the replay profile from normal saves. Compare the settings and align the first S input as described in the [December 20 measurements](measurements/2026-12-20-scarlettmac-prologue.md). The automatic summary starts at 160 seconds and may include loading. Check gameplay captures before scoring an interval.

For a controller input check, build the bridge first. From source run `./scripts/build-controller-check.sh "$HOME/Developer/WinMac-v0113"`, then `python3 scarlettmac.py --controller auto --test-controller`. Move a stick or press a button during the check.

The [December 12 Prologue comparison](measurements/2026-12-12-scarlettmac-prologue.md) includes each complete five-second window. Match captures to the input sequence before counting gameplay. To reproduce a walk average, sum its frames and divide by the elapsed time from the first window start to the last window end. For a combined result, add the scored durations of the walks. Exclude the time between launches. Report the slowest window and the count at or above the target alongside the average.

## Frame timing and title memory

```sh
python3 tools/fps-report.py runs/baseline.log
python3 tools/fps-report.py --compare runs/baseline.log runs/candidate.log
```

The comparison uses frame spans both runs reached. Present log entries appear
at sparse frame intervals, so a gap between entries alone does not establish
a stall. Record the exit status. To show records from the matching Wine crash
log when a run ends early, pass its path with `--crash-log`.

The `black frames` row counts the runtime's black-frame transition warnings.
It can include an initial black frame if the runtime reports one. Draw details
and follow-up levels are excluded.

The contributor’s measurements cover the
[initial runtime baseline](measurements/2026-11-26-runtime-preview-baseline.md)
and [written-page copies](measurements/2026-11-26-copy-written-pages.md).

## Build and run the compatibility checks

Create a dedicated Windows 11 64-bit bottle named `ScarlettLab` with D3DMetal enabled in [CrossOver Preview](https://www.codeweavers.com/crossover). Install [Rust](https://rustup.rs/), extract [LLVM-MinGW for macOS](https://github.com/mstorsjo/llvm-mingw/releases/tag/20261117) and locate the x64 DLLs from the [DirectX Shader Compiler](https://github.com/microsoft/DirectXShaderCompiler/releases).

Set both paths to match your installation, then run the test.

```sh
rustup target add --toolchain stable x86_64-pc-windows-gnullvm
export SCARLETT_LLVM_MINGW="/path/to/llvm-mingw"
export SCARLETT_DXC_DIR="/path/to/dxc/bin/x64"
scripts/build.sh --test-title
scripts/run.sh --test-title
```

To inspect and launch a compatible executable with this build, keep its data files together and run the following commands.

```sh
scripts/build.sh
scripts/run.sh --inspect "/path/to/game.exe"
scripts/run.sh "/path/to/game.exe"
```

Set `SCARLETT_BOTTLE_DIR` for a different bottle, `SCARLETT_CROSSOVER_APP` for a different app bundle or `SCARLETT_OPUS_DLL` for an x64 Opus decoder. This launcher disables outbound IP traffic and stores session data under `C:\scarlett-lab-data` inside the bottle.

[Reproduction steps](compatibility.md#reproduce-the-compatibility-checks) · [Scripted board replay](compatibility.md#reproduce-the-tuxbox-lanes-replay)
