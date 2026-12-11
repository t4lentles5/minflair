"""Install a complete Quickshell config before its file watcher reloads it."""

import argparse
import ctypes
import os
import subprocess
import tempfile
from pathlib import Path


def exchange_directories(first, second):
    # Linux renameat2() can swap a live directory without leaving a missing path.
    at_fdcwd = -100
    rename_exchange = 2
    rename = ctypes.CDLL(None, use_errno=True).renameat2
    rename.argtypes = [
        ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint
    ]
    if rename(at_fdcwd, os.fsencode(first), at_fdcwd, os.fsencode(second), rename_exchange):
        error = ctypes.get_errno()
        raise OSError(error, os.strerror(error), second)


def deploy(source, destination):
    destination = destination.resolve()
    if source.resolve() == destination:
        return

    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(
        prefix=".minflair-quickshell-", dir=destination.parent
    ) as work:
        staged = Path(work) / "quickshell"
        existing = destination.exists()
        if existing:
            subprocess.run(["cp", "-a", destination, staged], check=True)
        else:
            staged.mkdir()
        subprocess.run(["cp", "-a", f"{source}/.", staged], check=True)

        if not existing:
            staged.rename(destination)
            return

        exchange_directories(staged, destination)
        # The running shell still watches the previous entry point's inode.
        previous_entry = staged / "shell.qml"
        if previous_entry.is_file():
            os.utime(previous_entry, follow_symlinks=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    deploy(args.source, args.destination)


if __name__ == "__main__":
    main()
