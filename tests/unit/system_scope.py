"""Guard the system-wide product boundary; this is not GPU qualification."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class SystemScopeTests(unittest.TestCase):
    def test_local_exporter_is_not_in_production(self):
        for path in (
            "app/ActiveMediaView.swift",
            "framework/Sources/ActiveMedia.swift",
            "framework/Sources/ActiveCapture.swift",
        ):
            self.assertFalse((ROOT / path).exists(), path)
        self.assertNotIn("ActiveMediaView()", (ROOT / "app/GraphicsApp.swift").read_text())
        worker = (ROOT / "daemon/main.swift").read_text()
        self.assertNotIn('"export-video"', worker)
        self.assertNotIn('"compare-video"', worker)

    def test_release_stays_disabled_during_system_integration(self):
        workflow = (ROOT / ".github/workflows/preview.yml").read_text()
        self.assertNotIn("gh release create", workflow)
        self.assertNotIn("active-media-differential-intel", workflow)
        self.assertIn("tests/packaging/macos.sh", workflow)


if __name__ == "__main__":
    unittest.main()
