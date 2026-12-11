#!/usr/bin/env python3
"""Read the configured Niri shortcuts for the Keybinds Cheat Sheet."""

import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "Scripts/system"))
from niri_kdl import config_nodes, config_path
from parse_keybinds import parse_key

KEY_LABELS = {
    "WheelScrollDown": "Scroll ↓",
    "WheelScrollUp": "Scroll ↑",
    "WheelScrollLeft": "Scroll ←",
    "WheelScrollRight": "Scroll →",
    "Page_Up": "Page Up",
    "Page_Down": "Page Down",
    "Slash": "/",
    "BracketLeft": "[",
    "BracketRight": "]",
}


def describe_action(action, args):
    if action in ("spawn", "spawn-sh"):
        return ("Applications", f"Run {' '.join(args)}")
    description = action.replace("-", " ").capitalize()
    if args:
        description += " " + " ".join(args)
    if "workspace" in action:
        return "Workspaces", description
    if (
        "screenshot" in action
        or "monitor" in action
        or action in ("quit", "switch-layout", "show-hotkey-overlay")
    ):
        return "System", description
    return "Windows", description


def read_keybinds(path):
    bindings = {}
    for _, (name, _, _, children) in config_nodes(path):
        if name != "binds":
            continue
        for shortcut, _, properties, actions in children:
            if not actions:
                continue
            *modifiers, key = shortcut.split("+")
            identity = (tuple(sorted(mod.lower() for mod in modifiers)), key.lower())
            action, args, _, _ = actions[0]
            section, description = describe_action(action, args)
            if args[:4] == ["qs", "ipc", "call", "widgets"]:
                section = "Quickshell"
            elif key.startswith("XF86"):
                section = "System"
            title = properties.get("hotkey-overlay-title")
            if title and title not in ("null", "#null"):
                description = title
            label = KEY_LABELS.get(
                key,
                parse_key(
                    key.lower() if key in ("Left", "Right", "Up", "Down") else key
                ),
            )
            bindings[identity] = section, {
                "keys": [*modifiers, label],
                "desc": description,
            }

    sections = {}
    for section, bind in bindings.values():
        sections.setdefault(section, []).append(bind)
    return [{"section": section, "binds": binds} for section, binds in sections.items()]


if __name__ == "__main__":
    try:
        path = Path(sys.argv[1]).expanduser() if len(sys.argv) > 1 else config_path()
        print(json.dumps(read_keybinds(path)))
    except (OSError, ValueError, IndexError) as error:
        print(f"Could not read Niri keybinds: {error}", file=sys.stderr)
        sys.exit(1)
