#!/usr/bin/env python3
"""Control the recording started by Minflair in this Niri session."""

import fcntl
import hashlib
import json
import os
import shutil
import signal
import socket
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from tempfile import TemporaryDirectory


def notify(message):
    try:
        subprocess.run(
            [
                "qs",
                "ipc",
                "call",
                "osd",
                "showMessage",
                "Recording",
                message,
                "record-icon",
            ],
            capture_output=True,
            check=False,
            timeout=3,
        )
    except (OSError, subprocess.SubprocessError):
        pass


def request(path, command):
    with socket.socket(socket.AF_UNIX) as client:
        client.settimeout(1)
        try:
            client.connect(str(path))
            client.sendall(command.encode())
            return client.recv(32).decode()
        except (FileNotFoundError, ConnectionRefusedError):
            return "idle"


def run_child(server, process, output=None, first_frame=None):
    stopping = False
    ready_file = first_frame or output
    while process.poll() is None:
        try:
            client, _ = server.accept()
        except TimeoutError:
            continue
        with client:
            try:
                client.settimeout(0.25)
                if client.recv(32) == b"stop" and not stopping:
                    stopping = True
                    # SIGINT lets each recorder finish its Matroska container.
                    process.send_signal(signal.SIGINT if output else signal.SIGTERM)
                if stopping:
                    state = "stopping"
                elif ready_file and ready_file.exists() and ready_file.stat().st_size:
                    state = "recording"
                else:
                    state = "starting"
                client.sendall(state.encode())
            except OSError:
                continue
    return process.returncode, stopping


def recording_command(server, mode, audio, output):
    data_dirs = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    has_gnome_portal = any(
        (Path(directory) / "xdg-desktop-portal/portals/gnome.portal").is_file()
        for directory in data_dirs.split(":") if directory
    )
    if mode == "full" and shutil.which("gpu-screen-recorder") and has_gnome_portal:
        command = [
            "gpu-screen-recorder",
            "-w",
            "portal",
            "-restore-portal-session",
            "no",
            "-write-first-frame-ts",
            "yes",
            "-f",
            "60",
            "-k",
            "h264",
            "-fallback-cpu-encoding",
            "yes",
        ]
        if audio:
            command += ["-a", "default_output"]
        return [*command, "-o", str(output)]

    if mode == "full":
        result = subprocess.run(
            ["niri", "msg", "--json", "focused-output"],
            capture_output=True, text=True, timeout=3, check=True,
        )
        monitor = (json.loads(result.stdout) or {}).get("name")
        if not monitor:
            notify("No focused display")
            return None
        target = ["-o", monitor]
    else:
        with subprocess.Popen(["slurp"], stdout=subprocess.PIPE, text=True) as selector:
            code, stopped = run_child(server, selector)
            region = selector.stdout.read().strip()
        if stopped or code or not region:
            return None
        target = ["-g", region]
    command = [
        "wf-recorder",
        *target,
        "-x",
        "yuv420p",
        "-c",
        "libx264",
        "-f",
        str(output),
    ]
    if audio:
        source = subprocess.run(
            ["pactl", "get-default-sink"], capture_output=True, text=True, timeout=3
        ).stdout.strip()
        if source:
            command.append(f"--audio={source}.monitor")
    return command


def record(server, mode, audio):
    directory = (
        Path(os.environ.get("XDG_VIDEOS_DIR") or Path.home() / "Videos") / "Recordings"
    )
    directory.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".minflair-", dir=directory) as staging:
        output = Path(staging) / "recording.mkv"
        command = recording_command(server, mode, audio, output)
        if command is None:
            return
        # The portal waits for selection, and MKV writes can be buffered after capture starts.
        first_frame = Path(f"{output}.ts") if "-write-first-frame-ts" in command else None
        with subprocess.Popen(command) as recorder:
            code, stopped = run_child(server, recorder, output, first_frame)
        if not output.exists() or not output.stat().st_size:
            if code and not stopped:
                notify("Capture cancelled or unavailable")
            return
        probe = subprocess.run(
            [
                "ffprobe",
                "-v",
                "error",
                "-select_streams",
                "v:0",
                "-read_intervals",
                "%+#1",
                "-show_entries",
                "packet=stream_index",
                "-of",
                "csv=p=0",
                str(output),
            ],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if probe.returncode or not probe.stdout.strip():
            if not stopped:
                notify("Could not save video")
            return
        timestamp = datetime.now().strftime("%Y-%m-%d-%H%M%S-%f")
        output.rename(directory / f"Recording-{timestamp}.mkv")
        notify("Saved")


def main():
    session = hashlib.sha256(os.environ["NIRI_SOCKET"].encode()).hexdigest()[:12]
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    path = runtime / f"minflair-rec-{session}.sock"
    command = sys.argv[1]
    if command in ("status", "stop"):
        print(request(path, command))
        return
    if command not in ("full", "area"):
        raise ValueError("Expected full, area, status, or stop")

    with path.with_suffix(".lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        path.unlink(missing_ok=True)
        try:
            with socket.socket(socket.AF_UNIX) as server:
                server.bind(str(path))
                server.listen()
                server.settimeout(0.25)
                # Let Quickshell release focus before opening either selector.
                time.sleep(0.4)
                record(server, command, "--audio" in sys.argv[2:])
        finally:
            path.unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(f"Niri recording: {error}", file=sys.stderr)
        if sys.argv[1:2] in (["full"], ["area"]):
            notify("Could not record")
        sys.exit(1)
