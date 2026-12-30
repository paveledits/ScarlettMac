from io import BytesIO, StringIO
import json
import os
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import scarlettmac as launcher


class ScarlettMacTests(unittest.TestCase):
    def test_launch_requirements_match_the_launcher_snapshot(self):
        def check(free=launcher.MIN_FREE_PERCENT, pressure=1, disk=launcher.MIN_STARTUP_GIB):
            return launcher.launch_guard((free, pressure, 0, 0, disk, disk))
        self.assertIsNone(check())
        self.assertIn("startup disk", check(disk=launcher.MIN_STARTUP_GIB - 0.1))
        self.assertIn("pressure", check(pressure=2))
        self.assertIn("pressure", check(pressure=4))
        self.assertIn(f"{launcher.MIN_FREE_PERCENT}%", check(free=launcher.MIN_FREE_PERCENT - 1))

    def test_slow_runtime_check_retries_and_still_detects_a_game(self):
        delay = launcher.subprocess.TimeoutExpired("ps", 3)
        with patch.object(launcher.subprocess, "check_output", side_effect=[delay, "/tmp/winmac.exe\n"]) as ps:
            with self.assertRaisesRegex(ValueError, "runtime is running"):
                launcher.check_runtime()
        self.assertEqual([call.kwargs["timeout"] for call in ps.call_args_list], [3, 12])

    def test_slow_runtime_check_can_recover(self):
        delay = launcher.subprocess.TimeoutExpired("ps", 3)
        with patch.object(launcher.subprocess, "check_output", side_effect=[delay, "/bin/zsh\n"]):
            launcher.check_runtime()

    def test_slow_runtime_check_stops_if_unavailable(self):
        with patch.object(launcher.subprocess, "check_output", side_effect=launcher.subprocess.TimeoutExpired("ps", 3)):
            with self.assertRaisesRegex(ValueError, "list of running games"):
                launcher.check_runtime()

    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.source = self.root / "WinMac"
        self.game = self.root / "Game files" / "title.exe"
        config = patch.object(launcher, "CONFIG", self.root / "Library" / "paths.json")
        config.start()
        self.addCleanup(config.stop)

    def parse(self, *args, legacy=False):
        with patch.object(sys, "argv", ["scarlettmac.py", *map(str, args)]):
            return launcher.parse_args(legacy)

    def test_saved_paths_never_replay_inputs_or_timers(self):
        args = self.parse("--source", self.source, "--game", self.game, "--walk", "--save-paths")
        self.assertTrue(args.check)
        self.assertEqual(args.seconds, 287)
        self.assertEqual(args.warning_grace, 10)
        launcher.save_paths(args)
        self.assertEqual(launcher.CONFIG.stat().st_mode & 0o077, 0)
        session = self.parse()
        self.assertEqual(session.game, self.game)
        self.assertEqual(session.wineprefix, self.source / "target/wineprefix-play")
        self.assertFalse(session.walk or session.check)
        self.assertIsNone(session.seconds)
        self.assertEqual(self.parse("--game", self.root / "other.exe").game, self.root / "other.exe")

    def test_shader_progress_handles_partial_records_and_last_update(self):
        state = launcher.ShaderProgress()
        with patch("sys.stdout", new_callable=StringIO) as out:
            state.poll(BytesIO(b"log\nshaders.rpf: 628 of 26503 cont"))
            self.assertEqual(out.getvalue(), "")
            state.poll(BytesIO(b"ainers (2%), 2 s; all files so far: 0 cached, 631 translated, 0 refused\n"))
            self.assertIn("2% | 628 of 26,503 containers", out.getvalue())
            state.poll(BytesIO(b"26503 of 26503 containers (100%), 347 s\n"
                               b"containers   25889 in 347.4 s: 2 already cached, 25679 translated, 208 refused\n"
                               b"metal_archive compiler=metal4 failures=1"), final=True)
            self.assertIn("100% | 26,503 of 26,503", out.getvalue())
            self.assertEqual(state.failures, 1)
            self.assertEqual(state.summary, "25,679 translated, 2 reused, 208 skipped.")

    def test_warm_cache_has_no_invented_percentage(self):
        state = launcher.ShaderProgress()
        with patch("sys.stdout", new_callable=StringIO) as out:
            state.poll(BytesIO(b"200 of 5 containers (112%)\nShader pack scan skipped (previously processed)."), final=True)
        self.assertTrue(state.cached)
        self.assertEqual(out.getvalue(), "Shader cache reused\n")

    def test_preparation_and_play_keep_the_same_cache(self):
        options = ["--game", self.game, "--source", self.source]
        with patch.object(Path, "home", return_value=self.root):
            current, previous = launcher.cache_locations()
            self.assertEqual(self.parse(*options).cache, current)
            previous.mkdir(parents=True)
            self.assertEqual(self.parse(*options).cache, previous)
            custom = self.root / "Existing shader cache"
            custom.mkdir()
            launcher.save_paths(self.parse(*options, "--cache", custom, "--save-paths"))
            self.assertEqual(self.parse("--prepare-shaders").cache, custom)
            self.assertEqual(self.parse().cache, custom)

    def test_saved_data_only_accepts_paths(self):
        launcher.CONFIG.parent.mkdir()
        for item in ({"walk": True}, {"game": "relative.exe"}, {"seconds": "10"}):
            launcher.CONFIG.write_text(json.dumps(item))
            with self.assertRaises(ValueError):
                self.parse()

    def test_discord_is_opt_in_and_interactive(self):
        flags = ["--source", self.source, "--game", self.game]
        app_id = "123456789012345678"
        self.assertIsNone(self.parse(*flags).discord_id)
        self.assertEqual(self.parse(*flags, "--discord").discord_id, "1582528391834247220")
        self.assertEqual(self.parse(*flags, "--discord-id", app_id).discord_id, app_id)
        with patch("sys.stderr"), self.assertRaises(SystemExit):
            self.parse(*flags, "--discord", "--discord-id", app_id)
        for mode in (["--discord"], ["--discord-id", app_id]):
            for option in ("--test-controller", "--check", "--walk", "--benchmark", "--save-paths", "--seconds=60"):
                with self.subTest(mode=mode, option=option), patch("sys.stderr"), self.assertRaises(SystemExit):
                    self.parse(*flags, *mode, option)
        for value in ("", "123", "a" * 19, "9" * 20):
            with self.subTest(value=value), patch("sys.stderr"), self.assertRaises(SystemExit):
                self.parse(*flags, "--discord-id", value)

    def test_discord_waits_for_game_window(self):
        marker = b"ScarlettMac: Grand Theft Auto VI window ready"
        stream = BytesIO(b"x" * (1024 * 1024 - 10) + marker + b"\n")
        with patch("scarlett_presence.Presence") as cls:
            self.assertIsNone(launcher.start_presence("123", stream))
            cls.assert_not_called()
            self.assertIs(launcher.start_presence("123", stream), cls.return_value)
            cls.assert_called_once_with("123", "Grand Theft Auto VI")
            cls.return_value.start.assert_called_once()

    def test_legacy_entry_ignores_saved_paths(self):
        launcher.CONFIG.parent.mkdir()
        launcher.CONFIG.write_text("invalid")
        args = self.parse("--game", self.game, "--source", self.source, "--msc", "converter",
                          "--bridge", "bridge", "--wineprefix", "prefix", legacy=True)
        self.assertEqual(args.revision, launcher.UPSTREAM)
        self.assertIsNone(args.cache)
        self.assertIsNone(args.frame_hz)

    def test_quality_settings(self):
        prefix = self.source / "target/wineprefix-play"
        (prefix / "drive_c").mkdir(parents=True)
        (prefix / "system.reg").touch()
        options = ["--source", self.source, "--game", self.game, "--cache", self.root, "--render-scale", "quality"]
        for flags, output, omit in (([], "1664x936", "0"), (["--resolution", "1080p", "--lighter-textures", "--compat-queue"], "1920x1080", "1")):
            args = self.parse(*options, *flags)
            with patch.object(launcher, "require_file"), patch.object(os, "sysconf", side_effect=[48, launcher.GIB]), \
                    patch.object(launcher.subprocess, "check_output", side_effect=[launcher.WINMAC_REVISION, "", "Apple M3 Max"]):
                env = launcher.configure(args)
            self.assertEqual(env["WINMAC_OUTPUT"], output)
            if "--compat-queue" in flags:
                self.assertEqual(env["WINMAC_METAL4_CMD"], "0")
                self.assertEqual(env["WINMAC_MTL4_FX"], "0")
            self.assertEqual(env["WINMAC_METAL_TEX_MIP_DROP"], omit)
            self.assertEqual(env["WINMAC_METAL_GOVERNOR_GB"], "16")
            self.assertEqual(env["WINMAC_METAL_BUDGET_GB"], "16")
            self.assertEqual(env["WINMAC_KEPT_MIPS_MB"], "512")
            self.assertEqual(env["WINMAC_DRAIN_BEFORE"], "4fb41636")
            self.assertEqual(env["WINMAC_DRAW_SCALE"], "1")
            self.assertEqual(env["WINMAC_METAL_INIT_PROBE_RAYS"], "1")
            self.assertEqual(env["WINMAC_AMBIENT_FLOOR"], "0.30")
        with patch.object(launcher.subprocess, "check_output", return_value="Apple M5 Pro"):
            for ram, budget in [(16, "6"), (24, "8"), (32, "12")]:
                settings = launcher.quality_settings(ram, "compute")
                self.assertEqual(settings["WINMAC_METAL_GOVERNOR_GB"], budget)
                self.assertNotIn("WINMAC_DRAIN_BEFORE", settings)
                self.assertNotIn("WINMAC_AMBIENT_FLOOR", settings)

    def test_launcher_graphics_controls(self):
        prefix = self.source / "target/wineprefix-play"
        (prefix / "drive_c").mkdir(parents=True)
        (prefix / "system.reg").touch()
        options = ["--source", self.source, "--game", self.game, "--cache", self.root]
        for invalid in ("-1", "1.1", "nan", "inf"):
            with patch("sys.stderr", new_callable=StringIO), self.assertRaises(SystemExit):
                self.parse(*options, "--sharpness", invalid)
        args = self.parse(*options, "--render-scale", "quality", "--sharpness", "0.65", "--frame-hz", "40",
                          "--resolution", "1080p", "--upscaler", "spatial", "--native-sampling", "--warning-grace", "22")
        with patch.object(launcher, "require_file"), patch.object(os, "sysconf", side_effect=[48, launcher.GIB]), \
                patch.object(launcher.subprocess, "check_output", side_effect=[launcher.WINMAC_REVISION, "", "Apple M3 Max"]):
            env = launcher.configure(args)
        self.assertEqual(env["WINMAC_METALFX_SHARPNESS"], "0.65")
        self.assertEqual(env["WINMAC_FRAME_HZ"], "40")
        self.assertEqual(env["WINMAC_FIDELITYFX_METALFX"], "spatial")
        self.assertEqual(env["WINMAC_OUTPUT"], "1920x1080")
        self.assertEqual(env["WINMAC_METAL_NATIVE_SAMPLES"], "1")
        self.assertEqual(args.warning_grace, 22)

    def test_metal_cache_status(self):
        stream = BytesIO(b"winmac_metal: shader cache path (compiler=metal4, 13 shards read, req_tpg=1)\n"
                         b"ScarlettMac: Grand Theft Auto VI window ready\n")
        with patch("sys.stdout", new_callable=StringIO) as out:
            self.assertTrue(launcher.window_ready(stream))
        self.assertEqual(out.getvalue(), "Metal cache loaded: 13\n")

    def test_preset_and_timed_walk(self):
        target = self.source / "target"
        (target / "wineprefix-play/drive_c").mkdir(parents=True)
        (target / "wineprefix-play/system.reg").touch()
        options = ["--source", self.source, "--game", self.game, "--cache", self.root]
        for flags in ([], ["--walk"]):
            args = self.parse(*options, *flags)
            with patch.object(launcher, "require_file"), patch.dict(os.environ, {"WINMAC_KEYS": "1:Enter"}), \
                    patch.object(launcher.subprocess, "check_output", side_effect=[launcher.WINMAC_REVISION, ""]):
                env = launcher.configure(args)
            self.assertEqual(args.bridge, target / "metal")
            self.assertIsNone(args.libunwind)
            self.assertEqual(env["WINMAC_METAL_GOVERNOR_GB"], "6")
            self.assertEqual(env["WINMAC_KEPT_MIPS_MB"], "128")
            self.assertEqual(env["WINMAC_METAL_TEX_MIP_DROP"], "2")
            self.assertEqual(env["WINMAC_FIDELITYFX_METALFX"], "temporal")
            self.assertEqual(env["WINMAC_UPSCALER_MODE"], "balanced")
            self.assertEqual(env["WINMAC_METALFX_FG"], "0")
            self.assertEqual(env["WINMAC_FRAME_HZ"], "60")
            self.assertEqual(env["WINMAC_OUTPUT"], "1280x720")
            if flags:
                self.assertIn("158:S:8", env["WINMAC_KEYS"])
                self.assertEqual(env["WINMAC_HOST_PADS"], "0")
            else:
                self.assertEqual(env["WINMAC_KEYS"], "")
                self.assertEqual(env["WINMAC_ONE_PAD"], "1")
                self.assertEqual(env["WINMAC_HOST_PADS"], "1")

    def test_controller_profiles(self):
        for mode in ("ps3", "ps4", "ps5", "xbox", "auto", "keyboard"):
            with self.subTest(mode=mode):
                env = {}
                launcher.configure_controller(env, mode)
                self.assertEqual(env["WINMAC_HOST_PADS"], "0" if mode == "keyboard" else "1")
                self.assertEqual(env.get("WINMAC_PROMPTS"), "playstation" if mode.startswith("ps") else
                                 "xbox" if mode == "xbox" else None)
                self.assertEqual("SDL_JOYSTICK_HIDAPI_PS3" in env, mode == "ps3")
                self.assertEqual("SDL_JOYSTICK_HIDAPI_PS4_RUMBLE" in env, mode == "ps4")

    def test_probe_requires_manual_controller_mode(self):
        for extra in (["--controller", "keyboard"], ["--walk"], ["--benchmark"], ["--check"], ["--save-paths"]):
            with self.subTest(extra=extra), patch("sys.stderr"), self.assertRaises(SystemExit):
                self.parse("--test-controller", *extra)

    def test_sony_profile_preserves_existing_wine_settings(self):
        args = self.parse("--source", self.source, "--game", self.game, "--controller", "ps5")
        args.wine = self.root / "lib/wine/x86_64-unix/wine"
        args.wineserver = self.root / "bin/wineserver"
        sdl = self.root / "lib64/libSDL2-2.0.0.dylib"
        sdl.parent.mkdir()
        env = {"SCARLETT_CONTROLLER": "ps5"}
        with patch.object(launcher.subprocess, "run") as run:
            with self.assertRaisesRegex(ValueError, "SDL2"):
                launcher.prepare_controller(args, env)
            run.assert_not_called()
            sdl.touch()
            run.return_value.stdout = "    DisableHidraw    REG_DWORD    0x0\n"
            with self.assertRaisesRegex(ValueError, "preserved"):
                launcher.prepare_controller(args, env)
            run.return_value.stdout = "    DisableHidraw    REG_DWORD    0x1\n"
            launcher.prepare_controller(args, env)
            self.assertEqual(run.call_count, 2)
            self.assertTrue(all("query" in c.args[0] for c in run.call_args_list))
            run.return_value.stdout = "HKEY_LOCAL_MACHINE...winebus\n"
            with patch("builtins.print"):
                launcher.prepare_controller(args, env)
            self.assertIn("add", run.call_args_list[-2].args[0])
            self.assertNotIn("/f", run.call_args_list[-2].args[0])
            self.assertIn("-w", run.call_args.args[0])

    def test_hud_selection(self):
        source = self.source
        bridge = source / "target/scarlettmac-metal"
        bridge.mkdir(parents=True)
        marker = bridge / "ScarlettMac.hud"
        marker.write_text("wrong revision")
        options = ["--source", source, "--game", self.game, "--cache", self.root]
        self.assertEqual(self.parse(*options).bridge, source / "target/metal")
        marker.write_text(launcher.WINMAC_REVISION + "\n")
        self.assertEqual(self.parse(*options).bridge, bridge)
        prefix = source / "target/wineprefix-play"
        (prefix / "drive_c").mkdir(parents=True)
        (prefix / "system.reg").touch()
        for extra, mode in [([], "compact"), (["--hud", "graph"], "graph"),
                            (["--hud", "off"], "off"), (["--hud", "original"], "original"),
                            (["--bridge", self.root], "original")]:
            with self.subTest(mode=mode), patch.dict(os.environ, {"SCARLETT_HUD": "compact"}), \
                    patch.object(launcher, "require_file"), \
                    patch.object(launcher.subprocess, "check_output", side_effect=[launcher.WINMAC_REVISION, ""]):
                env = launcher.configure(self.parse(*options, *extra))
                self.assertEqual(env["SCARLETT_HUD"], mode)
                self.assertEqual(env["WINMAC_METAL_FPS_OVERLAY"], "0" if mode == "off" else "1")

    def test_wrong_renderer_revision_rejected(self):
        args = self.parse("--game", self.game, "--source", self.source)
        with patch.object(launcher.subprocess, "check_output", return_value=launcher.UPSTREAM):
            with self.assertRaisesRegex(ValueError, launcher.WINMAC_REVISION[:12]):
                launcher.configure(args)

    def test_player_without_source_extension(self):
        flags = ["--game", self.game, "--source", self.source]
        with patch.object(launcher, "__file__", str(self.root / "scarlettmac.py")):
            for option in ("--walk", "--benchmark", "--seconds=60", "--test-controller"):
                with self.subTest(option=option), patch("sys.stderr"), self.assertRaises(SystemExit):
                    self.parse(*flags, option)
            self.assertTrue(self.parse(*flags, "--intro", "--wait-for-memory").intro)
            self.assertTrue(self.parse(*flags, "--prepare-shaders").prepare_shaders)
            self.assertIsNone(self.parse(*flags).session)
            with patch("sys.stderr"), self.assertRaises(SystemExit):
                self.parse(*flags, "--prepare-shaders", "--intro")

    def test_show_saves_prints_only_directory_without_writes(self):
        args = self.parse("--game", self.game, "--source", self.source, "--profile", self.root / "Import")
        launcher.save_paths(args)
        expected = launcher.save_directory(args)
        with patch.object(sys, "argv", ["scarlettmac.py", "--show-saves"]), patch("sys.stdout", new_callable=StringIO) as out:
            self.assertEqual(launcher.main(), 0)
        self.assertEqual(out.getvalue(), str(expected) + "\n")
        self.assertFalse(expected.parent.exists())
        self.assertEqual(expected.parent, launcher.CONFIG.parent / "Saves")
        self.assertNotEqual(expected, launcher.save_directory(self.parse("--game", self.root / "other.exe")))
        self.assertNotEqual(expected, launcher.save_directory(self.parse("--profile", self.root / "Other")))
        self.assertEqual(expected, launcher.save_directory(self.parse("--profile", self.root / "Other/../Import")))

    def test_interactive_play_persists_each_import_without_touching_original(self):
        source = self.root / "Seed"
        source.mkdir()
        (source / "slot").write_text("start")
        opts = ["--game", self.game, "--source", self.source]
        first = self.parse(*opts, "--profile", source, "--intro")
        save = launcher.session_profile(first, self.root / "run1")
        self.assertEqual((save / "slot").read_text(), "start")
        (save / "slot").write_text("progress")
        self.assertEqual((source / "slot").read_text(), "start")
        second = self.parse(*opts, "--profile", source)
        self.assertEqual(launcher.session_profile(second, self.root / "run2"), save)
        self.assertEqual((save / "slot").read_text(), "progress")
        fresh = launcher.session_profile(self.parse(*opts), self.root / "run3")
        self.assertNotEqual(save, fresh)
        self.assertEqual(list(fresh.iterdir()), [])
        source.rename(self.root / "Removed")
        self.assertEqual(launcher.session_profile(second, self.root / "run4"), save)

    def test_save_ignores_partial_copy_and_refuses_symlinks(self):
        seed = self.root / "Seed"
        seed.mkdir()
        opts = ["--source", self.source, "--game", self.game]
        args = self.parse(*opts, "--profile", seed)
        dest = launcher.save_directory(args)
        with patch.object(launcher.shutil, "copytree", side_effect=OSError("interrupted")), self.assertRaises(OSError):
            launcher.session_profile(args, self.root)
        self.assertFalse(dest.exists())
        self.assertEqual(list(dest.parent.iterdir()), [])
        (seed / "escape").symlink_to(self.root)
        with self.assertRaisesRegex(ValueError, "link"):
            launcher.session_profile(args, self.root)
        link = self.root / "Link"
        link.symlink_to(seed)
        with self.assertRaisesRegex(ValueError, "link"):
            self.parse(*opts, "--profile", link)
        dest.symlink_to(seed)
        with self.assertRaisesRegex(ValueError, "link"):
            launcher.session_profile(args, self.root)
        dest.unlink()
        dest.mkdir()
        (dest / "escape").symlink_to(seed)
        with self.assertRaisesRegex(ValueError, "link"):
            launcher.session_profile(args, self.root)

    def test_preparation_and_dev_runs_leave_progress_alone(self):
        seed = self.root / "Seed"
        seed.mkdir()
        (seed / "slot").write_text("seed")
        opts = ["--source", self.source, "--game", self.game, "--profile", seed]
        for mode in ("--walk", "--benchmark", "--seconds=3", "--prepare-shaders"):
            with self.subTest(mode=mode):
                run = self.root / mode
                run.mkdir()
                args = self.parse(*opts, mode)
                dest = launcher.session_profile(args, run)
                self.assertEqual(dest, run / "profile")
                if mode == "--prepare-shaders":
                    self.assertEqual(list(dest.iterdir()), [])
                else:
                    self.assertEqual((dest / "slot").read_text(), "seed")
                    self.assertIsNone(args.session.stop_reason(args.seconds - 1))
                    self.assertIsNotNone(args.session.stop_reason(args.seconds))
                self.assertFalse(launcher.save_directory(args).exists())

    def test_session_output_paths_cannot_write_into_source_or_game(self):
        prefix = self.source / "target/wineprefix-play"
        (prefix / "drive_c").mkdir(parents=True)
        (prefix / "system.reg").touch()
        self.game.parent.mkdir()
        alias = self.root / "alias"
        alias.symlink_to(self.source)
        for folder in (self.source, alias, self.game.parent):
            for option in ("--cache", "--runs"):
                args = self.parse("--game", self.game, "--source", self.source, option, folder)
                with self.subTest(folder=folder, option=option), patch.object(launcher, "require_file"), \
                        patch.object(launcher.subprocess, "check_output", side_effect=[launcher.WINMAC_REVISION, ""]), \
                        self.assertRaisesRegex(ValueError, "outside"):
                    launcher.configure(args)
