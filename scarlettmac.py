#!/usr/bin/env python3
from argparse import ArgumentParser
from datetime import datetime
from pathlib import Path
import ctypes
import fcntl
import json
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
V016 = "781f76d0846a614112e3ac1c46ef5de3cf1ca09b"
CONFIG = Path.home() / "Library/Application Support/ScarlettMac/direct-metal-v016.json"
PATHS = ("source", "game", "wineprefix", "bridge", "msc", "wine", "renderer", "libunwind", "profile", "runs", "cache")
GIB = 2 ** 30
STARTUP_DISK = Path("/System/Volumes/Data")
SANDBOX = (
    '(version 1)(allow default)(deny network-outbound (remote ip))'
    '(deny file-write* (require-all (subpath (param "TITLE_DIR"))'
    ' (require-not (subpath (param "WINE_PREFIX")))))'
)


def read_paths():
    data = json.loads(CONFIG.read_text())
    if not isinstance(data, dict) or any(
        k not in PATHS or not isinstance(v, str) or not Path(v).is_absolute()
        for k, v in data.items()
    ):
        raise ValueError(f"Invalid saved paths in {CONFIG}. Repeat --save-paths with your paths.")
    return data


def save_paths(args):
    CONFIG.parent.mkdir(parents=True, mode=0o700, exist_ok=True)
    paths = {key: str(getattr(args, key)) for key in PATHS if getattr(args, key) is not None}
    with tempfile.NamedTemporaryFile("w", dir=CONFIG.parent, delete=False) as file:
        json.dump(paths, file, indent=2)
        file.write("\n")
    Path(file.name).replace(CONFIG)


def branded_bridge(path):
    marker = path / "ScarlettMac.hud"
    return marker.is_file() and marker.read_text().strip() == V016


