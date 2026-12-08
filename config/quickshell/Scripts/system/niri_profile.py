#!/usr/bin/env python3
"""Apply a session-only Niri profile and restore the normal configuration."""

import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys

from niri_settings import config_path, live_outputs, matching_rule, read_nodes, staged_file


def message(*args):
    return subprocess.run(
        ["niri", "msg", *args], capture_output=True, text=True, check=True, timeout=5
    )


def profile_config(original, mode):
    content = f'include {json.dumps(str(original), ensure_ascii=False)}\n'
    content += """animations { off; }
blur { off; }
layout { shadow { off; }; }
"""
    if mode == "game":
        content += """window-rule { geometry-corner-radius 0; clip-to-geometry false; }
debug { disable-direct-scanout false; }
"""
    return content


def initial_vrr(output, nodes):
    for node in nodes:
        if matching_rule([node], output):
            for name, _, properties, _ in node[3]:
                if name == "variable-refresh-rate" and properties.get("on-demand") == "true":
                    return "on-demand"
            break
    return "on" if output["vrr_enabled"] else "off"


def set_vrr(name, mode):
    options = ["--on-demand", "on"] if mode == "on-demand" else [mode]
    message("output", name, "vrr", *options)


def apply_profile(original, wrapper, state_file, mode):
    if mode == "normal" and not wrapper.exists() and not state_file.exists():
        return
    states = json.loads(state_file.read_text()) if state_file.exists() else {}
    outputs = {
        output["name"]: output
        for output in live_outputs()
        if output["vrr_supported"] and output["logical"]
    } if states or mode == "game" else {}

    if mode == "normal":
        message("action", "load-config-file", "--path", str(original))
        wrapper.unlink(missing_ok=True)
    else:
        candidate = staged_file(wrapper, profile_config(original, mode), 0o600)
        try:
            # Switch only after the merged configuration has been validated.
            subprocess.run(["niri", "validate", "-c", str(candidate)], check=True, timeout=10)
            candidate.replace(wrapper)
            message("action", "load-config-file", "--path", str(wrapper))
        finally:
            candidate.unlink(missing_ok=True)

    if mode == "game":
        nodes = list(read_nodes(original))
        for name, output in outputs.items():
            states.setdefault(name, initial_vrr(output, nodes))
        staged_file(state_file, json.dumps(states), 0o600).replace(state_file)
        for name in outputs:
            set_vrr(name, "on")
    else:
        for name in outputs.keys() & states.keys():
            set_vrr(name, states[name])
        state_file.unlink(missing_ok=True)


def main(mode):
    original = config_path().resolve()
    wrapper = Path(os.environ["NIRI_SOCKET"]).with_suffix(".minflair-profile.kdl")
    state_file = wrapper.with_suffix(".json")
    with wrapper.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        apply_profile(original, wrapper, state_file, mode)


if __name__ == "__main__":
    try:
        main(sys.argv[1])
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(getattr(error, "stderr", None) or error, file=sys.stderr)
        sys.exit(1)
