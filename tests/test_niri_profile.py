import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

REPO_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO_ROOT / "config/quickshell/Scripts/system"))

import niri_profile


class NiriProfileTests(unittest.TestCase):
    def test_partial_vrr_failure_restores_both_outputs_and_the_original_config(self):
        with tempfile.TemporaryDirectory() as directory:
            original = Path(directory) / "config.kdl"
            original.write_text('output "DP-2" { variable-refresh-rate on-demand=true; }\n')
            wrapper = original.with_name("profile.kdl")
            state = original.with_name("profile.json")
            vrr = {"DP-1": "off", "DP-2": "on-demand"}
            config = original
            events = []

            def outputs():
                events.append("snapshot")
                return [
                    {"name": name, "vrr_supported": True, "logical": True, "vrr_enabled": mode == "on"}
                    for name, mode in vrr.items()
                ]

            def load(*args):
                nonlocal config
                events.append(("load", args[-1]))
                config = Path(args[-1])

            def set_vrr(name, mode):
                events.append((name, mode))
                vrr[name] = mode
                if config == wrapper and name == "DP-2":
                    raise subprocess.CalledProcessError(1, "niri", stderr="VRR failed")

            with (
                patch.object(niri_profile, "live_outputs", side_effect=outputs),
                patch.object(niri_profile, "message", side_effect=load),
                patch.object(niri_profile, "set_vrr", side_effect=set_vrr),
                patch.object(niri_profile.subprocess, "run"),
            ):
                with self.assertRaises(subprocess.CalledProcessError):
                    niri_profile.apply_profile(original, wrapper, state, "game")

                self.assertEqual(events[:2], ["snapshot", ("load", str(wrapper))])
                self.assertEqual(config, original)
                self.assertEqual(vrr, {"DP-1": "off", "DP-2": "on-demand"})
                self.assertFalse(wrapper.exists())
                self.assertFalse(state.exists())

                # Succeed on the next attempt, then restore the same modes on exit.
                def succeed(name, mode):
                    vrr[name] = mode

                with patch.object(niri_profile, "set_vrr", side_effect=succeed):
                    niri_profile.apply_profile(original, wrapper, state, "game")
                    self.assertEqual(vrr, {"DP-1": "on", "DP-2": "on"})
                    niri_profile.apply_profile(original, wrapper, state, "normal")
                    self.assertEqual(vrr, {"DP-1": "off", "DP-2": "on-demand"})
                    self.assertEqual(config, original)
