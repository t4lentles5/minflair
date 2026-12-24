"""Return a scaled cliphist image without keeping a copy in the filesystem."""

import base64
import io
import subprocess
import sys
import tempfile

from PIL import Image, ImageOps


def render(item_id, width, height, mode):
    if not item_id.isdecimal() or min(width, height) <= 0:
        return
    with tempfile.TemporaryFile() as data:
        subprocess.run(
            ["cliphist", "decode", item_id], stdout=data, check=True, timeout=10
        )
        data.seek(0)
        with Image.open(data) as image:
            image.draft("RGB", (width, height))
            frame = ImageOps.exif_transpose(image)
            if mode == "crop":
                frame = ImageOps.fit(frame, (width, height), Image.Resampling.LANCZOS)
            else:
                frame.thumbnail((width, height), Image.Resampling.LANCZOS)
            output = io.BytesIO()
            frame.convert("RGBA").save(output, format="PNG", compress_level=1)
            sys.stdout.buffer.write(base64.b64encode(output.getbuffer()))
            sys.stdout.buffer.write(b"\n")


if __name__ == "__main__":
    try:
        render(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4])
    except (
        OSError,
        ValueError,
        Image.DecompressionBombError,
        subprocess.SubprocessError,
    ):
        sys.exit(1)
