from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "runtime-preview" / "direct-metal.py"
SPEC = spec_from_file_location("direct_metal", SCRIPT)
direct_metal = module_from_spec(SPEC)
SPEC.loader.exec_module(direct_metal)


class DirectMetalGuardTests(unittest.TestCase):
    def test_brief_warning_keeps_interactive_play_running(self):
        self.assertIsNone(direct_metal.stop_reason(32, 2, 8.07, 28.74, 0, 2, 10))

    def test_persistent_warning_stops_interactive_play(self):
        reason = direct_metal.stop_reason(32, 2, 8.07, 28.74, 0, 10, 10)
        self.assertIn("memory warning persisted", reason)

    def test_warning_grace_keeps_hard_limits(self):
        for free, pressure, rss, available, bad_samples, expected in (
            (32, 4, 8.07, 28.74, 0, "critical macOS memory pressure"),
            (32, 2, 8.07, 12.4, 0, "startup disk below"),
            (32, 2, 18.1, 28.74, 0, "renderer RSS over"),
            (24, 2, 8.07, 28.74, 2, "two low-memory"),
        ):
            with self.subTest(expected=expected):
                reason = direct_metal.stop_reason(free, pressure, rss, available, bad_samples, 1, 10)
                self.assertIn(expected, reason)
