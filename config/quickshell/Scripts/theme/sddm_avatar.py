"""Publish only the selected, cropped login thumbnail, never the profile settings."""

import json
import os
import pwd
import sys
import tempfile
from pathlib import Path
from urllib.parse import unquote, urlsplit

from PIL import Image, ImageChops, ImageDraw, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import minflair_components as components


def thumbnail(source, crop):
    with Image.open(source) as image:
        picture = ImageOps.exif_transpose(image).convert("RGBA")
    # Match PositionedImage's normalized overflow and zoom for a square viewport.
    zoom = max(1, min(4, float(crop.get("zoom", 1))))
    side = min(picture.size) / zoom
    x = (picture.width - side) * max(0, min(1, float(crop.get("x", 0.5))))
    y = (picture.height - side) * max(0, min(1, float(crop.get("y", 0.5))))
    result = picture.resize(
        (192, 192), Image.Resampling.LANCZOS, (x, y, x + side, y + side)
    )
    mask = Image.new("L", (768, 768))
    ImageDraw.Draw(mask).ellipse((0, 0, 767, 767), fill=255)
    alpha = ImageChops.multiply(
        result.getchannel("A"), mask.resize(result.size, Image.Resampling.LANCZOS)
    )
    result.putalpha(alpha)
    result.paste((0, 0, 0, 0), mask=alpha.point(lambda a: 255 if not a else 0))
    return result


def sync(home, target):
    settings = home / ".cache/quickshell/settings_prefs.json"
    prefs = json.loads(settings.read_text()) if settings.exists() else {}
    choice = prefs.get("dashboardAvatar", "auto")
    saved = (
        Path(os.getenv("XDG_DATA_HOME") or home / ".local/share")
        / "quickshell/profile/avatar.png"
    )
    uri = urlsplit(choice)
    source = None
    if (
        uri.scheme == "file"
        and not uri.netloc
        and Path(unquote(uri.path))
        in [saved.with_suffix(ext) for ext in (".png", ".gif", ".mp4", ".webm")]
    ):
        source = saved
    elif choice in ("github", "auto"):
        username = prefs.get("githubUsername", "").strip()
        clean = "".join(c for c in username if c.isalnum() or c in "-_")
        if clean:
            source = home / ".cache/quickshell" / f"github_avatar_{clean}.png"
        if choice == "auto" and (not source or not source.is_file()):
            source = home / ".face"
    elif choice == "system":
        source = home / ".face"

    if not components.enabled("sddm") or not source or not source.is_file():
        target.unlink(missing_ok=True)
        return

    result = thumbnail(source, prefs.get("avatarCrop") or {})
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as temp:
        try:
            result.save(temp, format="PNG")
            temp.flush()
            os.fchmod(temp.fileno(), 0o644)
            os.replace(temp.name, target)
        finally:
            Path(temp.name).unlink(missing_ok=True)


if __name__ == "__main__":
    account = pwd.getpwuid(os.getuid()).pw_name
    sync(Path.home(), Path("/var/tmp") / f"minflair-avatar-{account}.png")
