#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import json
import os
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import minflair_components as components
from color_utils import blend_hex, get_brightness, resolve_color, sanitize_color
from theme_appliers import (
    aeri,
    btop,
    gtk,
    hyprland,
    kitty,
    lazygit,
    niri,
    nvim,
    obsidian,
    qt,
    sddm,
    starship,
)

APPLIERS = {
    "kitty": kitty.apply,
    "gtk": gtk.apply,
    "nvim": nvim.apply,
    "hyprland": hyprland.apply,
    "niri": niri.apply,
    "starship": starship.apply,
    "qt": qt.apply,
    "btop": btop.apply,
    "lazygit": lazygit.apply,
    "obsidian": obsidian.apply,
    "aeri": aeri.apply,
    "sddm": sddm.apply,
}


def apply_appliers(home, colors, is_enabled=None):
    """Apply every enabled component's theme.

    A disabled component is skipped entirely, which also skips any reload
    signal or side effect implemented by its applier.
    """
    if is_enabled is None:
        is_enabled = components.enabled
    for component_id, apply in APPLIERS.items():
        if component_id == "hyprland" and os.environ.get("NIRI_SOCKET"):
            continue
        if is_enabled(component_id):
            apply(home, colors)


def build_colors(data):
    """Resolve one scheme (active, dark or light) into concrete colors."""
    bg = sanitize_color(data.get("bg", "#000000"))
    opaqueBg = sanitize_color(data.get("opaqueBg", bg))
    fg = sanitize_color(data.get("fg", "#ffffff"))
    accent = sanitize_color(data.get("accent", "#a77ef5"))
    accentComplementary = sanitize_color(data.get("accentComplementary", "#f57eb6"))
    shadow = sanitize_color(data.get("shadow", "#000000"))

    brightness = get_brightness(bg)
    is_dark = brightness <= 0.5

    # Derive overlayBase and all alpha/blended surfaces
    overlay_fallback = blend_hex(accent, fg, 0.7 if is_dark else 1.0)
    overlayBase = resolve_color(data.get("overlayBase"), bg, fallback=overlay_fallback)

    bgSecondary = resolve_color(
        data.get("bgSecondary"),
        bg,
        fallback=blend_hex(overlayBase, bg, 0.06 if is_dark else 0.10),
    )
    bgTertiary = resolve_color(
        data.get("bgTertiary"),
        bg,
        fallback=blend_hex(overlayBase, bg, 0.02 if is_dark else 0.04),
    )
    bgAccent = resolve_color(
        data.get("bgAccent"),
        bg,
        fallback=blend_hex(accent, bg, 0.15 if is_dark else 0.30),
    )
    bgAccentComplementary = resolve_color(
        data.get("bgAccentComplementary"),
        bg,
        fallback=blend_hex(accentComplementary, bg, 0.15 if is_dark else 0.30),
    )
    muted = resolve_color(data.get("muted"), bg, fallback=blend_hex(fg, bg, 0.40))
    border = resolve_color(
        data.get("border"),
        bg,
        fallback=blend_hex(fg, bg, 0.10 if is_dark else 0.20),
    )

    return {
        "bg": bg,
        "opaqueBg": opaqueBg,
        "fg": fg,
        "overlayBase": overlayBase,
        "bgSecondary": bgSecondary,
        "bgTertiary": bgTertiary,
        "bgAccent": bgAccent,
        "bgAccentComplementary": bgAccentComplementary,
        "muted": muted,
        "border": border,
        "accent": accent,
        "accentComplementary": accentComplementary,
        "shadow": shadow,
        "is_dark": is_dark,
    }


def _read_json(path):
    try:
        with open(path, "r") as f:
            value = json.load(f)
        return value if isinstance(value, dict) else None
    except (OSError, ValueError):
        return None


def main():
    home = os.environ.get("HOME", "")
    cache_dir = os.path.join(home, ".cache", "quickshell")
    cache_file = os.path.join(cache_dir, "colorscheme.json")

    if not os.path.exists(cache_file):
        # The first wallpaper can be ready before a palette has been saved.
        if components.enabled("sddm"):
            sddm.sync_wallpaper(home)
        return

    with open(cache_file, "r") as f:
        data = json.load(f)

    colors = build_colors(data)

    # GTK parses its user stylesheet only once per process, so it needs both
    # variants at the same time to keep light/dark switching working. Old
    # caches without the pair can still use the wallpaper variants, which are
    # written by the generator; otherwise fall back to the active scheme.
    dark_data = data.get("darkScheme")
    light_data = data.get("lightScheme")
    if data.get("generateFromWallpaper"):
        if not isinstance(dark_data, dict):
            dark_data = _read_json(
                os.path.join(cache_dir, "wallpaper_colorscheme_dark.json")
            )
        if not isinstance(light_data, dict):
            light_data = _read_json(
                os.path.join(cache_dir, "wallpaper_colorscheme_light.json")
            )
    colors["dark"] = build_colors(dark_data if isinstance(dark_data, dict) else data)
    colors["light"] = build_colors(light_data if isinstance(light_data, dict) else data)

    try:
        apply_appliers(home, colors)
    except components.ComponentError as exc:
        print(f"error: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
