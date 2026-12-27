from datetime import datetime
import re
import subprocess
import sys


def add_options(parser, modes, legacy):
    parser.add_argument("--seconds", type=int, help="Stop after this many seconds.")
    modes.add_argument("--benchmark", action="store_true", help="Replay movement and camera inputs for 380 seconds.")
    modes.add_argument("--walk", action="store_true", help="Run the 287-second Prologue walk.")
    if not legacy:
        modes.add_argument("--test-controller", action="store_true", help="Check XInput for 12 seconds without launching.")
    parser.set_defaults(test_controller=False)


def configure(args, parser, intro):
    if args.test_controller and (args.controller == "keyboard" or args.check or args.save_paths
                                 or args.seconds is not None or args.wait_for_memory):
        parser.error("--test-controller requires a gamepad profile and cannot run with setup or replay options.")
    if args.seconds is None and (args.benchmark or args.walk):
        args.seconds = 287 if args.walk else 380
    if args.seconds is not None:
        if args.seconds < 1:
            parser.error("--seconds must be positive.")
        if not args.current and args.warning_grace is None:
            args.warning_grace = 1
    if args.seconds is not None or args.test_controller:
        args.session = Session(args, intro)


def test_controller(args, env, prepare_controller, wine_command):
    probe = args.bridge / "x86_64-windows/controller-check.exe"
    if not probe.is_file():
        raise ValueError("Run scripts/build-controller-check.sh on your WinMac checkout to test controllers.")
    prepare_controller(args, env)
    return subprocess.run(wine_command(args, str(probe)), env=env, cwd=args.wineprefix, timeout=35).returncode


class Session:
    def __init__(self, args, intro):
        self.seconds = args.seconds
        self.name = "controller check" if args.test_controller else f"benchmark, {args.seconds}s"
        self.action = test_controller if args.test_controller else None
        self.keys = None
        if args.walk or args.benchmark:
            args.controller = "keyboard"
            self.start = 160 if args.walk else 190
            walk = "158:S:8,170:L:4,181:W:5,195:J:3,205:D:4,216:W:7,232:S:7,244:L:3,257:W:7,270:J:4"
            camera = "184:J:8,205:L:8,225:W:10,250:J:10,275:L:10,302:W:12,322:J:8,338:S:8,357:L:8"
            self.keys = intro + "," + (walk if args.walk else camera)

    def configure_env(self, env):
        if self.keys:
            env.setdefault("WINMAC_METAL_HITCH_MS", "100")
            env["WINMAC_KEYS"] = self.keys

    def stop_reason(self, elapsed):
        if self.seconds is not None and elapsed >= self.seconds:
            return f"Benchmark time limit ({self.seconds}s)"

    def finish(self, run):
        if not self.keys:
            return
        try:
            summary = replay_summary(run, self.start)
            print(summary, flush=True)
            (run / "replay.txt").write_text(summary + "\n")
        except (OSError, ValueError, IndexError, KeyError) as error:
            print(f"Replay summary unavailable ({error})", file=sys.stderr)


def replay_summary(run, start_seconds):
    cutoff = (run / "memory.tsv").stat().st_birthtime + start_seconds
    samples = []
    pacing = {}
    signed_in = moving = False
    with (run / "game.log").open(errors="replace") as log:
        for line in log:
            if "XUserAddAsync: the offline local user" in line:
                signed_in = True
            if signed_in and re.search(r"input watch: keys \[(?:41|44|4a|4c|53|57)\]", line, re.I):
                moving = True
            if not moving:
                continue
            if "metal cpu breakdown " in line:
                fields = dict(re.findall(r"\b(frame|p99_ms|over_100ms)=([\d.]+)", line))
                if len(fields) == 3:
                    pacing[int(fields["frame"])] = (float(fields["p99_ms"]), int(fields["over_100ms"]))
            if "metal frame summary " not in line:
                continue
            stamp = datetime.fromisoformat(line.split()[0].replace("Z", "+00:00")).timestamp()
            if stamp >= cutoff:
                fields = dict(re.findall(r"\b(frame|worst_ms|skipped|gpu_errors|physical|gpu_ms)=([\d.]+)", line))
                if len(fields) < 6:
                    return "Incomplete renderer counters. Replay unverified."
                samples.append((stamp, int(fields["frame"]), int(fields["worst_ms"]),
                                int(fields["skipped"]), int(fields["gpu_errors"]),
                                int(fields["physical"]), float(fields["gpu_ms"])))
    if not moving:
        return "No movement input recorded after sign-in. Replay unverified."
    if len(samples) < 3:
        return "No complete replay recorded after movement input."
    if any(s[5] < 16 or s[6] < 4 for s in samples):
        return "Low render activity during replay. Check for loading, a menu or a blank screen."
    rates = []
    for prev, cur in zip(samples, samples[1:]):
        if cur[0] <= prev[0] or cur[1] < prev[1]:
            return "Replay counters reset, FPS unavailable."
        rates.append((cur[1] - prev[1]) / (cur[0] - prev[0]))
    duration = samples[-1][0] - samples[0][0]
    mean = (samples[-1][1] - samples[0][1]) / duration
    intervals = samples[1:]
    detail = ""
    if all(s[1] in pacing for s in intervals):
        detail = (f" | {max(pacing[s[1]][0] for s in intervals):.1f} ms highest window P99"
                  f" | {sum(pacing[s[1]][1] for s in intervals)} frames at least 100 ms")
    return (f"Renderer only ({duration:.1f}s measured, verify the scene and movement visually) | "
            f"{mean:.2f} FPS average | {min(rates):.2f} FPS lowest window | "
            f"{sum(f >= 30 for f in rates)}/{len(rates)} windows at 30+ FPS | "
            f"{max(s[2] for s in intervals)} ms worst frame{detail} | "
            f"{sum(s[3] for s in intervals)} pipeline skips | {max(s[4] for s in samples)} GPU errors")