def parse_args(legacy=False):
    parser = ArgumentParser(description=NAME, allow_abbrev=False)
    parser.add_argument("--source", type=Path, help="Pinned WinMac checkout.")
    if not legacy:
        parser.add_argument("--save-paths", action="store_true",
                            help="Check and replace the saved paths on this Mac without launching.")
        parser.add_argument("--render-scale", choices=("quality", "balanced"), help="Set internal resolution (default balanced).")
        parser.add_argument("--hud", choices=("graph", "compact", "off", "original"),
                            default=os.getenv("SCARLETT_HUD", "graph"), help="Choose the in-game stats panel.")
        parser.add_argument("--controller", choices=("auto", "xbox", "ps5", "ps4", "ps3", "keyboard"), default="auto",
                            help="Choose an input profile. PS profiles enable SDL in the dedicated Wine prefix if unset.")
        parser.add_argument("--test-controller", action="store_true", help="Check XInput for 12 seconds without starting the game.")
        discord = parser.add_mutually_exclusive_group()
        discord.add_argument("--discord", action="store_true", help="Share interactive play through ScarlettMac on Discord.")
        discord.add_argument("--discord-id", metavar="APP_ID", help="Share through a custom Discord application instead.")
    parser.add_argument("--game", type=Path, help="Title executable on the Mac.")
    parser.add_argument("--wineprefix", type=Path, help="Dedicated initialized Wine prefix.")
    parser.add_argument("--bridge", type=Path, help="Output directory from metal-bridge.sh.")
    parser.add_argument("--msc", type=Path, help="Apple's x86-64 libmetalirconverter.dylib.")
    parser.add_argument("--wine", type=Path, help="x86-64 Wine loader, defaults to source/target/wine-cx/lib/wine/x86_64-unix/wine.")
    parser.add_argument("--renderer", type=Path, help="Release WinMac executable.")
    parser.add_argument("--libunwind", type=Path, help="x86-64 libunwind.dll, defaults to the renderer directory.")
    parser.add_argument("--profile", type=Path, help="Directory to copy into the run as its title profile.")
    parser.add_argument("--runs", type=Path, help="Parent directory for logs and separate session profiles.")
    parser.add_argument("--cache", type=Path, help="Existing shader cache directory to reuse.")
    parser.add_argument("--seconds", type=int, help="Stop a benchmark after this many seconds. Interactive mode has no timer.")
    parser.add_argument("--resolution", choices=("720p", "936p"), help="Choose the MetalFX output size.")
    parser.add_argument("--frame-hz", choices=("30", "40", "60"), help="Set the renderer clock in Hz. The Balanced preset uses 60 Hz.")
    parser.add_argument("--upscaler", choices=("temporal", "spatial"), help="Select a MetalFX upscaler without frame generation.")
    parser.add_argument("--lighter-textures", action="store_true", help="Omit one texture level where supported. The v0.1.6 preset omits two.")
    parser.add_argument("--native-sampling", action="store_true", help="Let Metal handle texture sampling bias in compute shaders. Rebuilds the shader cache on first use.")
    replay = parser.add_mutually_exclusive_group()
    replay.add_argument("--benchmark", action="store_true", help="Replay the Prologue with scripted camera and movement for 380 seconds.")
    replay.add_argument("--walk", action="store_true", help="Run the 287-second Prologue movement and camera test.")
    parser.add_argument("--lighting", choices=("default", "compute"), default="default", help="Try the title's ray programs in compute mode.")
    parser.add_argument("--warning-grace", type=int, metavar="SECONDS", help="Seconds to let warning-level memory pressure recover (0 to 30).")
    parser.add_argument("--check", action="store_true", help="Check the configured files and host headroom without launching.")
    args = parser.parse_args()
    if not legacy and args.discord:
        from scarlett_presence import SCARLETTMAC_ID
        args.discord_id = SCARLETTMAC_ID
    if not legacy and args.discord_id is not None:
        if not re.fullmatch(r"[1-9][0-9]{16,19}", args.discord_id) or int(args.discord_id) >= 2 ** 64:
            parser.error("--discord-id needs the public numeric Discord Application ID.")
        if args.test_controller or args.walk or args.benchmark or args.check or args.save_paths or args.seconds is not None:
            parser.error("Discord Rich Presence is only available during interactive play.")
    if not legacy and args.test_controller and (args.controller == "keyboard" or args.walk or args.benchmark
                                                or args.check or args.save_paths or args.seconds is not None):
        parser.error("--test-controller requires a gamepad profile and cannot run with setup or replay options.")
    args.v016 = not legacy
    args.revision = UPSTREAM if legacy else V016
    if legacy:
        args.save_paths = False
    else:
        if not args.save_paths and args.source is None and CONFIG.is_file():
            for key, value in read_paths().items():
                if getattr(args, key) is None:
                    setattr(args, key, Path(value))
        args.check = args.check or args.save_paths
        args.resolution = args.resolution or "720p"
        args.render_scale = args.render_scale or "balanced"
        args.upscaler = args.upscaler or "temporal"
        args.frame_hz = args.frame_hz or "60"
    if not args.source or not args.game:
        parser.error("First run requires --source /path/to/WinMac and --game /path/to/game.exe. "
                     "See runtime-preview/DIRECT-METAL.md.")
    if legacy and not (args.wineprefix and args.msc and args.bridge):
        parser.error("The original preview requires --wineprefix, --msc and --bridge.")
    args.runs = args.runs or Path.home() / "ScarlettMac Direct Metal Runs"
    target = args.source / "target"
    args.wineprefix = args.wineprefix or target / "wineprefix-play"
    if not args.bridge:
        custom = target / "scarlettmac-metal"
        args.bridge = custom if branded_bridge(custom) else target / "metal"
    if not legacy and not args.cache:
        args.cache = Path.home() / "Library/Caches/ScarlettMac/direct-metal-v016"
    if (args.benchmark or args.walk) and args.seconds is None:
        args.seconds = 287 if args.walk else 380
    if args.seconds is not None and args.seconds < 1:
        parser.error("--seconds must be positive.")
    if args.warning_grace is None:
        args.warning_grace = 10 if args.v016 or args.seconds is None else 1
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
    expected = args.revision
    if head != expected:
        raise ValueError(f"WinMac checkout must be at {expected}; found {head}.")
    defaults = subprocess.check_output(
        ["git", "-C", args.source, "show", f"{expected}:tools/macos/play-main-mac.sh"], text=True
    )
    if args.lighting == "compute":
        defaults = subprocess.check_output(
            ["git", "-C", args.source, "show", f"{expected}:tools/macos/rays-compute.sh"], text=True
        ) + "\n" + defaults
    args.wine = args.wine or args.source / "target/wine-cx/lib/wine/x86_64-unix/wine"
    if args.wine.parent.name != "x86_64-unix" or args.wine.parent.parent.name != "wine":
        raise ValueError("--wine must point to the loader in the Wine installation's lib/wine/x86_64-unix directory.")
    wine_root = args.wine.parents[3]
    args.wineserver = wine_root / "bin/wineserver"
    args.msc = args.msc or wine_root / "lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib"
    args.renderer = args.renderer or args.source / "target/x86_64-pc-windows-gnullvm/release/winmac.exe"
    unwind = args.renderer.with_name("libunwind.dll")
    if args.libunwind or unwind.exists() or not args.v016:
        args.libunwind = args.libunwind or unwind
        require_file(args.libunwind)
    args.dll = args.bridge / "x86_64-windows/winmac_metal.dll"
    for path in (args.wine, args.wineserver, Path("/usr/bin/sandbox-exec")):
        require_file(path, executable=True)
    for path in (args.renderer, args.dll, args.msc, args.game, args.bridge / "x86_64-unix/winmac_metal.so"):
        require_file(path)
    if not (args.wineprefix / "system.reg").is_file() or not (args.wineprefix / "drive_c").is_dir():
        raise ValueError(f"--wineprefix needs a dedicated initialized Wine prefix: {args.wineprefix}")
    if args.runs.exists() and not args.runs.is_dir():
        raise ValueError(f"--runs is not a directory: {args.runs}")
    if args.profile is not None and not args.profile.is_dir():
        raise ValueError(f"--profile is not a directory: {args.profile}")
    if args.game.is_relative_to(args.wineprefix):
        raise ValueError("The title executable cannot be inside the writable Wine prefix.")
    if any(path is not None and path.is_relative_to(args.game.parent) for path in (args.runs, args.cache)):
        raise ValueError("The runs and cache must be outside the title directory.")
    if args.profile is not None and args.runs.is_relative_to(args.profile):
        raise ValueError("The runs directory must be outside the input profile.")
    if args.cache and not args.cache.is_dir():
        if args.cache != (Path.home() / "Library/Caches/ScarlettMac/direct-metal-v016").resolve():
            raise ValueError(f"--cache is not an existing directory: {args.cache}")
        args.cache.mkdir(mode=0o700, parents=True, exist_ok=True)
    env = os.environ.copy()
    if args.v016:
        env.update(WINMAC_METAL_BUDGET_GB="6", WINMAC_METAL_GOVERNOR="1",
                   WINMAC_METAL_GOVERNOR_GB="6", WINMAC_METAL_TEX_MIP_DROP="2",
                   WINMAC_SPILL_SHADERS="1", WINMAC_KEPT_MIPS_MB="128", WINMAC_KEYS="",
                   WINMAC_METAL_BOUNDS="1")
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
    if args.resolution:
        env["WINMAC_OUTPUT"] = {"720p": "1280x720", "936p": "1664x936"}[args.resolution]
    if args.frame_hz:
        env["WINMAC_FRAME_HZ"] = args.frame_hz
    if args.upscaler:
        env["WINMAC_FIDELITYFX_METALFX"] = args.upscaler
    if args.v016:
        env["WINMAC_UPSCALER_MODE"] = args.render_scale or "balanced"
        mode = args.hud
        if mode in ("graph", "compact") and not branded_bridge(args.bridge):
            mode = "original"
        env["SCARLETT_HUD"] = mode
        env["WINMAC_METAL_FPS_OVERLAY"] = "0" if mode == "off" else "1"
        configure_controller(env, "keyboard" if args.walk or args.benchmark else args.controller)
    if args.lighter_textures:
        env["WINMAC_METAL_TEX_MIP_DROP"] = "1"
    if args.native_sampling:
        env["WINMAC_METAL_NATIVE_SAMPLES"] = "1"
        env["WINMAC_BIAS_AS_GRADIENTS"] = "0"
    elif env.get("WINMAC_METAL_NATIVE_SAMPLES") == "1":
        env.setdefault("WINMAC_BIAS_AS_GRADIENTS", "0")
    if args.benchmark or args.walk:
        env.setdefault("WINMAC_METAL_HITCH_MS", "100")
        intro = "20:Enter,35:Enter,55:Enter:1,75:Enter:1,95:Enter:1,118:Enter:1,146:Enter:1,"
        walk = "158:S:8,170:L:4,181:W:5,195:J:3,205:D:4,216:W:7,232:S:7,244:L:3,257:W:7,270:J:4"
        camera = "184:J:8,205:L:8,225:W:10,250:J:10,275:L:10,302:W:12,322:J:8,338:S:8,357:L:8"
        env["WINMAC_KEYS"] = intro + (walk if args.walk else camera)
    return env


