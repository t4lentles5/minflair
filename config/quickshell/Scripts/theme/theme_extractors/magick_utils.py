import re
import subprocess


def analyze_image(image_path):
    """Read only frame zero and pass a small RGB sample to ImageMagick."""
    from PIL import Image

    with Image.open(image_path) as image:
        # JPEG can downsample in its decoder. Other formats use Pillow's
        # reducing pass before the final resize and quantization in ImageMagick.
        image.thumbnail((256, 256), Image.Resampling.LANCZOS, reducing_gap=2)
        if image.has_transparency_data:
            rgba = image.convert("RGBA")
            sample = Image.new("RGB", image.size)
            sample.paste(rgba, mask=rgba.getchannel("A"))
        else:
            sample = image.convert("RGB")

    result = subprocess.run(
        [
            "magick",
            "-size",
            f"{sample.width}x{sample.height}",
            "-depth",
            "8",
            "rgb:-",
            "(",
            "+clone",
            "-colorspace",
            "gray",
            "-format",
            "%[fx:mean]\\n",
            "-write",
            "info:",
            "+delete",
            ")",
            "-resize",
            "100x100",
            "-colors",
            "32",
            "-format",
            "%c",
            "histogram:info:",
        ],
        input=sample.tobytes(),
        capture_output=True,
        check=True,
    )
    mean, _, histogram = result.stdout.decode().partition("\n")
    colors = {}
    for line in histogram.splitlines():
        match = re.search(r"(\d+):\s*\(.*?\)\s*(#[0-9a-fA-F]{6})", line)
        if match:
            color = match[2].lower()
            colors[color] = colors.get(color, 0) + int(match[1])
    if not colors:
        raise ValueError("ImageMagick returned no colors.")
    return float(mean), colors
