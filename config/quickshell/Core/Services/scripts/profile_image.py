import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from urllib.parse import unquote, urlsplit

from PIL import Image, ImageOps


def save_image(source, kind):
    base = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
    folder = base / "quickshell/profile"
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / f"{kind}.png"
    with Image.open(source, formats=["PNG", "JPEG", "WEBP"]) as image:
        limit = 768 if kind == "avatar" else 2560
        image.thumbnail((limit, limit), Image.Resampling.LANCZOS)
        result = ImageOps.exif_transpose(image).convert("RGBA")
        with tempfile.NamedTemporaryFile(dir=folder, delete=False) as temp:
            try:
                result.save(temp, format="PNG")
                temp.close()
                os.replace(temp.name, target)
            finally:
                Path(temp.name).unlink(missing_ok=True)
    return target.as_uri() + "#" + str(target.stat().st_mtime_ns)


def main(kind):
    if kind not in ("avatar", "banner"):
        raise ValueError("Unknown profile image")
    picker = subprocess.run(
        [
            "zenity",
            "--file-selection",
            f"--title=Choose {kind}",
            "--file-filter=Images | *.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG *.WEBP",
        ],
        stdout=subprocess.PIPE,
    )
    if picker.returncode == 1:
        return
    picker.check_returncode()
    source = Path(os.fsdecode(picker.stdout.removesuffix(b"\n")))
    with Image.open(source, formats=["PNG", "JPEG", "WEBP"]) as image:
        width, height = image.size
        if image.getexif().get(274) in (5, 6, 7, 8):
            width, height = height, width
        print(json.dumps({"uri": source.as_uri(), "ratio": width / height}))


if __name__ == "__main__":
    kind = sys.argv[1]
    if len(sys.argv) == 3:
        source = urlsplit(sys.argv[2])
        if source.scheme != "file" or source.netloc or kind not in ("avatar", "banner"):
            raise ValueError("Invalid profile image")
        print(save_image(unquote(source.path), kind))
    else:
        main(kind)
