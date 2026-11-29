import os
import re
import subprocess
import tempfile
import time
from pathlib import Path

from color_utils import hue_distance, rgb_to_hsl, sanitize_color

# libadwaita ignores gtk-theme and only follows the nine system accent colors.
# Mapping the generated accent to the closest one keeps GTK4/libadwaita apps in
# sync at least approximately while the app is running.
GNOME_ACCENTS = {
    "blue": "#3584e4",
    "teal": "#2190a4",
    "green": "#3a944a",
    "yellow": "#c88800",
    "orange": "#ed5b00",
    "red": "#e62d42",
    "pink": "#d56199",
    "purple": "#9141ac",
    "slate": "#6f8396",
}


def _accent_hue(value):
    return rgb_to_hsl(int(value[1:3], 16), int(value[3:5], 16), int(value[5:7], 16))[0]


GNOME_ACCENT_HUES = {name: _accent_hue(value) for name, value in GNOME_ACCENTS.items()}


def nearest_gnome_accent(color):
    value = sanitize_color(color)
    if len(value) != 7 or not value.startswith("#"):
        return None
    try:
        r = int(value[1:3], 16)
        g = int(value[3:5], 16)
        b = int(value[5:7], 16)
    except ValueError:
        return None

    # Near-grey accents (common with monochrome wallpapers) look wrong as any
    # hue, so use GNOME's neutral accent instead.
    if (max(r, g, b) - min(r, g, b)) / 255.0 < 0.08:
        return "slate"

    hue = rgb_to_hsl(r, g, b)[0]
    return min(
        GNOME_ACCENT_HUES,
        key=lambda name: hue_distance(hue, GNOME_ACCENT_HUES[name]),
    )


def set_gnome_accent(color):
    name = nearest_gnome_accent(color)
    if name is None:
        return

    current = subprocess.run(
        ["gsettings", "get", "org.gnome.desktop.interface", "accent-color"],
        capture_output=True,
        text=True,
    )
    # Older desktops have no accent-color key; skip quietly instead of failing
    # the whole theme application.
    if current.returncode != 0:
        return

    if current.stdout.strip().strip("'") != name:
        subprocess.run(
            ["gsettings", "set", "org.gnome.desktop.interface", "accent-color", name],
            stderr=subprocess.DEVNULL,
        )


def _libadwaita_surfaces(colors):
    """Map a resolved palette onto the named colors libadwaita understands.

    Surfaces and the accent are overridden. Destructive, success and warning are
    deliberately left to libadwaita. The values are returned as (named-color
    value, CSS variable value) pairs so that colors which should follow the live
    accent can reference it instead of freezing a hex value.
    """
    bg = sanitize_color(colors["bg"])
    fg = sanitize_color(colors["fg"])
    accent = sanitize_color(colors["accent"])
    secondary = sanitize_color(colors.get("bgSecondary", bg))
    tertiary = sanitize_color(colors.get("bgTertiary", secondary))
    border = sanitize_color(colors["border"])
    dark = bool(colors.get("is_dark", False))

    shade = "rgba(0, 0, 6, 0.36)" if dark else "rgba(0, 0, 6, 0.12)"
    soft_shade = "rgba(0, 0, 6, 0.25)" if dark else "rgba(0, 0, 6, 0.07)"
    dark_shade = "rgba(0, 0, 12, 0.90)" if dark else "rgba(0, 0, 6, 0.12)"

    def pair(value):
        return (value, value)

    return {
        "accent_color": (accent, None),
        "accent_bg_color": pair(accent),
        "accent_fg_color": pair(bg),
        "window_bg_color": pair(bg),
        "window_fg_color": pair(fg),
        "view_bg_color": pair(tertiary),
        "view_fg_color": pair(fg),
        "headerbar_bg_color": pair(secondary),
        "headerbar_fg_color": pair(fg),
        "headerbar_border_color": pair(border),
        "headerbar_backdrop_color": pair(bg),
        "headerbar_shade_color": pair(shade),
        "headerbar_darker_shade_color": pair(dark_shade),
        "sidebar_bg_color": pair(secondary),
        "sidebar_fg_color": pair(fg),
        "sidebar_backdrop_color": pair(bg),
        "sidebar_shade_color": pair(soft_shade),
        "sidebar_border_color": pair(border),
        "secondary_sidebar_bg_color": pair(tertiary),
        "secondary_sidebar_fg_color": pair(fg),
        "secondary_sidebar_backdrop_color": pair(bg),
        "secondary_sidebar_shade_color": pair(soft_shade),
        "secondary_sidebar_border_color": pair(border),
        "card_bg_color": pair(secondary),
        "card_fg_color": pair(fg),
        "card_shade_color": pair(shade),
        "dialog_bg_color": pair(secondary),
        "dialog_fg_color": pair(fg),
        "popover_bg_color": pair(secondary),
        "popover_fg_color": pair(fg),
        "popover_shade_color": pair(soft_shade),
        "thumbnail_bg_color": pair(secondary),
        "thumbnail_fg_color": pair(fg),
        "shade_color": pair(soft_shade),
        "scrollbar_outline_color": pair(bg),
        "active_toggle_bg_color": ("@accent_bg_color", "var(--accent-bg-color)"),
        "active_toggle_fg_color": ("@accent_fg_color", "var(--accent-fg-color)"),
        "overview_bg_color": pair(bg),
        "overview_fg_color": pair(fg),
    }


