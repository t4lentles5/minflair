#!/usr/bin/env python3
"""Read Niri configuration and save Minflair overrides after Niri validates them."""

import fcntl
import json
import math
import os
import re
import subprocess
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile
from xml.etree import ElementTree

sys.dont_write_bytecode = True
from niri_kdl import config_nodes, config_path

FRAGMENT = "minflair-settings.kdl"
HEADER = "// Minflair settings "
INCLUDE = f'include "{FRAGMENT}"'
OPTIONS = {
    "gaps": (("layout", "gaps"), 16, 0, 100),
    "border": (("layout", "border", "width"), 4, 0, 20),
    "rounding": (("window-rule", "geometry-corner-radius"), 0, 0, 100),
    "opacity": (("window-rule", "opacity"), 1, 0.2, 1),
    "slowdown": (("animations", "slowdown"), 1, 0.1, 10),
    "repeatDelay": (("input", "keyboard", "repeat-delay"), 600, 0, 2000),
    "repeatRate": (("input", "keyboard", "repeat-rate"), 25, 0, 100),
}


def matching(nodes, path):
    current = list(nodes)
    for name in path:
        current = [child for node in current if node[0] == name for child in node[3]]
    return current


def read_nodes(path, skip=None):
    for source, (name, args, properties, children) in config_nodes(path, skip=skip):
        if source == path and name == "layout":
            # In the main file a border block enables borders by default.
            children = [
                (
                    (child, args, props, [("on", [], {}, []), *nested])
                    if child == "border"
                    and not any(entry[0] in ("on", "off") for entry in nested)
                    else (child, args, props, nested)
                )
                for child, args, props, nested in children
            ]
        yield name, args, properties, children


def xkb_options(nodes):
    blocks = [
        children
        for name, _, _, children in matching(nodes, ("input", "keyboard"))
        if name == "xkb"
    ]
    return {name: args[0] for name, args, _, _ in blocks[-1] if args} if blocks else {}


def touchpad_disabled(nodes):
    blocks = [
        children
        for name, _, _, children in matching(nodes, ("input",))
        if name == "touchpad"
    ]
    return bool(blocks) and any(name == "off" for name, _, _, _ in blocks[-1])


def arguments(nodes, path):
    parents = matching(nodes, path[:-1])
    return [args for name, args, _, _ in parents if name == path[-1] and args]


def flag(nodes, path, fallback):
    for name, _, _, _ in matching(nodes, path):
        if name in ("on", "off"):
            fallback = name == "on"
    return fallback


def read_settings(nodes):
    # Only unqualified window rules provide the global values shown here.
    global_nodes = [
        node
        for node in nodes
        if node[0] != "window-rule"
        or not any(child[0] in ("match", "exclude") for child in node[3])
    ]
    values = {}
    for key, (path, default, _, _) in OPTIONS.items():
        args = arguments(global_nodes, path)
        values[key] = float(args[-1][0].replace("_", "")) if args else default
    xkb = xkb_options(nodes)
    values["layouts"] = xkb.get("layout", "")
    values["customKeymap"] = bool(xkb.get("file"))
    values["animations"] = flag(nodes, ("animations",), True)
    values["shadow"] = flag(nodes, ("layout", "shadow"), False)
    values["borderEnabled"] = flag(nodes, ("layout", "border"), False)
    return values


def live_outputs():
    result = subprocess.run(
        ["niri", "msg", "--json", "outputs"], capture_output=True, text=True, timeout=3
    )
    if result.returncode:
        raise ValueError("Could not read the connected displays from Niri.")
    return list(json.loads(result.stdout).values())


def matching_rule(nodes, output):
    identifiers = {output["name"].casefold()}
    identifiers.add(
        " ".join(
            output.get(key) or "Unknown" for key in ("make", "model", "serial")
        ).casefold()
    )
    return any(
        args and args[0].casefold() in identifiers
        for name, args, _, _ in nodes
        if name == "output"
    )


def describe(path, fragment):
    values = read_settings(list(read_nodes(path)))
    custom_nodes = list(read_nodes(path, skip=fragment))
    try:
        values["outputs"] = [
            dict(output, customRule=matching_rule(custom_nodes, output))
            for output in live_outputs()
        ]
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        values["outputs"] = []
        values["displayError"] = str(error)
    return values


def number(value, minimum, maximum):
    if (
        isinstance(value, bool)
        or not isinstance(value, (int, float))
        or not math.isfinite(value)
    ):
        raise ValueError("Enter a valid number.")
    if not minimum <= value <= maximum:
        raise ValueError(f"Enter a number from {minimum} to {maximum}.")
    return value


