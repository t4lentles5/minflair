#!/usr/bin/env python3
"""Run the selected package helper in a terminal owned by the current user."""

import errno
import fcntl
import json
import os
import pty
import re
import selectors
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import termios
from pathlib import Path

COLUMNS = 100
ROWS = 26
# Linux _IOW('T', 0x36, int). The PTY master takes the signal as an integer.
TIOCSIG = 0x40045436
PACKAGE = re.compile(
    r"[a-zA-Z0-9@._+][a-zA-Z0-9@._+-]*(?:/[a-zA-Z0-9@._+][a-zA-Z0-9@._+-]*)?"
)


def send(**message):
    print(json.dumps(message), flush=True)


def installed_names():
    result = subprocess.run(["/usr/bin/pacman", "-Qq"], capture_output=True, text=True)
    return set(result.stdout.split()) if result.returncode == 0 else None


def create_screen(pyte):
    class InstallScreen(pyte.HistoryScreen):
        dropped_rows = 0

        def index(self):
            # Keep the UI anchored to the same lines as the bounded history rolls.
            bottom = self.margins.bottom if self.margins else self.lines - 1
            history = self.history.top
            if self.cursor.y == bottom and len(history) == history.maxlen:
                self.dropped_rows += 1
            super().index()

    return InstallScreen(COLUMNS, ROWS, history=200)


def show_output(stream, screen, output):
    stream.feed(output)
    history = [
        "".join(line[col].data for col in range(COLUMNS)).rstrip()
        for line in screen.history.top
    ]
    display = [line.rstrip() for line in screen.display]
    while len(display) > screen.cursor.y + 1 and not display[-1]:
        display.pop()
    row = screen.cursor.y
    cursor_prefix = "".join(
        screen.buffer[row][column].data for column in range(screen.cursor.x)
    )
    if len(display[row]) < len(cursor_prefix):
        display[row] = cursor_prefix
    preceding_lines = history + display[:row]
    before_cursor = "\n".join(preceding_lines + [cursor_prefix])
    # TextArea positions use UTF-16 code units.
    cursor = len(before_cursor.encode("utf-16-le")) // 2
    send(
        output="\n".join(history + display),
        droppedRows=screen.dropped_rows,
        cursor=-1 if screen.cursor.hidden else cursor,
    )


def run_terminal(command, env, pyte, screen=None):
    if screen is None:
        screen = create_screen(pyte)
    stream = pyte.ByteStream(screen)
    pid, terminal = pty.fork()
    if pid == 0:
        try:
            fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLUMNS, 0, 0))
            os.execve(command[0], command, env)
        except OSError as error:
            print(error, file=sys.stderr, flush=True)
            os._exit(1)

    try:
        child = os.pidfd_open(pid)
        try:
            return relay_terminal(pid, child, terminal, stream, screen)
        finally:
            os.close(child)
    finally:
        os.close(terminal)


def relay_terminal(pid, child, terminal, stream, screen):
    pending_input = b""
    with selectors.DefaultSelector() as selector:
        selector.register(terminal, selectors.EVENT_READ)
        selector.register(sys.stdin, selectors.EVENT_READ)
        selector.register(child, selectors.EVENT_READ)
        terminal_ready = True
        while True:
            for key, _ in selector.select():
                if key.fd == child:
                    # A background descendant can keep the PTY open after the
                    # package helper has already returned its result.
                    if terminal_ready:
                        os.set_blocking(terminal, False)
                        output = read_terminal(terminal)
                        if output:
                            show_output(stream, screen, output)
                    return os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])
                if key.fileobj is sys.stdin:
                    chunk = os.read(sys.stdin.fileno(), 4096)
                    if not chunk:
                        selector.unregister(sys.stdin)
                        continue
                    *messages, pending_input = (pending_input + chunk).split(b"\n")
                    for message in messages:
                        try:
                            data = json.loads(message)
                        except ValueError:
                            continue
                        if not terminal_ready:
                            continue
                        try:
                            if data == {"interrupt": True}:
                                fcntl.ioctl(terminal, TIOCSIG, signal.SIGINT)
                                send(status="Interrupt requested…")
                            elif isinstance(data, str):
                                os.write(terminal, data.encode())
                        except OSError as error:
                            send(status=f"Could not send terminal input: {error}")
                else:
                    output = read_terminal(terminal)
                    if output:
                        show_output(stream, screen, output)
                    else:
                        terminal_ready = False
                        selector.unregister(terminal)


