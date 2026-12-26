"""Print a cached MP4 for oversized wallpapers and profile media, or nothing for direct playback."""

import fcntl
import hashlib
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
from pathlib import Path


def dimensions(source):
    if source.suffix.lower() == ".webp":
        # A cache hit only needs the VP8X canvas, not the entire animation.
        with source.open("rb") as stream:
            header = stream.read(30)
        if len(header) == 30 and header[8:16] == b"WEBPVP8X" and header[20] & 2:
            return tuple(
                1 + int.from_bytes(header[i : i + 3], "little") for i in (24, 27)
            )
    elif source.suffix.lower() == ".gif":
        from PIL import Image

        with Image.open(source) as image:
            if image.is_animated and image.info.get("loop") == 0:
                return image.size
    elif source.suffix.lower() in (".mp4", ".webm"):
        data = subprocess.check_output(
            [
                "ffprobe",
                "-v",
                "error",
                "-select_streams",
                "v:0",
                "-show_streams",
                "-of",
                "json",
                source,
            ],
            timeout=10,
        )
        for stream in json.loads(data)["streams"]:
            # Keep HDR, transparency and non-square pixels on the original path.
            if (
                stream.get("color_transfer") in ("smpte2084", "arib-std-b67")
                or stream.get("sample_aspect_ratio", "1:1") != "1:1"
                or stream.get("pix_fmt", "").startswith(("yuva", "rgba", "argb"))
                or any(
                    k.lower() == "alpha_mode" and v == "1"
                    for k, v in stream.get("tags", {}).items()
                )
            ):
                return
            size = stream["width"], stream["height"]
            for side in stream.get("side_data_list", []):
                if side.get("rotation", 0) % 180:
                    return size[::-1]
            return size


def encode(source, width, height, output):
    command = ["ffmpeg", "-nostdin", "-loglevel", "error", "-y"]
    options = [
        "-map",
        "0:v:0",
        "-an",
        "-filter_threads",
        "1",
        "-vf",
        f"scale={width}:{height}:flags=bicubic,setsar=1",
        "-pix_fmt",
        "yuv420p",
        "-fps_mode",
        "passthrough",
        "-enc_time_base",
        "demux",
        "-c:v",
        "libx264",
        "-preset",
        "veryfast",
        "-crf",
        "18",
        "-threads",
        "2",
        output,
    ]
    if source.suffix.lower() in (".mp4", ".webm"):
        subprocess.run(command + ["-threads", "2", "-i", source] + options, check=True)
        return True

    from PIL import Image, ImageSequence

    with Image.open(source) as image:
        image.load()
        delay = image.info.get("duration", 0)
        if delay <= 0 or image.info.get("loop") != 0:
            return False
        command += [
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgba",
            "-s",
            f"{image.width}x{image.height}",
            "-framerate",
            f"1000/{delay}",
            "-i",
            "-",
        ]
        with subprocess.Popen(command + options, stdin=subprocess.PIPE) as encoder:
            for frame in ImageSequence.Iterator(image):
                frame.load()
                rgba = frame if frame.mode == "RGBA" else frame.convert("RGBA")
                if frame.info.get("duration") != delay or rgba.getchannel(
                    "A"
                ).getextrema() != (255, 255):
                    encoder.kill()
                    return False
                encoder.stdin.write(rgba.tobytes())
            encoder.stdin.close()
            return encoder.wait() == 0


def fingerprint(source):
    stat = source.stat()
    return str(source), stat.st_mtime_ns, stat.st_size


def prune(cache):
    # Only remove our indexed files. Keep other monitors' valid resolutions.
    for record in cache.glob("*.json"):
        if not re.fullmatch(r"(?:probe-)?[0-9a-f]{64}", record.stem):
            continue
        try:
            saved = json.loads(record.read_text())
            probe = record.stem.startswith("probe-")
            if probe and isinstance(saved, dict):
                saved = saved.get("source")
            if (
                not isinstance(saved, list)
                or len(saved) != 3
                or not isinstance(saved[0], str)
            ):
                continue
            try:
                if tuple(saved) == fingerprint(Path(saved[0])):
                    continue
            except FileNotFoundError:
                pass
            if not probe:
                record.with_suffix(".mp4").unlink(missing_ok=True)
            record.unlink(missing_ok=True)
        except (OSError, ValueError):
            continue


def save_probe(record, original, size):
    # Publish the result atomically when multiple outputs request the same file.
    with tempfile.TemporaryDirectory(dir=record.parent) as directory:
        temp = Path(directory) / "probe.json"
        temp.write_text(json.dumps({"source": original, "size": size}))
        temp.replace(record)


def cached_dimensions(source, original, record):
    try:
        data = json.loads(record.read_text())
        if isinstance(data, dict) and data.get("source") == list(original):
            size = data["size"]
            if size is None:
                return None
            if isinstance(size, list) and len(size) == 2 and all(
                type(side) is int and side > 0 for side in size
            ):
                return size
    except (OSError, ValueError, KeyError):
        pass

    # Only scan for obsolete revisions on a miss, never on a warm lookup.
    prune(record.parent)
    size = dimensions(source)
    if original != fingerprint(source):
        return None
    save_probe(record, original, size)
    return size


def optimize(source, screen_width, screen_height, profile=False):
    cache = (
        Path(os.getenv("XDG_CACHE_HOME") or Path.home() / ".cache")
        / "quickshell" / ("profile-previews" if profile else "wallpapers")
    )
    cache.mkdir(parents=True, exist_ok=True)
    original = fingerprint(source)
    digest = hashlib.sha256(repr(original).encode()).hexdigest()
    probe = cache / f"probe-{digest}.json"
    size = cached_dimensions(source, original, probe)
    if not size:
        return
    scale = max(screen_width / size[0], screen_height / size[1])
    if not 0 < scale < 1:
        return
    width, height = (max(2, round(side * scale / 2) * 2) for side in size)
    key = (*original, width, height)
    target = cache / (hashlib.sha256(repr(key).encode()).hexdigest() + ".mp4")
    record = target.with_suffix(".json")
    if target.is_file():
        print(target.as_uri() if profile else target)
        if not record.exists():
            try:
                record.write_text(json.dumps(original))
            except OSError:
                pass
        return

    print("encoding", file=sys.stderr, flush=True)
    with (cache / "encode.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if not target.exists():
            with tempfile.TemporaryDirectory(dir=cache) as directory:
                output = Path(directory) / "video.mp4"
                # Unsupported frame timing or transparency needs direct playback
                # at every resolution. Do not retry the conversion on each load.
                if not encode(source, width, height, output):
                    save_probe(probe, original, None)
                    return
                if original != fingerprint(source):
                    return
                record.write_text(json.dumps(original))
                output.replace(target)
        print(target.as_uri() if profile else target)


def stop(*_):
    raise SystemExit(1)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, stop)
    os.nice(10)
    profile = sys.argv[4:] == ["--profile"]
    if profile:
        os.umask(0o077)
    optimize(Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), profile)