def windows_path(path):
    return "Z:" + str(path).replace("/", chr(92))


def configure_controller(env, mode):
    env["SCARLETT_CONTROLLER"] = mode
    env["WINMAC_HOST_PADS"] = "0" if mode == "keyboard" else "1"
    if mode == "keyboard":
        return
    env.update(WINMAC_ONE_PAD="1", WINMAC_PAD_REARM="1", WINMAC_INPUT_LATCH="1")
    env.setdefault("WINMAC_STICK_DEADZONE", "0.15")
    env.setdefault("WINMAC_PAD_RUMBLE", "0")
    if mode != "auto":
        env["WINMAC_PROMPTS"] = "playstation" if mode.startswith("ps") else "xbox"
    if mode == "ps3":
        env["SDL_JOYSTICK_HIDAPI_PS3"] = "1"
    if mode == "ps4":
        env["SDL_JOYSTICK_HIDAPI_PS4_RUMBLE"] = "0"


def wine_command(args, *command):
    return [
        "/usr/bin/sandbox-exec", "-D", f"TITLE_DIR={args.game.parent}", "-D", f"WINE_PREFIX={args.wineprefix}", "-p", SANDBOX,
        "/usr/bin/arch", "-x86_64", str(args.wine), *command,
    ]


def prepare_controller(args, env):
    if not env["SCARLETT_CONTROLLER"].startswith("ps"):
        return
    if not any((args.wine.parents[3] / folder / "libSDL2-2.0.0.dylib").is_file()
               for folder in ("lib", "lib64", "lib/x86_64")):
        raise ValueError("PlayStation profiles need a Wine build with SDL2. See the controller setup guide.")
    key = r"HKLM\System\CurrentControlSet\Services\winebus"
    def registry(*cmd):
        return subprocess.run(wine_command(args, "reg", *cmd), env=env, cwd=args.wineprefix,
                              stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              timeout=25, check=True, text=True, errors="replace").stdout
    current = registry("query", key)
    if re.search(r"(?im)^\s*DisableHidraw\s+", current):
        if not re.search(r"(?im)^\s*DisableHidraw\s+REG_DWORD\s+0x0*1\s*$", current):
            raise ValueError("Existing Wine DisableHidraw setting preserved. Use Auto or a dedicated SDL prefix.")
        return
    registry("add", key, "/v", "DisableHidraw", "/t", "REG_DWORD", "/d", "1")
    print("Enabled SDL controller routing in this Wine prefix. Existing settings were preserved.", flush=True)
    subprocess.run(["/usr/bin/arch", "-x86_64", str(args.wineserver), "-w"], env=env, timeout=20, check=True)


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


