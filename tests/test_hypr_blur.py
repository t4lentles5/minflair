import itertools
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "config/quickshell/Core/Services/scripts"))

import update_hypr_prefs as prefs


class BlurTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.backup = Path(directory.name) / "backup.lua"
        self.destination = Path(directory.name) / "userprefs.lua"
        self.template = (ROOT / "config/hypr/userprefs.lua").read_text()
        self.destination.write_text(self.template)

    def test_fresh_install(self):
        prefs.restore_blur(self.backup, self.destination)
        self.assertEqual(self.destination.read_text(), self.template)
        self.assertRegex(self.template, r"blur = \{\s*enabled = false,\s*size = 4,\s*passes = 2,")

    def test_legacy_quality_and_popup_preferences(self):
        for active in (True, False):
            blur = dict(enabled=active, size=6, passes=4, popups=True)
            previous = prefs.update_lua(self.template, {"decoration": {"blur": blur}})
            self.backup.write_text(previous.replace("gaps_out = 8", "gaps_out = 42"))
            prefs.restore_blur(self.backup, self.destination)
            self.assertEqual(self.destination.read_text(), previous)

    def test_independent_switches_and_custom_profile_survive_update(self):
        for window, shell, popup, custom in itertools.product((False, True), repeat=4):
            flags = dict(window=window, shell=shell, custom=custom)
            blur = dict(enabled=window or shell or popup, popups=popup, size=9, passes=3)
            expected = prefs.update_lua(self.template, {"decoration": {"blur": blur}})
            previous = prefs.write_flags(expected, flags)
            self.backup.write_text(previous)
            prefs.restore_blur(self.backup, self.destination)
            result = self.destination.read_text()
            self.assertEqual(result, previous)
            self.assertEqual(prefs.read_flags(result), flags)
