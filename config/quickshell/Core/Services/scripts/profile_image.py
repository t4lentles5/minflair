import json
import os
import shutil
import subprocess
import sys
import tempfile
from io import BytesIO
from pathlib import Path
from urllib.parse import unquote, urlsplit

from PIL import Image, ImageOps

MOVIES = (".gif", ".mp4", ".webm")
IMAGES = ["PNG", "JPEG", "WEBP"]


def first_frame(source):
    frame = subprocess.check_output(
        [
            "ffmpeg",
            "-v",
            "error",
            "-nostdin",
            "-protocol_whitelist",
            "file",
            "-format_whitelist",
            "gif,mov,matroska,webm",
            "-i",
            str(source),
            "-map",
            "0:V:0",
            "-frames:v",
            "1",
            "-f",
            "image2pipe",
            "-c:v",
            "png",
            "-",
        ]
    )
    return Image.open(BytesIO(frame))


def open_image(source):
    if source.suffix.lower() in MOVIES:
        return first_frame(source)
    return Image.open(source, formats=IMAGES)


def save_image(source, kind):
    source = Path(source)
    base = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
    folder = base / "quickshell/profile"
    folder.mkdir(parents=True, exist_ok=True)
    poster = folder / f"{kind}.png"
    suffix = source.suffix.lower()
    target = poster.with_suffix(suffix) if suffix in MOVIES else poster
    with tempfile.TemporaryDirectory(dir=folder) as staging:
        staged = Path(staging) / target.name
        if target != poster:
            shutil.copyfile(source, staged)
            staged.chmod(0o600)
        # The login screen always uses the static PNG.
        with open_image(staged if target != poster else source) as image:
            limit = 768 if kind == "avatar" else 2560
            image.thumbnail((limit, limit), Image.Resampling.LANCZOS)
            result = ImageOps.exif_transpose(image).convert("RGBA")
            result.save(Path(staging) / poster.name)
            (Path(staging) / poster.name).chmod(0o600)
        if target != poster:
            staged.replace(target)
        (Path(staging) / poster.name).replace(poster)
    for ext in MOVIES:
        if ext != suffix:
            poster.with_suffix(ext).unlink(missing_ok=True)
    return target.as_uri() + "#" + str(target.stat().st_mtime_ns)


def main(kind):
    if kind not in ("avatar", "banner"):
        raise ValueError("Unknown profile image")
    picker = subprocess.run(
        [
            "zenity",
            "--file-selection",
            f"--title=Choose {kind}",
            "--file-filter=Images and videos | *.gif *.GIF *.mp4 *.MP4 *.webm *.WEBM *.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG *.WEBP",
        ],
        stdout=subprocess.PIPE,
    )
    if picker.returncode == 1:
        return
    picker.check_returncode()
    source = Path(os.fsdecode(picker.stdout.removesuffix(b"\n")))
    with open_image(source) as image:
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
