#!/usr/bin/env python3
from argparse import ArgumentParser
from datetime import datetime
from pathlib import Path
import ctypes
import fcntl
import os
import platform
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import time


NAME = "ScarlettMac Direct Metal Preview"
UPSTREAM = "3dda22994ee76490dfd13c82a38aae094c140c37"
GIB = 2 ** 30
STARTUP_DISK = Path("/System/Volumes/Data")
SANDBOX = (
    '(version 1)(allow default)(deny network-outbound (remote ip))'
    '(deny file-write* (require-all (subpath (param "TITLE_DIR"))'
    ' (require-not (subpath (param "WINE_PREFIX")))))'
)


def parse_args():
    parser = ArgumentParser(description=NAME)
    parser.add_argument("--source", required=True, type=Path, help="Pinned WinMac checkout.")
    parser.add_argument("--game", required=True, type=Path, help="Title executable on the Mac.")
    parser.add_argument("--wineprefix", required=True, type=Path, help="Dedicated initialized Wine prefix.")
    parser.add_argument("--bridge", required=True, type=Path, help="Output directory from metal-bridge.sh.")
    parser.add_argument("--msc", required=True, type=Path, help="Apple's x86-64 libmetalirconverter.dylib.")
    parser.add_argument("--wine", type=Path, help="x86-64 Wine loader, defaults to source/target/wine-cx/lib/wine/x86_64-unix/wine.")
    parser.add_argument("--renderer", type=Path, help="Release WinMac executable.")
    parser.add_argument("--libunwind", type=Path, help="x86-64 libunwind.dll, defaults to the renderer directory.")
    parser.add_argument("--profile", type=Path, help="Directory to copy into the run as its title profile.")
    parser.add_argument("--runs", type=Path, default=Path.home() / "ScarlettMac Direct Metal Runs")
    parser.add_argument("--cache", type=Path, help="Optional existing cache directory to reuse. Default is a new cache per run.")
    parser.add_argument("--seconds", type=int, help="Stop a benchmark after this many seconds. Interactive mode has no timer.")
    parser.add_argument("--warning-grace", type=int, metavar="SECONDS", help="Seconds to let warning-level memory pressure recover (0 to 30).")
    parser.add_argument("--check", action="store_true", help="Check the configured files and host headroom without launching.")
    args = parser.parse_args()
    if args.seconds is not None and args.seconds < 1:
        parser.error("--seconds must be positive.")
    if args.warning_grace is None:
        args.warning_grace = 10 if args.seconds is None else 1
    if not 0 <= args.warning_grace <= 30:
        parser.error("--warning-grace must be between 0 and 30.")
    for name, value in vars(args).items():
        if isinstance(value, Path):
            path = value.expanduser()
            setattr(args, name, path.absolute() if name == "wine" else path.resolve())
    return args


def require_file(path, executable=False):
    if not path.is_file() or (executable and not os.access(path, os.X_OK)):
        raise ValueError(f"Required {'executable' if executable else 'file'} is missing: {path}")