def _libadwaita_block(colors, indent=""):
    lines = []
    for name, (named_value, _) in _libadwaita_surfaces(colors).items():
        lines.append(f"{indent}@define-color {name} {named_value};")
    lines.append(f"{indent}:root {{")
    for name, (_, var_value) in _libadwaita_surfaces(colors).items():
        if var_value is not None:
            lines.append(f"{indent}  --{name.replace('_', '-')}: {var_value};")
    lines.append(f"{indent}  --minflair-accent-bg-color: {sanitize_color(colors['accent'])};")
    lines.append(f"{indent}}}")
    return lines


def libadwaita_css(light, dark):
    """Build the user stylesheet that recolors GTK4/libadwaita apps."""
    lines = ["/* Generated by Minflair. Do not edit. */", ""]
    lines.extend(_libadwaita_block(light))
    lines.append("")
    lines.append("@media (prefers-color-scheme: dark) {")
    lines.extend(_libadwaita_block(dark, "  "))
    lines.append("}")
    # Nautilus 51 sets a local grey accent on these views. An inherited
    # :root override alone cannot replace a declaration on the view itself.
    lines.extend([
        "",
        ".nautilus-list-view listview,",
        ".nautilus-grid-view gridview,",
        ".nautilus-network-view listview {",
        "  --accent-bg-color: var(--minflair-accent-bg-color);",
        "  --accent-color: oklab(from var(--accent-bg-color) var(--standalone-color-oklab));",
        "}",
    ])
    lines.append("")
    return "\n".join(lines)


def install_gtk4_css(config_dir, theme_dir, palette):
    config = Path(config_dir) / "gtk-4.0"
    theme = Path(theme_dir).absolute() / "gtk-4.0"
    path = config / "gtk.css"
    material_css = theme / "gtk.css"
    temporary_path = None
    try:
        if path.is_symlink():
            if path.resolve() != material_css.resolve():
                return
        elif path.exists():
            with path.open(errors="ignore") as stylesheet:
                if stylesheet.readline().strip() != "/* Generated by Minflair. Do not edit. */":
                    return

        if material_css.is_file() and material_css.stat().st_size:
            for filename in ("colors.css", "gtk-dark.css"):
                source = theme / filename
                destination = config / filename
                if source.is_file() and not os.path.lexists(destination):
                    destination.symlink_to(source)
            # A traditional Material-Gnome symlink resolves relative imports
            # from the GTK config directory. Preserve any personal colors.css.
            if (config / "colors.css").resolve() == (theme / "colors.css").resolve():
                if path.is_symlink():
                    return
                with tempfile.TemporaryDirectory(dir=config) as directory:
                    link = Path(directory) / "gtk.css"
                    link.symlink_to(material_css)
                    os.replace(link, path)
                return

        with tempfile.NamedTemporaryFile(mode="w", dir=config, delete=False) as stylesheet:
            temporary_path = stylesheet.name
            if material_css.is_file() and material_css.stat().st_size:
                stylesheet.write(f'/* Generated by Minflair. Do not edit. */\n@import url("{material_css.as_uri()}");\n')
            else:
                stylesheet.write(palette)
        os.replace(temporary_path, path)
        temporary_path = None
    except OSError as exc:
        print(f"Could not update GTK4 stylesheet {path}: {exc}")
    finally:
        if temporary_path is not None:
            Path(temporary_path).unlink(missing_ok=True)


