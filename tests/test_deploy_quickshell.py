import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


HELPER = (
    Path(__file__).resolve().parents[1]
    / "config/quickshell/Scripts/system/deploy_quickshell.py"
)


class QuickshellDeploymentTests(unittest.TestCase):
    def test_update_replaces_the_complete_tree_and_keeps_local_files(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            source = root / "source"
            source.mkdir()
            destination = root / "config/quickshell"
            (source / "shell.qml").write_text("old shell", encoding="utf-8")
            command = [sys.executable, HELPER, source, destination]
            subprocess.run(command, check=True)

            entry = destination / "shell.qml"
            (destination / "local.conf").write_text("user settings", encoding="utf-8")
            (source / "shell.qml").write_text("new shell", encoding="utf-8")
            (source / "NewWidget.qml").write_text("new widget", encoding="utf-8")

            with entry.open(encoding="utf-8") as previous:
                subprocess.run(command, check=True)
                self.assertEqual(previous.read(), "old shell")

            self.assertEqual(entry.read_text(encoding="utf-8"), "new shell")
            self.assertEqual((destination / "NewWidget.qml").read_text(), "new widget")
            self.assertEqual((destination / "local.conf").read_text(), "user settings")


if __name__ == "__main__":
    unittest.main()