def replay_summary(run, start_seconds):
    cutoff = (run / "memory.tsv").stat().st_birthtime + start_seconds
    samples = []
    with (run / "game.log").open(errors="replace") as log:
        for line in log:
            if "metal frame summary " not in line:
                continue
            stamp = datetime.fromisoformat(line.split()[0].replace("Z", "+00:00")).timestamp()
            if stamp >= cutoff:
                fields = dict(re.findall(r"\b(frame|worst_ms|skipped|gpu_errors)=(\d+)", line))
                samples.append((stamp, int(fields["frame"]), int(fields["worst_ms"]),
                                int(fields["skipped"]), int(fields["gpu_errors"])))
    if len(samples) < 2:
        return "No complete replay windows recorded."
    rates = []
    for prev, cur in zip(samples, samples[1:]):
        if cur[0] <= prev[0] or cur[1] < prev[1]:
            return "Replay counters reset, FPS unavailable."
        rates.append((cur[1] - prev[1]) / (cur[0] - prev[0]))
    duration = samples[-1][0] - samples[0][0]
    mean = (samples[-1][1] - samples[0][1]) / duration
    return (f"Timed replay from {start_seconds}s ({duration:.1f}s measured) | {mean:.2f} FPS average | "
            f"{min(rates):.2f} FPS lowest window | {sum(f >= 30 for f in rates)}/{len(rates)} windows at 30+ FPS | "
            f"{max(s[2] for s in samples[1:])} ms worst frame | {sum(s[3] for s in samples[1:])} pipeline skips | "
            f"{max(s[4] for s in samples[1:])} GPU errors")