def update_override(settings, request, custom_nodes):
    key, value = request["key"], request["value"]
    if key == "touchpad":
        if value not in ("on", "off", "toggle"):
            raise ValueError("Expected touchpad on, off, or toggle.")
        disabled = touchpad_disabled(custom_nodes) or settings.get(
            "touchpadDisabled", False
        )
        if value == "off" or (value == "toggle" and not disabled):
            settings["touchpadDisabled"] = True
        else:
            settings.pop("touchpadDisabled", None)
        return
    if key in OPTIONS:
        _, _, minimum, maximum = OPTIONS[key]
        value = number(value, minimum, maximum)
        if key in ("repeatDelay", "repeatRate"):
            value = int(value)
        elif key == "border":
            settings["borderEnabled"] = value > 0
    elif key in ("animations", "shadow", "borderEnabled"):
        if not isinstance(value, bool):
            raise ValueError("Expected an on/off value.")
        if key == "borderEnabled" and value:
            width = settings.get("border", read_settings(custom_nodes)["border"])
            if width == 0:
                settings["border"] = 4
    elif key == "layouts":
        if read_settings(custom_nodes)["customKeymap"]:
            raise ValueError("This session uses an XKB keymap file.")
        if not isinstance(value, str) or not re.fullmatch(
            r"[a-zA-Z0-9_-]+(?:,[a-zA-Z0-9_-]+)*", value
        ):
            raise ValueError(
                "Enter comma-separated XKB layout codes, such as us,latam."
            )
        # Validate layout codes with the installed XKB rules before saving.
        rules = ElementTree.parse("/usr/share/X11/xkb/rules/evdev.xml")
        layouts = {
            node.text for node in rules.findall("./layoutList/layout/configItem/name")
        }
        if any(code not in layouts for code in value.split(",")):
            raise ValueError("One or more XKB layout codes are unknown.")
    elif key in ("mode", "scale", "position"):
        name = request["output"]
        output = next(
            (entry for entry in live_outputs() if entry["name"] == name), None
        )
        if not output or not output["logical"] or matching_rule(custom_nodes, output):
            raise ValueError(
                "This display is disconnected, disabled, or configured in your Niri files."
            )
        if key == "mode":
            modes = {
                f"{mode['width']}x{mode['height']}@{mode['refresh_rate'] / 1000:.3f}"
                for mode in output["modes"]
            }
            if value not in modes:
                raise ValueError("Select an advertised display mode.")
        elif key == "scale":
            value = number(value, 0.5, 10)
        else:
            if not isinstance(value, list) or len(value) != 2:
                raise ValueError("Enter X and Y positions in logical pixels.")
            value = [int(number(coordinate, -32768, 32767)) for coordinate in value]
        settings.setdefault("outputs", {}).setdefault(name, {})[key] = value
        return
    else:
        raise ValueError("Unknown Niri setting.")
    settings[key] = value


def render(settings, custom_nodes):
    tree = {}

    def put(path, line):
        section = tree
        for name in path[:-1]:
            section = section.setdefault(name, {})
        section[path[-1]] = line

    for key, (path, _, _, _) in OPTIONS.items():
        if key in settings:
            put(path, f"{path[-1]} {settings[key]:g}")
    for key, path in (
        ("animations", ("animations",)),
        ("shadow", ("layout", "shadow")),
        ("borderEnabled", ("layout", "border")),
    ):
        if key in settings:
            put((*path, "visibility"), "on" if settings[key] else "off")
    xkb = xkb_options(custom_nodes)
    if "layouts" in settings and not xkb.get("file"):
        old_variants = dict(
            zip(xkb.get("layout", "").split(","), xkb.get("variant", "").split(","))
        )
        new_layouts = settings["layouts"]
        xkb["layout"] = new_layouts
        if "variant" in xkb:
            xkb["variant"] = ",".join(
                old_variants.get(code, "") for code in new_layouts.split(",")
            )
        for key in ("layout", "variant", "options", "model", "rules"):
            if key in xkb:
                put(
                    ("input", "keyboard", "xkb", key),
                    f"{key} {json.dumps(xkb[key], ensure_ascii=False)}",
                )
    if "rounding" in settings:
        clip = "true" if settings["rounding"] > 0 else "false"
        put(("window-rule", "clip-to-geometry"), f"clip-to-geometry {clip}")
    if settings.get("touchpadDisabled"):
        # Niri replaces touchpad blocks as a unit. Removing this override
        # restores the user's original block when the touchpad is enabled.
        put(("input", "touchpad", "off"), "off")
    for name, output in settings.get("outputs", {}).items():
        section = "output " + json.dumps(name, ensure_ascii=False)
        if "mode" in output:
            put((section, "mode"), f'mode {json.dumps(output["mode"])}')
        if "scale" in output:
            put((section, "scale"), f'scale {output["scale"]:g}')
        if "position" in output:
            x, y = output["position"]
            put((section, "position"), f"position x={x} y={y}")

    def lines(section, indent=""):
        for name, entry in section.items():
            if isinstance(entry, dict):
                yield f"{indent}{name} {{"
                yield from lines(entry, indent + "    ")
                yield f"{indent}}}"
            else:
                yield indent + entry

    return HEADER + json.dumps(settings) + "\n" + "\n".join(lines(tree)) + "\n"


