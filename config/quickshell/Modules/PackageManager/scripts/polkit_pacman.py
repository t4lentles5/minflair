#!/usr/bin/python3
"""Provide the AUR helper's sudo interface for pacman transactions."""

import os
import subprocess
import sys
from pathlib import Path

PACMAN = "/usr/bin/pacman"


def main(arguments):
    # Yay may ask sudo to refresh its cached credentials while building.
    # Each actual pacman invocation below requests its own authorization.
    if arguments and set(arguments) <= {"-v", "--validate", "-n", "--non-interactive"}:
        return 0
    if not arguments or arguments[0] != PACMAN:
        print("The Polkit adapter only accepts /usr/bin/pacman.", file=sys.stderr)
        return 1

    result = subprocess.run(
        [
            "/usr/bin/pkexec",
            "--disable-internal-agent",
            "--keep-cwd",
            PACMAN,
            *arguments[1:],
        ]
    )
    status = os.environ.get("MINFLAIR_POLKIT_STATUS")
    if status and result.returncode in (126, 127):
        Path(status).write_text(str(result.returncode))
    return result.returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