def start_presence(client_id, stream):
    from scarlett_presence import Presence
    marker = b"ScarlettMac: Grand Theft Auto VI window ready"
    data = stream.read(1024 * 1024)
    if marker in data:
        presence = Presence(client_id, "Grand Theft Auto VI")
        presence.start()
        return presence
    stream.seek(max(0, stream.tell() - len(marker) + 1))
    return None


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
    if args.libunwind:
        (run / "libunwind.dll").symlink_to(args.libunwind)
    command = wine_command(args, str(renderer), "run", "--execute", windows_path(args.game), "--console", "series-s")
    print(f"Logs and profile: {run}", flush=True)
    (run / "settings.txt").write_text(f"WINMAC_SOURCE={args.revision}\n" + "".join(
        f"{key}={env.get(key, '')}\n" for key in (
            "SCARLETT_CONTROLLER", "WINMAC_ONE_PAD", "WINMAC_HOST_PADS", "WINMAC_PROMPTS",
            "SCARLETT_HUD", "WINMAC_OUTPUT", "WINMAC_FRAME_HZ", "WINMAC_FIDELITYFX_METALFX", "WINMAC_UPSCALER_MODE",
            "WINMAC_DRAW_SCALE", "WINMAC_CROWD_DENSITY", "WINMAC_TRAFFIC_DENSITY",
            "WINMAC_METAL_BUFFER_CACHE", "WINMAC_METAL_SHADOW_REFRESH", "WINMAC_METAL_BOUNDS",
            "WINMAC_METAL_NATIVE_SAMPLES", "WINMAC_BIAS_AS_GRADIENTS",
            "WINMAC_METALFX_FG", "WINMAC_METAL_TEX_MIP_DROP",
            "WINMAC_METAL_BUDGET_GB", "WINMAC_METAL_GOVERNOR", "WINMAC_METAL_GOVERNOR_GB",
            "WINMAC_KEPT_MIPS_MB", "WINMAC_SPILL_SHADERS", "WINMAC_METAL_HITCH_MS", "WINMAC_RAY_SKIP", "WINMAC_AMBIENT", "WINMAC_KEYS", "WINMAC_CACHE_DIR"
        )
    ))
    stop, result = "Renderer exited", None
    client_id = getattr(args, "discord_id", None)
    presence = monitor = None
    bad_samples, warning_at = 0, None
    with (run / "game.log").open("wb") as log, (run / "memory.tsv").open("w", buffering=1) as report:
        report.write("seconds\tfree_pct\tpressure\trss_gib\tfootprint_gib\tstartup_gib\tstartup_available_gib\n")
        started = time.monotonic()
        launched_at = time.time()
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
                if not reason and shutil.disk_usage(cache).free < GIB:
                    reason = "less than 1 GiB free on the shader cache volume"
                if reason:
                    stop, result = f"Host guard: {reason}", 1
                    break
                if client_id and presence is None:
                    try:
                        if monitor is None:
                            monitor = (run / "game.log").open("rb")
                        presence = start_presence(client_id, monitor)
                    except (ImportError, OSError, RuntimeError):
                        client_id = None
                        print("Discord integration unavailable. Continuing without presence.", flush=True)
                time.sleep(1)
        except KeyboardInterrupt:
            stop, result = "Stopped by request", 130
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            stop, result = f"Launcher error: {error}", 1
        finally:
            if monitor is not None:
                monitor.close()
            if presence is not None:
                presence.close()
            if job is not None:
                terminate(job)
                if job.poll() is not None:
                    for part in cache.glob(f"metal/metal-cache-*/pipelines.metallib.tmp.{job.pid}"):
                        try:
                            if part.resolve().is_relative_to(cache) and not part.is_symlink() and part.stat().st_birthtime >= launched_at:
                                part.unlink(missing_ok=True)
                        except OSError as error:
                            print(f"Could not clean up partial pipeline file {part}: {error}", file=sys.stderr)
            status = None if job is None else job.returncode
            outcome = f"{stop} after {time.monotonic() - started:.1f}s. Renderer exit code {status}."
            (run / "outcome.txt").write_text(outcome + "\n")
            print(outcome, flush=True)
    if args.walk or args.benchmark:
        try:
            summary = replay_summary(run, 160 if args.walk else 190)
            print(summary, flush=True)
            (run / "replay.txt").write_text(summary + "\n")
        except (OSError, ValueError, IndexError, KeyError) as error:
            print(f"Replay summary unavailable ({error})", file=sys.stderr)
    return result if result is not None else (128 - status if status < 0 else status)