def configure(args):
    head = subprocess.check_output(["git", "-C", args.source, "rev-parse", "--verify", "HEAD"], text=True).strip()
    if head != UPSTREAM:
        raise ValueError(f"WinMac checkout must be at {UPSTREAM}; found {head}.")
    defaults = subprocess.check_output(
        ["git", "-C", args.source, "show", f"{UPSTREAM}:tools/macos/play-main-mac.sh"], text=True
    )
    args.wine = args.wine or args.source / "target/wine-cx/lib/wine/x86_64-unix/wine"
    if args.wine.parent.name != "x86_64-unix" or args.wine.parent.parent.name != "wine":
        raise ValueError("--wine must point to the loader in the Wine installation's lib/wine/x86_64-unix directory.")
    wine_root = args.wine.parents[3]
    args.wineserver = wine_root / "bin/wineserver"
    args.renderer = args.renderer or args.source / "target/x86_64-pc-windows-gnullvm/release/winmac.exe"
    args.libunwind = args.libunwind or args.renderer.with_name("libunwind.dll")
    args.dll = args.bridge / "x86_64-windows/winmac_metal.dll"
    for path in (args.wine, args.wineserver, Path("/usr/bin/sandbox-exec")):
        require_file(path, executable=True)
    for path in (args.renderer, args.libunwind, args.dll, args.msc, args.game, args.bridge / "x86_64-unix/winmac_metal.so"):
        require_file(path)
    if not (args.wineprefix / "system.reg").is_file() or not (args.wineprefix / "drive_c").is_dir():
        raise ValueError(f"--wineprefix needs a dedicated initialized Wine prefix: {args.wineprefix}")
    if args.profile is not None and not args.profile.is_dir():
        raise ValueError(f"--profile is not a directory: {args.profile}")
    if args.cache is not None and not args.cache.is_dir():
        raise ValueError(f"--cache is not an existing directory: {args.cache}")
    if args.game.is_relative_to(args.wineprefix):
        raise ValueError("The title executable cannot be inside the writable Wine prefix.")
    if any(path is not None and path.is_relative_to(args.game.parent) for path in (args.runs, args.cache)):
        raise ValueError("The runs and cache must be outside the title directory.")
    if args.profile is not None and args.runs.is_relative_to(args.profile):
        raise ValueError("The runs directory must be outside the input profile.")
    env = os.environ.copy()
    for name in ("DYLD_INSERT_LIBRARIES", "WINMAC_METAL_BOX", "WINMAC_TITLE_PROFILE"):
        env.pop(name, None)
    env.update({
        "CX_ROOT": str(wine_root),
        "WINEPREFIX": str(args.wineprefix),
        "WINELOADER": str(args.wine),
        "WINESERVER": str(args.wineserver),
        "WINEDLLPATH": f"{args.bridge}:{args.wine.parent.parent}",
        "WINEDLLOVERRIDES": "mscoree,mshtml=;winedbg.exe=d;winmac_metal=b;d3d12,d3d12core,dxgi=b",
        "WINEDEBUG": "-all",
        "RUST_LOG": "info",
        "WINEMSYNC": "1",
        "ROSETTA_ADVERTISE_AVX": "1",
        "WINMAC_GPU": "metal",
        "WINMAC_METAL": "0",
        "WINMAC_METAL_DLL": windows_path(args.dll),
        "WINMAC_MSC_LIB": str(args.msc),
        "WINMAC_GAME_DIR": windows_path(args.game.parent),
        "WINMAC_METALFX_FG": "0",
    })
    for name, value in {
        "WINMAC_OUTPUT": "1280x720",
        "WINMAC_KEYS": "",
        "WINMAC_KEYMAP": "legacy",
        "WINMAC_METAL_MEMLOG": "1",
        "WINMAC_METAL_STATS": "1",
        "WINMAC_METAL_RETINA": "0",
        "WINMAC_METAL_TEX_MIP_DROP": "0",
        "WINMAC_NATIVE_CLEAR_LOOPS": "1",
        "WINMAC_NATIVE_SSE4A": "1",
        "WINMAC_PRESENT_PLANE": "0",
        "WINMAC_PRESENT_COMPOSITE": "1",
        "WINMAC_TIME_STEP_MAX": "",
    }.items():
        env.setdefault(name, value)
    for line in defaults.splitlines():
        if line.lstrip().startswith("d "):
            for clause in line.split(";"):
                fields = shlex.split(clause, comments=True)
                if len(fields) == 3 and fields[0] == "d" and fields[1].startswith("WINMAC_"):
                    if re.fullmatch(r"[A-Za-z0-9_,.:%/+\-]*", fields[2]):
                        env.setdefault(fields[1], fields[2])
    return env


def windows_path(path):
    return "Z:" + str(path).replace("/", chr(92))


