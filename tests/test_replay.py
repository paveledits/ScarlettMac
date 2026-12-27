import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path

from scarlett_dev import replay_summary


class ReplayTests(unittest.TestCase):
    def measure(self, user=True, walk=True, gpu=25, physical=38, frames=(50, 210, 350), cpu=True):
        with tempfile.TemporaryDirectory() as tmp:
            run = Path(tmp)
            memory = run / "memory.tsv"
            memory.touch()
            start = memory.stat().st_birthtime
            with (run / "game.log").open("w") as log:
                if user:
                    print("XUserAddAsync: the offline local user options=1", file=log)
                if walk:
                    print("input watch: keys [53]", file=log)
                for i, frame in enumerate(frames):
                    t = datetime.fromtimestamp(start + 1 + 5*i, timezone.utc).isoformat()
                    print(f"{t} metal frame summary frame={frame} worst_ms={101+i} skipped={i} "
                          f"gpu_errors={i} gpu_ms={gpu} physical={physical}", file=log)
                    if cpu:
                        print(f"{t} metal cpu breakdown frame={frame} p99_ms={30+i} over_100ms={i}", file=log)
            return replay_summary(run, 0)

    def test_idle_or_unsigned_run_does_not_score(self):
        for args in (dict(user=False), dict(walk=False), dict(gpu=0.4), dict(physical=7)):
            self.assertNotIn("FPS", self.measure(**args))

    def test_uses_window_deltas(self):
        result = self.measure()
        for text in ("Renderer only", "30.00 FPS average", "28.00 FPS lowest", "1/2 windows",
                     "103 ms worst", "32.0 ms highest", "3 frames", "3 pipeline skips", "2 GPU errors"):
            self.assertIn(text, result)

    def test_missing_data(self):
        self.assertIn("counters reset", self.measure(frames=(50, 210, 20)))
        self.assertIn("No complete", self.measure(frames=(1, 2)))
        self.assertNotIn("P99", self.measure(cpu=False))
