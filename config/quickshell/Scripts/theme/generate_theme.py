#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import fcntl
import hashlib
import json
import os
from contextlib import redirect_stdout


def cache_dir():
    return os.path.join(os.path.expanduser("~"), ".cache", "quickshell")


def variants_path(directory):
    return os.path.join(directory, "wallpaper_variants.json")


def load_variant_state(directory):
    try:
        with open(variants_path(directory), "r") as f:
            data = json.load(f)
        if isinstance(data, dict):
            return data
    except Exception:
        pass
    return {}


def write_json(path, data):
    import tempfile

    path = os.fspath(path)
    directory = os.path.dirname(path)
    if directory:
        os.makedirs(directory, exist_ok=True)

    with tempfile.NamedTemporaryFile(
        mode="w", dir=directory or ".", delete=False
    ) as tmp:
        try:
            json.dump(data, tmp, indent=2)
            tmp.close()
            os.replace(tmp.name, path)
        finally:
            if os.path.exists(tmp.name):
                os.unlink(tmp.name)


def select_variant(directory, index):
    """Persist the chosen variant without decoding the wallpaper again."""
    state = load_variant_state(directory)
    variants = state.get("variants") or []
    if not variants:
        raise ValueError("no wallpaper variants available")

    try:
        selected = int(index)
    except (TypeError, ValueError):
        raise ValueError(f"invalid variant index: {index}")

    selected = max(0, min(selected, len(variants) - 1))
    variant = variants[selected]
    if not isinstance(variant, dict) or "dark" not in variant or "light" not in variant:
        raise ValueError("wallpaper variant data is incomplete")

    state["selected"] = selected
    write_json(variants_path(directory), state)
    write_json(
        os.path.join(directory, "wallpaper_colorscheme_dark.json"), variant["dark"]
    )
    write_json(
        os.path.join(directory, "wallpaper_colorscheme_light.json"), variant["light"]
    )
    return selected


def read_palette(path, fingerprint, need_brightness):
    try:
        with open(path) as f:
            data = json.load(f)
    except (OSError, ValueError):
        return None

    if not isinstance(data, dict) or data.get("fingerprint") != fingerprint:
        return None
    variants = data.get("variants")
    if (
        not isinstance(variants, list)
        or not variants
        or not all(
            isinstance(v, dict)
            and isinstance(v.get("dark"), dict)
            and isinstance(v.get("light"), dict)
            for v in variants
        )
    ):
        return None
    # Pre-existing preview caches only contain variants.
    if need_brightness and not isinstance(data.get("isDark"), bool):
        return None
    return data


def wallpaper_palette(image_path, need_brightness=False):
    """Preview and active generation share the same per-wallpaper result."""
    stat = os.stat(image_path)
    fingerprint = [stat.st_mtime_ns, stat.st_size, 1]
    key = hashlib.sha256(os.fsencode(os.path.abspath(image_path))).hexdigest()
    folder = os.path.join(cache_dir(), "palette-previews")
    path = os.path.join(folder, key + ".json")
    cached = read_palette(path, fingerprint, need_brightness)
    if cached:
        return cached

    os.makedirs(folder, exist_ok=True)
    # The selector and theme generator can race on the first highlight.
    with open(path + ".lock", "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        cached = read_palette(path, fingerprint, need_brightness)
        if cached:
            return cached

        import subprocess

        from theme_extractors.image_utils import cached_frame
        from theme_extractors.magick_utils import analyze_image
        from theme_extractors.palette import generate_palettes

        # Pillow can decode frame zero of GIF/WebP directly without writing a JPEG.
        try:
            source = image_path
            if image_path.lower().endswith((".mp4", ".webm")):
                source = cached_frame(image_path)
            brightness, histogram = analyze_image(source)
        except subprocess.SubprocessError as error:
            raise ValueError(f"Cannot extract wallpaper colors: {error}") from error
        variants = generate_palettes(histogram)
        if not variants:
            raise ValueError("Error processing colors.")
        data = {
            "fingerprint": fingerprint,
            "variants": variants,
            "isDark": brightness <= 0.4,
        }
        write_json(path, data)
        return data


def main():
    if len(sys.argv) >= 2 and sys.argv[1] == "--preview":
        if len(sys.argv) != 3:
            sys.exit("Usage: generate_theme.py --preview <image_path>")
        try:
            # Extractors may print diagnostics. Keep stdout exclusively JSON.
            with redirect_stdout(sys.stderr):
                variants = wallpaper_palette(sys.argv[2])["variants"]
            print(json.dumps(variants))
        except (OSError, ValueError) as error:
            print("[]")
            sys.exit(f"Error previewing wallpaper: {error}")
        return

    if len(sys.argv) >= 2 and sys.argv[1] == "--select":
        if len(sys.argv) < 3:
            print("Usage: generate_theme.py --select <index>", file=sys.stderr)
            sys.exit(1)
        try:
            select_variant(cache_dir(), sys.argv[2])
        except Exception as e:
            print(f"Error selecting wallpaper variant: {e}", file=sys.stderr)
            sys.exit(1)
        return

    if len(sys.argv) < 2:
        print("Usage: generate_theme.py <image_path>")
        sys.exit(1)

    image_path = sys.argv[1]
    if not os.path.exists(image_path):
        print(f"Error: image not found: {image_path}")
        sys.exit(1)

    directory = cache_dir()
    active_file = os.path.join(directory, "colorscheme.json")
    try:
        with open(active_file) as f:
            current = json.load(f)
        if not isinstance(current, dict):
            current = {}
    except (OSError, ValueError):
        current = {}

    user_is_dark = current.get("wallpaperIsDark")
    try:
        data = wallpaper_palette(image_path, need_brightness=user_is_dark is None)
    except (OSError, ValueError) as error:
        sys.exit(f"Error: {error}")

    variants = data["variants"]
    if user_is_dark is None:
        user_is_dark = data["isDark"]

    state = load_variant_state(directory)
    selected = 0
    if state.get("source") == image_path:
        try:
            selected = int(state.get("selected", 0))
        except (TypeError, ValueError):
            selected = 0
    selected = max(0, min(selected, len(variants) - 1))

    active_variant = variants[selected]
    generated_dark = active_variant["dark"]
    generated_light = active_variant["light"]

    write_json(
        os.path.join(directory, "wallpaper_colorscheme_dark.json"), generated_dark
    )
    write_json(
        os.path.join(directory, "wallpaper_colorscheme_light.json"), generated_light
    )
    write_json(
        variants_path(directory),
        {"source": image_path, "selected": selected, "variants": variants},
    )

    should_write_active = (
        current.get("generateFromWallpaper", False) if current else True
    )
    if len(sys.argv) >= 3:
        should_write_active = sys.argv[2].lower() in ["true", "1", "yes"]

    active_generated = dict(generated_dark if user_is_dark else generated_light)
    active_generated["wallpaperIsDark"] = user_is_dark

    write_json(os.path.join(directory, "wallpaper_colorscheme.json"), active_generated)

    if should_write_active:
        write_json(active_file, active_generated)
        print("Success: Generated colorscheme.json and wallpaper variants")
    else:
        print("Success: Generated wallpaper variants (active colorscheme preserved)")

    print(
        "COLORS:"
        + json.dumps(
            {
                "dark": generated_dark,
                "light": generated_light,
                "activeIsDark": user_is_dark,
                "selected": selected,
                "variants": variants,
            }
        )
    )


if __name__ == "__main__":
    main()
