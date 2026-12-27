#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import json
import subprocess

from update_hypr_prefs import PREFS, read_flags

OPTIONS = [
    "decoration:blur:enabled",
    "decoration:blur:popups",
    "decoration:rounding",
    "decoration:active_opacity",
    "decoration:inactive_opacity",
    "decoration:blur:size",
    "decoration:blur:passes",
    "general:gaps_in",
    "general:gaps_out",
    "general:border_size",
    "decoration:shadow:enabled",
    "decoration:shadow:range",
    "decoration:shadow:render_power",
    "animations:enabled",
    "input:sensitivity",
    "input:accel_profile",
    "input:natural_scroll",
    "input:scroll_factor",
    "input:left_handed",
    "input:follow_mouse",
    "cursor:inactive_timeout",
    "cursor:no_warps",
    "input:touchpad:natural_scroll",
    "input:touchpad:tap-to-click",
    "input:touchpad:disable_while_typing",
]


def main():
    res = read_flags(PREFS.read_text()) if PREFS.is_file() else {}
    # Hyprland 0.57 emits one JSON object per getoption in batch mode.
    commands = "; ".join(f"getoption {opt}" for opt in OPTIONS)
    try:
        output = subprocess.check_output(
            ["hyprctl", "--batch", "-j", commands],
            stderr=subprocess.DEVNULL,
            text=True,
        )
    except (OSError, subprocess.CalledProcessError):
        output = ""

    for line in output.splitlines():
        if not line.startswith("{"):
            continue
        try:
            data = json.loads(line)
            opt = data["option"]
            if "int" in data:
                res[opt] = data["int"]
            elif "float" in data:
                res[opt] = data["float"]
            elif "bool" in data:
                res[opt] = data["bool"]
            elif "str" in data:
                res[opt] = data["str"]
            elif "custom" in data:
                res[opt] = data["custom"]
            elif "css" in data:
                parts = str(data["css"]).split()
                if parts:
                    res[opt] = int(parts[0])
        except (KeyError, ValueError, TypeError):
            continue

    print(json.dumps(res))


if __name__ == "__main__":
    main()