def _update_gtk_ini(ini_path, theme_name, is_dark):
    """Ensure settings.ini sets the GTK theme and dark-mode preference."""
    prefer_dark = "1" if is_dark else "0"
    updates = {
        "gtk-theme-name": theme_name,
        "gtk-application-prefer-dark-theme": prefer_dark,
    }
    try:
        if os.path.exists(ini_path):
            with open(ini_path, "r") as f:
                lines = f.read().splitlines(keepends=True)
        else:
            lines = ["[Settings]\n"]

        seen = set()
        new_lines = []
        for line in lines:
            stripped = line.strip()
            matched = False
            for key, value in updates.items():
                if stripped.startswith(f"{key}="):
                    new_lines.append(f"{key}={value}\n")
                    seen.add(key)
                    matched = True
                    break
            if not matched:
                new_lines.append(line)

        missing = [f"{k}={v}\n" for k, v in updates.items() if k not in seen]
        if missing:
            if new_lines and not new_lines[-1].endswith("\n"):
                new_lines[-1] += "\n"
            has_settings = any(l.strip() == "[Settings]" for l in new_lines)
            if not has_settings:
                new_lines.append("[Settings]\n")
            new_lines.extend(missing)

        with open(ini_path, "w") as f:
            f.write("".join(new_lines))
    except OSError:
        pass


def _set_xsettings_theme(config_dir, name):
    path = Path(config_dir) / "xsettingsd" / "xsettingsd.conf"
    try:
        current = path.read_text()
        updated = re.sub(r'^Net/ThemeName[^\n]*', f'Net/ThemeName "{name}"', current, flags=re.M)
        if updated == current:
            return
        path.write_text(updated)
        subprocess.run(["killall", "-HUP", "xsettingsd"], stderr=subprocess.DEVNULL)
    except OSError:
        pass


