import configparser
import os
from pathlib import Path


def application_dirs():
    xdg_dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
    for directory in xdg_dirs.split(":"):
        yield Path(directory) / "applications"

    user_share = Path.home() / ".local" / "share"
    yield user_share / "applications"
    yield user_share / "flatpak/exports/share/applications"
    yield Path("/var/lib/flatpak/exports/share/applications")


def iter_desktop_entries(*, sort_files=False):
    """Yield visible entries in discovery order, keeping action sections available."""
    for directory in application_dirs():
        if not directory.is_dir():
            continue

        files = directory.glob("*.desktop")
        if sort_files:
            files = sorted(files)

        for path in files:
            config = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                config.read(path, encoding="utf-8")
            except (configparser.Error, UnicodeError, OSError):
                continue

            if "Desktop Entry" not in config:
                continue

            entry = config["Desktop Entry"]
            if any(
                entry.get(key, "false").lower() == "true"
                for key in ("NoDisplay", "Hidden")
            ):
                continue

            yield path, entry
