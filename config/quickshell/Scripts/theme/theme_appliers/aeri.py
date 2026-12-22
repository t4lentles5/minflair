"""Sync Aeri's live theme with Quickshell."""

import argparse
import json
import os
import re
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile


def update_settings(content, settings):
    # app.ron contains Rust escapes and serialized state. Keep unrelated
    # entries verbatim instead of parsing the entire file as JSON.
    if not content.startswith("{\n") or not content.rstrip().endswith("}"):
        raise ValueError("Unexpected app.ron format")
    for key, value in settings.items():
        pattern = rf'(?m)^([ \t]*"{key}"[ \t]*:[ \t]*)"[^"\n]*"(?=[ \t]*,?[ \t]*$)'
        content, count = re.subn(pattern, rf'\g<1>"{value}"', content)
        if count > 1 or (not count and re.search(rf'(?m)^\s*"{key}"', content)):
            raise ValueError(f"Unexpected entry for {key}")
        if not count:
            content = content.replace("{\n", f'{{\n    "{key}": "{value}",\n', 1)
    return content


def sync(home, colors):
    data = Path(os.environ.get("XDG_DATA_HOME") or Path(home) / ".local/share")
    directory = Path(os.environ.get("YTM_DATA_DIR") or data / "ytm-rs")
    path = directory / "app.ron"
    if not path.is_file():
        return False

    accent = colors["accent"]
    background = colors.get("opaqueBg") or colors["bg"]
    if not all(re.fullmatch(r"#[0-9a-fA-F]{6}", c) for c in (accent, background)):
        raise ValueError("Expected #RRGGBB colors")

    # Aeri polls theme.conf every two seconds in file mode. A manually
    # selected flat background would override the background in this file.
    path = path.resolve()
    original = path.read_text(encoding="utf-8")
    updated = update_settings(original, {"custom_accent": "file", "flat_bg": "0"})

    theme = (directory / "theme.conf").resolve()
    previous = theme.read_text(encoding="utf-8") if theme.exists() else None
    content = previous or ""
    for key, value in (("accent", accent), ("background", background)):
        names = "background|bg" if key == "background" else key
        pattern = rf"""(?im)^[ \t]*["']?(?:{names})["']?[ \t]*[:=].*$"""
        line = f"{key} = {value}"
        content, count = re.subn(pattern, line, content)
        if not count:
            if content and not content.endswith("\n"):
                content += "\n"
            content += line + "\n"

    write_changed(theme, previous, content)
    write_changed(path, original, updated)
    return True


def write_changed(path, original, updated):
    if updated == original:
        return
    with NamedTemporaryFile(
        "w", dir=path.parent, encoding="utf-8", delete=False
    ) as file:
        staged = Path(file.name)
        try:
            file.write(updated)
            file.close()
            current = path.read_text(encoding="utf-8") if path.exists() else None
            if current != original:
                raise OSError(f"Aeri changed {path.name} during sync")
            staged.replace(path)
        finally:
            staged.unlink(missing_ok=True)


def apply(home, colors):
    try:
        sync(home, colors)
    except (OSError, ValueError) as error:
        print(f"Warning: Aeri theme sync failed: {error}", file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("accent", nargs="?")
    parser.add_argument("background", nargs="?")
    args = parser.parse_args()
    home = Path.home()
    try:
        if args.accent is None:
            cache = home / ".cache/quickshell/colorscheme.json"
            colors = json.loads(cache.read_text(encoding="utf-8"))
        elif args.background is None:
            parser.error("Provide both accent and background")
        else:
            colors = {"accent": args.accent, "bg": args.background}
        if not sync(home, colors):
            parser.error("Aeri app.ron not found")
    except (KeyError, OSError, TypeError, ValueError) as error:
        parser.error(str(error))