def main(legacy=False):
    args = parse_args(legacy)
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        raise ValueError(f"{NAME} requires Apple Silicon macOS and an arm64 Python interpreter.")
    env = configure(args)
    if args.cache and shutil.disk_usage(args.cache).free < GIB:
        raise ValueError("Less than 1 GiB free on the shader cache volume.")
    capacity = HostCapacity()
    test_pad = args.v016 and args.test_controller
    duration = "controller check" if test_pad else "interactive, no timer" if args.seconds is None else f"benchmark, {args.seconds}s"
    print(f"{NAME} ({duration})", flush=True)
    print(f"Output {env['WINMAC_OUTPUT']}, lighting {args.lighting}, cache {args.cache or 'per run'}", flush=True)
    if args.v016:
        print(f"Input profile: {env['SCARLETT_CONTROLLER']}", flush=True)
        print(f"ScarlettMac HUD: {env['SCARLETT_HUD']}, render scale {env['WINMAC_UPSCALER_MODE']}", flush=True)
        if args.hud != env["SCARLETT_HUD"]:
            print("For the ScarlettMac panel, build and select the bridge from scripts/build-hud.sh.", flush=True)
    clock = env.get("WINMAC_FRAME_HZ")
    print(f"MetalFX {env['WINMAC_FIDELITYFX_METALFX']}, frame generation off, clock {clock + ' Hz' if clock else 'game default'}, "
          f"texture levels omitted {env['WINMAC_METAL_TEX_MIP_DROP']}", flush=True)
    if args.check:
        if args.save_paths:
            save_paths(args)
            print(f"Saved local paths to {CONFIG}")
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
        if re.search(r"winmac\.exe|victory[^/\n]*\.exe|gdk-run\.exe|wine64-preloader|larp\.exe|minixs\.exe|gta6rt$", commands, re.I | re.M):
            raise ValueError("Another compatibility runtime is running.")
        if test_pad:
            probe = args.bridge / "x86_64-windows/controller-check.exe"
            if not probe.is_file():
                raise ValueError("Rebuild the ScarlettMac bridge with scripts/build-hud.sh to test controllers.")
            prepare_controller(args, env)
            return subprocess.run(wine_command(args, str(probe)), env=env, cwd=args.wineprefix, timeout=35).returncode
        if args.v016:
            prepare_controller(args, env)
        reason = launch_guard(capacity.sample())
        if reason:
            raise ValueError(reason)
        signal.signal(signal.SIGTERM, request_stop)
        args.runs.mkdir(mode=0o700, parents=True, exist_ok=True)
        prefix = datetime.now().strftime("direct-metal-%Y%m%d-%H%M%S-")
        run = Path(tempfile.mkdtemp(prefix=prefix, dir=args.runs))
        return play(args, env, capacity, run)


def run(legacy=False):
    try:
        sys.exit(main(legacy))
    except KeyboardInterrupt:
        sys.exit(130)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"{NAME}: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    run()