def read_terminal(terminal):
    try:
        return os.read(terminal, 65536)
    except OSError as error:
        if error.errno not in (errno.EIO, errno.EAGAIN):
            raise
        return b""


def main():
    helper, action, *packages = sys.argv[1:]
    options = {
        "install": (["-S", "--needed"], "Installation"),
        "remove": (["-Rns"], "Removal"),
        "update": (["-Syu"], "System update"),
    }
    if action not in options:
        send(status="Invalid package operation.")
        return 1
    flags, operation = options[action]
    if (action != "update" and not packages) or any(
        not PACKAGE.fullmatch(name) or (action == "update" and "/" in name)
        for name in packages
    ):
        send(status="Invalid package selection.")
        return 1
    if os.geteuid() == 0 or helper not in ("yay", "paru"):
        send(status="Run the selected AUR helper as your desktop user.")
        return 1
    helper_path = shutil.which(helper)
    if helper_path is None or not Path("/usr/bin/pkexec").is_file():
        send(status=f"{operation} requires {helper} and Polkit (pkexec).")
        return 1
    try:
        import pyte
    except ImportError:
        send(status="The integrated console requires python-pyte.")
        return 1

    runtime_dir = Path(
        os.environ.get("XDG_RUNTIME_DIR") or Path.home() / ".cache" / "quickshell"
    )
    runtime_dir.mkdir(parents=True, exist_ok=True)
    with (runtime_dir / "minflair-package-operation.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            send(
                status="Another Minflair window already has a package operation running."
            )
            return 1
        if Path("/var/lib/pacman/db.lck").exists():
            send(
                status="Pacman already has the package database locked. Finish or cancel that operation first."
            )
            return 1
        return run_operation(
            helper, helper_path, action, flags, operation, packages, pyte
        )


def run_operation(helper, helper_path, action, flags, operation, packages, pyte):
    with tempfile.TemporaryDirectory(prefix="minflair-install-") as directory:
        status = Path(directory) / "authorization"
        env = os.environ.copy()
        env.update(TERM="xterm", MINFLAIR_POLKIT_STATUS=str(status))
        adapter = Path(__file__).resolve().with_name("polkit_pacman.py")
        command = [
            helper_path,
            "--sudo",
            str(adapter),
            "--sudoflags=",
            "--pacman",
            "/usr/bin/pacman",
        ]
        if helper == "paru":
            command.append("--nosudoloop")
        before = installed_names() if action != "update" else None
        if action == "update":
            screen = create_screen(pyte)
            code = run_terminal(
                [str(adapter), "/usr/bin/pacman", *flags], env, pyte, screen
            )
            if code == 0 and packages:
                show_output(
                    pyte.ByteStream(screen),
                    screen,
                    b"\r\nUpdating selected AUR packages...\r\n",
                )
                code = run_terminal(
                    command + ["-S", "--aur", "--needed", *packages], env, pyte, screen
                )
        else:
            code = run_terminal(command + flags + packages, env, pyte)
        authorization = status.read_text() if status.exists() else ""
        if code == 0:
            after = installed_names() if before is not None else None
            if after is not None:
                requested = {name.rsplit("/", 1)[-1] for name in packages}
                changed = after - before if action == "install" else before - after
                send(result="success", changed=len(changed & requested))
            else:
                send(result="success")
        elif authorization == "126":
            send(status="Polkit authentication was cancelled.", result="cancelled")
        elif authorization == "127":
            send(
                status="Polkit authorization failed. Check that the graphical agent is running."
            )
        elif code in (-2, 130):
            send(status=f"{operation} interrupted.", result="cancelled")
        else:
            send(status=f"Package manager exited with status {code}.")
        return 0 if code == 0 else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError) as error:
        send(status=f"Could not run the installation: {error}")
        sys.exit(1)