class HostCapacity:
    def __init__(self):
        self.cf = ctypes.CDLL("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation")
        ptr = ctypes.c_void_p
        self.key = ptr.in_dll(self.cf, "kCFURLVolumeAvailableCapacityForOpportunisticUsageKey")
        self.cf.CFURLCreateFromFileSystemRepresentation.argtypes = (ptr, ctypes.c_char_p, ctypes.c_long, ctypes.c_bool)
        self.cf.CFURLCreateFromFileSystemRepresentation.restype = ptr
        self.cf.CFURLCopyResourcePropertyForKey.argtypes = (ptr, ptr, ctypes.POINTER(ptr), ptr)
        self.cf.CFURLCopyResourcePropertyForKey.restype = ctypes.c_bool
        self.cf.CFNumberGetValue.argtypes = (ptr, ctypes.c_long, ctypes.c_void_p)
        self.cf.CFNumberGetValue.restype = ctypes.c_bool
        self.cf.CFRelease.argtypes = (ptr,)
        self.cf.CFRelease.restype = None
        self.usage = ctypes.CDLL("/usr/lib/libproc.dylib").proc_pid_rusage
        self.usage.argtypes = (ctypes.c_int, ctypes.c_int, ptr)
        self.usage.restype = ctypes.c_int

    def sample(self, pid=None):
        reply = subprocess.check_output(["/usr/bin/memory_pressure", "-Q"], text=True, timeout=3)
        match = re.search(r"free percentage: (\d+)%", reply)
        if match is None:
            raise ValueError("Could not read the macOS memory-free percentage.")
        pressure = int(subprocess.check_output(
            ["/usr/sbin/sysctl", "-n", "kern.memorystatus_vm_pressure_level"], text=True, timeout=3
        ))
        raw = shutil.disk_usage(STARTUP_DISK).free
        available = self.available_disk(raw)
        stats = (ctypes.c_uint64 * 12)()
        if pid is not None:
            self.usage(pid, 0, stats)
        return int(match[1]), pressure, stats[8] / GIB, stats[9] / GIB, raw / GIB, available / GIB

    def available_disk(self, raw):
        path = os.fsencode(STARTUP_DISK)
        url = self.cf.CFURLCreateFromFileSystemRepresentation(None, path, len(path), True)
        if not url:
            return raw
        number = ctypes.c_void_p()
        available = ctypes.c_int64()
        try:
            if self.cf.CFURLCopyResourcePropertyForKey(url, self.key, ctypes.byref(number), None):
                if number and self.cf.CFNumberGetValue(number, 4, ctypes.byref(available)):
                    return available.value
            return raw
        finally:
            if number:
                self.cf.CFRelease(number)
            self.cf.CFRelease(url)


def startup_status(free, pressure, raw, available):
    return f"{free}% memory free, pressure {pressure}, startup disk {raw:.2f} GiB free and {available:.2f} GiB available."


def launch_guard(sample):
    free, pressure, _, _, raw, available = sample
    if free < 58 or pressure != 1 or available < 13.4:
        return "Launch guard: " + startup_status(free, pressure, raw, available)
    return None


def stop_reason(free, pressure, rss, available, bad_samples, warning_seconds, grace):
    if pressure >= 4:
        return f"critical macOS memory pressure ({pressure})"
    if available < 12.5:
        return f"startup disk below 12.5 GiB available ({available:.2f} GiB)"
    if rss > 18:
        return f"renderer RSS over 18 GiB ({rss:.2f} GiB)"
    if bad_samples >= 2:
        return f"two low-memory or unrecognized pressure samples ({free}% free, pressure {pressure})"
    if warning_seconds is not None and warning_seconds >= grace:
        return f"macOS memory warning persisted for {warning_seconds:.1f}s ({free}% free)"
    return None


def request_stop(_signum, _frame):
    raise KeyboardInterrupt


def terminate(job):
    if job.poll() is None:
        try:
            os.killpg(job.pid, signal.SIGTERM)
            job.wait(timeout=8)
        except ProcessLookupError:
            job.wait()
        except subprocess.TimeoutExpired:
            os.killpg(job.pid, signal.SIGKILL)
            job.wait(timeout=5)


