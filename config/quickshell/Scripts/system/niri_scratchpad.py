#!/usr/bin/env python3
"""Move windows into and out of a named Niri workspace on demand."""

import fcntl
import json
import os
from pathlib import Path
import socket
import sys
import time

NAME = "minflair-scratchpad"


def request(value):
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(3)
        connection.connect(os.environ["NIRI_SOCKET"])
        connection.sendall((json.dumps(value) + "\n").encode())
        with connection.makefile("rb") as stream:
            reply = json.loads(stream.readline())
    if "Err" in reply:
        raise RuntimeError(reply["Err"])
    return reply["Ok"]


def action(kind, **arguments):
    request({"Action": {kind: arguments}})


def workspaces():
    return request("Workspaces")["Workspaces"]


def focused_workspace(entries):
    return next((entry for entry in entries if entry["is_focused"]), None)


def wait_for_other_workspace(current):
    # Workspace snapshots are updated after actions return from the event loop.
    for _ in range(10):
        destination = focused_workspace(workspaces())
        if destination and destination["id"] != current["id"]:
            return destination
        time.sleep(0.025)
    return None


def next_workspace(current):
    action("FocusWorkspacePrevious")
    destination = wait_for_other_workspace(current)
    if destination:
        return destination

    # Niri can delete the last visited workspace if moving the window emptied it.
    candidates = [
        entry for entry in workspaces()
        if entry["output"] == current["output"] and entry["id"] != current["id"]
    ]
    if not candidates:
        return None
    fallback = min(candidates, key=lambda entry: abs(entry["idx"] - current["idx"]))
    action("FocusWorkspace", reference={"Id": fallback["id"]})
    return wait_for_other_workspace(current)


def scratchpad(command):
    entries = workspaces()
    current = focused_workspace(entries)
    stored = next((entry for entry in entries if entry["name"] == NAME), None)
    if not current:
        return
    if command == "hide":
        if not current["active_window_id"] or current["name"] == NAME:
            return
        if not stored:
            candidates = [entry for entry in entries
                          if entry["output"] == current["output"] and not entry["name"]
                          and not entry["active_window_id"]]
            if not candidates:
                return
            stored = max(candidates, key=lambda entry: entry["idx"])
            action("SetWorkspaceName", name=NAME, workspace={"Id": stored["id"]})
        action(
            "MoveWindowToWorkspace", window_id=current["active_window_id"],
            reference={"Id": stored["id"]}, focus=False,
        )
    elif current["name"] == NAME:
        destination = next_workspace(current)
        window_id = current["active_window_id"]
        if command == "restore" and window_id and destination:
            action(
                "MoveWindowToWorkspace", window_id=window_id,
                reference={"Id": destination["id"]}, focus=False,
            )
            action("FocusWindow", id=window_id)
            for _ in range(10):
                scratch = next((entry for entry in workspaces() if entry["id"] == current["id"]), None)
                if not scratch or scratch["active_window_id"] != window_id:
                    break
                time.sleep(0.025)
        stored = next((entry for entry in workspaces() if entry["id"] == current["id"]), None)
        if stored and not stored["active_window_id"] and not stored["is_focused"]:
            action("UnsetWorkspaceName", reference={"Id": stored["id"]})
    elif command == "toggle" and stored and stored["active_window_id"]:
        action("FocusWorkspace", reference={"Id": stored["id"]})


if __name__ == "__main__":
    try:
        lock_path = Path(os.environ["NIRI_SOCKET"]).with_suffix(".minflair-scratchpad.lock")
        with lock_path.open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            scratchpad(sys.argv[1])
    except (OSError, ValueError, RuntimeError) as error:
        print(f"Niri scratchpad: {error}", file=sys.stderr)
        sys.exit(1)
