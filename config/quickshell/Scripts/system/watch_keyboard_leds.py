#!/usr/bin/env python3
"""Report changes to keyboard lock LEDs without grabbing the lock keys."""

import json
import sys
import time
from pathlib import Path


def read_leds(names=("capslock", "numlock")):
    states = {}
    for name in names:
        for path in sorted(Path("/sys/class/leds").glob(f"input*::{name}/brightness")):
            try:
                states[path] = path.read_text().strip() != "0"
            except OSError:
                continue
    return states


def watch_caps_lock():
    previous = None
    while True:
        states = read_leds(("capslock",))
        active = any(states.values())
        if active != previous:
            print(json.dumps({"name": "capslock", "active": active}), flush=True)
            previous = active
        time.sleep(0.2 if states else 2)


def main():
    previous = read_leds()
    while True:
        time.sleep(0.2 if previous else 2)
        current = read_leds()
        changes = {}
        for path, active in current.items():
            if path in previous and previous[path] != active:
                name = path.parent.name.split("::", 1)[1]
                changes[name] = active
        for name, active in changes.items():
            print(json.dumps({"name": name, "active": active}), flush=True)
        previous = current


if __name__ == "__main__":
    if "--caps-only" in sys.argv:
        watch_caps_lock()
    else:
        main()
