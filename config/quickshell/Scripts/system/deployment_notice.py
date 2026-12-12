"""Share the pending deployment notice between the installer and Quickshell."""

import argparse
import fcntl
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from uuid import uuid4


def release_notes(changelog, version):
    try:
        lines = changelog.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeError):
        return []

    notes = []
    in_release = False
    heading = f"## [{version}]"
    for line in lines:
        if line.startswith("## "):
            if in_release:
                break
            in_release = line == heading or line.startswith(heading + " ")
        elif in_release and line.startswith("- "):
            text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", line[2:]).replace("`", "")
            titled = re.fullmatch(r"\*\*(.+?)\*\*[.:]\s+(.+)", text)
            if titled:
                title, description = titled.groups()
                notes.append({"title": title, "description": description.replace("**", "")})
            else:
                notes.append({"description": text.replace("**", "")})
            if len(notes) == 3:
                break
    return notes


def notice_content(kind, version, changelog, *, show_support=False):
    return {
        "kind": kind,
        "version": version or "unknown",
        "notes": release_notes(changelog, version) if kind == "update" else [],
        "showSupport": show_support,
    }


def read_notice(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return None


def write_notice(path, notice):
    temporary = tempfile.NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, delete=False
    )
    temporary_path = Path(temporary.name)
    try:
        with temporary:
            json.dump(notice, temporary)
        temporary_path.replace(path)
    finally:
        temporary_path.unlink(missing_ok=True)


def run_shell_command(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        return None


def start_niri_shell_after_exit():
    # qs kill acknowledges the request before the instance releases its lock.
    for _ in range(20):
        instances = run_shell_command("qs", "list", "--json")
        if not instances or instances.returncode != 0:
            return False
        listing = instances.stdout.strip()
        if listing == "[]" or listing.startswith("No running instances"):
            started = run_shell_command(
                "niri", "msg", "action", "spawn", "--", "qs", "--no-duplicate"
            )
            return bool(started and started.returncode == 0)
        time.sleep(0.1)
    return False


def notify_shell(kind):
    if (
        kind == "update"
        and os.environ.get("NIRI_SOCKET")
        and os.environ.get("WAYLAND_DISPLAY")
    ):
        result = run_shell_command("qs", "ipc", "call", "deploymentNotice", "reload")
        if result and result.returncode == 0 and result.stdout.strip() == "scheduled":
            return

        # Older Minflair shells only have the refresh handler. Restart the
        # default instance once if it confirms that the session is unlocked.
        lock = run_shell_command("qs", "ipc", "call", "lockScreen", "status")
        if lock and lock.returncode == 0 and lock.stdout.strip() == "unlocked":
            stopped = run_shell_command("qs", "kill")
            if stopped and stopped.returncode == 0 and start_niri_shell_after_exit():
                return
        print(
            "Could not reload Quickshell. The update notice will be shown on the next shell start.",
            file=sys.stderr,
        )
        return

    run_shell_command("qs", "ipc", "call", "deploymentNotice", "refresh")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    publish = commands.add_parser("publish")
    publish.add_argument("kind", choices=["install", "update"])
    publish.add_argument("version")
    publish.add_argument("changelog", type=Path)
    publish.add_argument("--backup-dir", type=Path)
    preview = commands.add_parser("preview")
    preview.add_argument("kind", choices=["install", "update"])
    preview.add_argument("repo", type=Path)
    commands.add_parser("pending")
    dismiss = commands.add_parser("dismiss")
    dismiss.add_argument("id")
    args = parser.parse_args()

    if args.action == "preview":
        constants = args.repo / "config/quickshell/Core/Constants.qml"
        match = re.search(
            r'appVersion:\s*"([^"]+)"', constants.read_text(encoding="utf-8")
        )
        version = match.group(1) if match else ""
        notice = notice_content(
            args.kind, version, args.repo / "CHANGELOG.md",
            show_support=args.kind == "install",
        )
        print(json.dumps(notice))
        return

    state_home = os.environ.get("XDG_STATE_HOME")
    state_dir = Path(state_home) if state_home else Path.home() / ".local/state"
    if not state_dir.is_absolute():
        state_dir = Path.home() / ".local/state"
    notice_path = state_dir / "minflair/deployment-notice.json"

    if args.action == "pending":
        print(json.dumps(read_notice(notice_path)))
        return

    notice_path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with notice_path.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args.action == "publish":
            existing_install = args.backup_dir is not None and (
                args.backup_dir / "config/quickshell/Core/Components/AnimatedMinflair.qml"
            ).is_file()
            first_install = (
                args.kind == "install" and not existing_install and not notice_path.exists()
            )
            notice = notice_content(
                args.kind, args.version, args.changelog, show_support=first_install
            )
            notice["id"] = uuid4().hex
            write_notice(notice_path, notice)
        else:
            notice = read_notice(notice_path)
            if notice and notice["id"] == args.id:
                # Keep the deployment recorded while clearing the pending notice.
                write_notice(notice_path, None)

    if args.action == "publish":
        notify_shell(args.kind)


if __name__ == "__main__":
    main()