def play(args, env, capacity, run):
    profile = run / "profile"
    if args.profile is None:
        profile.mkdir()
    else:
        shutil.copytree(args.profile, profile)
    cache = args.cache or run / "cache"
    cache.mkdir(exist_ok=True)
    env["WINMAC_DATA_DIR"] = windows_path(profile)
    env["WINMAC_CACHE_DIR"] = windows_path(cache)
    env["WINMAC_METAL_CACHE"] = str(cache / "metal")
    renderer = run / "winmac.exe"
    renderer.symlink_to(args.renderer)
    (run / "libunwind.dll").symlink_to(args.libunwind)
    command = [
        "/usr/bin/sandbox-exec", "-D", f"TITLE_DIR={args.game.parent}", "-D", f"WINE_PREFIX={args.wineprefix}", "-p", SANDBOX,
        "/usr/bin/arch", "-x86_64", str(args.wine), str(renderer),
        "run", "--execute", windows_path(args.game), "--console", "series-s",
    ]
    print(f"Logs and profile: {run}", flush=True)
    stop, result = "Renderer exited", None
    bad_samples, warning_at = 0, None
    with (run / "game.log").open("wb") as log, (run / "memory.tsv").open("w", buffering=1) as report:
        report.write("seconds\tfree_pct\tpressure\trss_gib\tfootprint_gib\tstartup_gib\tstartup_available_gib\n")
        started = time.monotonic()
        job = None
        try:
            job = subprocess.Popen(command, cwd=run, env=env, stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
            while job.poll() is None:
                elapsed = time.monotonic() - started
                if args.seconds is not None and elapsed >= args.seconds:
                    stop, result = f"Benchmark time limit ({args.seconds}s)", 0
                    break
                free, pressure, rss, footprint, raw, available = capacity.sample(job.pid)
                report.write(f"{elapsed:.2f}\t{free}\t{pressure}\t{rss:.2f}\t{footprint:.2f}\t{raw:.2f}\t{available:.2f}\n")
                bad_samples = bad_samples + 1 if free < 25 or pressure not in (1, 2, 4) else 0
                if pressure == 2 and warning_at is None:
                    warning_at = elapsed
                    print(f"macOS memory warning. Recovery window {args.warning_grace}s.", flush=True)
                elif pressure != 2 and warning_at is not None:
                    warning_at = None
                    if pressure == 1:
                        print("macOS memory pressure recovered.", flush=True)
                warning_seconds = None if warning_at is None else elapsed - warning_at
                reason = stop_reason(free, pressure, rss, available, bad_samples, warning_seconds, args.warning_grace)
                if reason:
                    stop, result = f"Host guard: {reason}", 1
                    break
                time.sleep(1)
        except KeyboardInterrupt:
            stop, result = "Stopped by request", 130
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            stop, result = f"Launcher error: {error}", 1
        finally:
            if job is not None:
                terminate(job)
            status = None if job is None else job.returncode
            outcome = f"{stop} after {time.monotonic() - started:.1f}s. Renderer exit code {status}."
            (run / "outcome.txt").write_text(outcome + "\n")
            print(outcome, flush=True)
    return result if result is not None else (128 - status if status < 0 else status)


def main():
    args = parse_args()
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        raise ValueError(f"{NAME} requires Apple Silicon macOS and an arm64 Python interpreter.")
    env = configure(args)
    capacity = HostCapacity()
    duration = "interactive, no timer" if args.seconds is None else f"benchmark, {args.seconds}s"
    print(f"{NAME} ({duration})", flush=True)
    if args.check:
        sample = capacity.sample()
        print(f"Configured paths passed. Series S; {env['WINMAC_OUTPUT']}; memory warning grace {args.warning_grace}s.")
        print(startup_status(sample[0], sample[1], sample[4], sample[5]))
        reason = launch_guard(sample)
        if reason:
            print(reason, file=sys.stderr)
        return int(bool(reason))
    lock_path = Path.home() / "Library/Caches/ScarlettMac/direct-metal.lock"
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    with lock_path.open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise ValueError(f"Another {NAME} run is active.") from None
        commands = subprocess.check_output(["/bin/ps", "-axo", "comm="], text=True, timeout=3)
        if re.search(r"winmac\.exe|victory[^/\n]*\.exe|gdk-run\.exe|wine64-preloader", commands, re.I):
            raise ValueError("Another compatibility runtime is running.")
        reason = launch_guard(capacity.sample())
        if reason:
            raise ValueError(reason)
        signal.signal(signal.SIGTERM, request_stop)
        args.runs.mkdir(mode=0o700, parents=True, exist_ok=True)
        prefix = datetime.now().strftime("direct-metal-%Y%m%d-%H%M%S-")
        run = Path(tempfile.mkdtemp(prefix=prefix, dir=args.runs))
        return play(args, env, capacity, run)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"{NAME}: {error}", file=sys.stderr)
        sys.exit(1)
