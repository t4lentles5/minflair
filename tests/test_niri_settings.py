import json
import shutil
import sys
import tempfile
from collections import deque
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO_ROOT / "config/quickshell/Scripts/system"))

import niri_settings


@unittest.skipUnless(shutil.which("niri"), "Niri is needed to validate generated KDL")
class NiriMigrationTests(unittest.TestCase):
    def test_migrates_legacy_blur_and_keeps_user_rules(self):
        for enabled in (True, False):
            with self.subTest(enabled=enabled), tempfile.TemporaryDirectory() as directory:
                config = Path(directory) / "config.kdl"
                fragment = config.with_name(niri_settings.FRAGMENT)
                base = f'window-rule {{ match app-id="^custom$"; opacity 0.8; }}\ninclude "{fragment.name}"\n'
                config.write_text(base)
                settings = {"blur": enabled, "blurPasses": 4, "opacity": 0.9}
                fragment.write_text(
                    niri_settings.HEADER + json.dumps(settings) + "\n"
                    'layer-rule {\n    match namespace="^quickshell$"\n'
                    f'    background-effect {{\n        blur {str(enabled).lower()}\n    }}\n}}\n'
                )
                niri_settings.save(config, fragment, None)
                migrated = fragment.read_text()
                self.assertIsNone(niri_settings.LEGACY_LAYER_BLUR.search(migrated))
                self.assertTrue(migrated.startswith(niri_settings.HEADER + json.dumps(settings)))
                self.assertEqual(config.read_text(), base)
                niri_settings.save(config, fragment, None)
                self.assertEqual(fragment.read_text(), migrated)


class NiriSettingsTests(unittest.TestCase):
    def test_blur_preference_and_compositor_availability_are_independent(self):
        from niri_kdl import read_nodes, tokenize

        config = "window-rule { background-effect { blur true; }; }\nblur { off; }"
        values = niri_settings.read_settings(list(read_nodes(deque(tokenize(config)))))
        self.assertTrue(values["blur"])
        self.assertFalse(values["blurAvailable"])
