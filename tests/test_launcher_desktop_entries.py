import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPTS = Path(__file__).resolve().parents[1] / "config/quickshell/Modules/Launcher/scripts"


class LauncherDesktopEntryTests(unittest.TestCase):
    def test_repeated_metadata_and_visibility(self):
        with tempfile.TemporaryDirectory() as root:
            directory = Path(root) / "applications"
            directory.mkdir()
            env = dict(os.environ, HOME=root, XDG_DATA_DIRS=root)

            def scan(script):
                result = subprocess.check_output(
                    [sys.executable, str(SCRIPTS / script)], env=env, text=True
                )
                return [item["name"] for item in json.loads(result)]

            scripts = ("get_apps.py", "get_browsers.py")
            entry = (
                "[Desktop Entry]\nType=Application\nName=Minflair Test Browser\n"
                "Exec=minflair-test-browser %U\nCategories=WebBrowser;\n"
                "StartupWMClass=Browser\nStartupWMClass=TestBrowser\n"
            )
            path = directory / "test.desktop"
            for visibility in ("Hidden=true", "NoDisplay=true", ""):
                path.write_text(entry + visibility + "\n", encoding="utf-8")
                for script in scripts:
                    with self.subTest(script=script, visibility=visibility):
                        expected = 0 if visibility else 1
                        self.assertEqual(scan(script).count("Minflair Test Browser"), expected)

            path.unlink()
            for script in scripts:
                self.assertNotIn("Minflair Test Browser", scan(script))
