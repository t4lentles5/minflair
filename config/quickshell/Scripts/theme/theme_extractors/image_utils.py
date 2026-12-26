import hashlib
import os
import subprocess
import sys
import tempfile
from pathlib import Path


def cached_frame(image_path):
    source = Path(image_path).absolute()
    folder = Path.home() / ".cache/quickshell/frames"
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / (hashlib.sha256(os.fsencode(source)).hexdigest() + ".jpg")
    if target.exists() and target.stat().st_mtime_ns >= source.stat().st_mtime_ns:
        return str(target)

    # The selector, SDDM and the palette extractor may request the same frame.
    with tempfile.NamedTemporaryFile(dir=folder, suffix=".jpg", delete=False) as temp:
        try:
            if source.suffix.lower() in (".gif", ".webp"):
                from PIL import Image

                with Image.open(source) as image:
                    rgba = image.convert("RGBA")
                    frame = Image.new("RGB", image.size)
                    frame.paste(rgba, mask=rgba.getchannel("A"))
                    frame.save(temp.name, quality=90)
            else:
                subprocess.run(
                    [
                        "ffmpeg",
                        "-nostdin",
                        "-loglevel",
                        "error",
                        "-y",
                        "-i",
                        str(source),
                        "-frames:v",
                        "1",
                        "-q:v",
                        "3",
                        temp.name,
                    ],
                    check=True,
                    timeout=20,
                )
            if not os.path.getsize(temp.name):
                raise ValueError("Video contains no frames")
            os.replace(temp.name, target)
        finally:
            Path(temp.name).unlink(missing_ok=True)
    return str(target)


def prepare_image(image_path):
    if Path(image_path).suffix.lower() in (".gif", ".webp", ".mp4", ".webm"):
        frame = cached_frame(image_path)
        return frame, frame
    return image_path, image_path


if __name__ == "__main__":
    print(cached_frame(sys.argv[1]))
