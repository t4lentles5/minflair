import json
import shutil
import sys
import tempfile
import unittest
from collections import deque
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO_ROOT / "config/quickshell/Scripts/system"))

import niri_settings
from niri_kdl import read_nodes, tokenize


@unittest.skipUnless(shutil.which("niri"), "Niri is needed to validate generated KDL")
class NiriMigrationTests(unittest.TestCase):
    def test_can_return_window_opacity_to_one_hundred_percent(self):
        with tempfile.TemporaryDirectory() as directory:
            config = Path(directory) / "config.kdl"
            fragment = config.with_name(niri_settings.FRAGMENT)
            config.write_text(f'include optional=true "{fragment.name}"\n')

            for opacity in (0.95, 1):
                niri_settings.save(config, fragment, {"key": "opacity", "value": opacity})
                effective = niri_settings.read_settings(list(niri_settings.read_nodes(config)))
                self.assertEqual(effective["opacity"], opacity)

            self.assertIn("opacity 1.0\n", fragment.read_text())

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
                layers = [node for node in niri_settings.read_nodes(fragment) if node[0] == "layer-rule"]
                self.assertEqual(
                    niri_settings.arguments(layers, ("layer-rule", "background-effect", "blur")),
                    [] if enabled else [["false"]],
                )
                self.assertEqual(
                    niri_settings.arguments(layers, ("layer-rule", "background-effect", "xray")),
                    [["false"]],
                )
                self.assertTrue(migrated.startswith(niri_settings.HEADER + json.dumps(settings)))
                self.assertEqual(config.read_text(), base)
                niri_settings.save(config, fragment, None)
                self.assertEqual(fragment.read_text(), migrated)


class NiriSettingsTests(unittest.TestCase):
    def test_renders_full_opacity_as_a_float(self):
        self.assertIn("opacity 1.0\n", niri_settings.render({"opacity": 1}, []))

    def test_blur_preference_and_compositor_availability_are_independent(self):
        config = "window-rule { background-effect { blur true; }; }\nblur { off; }"
        values = niri_settings.read_settings(list(read_nodes(deque(tokenize(config)))))
        self.assertTrue(values["blur"])
        self.assertFalse(values["blurAvailable"])

    def test_numbers_and_independent_corner_radii(self):
        config = """layout {
            gaps 0x10
            struts { top -0o4; }
        }
        input { mouse { scroll-factor 1.2_5; }; }
        window-rule { geometry-corner-radius 0b1000 12 16 20; }
        """
        nodes = list(read_nodes(deque(tokenize(config))))
        values = niri_settings.read_settings(nodes)
        self.assertEqual(values["gaps"], 16)
        self.assertEqual(values["outerGap"], 12)
        self.assertEqual(values["mouseScrollFactor"], 1.25)
        self.assertTrue(values["customRounding"])
        self.assertNotIn("geometry-corner-radius", niri_settings.render({"gaps": 12}, nodes))

    def test_general_window_settings_preserve_specific_exceptions(self):
        config = """
        window-rule {
            match app-id="^steam$" title="^Friends List"
            exclude is-floating=false
            geometry-corner-radius 16
            open-floating true
            background-effect { blur false; noise 0.1; }
        }
        """
        custom = list(read_nodes(deque(tokenize(config))))
        content = niri_settings.render({"rounding": 28, "blur": True}, custom)
        rules = [node for node in read_nodes(deque(tokenize(content))) if node[0] == "window-rule"]
        self.assertEqual(len(rules), 2)
        self.assertEqual(
            [entry[0] for entry in rules[1][3]],
            ["match", "exclude", "geometry-corner-radius", "background-effect"],
        )
        self.assertEqual(
            niri_settings.arguments(rules[1:], ("window-rule", "background-effect", "blur")),
            [["false"]],
        )
        self.assertNotIn("noise", content)
