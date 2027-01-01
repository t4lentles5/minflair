import subprocess
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).resolve().parents[1] / "config/quickshell/Scripts/system/battery_status.sh"


class BatteryStatusTest(unittest.TestCase):
    def test_pen_does_not_override_laptop_battery_without_scope(self):
        with tempfile.TemporaryDirectory() as directory:
            supplies = {
                "AC": dict(type="Mains", online=1),
                "BAT0": dict(type="Battery", capacity=22, status="Charging", present=1),
                "wacom_battery_0": dict(
                    type="Battery", scope="Device", capacity=100, status="Unknown", present=1
                ),
            }
            for name, attributes in supplies.items():
                supply = Path(directory) / name
                supply.mkdir()
                for key, value in attributes.items():
                    (supply / key).write_text(f"{value}\n")

            script = SCRIPT.read_text().replace("/sys/class/power_supply", '"$1"')
            output = subprocess.check_output(["sh", "-c", script, "sh", directory], text=True)
            self.assertEqual(output, "22|Charging|1\n")
