# Comparing ScarlettMac runtime runs

Use the [Runtime Preview instructions](../runtime-preview/BUILD.md) for the
pinned source, build, and Wine launcher. Record the prepared revision, Mac
model, memory, Wine and graphics backend versions, game profile, cache state,
and runtime flags for each test. Capture a visible frame at the point being
compared and save the runtime log.

## ScarlettMac Direct Metal gameplay

After [one-time setup](../runtime-preview/DIRECT-METAL.md), run `python3 scarlettmac.py --check` and then `python3 scarlettmac.py --walk` with a copied Prologue profile. Check the recorded settings against the [December 15 walk](measurements/2026-12-15-scarlettmac-prologue.md). The automated summary starts at 160 seconds. Exclude intervals that show loading, a transition or a black screen.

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
