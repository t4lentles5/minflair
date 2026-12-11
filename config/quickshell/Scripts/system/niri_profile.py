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


def write_state(path, states):
    if states:
        staged_file(path, json.dumps(states), 0o600).replace(path)
    else:
        path.unlink(missing_ok=True)


def rollback(original, wrapper, previous, vrr_before):
    errors = []
    try:
        if previous is not None:
            staged_file(wrapper, previous, 0o600).replace(wrapper)
        message("action", "load-config-file", "--path", str(wrapper if previous is not None else original))
        if previous is None:
            wrapper.unlink(missing_ok=True)
    except (OSError, subprocess.SubprocessError) as error:
        errors.append(getattr(error, "stderr", None) or str(error))
    for name, mode in vrr_before.items():
        try:
            set_vrr(name, mode)
        except (OSError, subprocess.SubprocessError) as error:
            errors.append(getattr(error, "stderr", None) or str(error))
    return errors


def apply_profile(original, wrapper, state_file, mode):
    previous = wrapper.read_text() if wrapper.exists() else None
    saved = json.loads(state_file.read_text()) if state_file.exists() else {}
    if mode == "normal" and previous is None and not saved:
        return

    # Snapshot the live settings before changing the active config path.
    outputs = {
        output["name"]: output
        for output in live_outputs()
        if output["vrr_supported"] and output["logical"]
    } if saved or mode == "game" else {}
    nodes = list(read_nodes(original)) if outputs else []
    was_game = previous is not None and "disable-direct-scanout false" in previous
    vrr_before = {
        name: "on" if was_game and name in saved and output["vrr_enabled"] else initial_vrr(output, nodes)
        for name, output in outputs.items()
        if mode == "game" or name in saved
    }
    if mode == "game":
        states = {**vrr_before, **saved}
        changes = dict.fromkeys(outputs, "on")
    else:
        states = saved
        changes = {name: saved[name] for name in vrr_before}

    pending = None
    try:
        if mode != "normal":
            pending = staged_file(wrapper, profile_config(original, mode), 0o600)
            subprocess.run(
                ["niri", "validate", "-c", str(pending)], capture_output=True, text=True,
                check=True, timeout=10,
            )
        write_state(state_file, states)
        try:
            if pending is not None:
                pending.replace(wrapper)
            message("action", "load-config-file", "--path", str(original if mode == "normal" else wrapper))
            for name, target in changes.items():
                set_vrr(name, target)
            if mode == "normal":
                wrapper.unlink(missing_ok=True)
            if mode != "game":
                # A disconnected display can be restored on a later invocation.
                write_state(state_file, {name: value for name, value in saved.items() if name not in changes})
        except (OSError, subprocess.SubprocessError) as error:
            restore_errors = rollback(original, wrapper, previous, vrr_before)
            if restore_errors:
                detail = getattr(error, "stderr", None) or str(error)
                raise ValueError(f"{detail.strip()} (rollback: {' / '.join(restore_errors)})") from error
            write_state(state_file, saved)
            raise
    finally:
        if pending is not None:
            pending.unlink(missing_ok=True)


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
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(getattr(error, "stderr", None) or error, file=sys.stderr)
        sys.exit(1)
