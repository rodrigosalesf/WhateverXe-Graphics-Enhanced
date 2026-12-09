import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from compare import measure  # noqa: E402


def reading(area, name, value):
    return {"area": area, "name": name, "value": value}


def capture(version="26.7.3", timing="2.5", failed=False):
    return {"workload": "metal", "failed": failed, "readings": [
        reading("Sistema", "macOS", version),
        reading("Tempo", "GPU P99 (ms)", timing),
    ]}


class ComparisonTest(unittest.TestCase):
    def test_pair(self):
        self.assertEqual(measure(capture(), capture(timing="1.5"))["timing"]["GPU P99 (ms)"]["delta"], -1)

    def test_invalid(self):
        for result in (capture(version="26.7.4"), capture(timing="nan"), capture(timing="-1")):
            with self.assertRaises(ValueError):
                measure(capture(), result)

    def test_failed_probe_has_no_performance_result(self):
        self.assertEqual(measure(capture(), capture(failed=True))["timing"], {})


if __name__ == "__main__":
    unittest.main()