def apply(home, colors):
    bg = colors["bg"]
    fg = colors["fg"]
    bgSecondary = colors["bgSecondary"]
    bgTertiary = colors.get("bgTertiary", bgSecondary)
    bgAccent = colors.get("bgAccent", colors["accent"])
    bgAccentComplementary = colors.get(
        "bgAccentComplementary", colors["accentComplementary"]
    )
    overlayBase = colors.get("overlayBase", colors["accent"])
    accent = colors["accent"]
    accentComplementary = colors["accentComplementary"]
    muted = colors["muted"]
    border = colors["border"]
    shadow = colors["shadow"]
    is_dark = colors["is_dark"]

    mapping = {
        "primary": accent,
        "on_primary": bg,
        "primary_container": bgAccent,
        "on_primary_container": accent,
        "inverse_primary": bg,
        "primary_fixed": accent,
        "primary_fixed_dim": accent,
        "on_primary_fixed": bg,
        "on_primary_fixed_variant": accent,
        "secondary": fg,
        "on_secondary": bg,
        "secondary_container": bgSecondary,
        "on_secondary_container": fg,
        "secondary_fixed": fg,
        "secondary_fixed_dim": fg,
        "on_secondary_fixed": bg,
        "on_secondary_fixed_variant": fg,
        "tertiary": accentComplementary,
        "on_tertiary": bg,
        "tertiary_container": bgAccentComplementary,
        "on_tertiary_container": accentComplementary,
        "tertiary_fixed": accentComplementary,
        "tertiary_fixed_dim": accentComplementary,
        "on_tertiary_fixed": bg,
        "on_tertiary_fixed_variant": accentComplementary,
        "error": fg,
        "on_error": "#ffffff",
        "error_container": bgSecondary,
        "on_error_container": fg,
        "background": bg,
        "on_background": fg,
        "surface": bg,
        "on_surface": fg,
        "surface_dim": bg,
        "surface_bright": bgSecondary,
        "surface_container_lowest": bg,
        "surface_container_low": bgTertiary,
        "surface_container": bgSecondary,
        "surface_container_high": bgSecondary,
        "surface_container_highest": bgAccent,
        "surface_variant": bgSecondary,
        "on_surface_variant": muted,
        "surface_tint": bg,
        "outline": border,
        "outline_variant": border,
        "inverse_surface": fg,
        "inverse_on_surface": bg,
        "shadow": shadow,
        "scrim": shadow,
        "source_color": accent,
        "accent": accent,
        "accent_complementary": accentComplementary,
        "bg_secondary": bgSecondary,
        "bg_tertiary": bgTertiary,
        "bg_accent": bgAccent,
        "bg_accent_complementary": bgAccentComplementary,
        "overlay_base": overlayBase,
        "muted": muted,
    }

    gtk4_colors = ":root {\n"
    for k, v in mapping.items():
        gtk4_colors += f"  --{k}: {sanitize_color(v)};\n"
    gtk4_colors += "}\n\nselection,\n:selected {\n  background-color: var(--accent);\n  color: var(--background);\n}\n"
    gtk4_colors += "\n.background,\niconview:not(:selected),\n.view:not(:selected) {\n  color: var(--on_surface);\n}\n"

    gtk3_colors = ""
    for k, v in mapping.items():
        gtk3_colors += f"@define-color {k} {sanitize_color(v)};\n"
    gtk3_colors += "\nselection,\n:selected {\n  background-color: @accent;\n  color: @background;\n}\n"
    gtk3_colors += "\n.background,\niconview:not(:selected),\n.view:not(:selected) {\n  color: @on_surface;\n}\n"

    config_dir = os.environ.get("XDG_CONFIG_HOME")
    if not config_dir or not os.path.isabs(config_dir):
        config_dir = os.path.join(home, ".config")
    theme_dir = os.path.join(home, ".themes", "Material-Gnome")
    os.makedirs(os.path.join(theme_dir, "gtk-3.0"), exist_ok=True)
    os.makedirs(os.path.join(theme_dir, "gtk-4.0"), exist_ok=True)
    os.makedirs(os.path.join(config_dir, "gtk-3.0"), exist_ok=True)
    os.makedirs(os.path.join(config_dir, "gtk-4.0"), exist_ok=True)

    palette = libadwaita_css(colors.get("light", colors), colors.get("dark", colors))
    with open(os.path.join(theme_dir, "gtk-4.0", "colors.css"), "w") as f:
        f.write(gtk4_colors)
        f.write(palette)
    with open(os.path.join(theme_dir, "gtk-3.0", "colors.css"), "w") as f:
        f.write(gtk3_colors)

    gtk3_theme_css = os.path.join(theme_dir, "gtk-3.0", "gtk.css")
    gtk3_user_css = os.path.join(config_dir, "gtk-3.0", "gtk.css")
    # GTK loads user CSS once. Let the named GTK3 theme supply the palette so
    # a theme change can reload its CSS in apps that observe desktop settings.
    if (
        os.path.isfile(gtk3_theme_css)
        and os.path.getsize(gtk3_theme_css) > 0
        and os.path.islink(gtk3_user_css)
        and os.path.realpath(gtk3_user_css) == os.path.realpath(gtk3_theme_css)
    ):
        os.unlink(gtk3_user_css)

    install_gtk4_css(config_dir, theme_dir, palette)

    # Keep libadwaita's native accent in sync. Without this, apps that ignore
    # gtk-theme keep showing the previous accent until they are restarted.
    set_gnome_accent(accent)

    gs_val = "prefer-dark" if is_dark else "prefer-light"
    current_scheme = (
        subprocess.run(
            ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"],
            capture_output=True,
            text=True,
        )
        .stdout.strip()
        .strip("'")
    )

    # Changing the scheme makes GTK4 re-evaluate imported stylesheets.
    # Pulse it when only the palette changed so Nautilus can pick up colors.css.
    if current_scheme == gs_val:
        subprocess.run(
            [
                "gsettings", "set", "org.gnome.desktop.interface", "color-scheme",
                "prefer-light" if is_dark else "prefer-dark",
            ],
            stderr=subprocess.DEVNULL,
        )

    # Give GTK/dconf listeners a brief moment to observe Adwaita before
    # restoring Material-Gnome; back-to-back writes are coalesced and ignored.
    subprocess.run(
        ["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", "Adwaita"],
        stderr=subprocess.DEVNULL,
    )
    _set_xsettings_theme(config_dir, "Adwaita")
    time.sleep(0.15)
    subprocess.run(
        ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", gs_val],
        stderr=subprocess.DEVNULL,
    )
    subprocess.run(
        [
            "gsettings",
            "set",
            "org.gnome.desktop.interface",
            "gtk-theme",
            "Material-Gnome",
        ],
        stderr=subprocess.DEVNULL,
    )

    for ini in [
        os.path.join(config_dir, "gtk-3.0", "settings.ini"),
        os.path.join(config_dir, "gtk-4.0", "settings.ini"),
    ]:
        _update_gtk_ini(ini, "Material-Gnome", is_dark)
    _set_xsettings_theme(config_dir, "Material-Gnome")