def staged_file(path, content, mode):
    with NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, suffix=".kdl", delete=False
    ) as staged:
        os.fchmod(staged.fileno(), mode)
        staged.write(content)
    return Path(staged.name)


def save(path, fragment, request):
    if not os.access(path, os.W_OK) or not os.access(path.parent, os.W_OK):
        raise ValueError("Open a writable Niri configuration before saving.")
    with (path.parent / ".minflair-settings.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        original = path.read_text(encoding="utf-8")
        previous = fragment.read_text(encoding="utf-8") if fragment.exists() else None
        if previous is not None and not previous.startswith(HEADER):
            raise ValueError(
                f"{FRAGMENT} already exists and is not managed by Minflair."
            )
        settings = (
            json.loads(previous.splitlines()[0][len(HEADER) :]) if previous else {}
        )
        custom_nodes = list(read_nodes(path, skip=fragment))
        original_settings = settings.copy()
        update_override(settings, request, custom_nodes)
        if request["key"] == "touchpad" and settings == original_settings:
            return
        mode = path.stat().st_mode & 0o777
        fragment_content = render(settings, custom_nodes)
        if fragment_content == previous:
            return
        new_fragment = staged_file(path, fragment_content, 0o600)
        new_config = None
        try:
            # Keep staged files alongside the originals so relative includes resolve.
            include_lines = re.compile(r"(?m)^[ \t]*" + re.escape(INCLUDE) + r"[ \t]*$")
            installed = bool(include_lines.search(original))
            candidate_include = f'include "{new_fragment.name}"'
            candidate = (
                include_lines.sub(candidate_include, original)
                if installed
                else original + "\n\n" + candidate_include + "\n"
            )
            new_config = staged_file(path, candidate, mode)
            result = subprocess.run(
                ["niri", "validate", "-c", str(new_config)],
                capture_output=True,
                text=True,
                timeout=10,
            )
            if result.returncode:
                raise ValueError(
                    result.stderr.strip() or "Niri rejected the new settings."
                )
            if path.read_text(encoding="utf-8") != original:
                raise ValueError("Niri configuration changed while saving. Try again.")
            current_fragment = (
                fragment.read_text(encoding="utf-8") if fragment.exists() else None
            )
            if current_fragment != previous:
                raise ValueError(
                    "The Minflair settings file changed while saving. Try again."
                )
            if not installed:
                new_config.write_text(
                    original + "\n\n" + INCLUDE + "\n", encoding="utf-8"
                )
            new_fragment.replace(fragment)
            if not installed:
                new_config.replace(path)
        finally:
            new_fragment.unlink(missing_ok=True)
            if new_config is not None:
                new_config.unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        path = config_path().resolve()
        fragment = path.with_name(FRAGMENT)
        if sys.argv[1:2] == ["--touchpad"]:
            save(path, fragment, {"key": "touchpad", "value": sys.argv[2]})
            print(
                "Disabled" if touchpad_disabled(list(read_nodes(path))) else "Enabled"
            )
        else:
            request = json.loads(sys.argv[1]) if len(sys.argv) > 1 else None
            if request is not None:
                save(path, fragment, request)
            if request is None or request["key"] in ("mode", "scale", "position"):
                values = describe(path, fragment)
            else:
                values = read_settings(list(read_nodes(path)))
            print(json.dumps(values))
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        IndexError,
        subprocess.TimeoutExpired,
    ) as error:
        if sys.argv[1:2] == ["--touchpad"]:
            print(error, file=sys.stderr)
            sys.exit(1)
        print(json.dumps({"error": str(error)}))
