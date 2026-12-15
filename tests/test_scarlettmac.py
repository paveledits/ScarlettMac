import json
import os
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import scarlettmac as launcher


class ScarlettMacTests(unittest.TestCase):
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

    def test_saved_data_only_accepts_paths(self):
        launcher.CONFIG.parent.mkdir()
        for item in ({"walk": True}, {"game": "relative.exe"}, {"seconds": "10"}):
            launcher.CONFIG.write_text(json.dumps(item))
            with self.assertRaises(ValueError):
                self.parse()

    def test_legacy_entry_ignores_saved_v016_paths(self):
        launcher.CONFIG.parent.mkdir()
        launcher.CONFIG.write_text("invalid")
        args = self.parse("--game", self.game, "--source", self.source, "--msc", "converter",
                          "--bridge", "bridge", "--wineprefix", "prefix", legacy=True)
        self.assertEqual(args.revision, launcher.UPSTREAM)
        self.assertIsNone(args.cache)
        self.assertIsNone(args.frame_hz)

    def test_preset_and_timed_walk(self):
        target = self.source / "target"
        (target / "wineprefix-play/drive_c").mkdir(parents=True)
        (target / "wineprefix-play/system.reg").touch()
        options = ["--source", self.source, "--game", self.game, "--cache", self.root]
        for flags in ([], ["--walk"]):
            args = self.parse(*options, *flags)
            with patch.object(launcher, "require_file"), patch.dict(os.environ, {"WINMAC_KEYS": "1:Enter"}), \
                    patch.object(launcher.subprocess, "check_output", side_effect=[launcher.V016, ""]):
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
            else:
                self.assertEqual(env["WINMAC_KEYS"], "")

    def test_hud_selection(self):
        source = self.source
        bridge = source / "target/scarlettmac-metal"
        bridge.mkdir(parents=True)
        marker = bridge / "ScarlettMac.hud"
        marker.write_text("wrong revision")
        options = ["--source", source, "--game", self.game, "--cache", self.root]
        self.assertEqual(self.parse(*options).bridge, source / "target/metal")
        marker.write_text(launcher.V016 + "\n")
        self.assertEqual(self.parse(*options).bridge, bridge)
        prefix = source / "target/wineprefix-play"
        (prefix / "drive_c").mkdir(parents=True)
        (prefix / "system.reg").touch()
        for extra, mode in [([], "compact"), (["--hud", "graph"], "graph"),
                            (["--hud", "off"], "off"), (["--hud", "original"], "original"),
                            (["--bridge", self.root], "original")]:
            with self.subTest(mode=mode), patch.dict(os.environ, {"SCARLETT_HUD": "compact"}), \
                    patch.object(launcher, "require_file"), \
                    patch.object(launcher.subprocess, "check_output", side_effect=[launcher.V016, ""]):
                env = launcher.configure(self.parse(*options, *extra))
                self.assertEqual(env["SCARLETT_HUD"], mode)
                self.assertEqual(env["WINMAC_METAL_FPS_OVERLAY"], "0" if mode == "off" else "1")

    def test_wrong_renderer_revision_rejected(self):
        args = self.parse("--game", self.game, "--source", self.source)
        with patch.object(launcher.subprocess, "check_output", return_value=launcher.UPSTREAM):
            with self.assertRaisesRegex(ValueError, launcher.V016):
                launcher.configure(args)
