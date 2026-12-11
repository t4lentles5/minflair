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
from niri_kdl import config_nodes, config_path, render_node

FRAGMENT = "minflair-settings.kdl"
DISPLAYS = "minflair-displays.kdl"
HEADER = "// Minflair settings "
OPTIONS = {
    "gaps": (("layout", "gaps"), 16, 0, 100),
    "border": (("layout", "border", "width"), 4, 0, 20),
    "rounding": (("window-rule", "geometry-corner-radius"), 0, 0, 100),
    "opacity": (("window-rule", "opacity"), 1, 0.2, 1),
    "slowdown": (("animations", "slowdown"), 1, 0.1, 10),
    "repeatDelay": (("input", "keyboard", "repeat-delay"), 600, 0, 2000),
    "repeatRate": (("input", "keyboard", "repeat-rate"), 25, 0, 100),
    "cursorHideMs": (("cursor", "hide-after-inactive-ms"), 0, 0, 30000),
    "blurPasses": (("blur", "passes"), 3, 1, 10),
    "blurOffset": (("blur", "offset"), 3, 1, 15),
    "shadowSoftness": (("layout", "shadow", "softness"), 30, 0, 100),
    "shadowSpread": (("layout", "shadow", "spread"), 5, 0, 100),
}
DEVICE_OPTIONS = {
    "mouseSensitivity": ("mouse", "accel-speed", 0.0, -1, 1),
    "mouseAcceleration": ("mouse", "accel-profile", "adaptive"),
    "mouseLeftHanded": ("mouse", "left-handed", False),
    "mouseNaturalScroll": ("mouse", "natural-scroll", False),
    "mouseScrollFactor": ("mouse", "scroll-factor", 1.0, 0.1, 10),
    "touchpadTap": ("touchpad", "tap", False),
    "touchpadNaturalScroll": ("touchpad", "natural-scroll", False),
    "touchpadDisableWhileTyping": ("touchpad", "dwt", False),
}
INPUT_FLAGS = {"focusFollowsMouse": "focus-follows-mouse", "cursorWarp": "warp-mouse-to-focus"}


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


def device_nodes(nodes, device):
    blocks = [
        children
        for name, _, _, children in matching(nodes, ("input",))
        if name == device
    ]
    return blocks[-1] if blocks else []


def enabled_node(nodes, name):
    return next(
        (not args or args[0] != "false" for key, args, _, _ in reversed(nodes) if key == name),
        False,
    )


def touchpad_disabled(nodes):
    return enabled_node(device_nodes(nodes, "touchpad"), "off")


def arguments(nodes, path):
    parents = matching(nodes, path[:-1])
    return [args for name, args, _, _ in parents if name == path[-1] and args]


def flag(nodes, path, fallback):
    for name, _, _, _ in matching(nodes, path):
        if name in ("on", "off"):
            fallback = name == "on"
    return fallback


def kdl_number(value):
    literal = value.replace("_", "")
    if literal.lstrip("+-").startswith(("0x", "0o", "0b")):
        return int(literal, 0)
    return float(literal)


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
        values[key] = kdl_number(args[-1][0]) if args else default
    corners = arguments(global_nodes, ("window-rule", "geometry-corner-radius"))
    values["customRounding"] = bool(
        corners and len({kdl_number(radius) for radius in corners[-1]}) > 1
    )
    xkb = xkb_options(nodes)
    values["layouts"] = xkb.get("layout", "")
    values["customKeymap"] = bool(xkb.get("file"))
    values["animations"] = flag(nodes, ("animations",), True)
    values["shadow"] = flag(nodes, ("layout", "shadow"), False)
    values["borderEnabled"] = flag(nodes, ("layout", "border"), False)
    strut = arguments(nodes, ("layout", "struts", "top"))
    values["outerGap"] = max(0, values["gaps"] + (kdl_number(strut[-1][0]) if strut else 0))
    blur = arguments(global_nodes, ("window-rule", "background-effect", "blur"))
    values["blur"] = bool(blur and blur[-1][0] == "true")
    values["blurAvailable"] = flag(nodes, ("blur",), True)
    for key, (device, name, default, *bounds) in DEVICE_OPTIONS.items():
        children = device_nodes(nodes, device)
        if isinstance(default, bool):
            values[key] = enabled_node(children, name)
        else:
            option = next((args for node, args, _, _ in children if node == name), [])
            values[key] = kdl_number(option[0]) if option and bounds else option[0] if option else default
    for key, name in INPUT_FLAGS.items():
        values[key] = enabled_node(matching(nodes, ("input",)), name)
    values["touchpadDisabled"] = touchpad_disabled(nodes)
    return values


def live_outputs():
    result = subprocess.run(
        ["niri", "msg", "--json", "outputs"], capture_output=True, text=True, timeout=3
    )
    if result.returncode:
        raise ValueError("Could not read the connected displays from Niri.")
    return list(json.loads(result.stdout).values())


def output_identifiers(output):
    identifiers = {output["name"].casefold()}
    identifiers.add(
        " ".join(
            output.get(key) or "Unknown" for key in ("make", "model", "serial")
        ).casefold()
    )
    return identifiers


def display_rule(nodes, identifiers):
    return next(
        (node for node in nodes if node[0] == "output" and node[1]
         and node[1][0].casefold() in identifiers),
        None,
    )


def matching_rule(nodes, output):
    return display_rule(nodes, output_identifiers(output))


def describe(path, fragment):
    custom_nodes = list(read_nodes(path, skip=fragment))
    values = settings_values(path, custom_nodes)
    try:
        values["outputs"] = live_outputs()
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        values["outputs"] = []
        values["displayError"] = str(error)
    return values


def settings_values(path, custom_nodes):
    values = read_settings(list(read_nodes(path)))
    for key, name in INPUT_FLAGS.items():
        values[key + "Configured"] = enabled_node(matching(custom_nodes, ("input",)), name)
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
        original = touchpad_disabled(custom_nodes)
        disabled = settings.get("touchpadDisabled", original)
        requested = not disabled if value == "toggle" else value == "off"
        if requested == original:
            settings.pop("touchpadDisabled", None)
        else:
            settings["touchpadDisabled"] = requested
        return
    if key in DEVICE_OPTIONS:
        _, _, default, *bounds = DEVICE_OPTIONS[key]
        if bounds:
            value = number(value, *bounds)
        elif isinstance(default, bool):
            if not isinstance(value, bool):
                raise ValueError("Expected an on/off value.")
        elif value not in ("adaptive", "flat"):
            raise ValueError("Select adaptive or flat acceleration.")
    elif key == "cursorAppearance":
        if not isinstance(value["theme"], str) or not value["theme"]:
            raise ValueError("Select a cursor theme.")
        value = {"theme": value["theme"], "size": int(number(value["size"], 1, 255))}
    elif key == "outerGap":
        value = number(value, 0, 100)
    elif key in OPTIONS:
        _, _, minimum, maximum = OPTIONS[key]
        value = number(value, minimum, maximum)
        if key in ("repeatDelay", "repeatRate", "cursorHideMs", "blurPasses"):
            value = int(value)
        if key == "cursorHideMs" and value == 0:
            settings.pop(key, None)
            return
        elif key == "border":
            settings["borderEnabled"] = value > 0
    elif key in ("animations", "shadow", "borderEnabled", "blur", *INPUT_FLAGS):
        if not isinstance(value, bool):
            raise ValueError("Expected an on/off value.")
        if key in INPUT_FLAGS and not value:
            if enabled_node(matching(custom_nodes, ("input",)), INPUT_FLAGS[key]):
                raise ValueError("Remove this option from your Niri configuration to turn it off.")
            settings.pop(key, None)
            return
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
        if not output or not output["logical"]:
            raise ValueError(
                "This display is disconnected or disabled."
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
        display = settings.setdefault("outputs", {}).setdefault(name, {})
        display["identifiers"] = sorted(output_identifiers(output))
        display[key] = value
        return
    else:
        raise ValueError("Unknown Niri setting.")
    settings[key] = value


def window_exceptions(nodes, overrides):
    """Reapply the affected properties of qualified rules in their original order."""
    for name, args, properties, children in nodes:
        if name != "window-rule":
            continue
        selectors = [node for node in children if node[0] in ("match", "exclude")]
        if not selectors:
            continue
        affected = []
        for node in children:
            key, args_of_child, props, nested = node
            if key not in overrides:
                continue
            if key == "background-effect":
                nested = [entry for entry in nested if entry[0] in overrides[key]]
                if not nested:
                    continue
            affected.append((key, args_of_child, props, nested))
        if affected:
            yield render_node((name, args, properties, selectors + affected))


def render(settings, custom_nodes):
    tree = {}

    def put(path, line):
        section = tree
        for name in path[:-1]:
            section = section.setdefault(name, {})
        section[path[-1]] = line

    for key, (path, _, _, _) in OPTIONS.items():
        if key in settings:
            value = settings[key]
            # Niri requires a floating-point literal for window opacity.
            literal = str(float(value)) if key == "opacity" else f"{value:g}"
            put(path, f"{path[-1]} {literal}")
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
    if "outerGap" in settings:
        gaps = settings.get("gaps", read_settings(custom_nodes)["gaps"])
        offset = settings["outerGap"] - gaps
        for side in ("left", "right", "top", "bottom"):
            put(("layout", "struts", side), f"{side} {offset:g}")
    if "blur" in settings:
        rule = "blur true" if settings["blur"] else "blur false"
        put(("window-rule", "background-effect", "blur"), rule)
        put(("blur", "enabled"), "on" if settings["blur"] else "off")
        put(("layer-rule", "match"), 'match namespace="^quickshell$"')
        put(("layer-rule", "background-effect", "xray"), "xray false")
        if settings["blur"]:
            put(("window-rule", "background-effect", "xray"), "xray false")
        else:
            put(("layer-rule", "background-effect", "blur"), "blur false")
    for device in ("mouse", "touchpad"):
        changes = {}
        for key, (target, name, default, *bounds) in DEVICE_OPTIONS.items():
            if device != target or key not in settings:
                continue
            value = settings[key]
            if isinstance(default, bool):
                changes[name] = name if value else None
            else:
                changes[name] = f"{name} {value:g}" if bounds else f'{name} "{value}"'
        if device == "touchpad" and "touchpadDisabled" in settings:
            changes["off"] = "off" if settings["touchpadDisabled"] else None
        if changes:
            # An input device block replaces the previous block in its entirety.
            tree.setdefault("input", {})[device] = {
                node[0]: render_node(node)
                for node in device_nodes(custom_nodes, device)
                if node[0] not in changes
            }
            for name, line in changes.items():
                if line is not None:
                    put(("input", device, name), line)
    for key, name in INPUT_FLAGS.items():
        if settings.get(key):
            put(("input", name), name)
    if appearance := settings.get("cursorAppearance"):
        put(("cursor", "xcursor-theme"), "xcursor-theme " + json.dumps(appearance["theme"], ensure_ascii=False))
        put(("cursor", "xcursor-size"), f'xcursor-size {appearance["size"]}')
    for name, output in settings.get("outputs", {}).items():
        section = "output " + json.dumps(name, ensure_ascii=False)
        if "identifiers" in output:
            base = display_rule(custom_nodes, output["identifiers"])
            if base:
                overridden = {key for key in ("mode", "scale", "position") if key in output}
                if "mode" in overridden:
                    overridden.add("modeline")
                tree[section] = {
                    node[0]: render_node(node) for node in base[3] if node[0] not in overridden
                }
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

    content = [HEADER + json.dumps(settings), *lines(tree)]
    content.extend(window_exceptions(custom_nodes, tree.get("window-rule", {})))
    return "\n".join(content) + "\n"


def staged_file(path, content, mode):
    with NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, suffix=".kdl", delete=False
    ) as staged:
        os.fchmod(staged.fileno(), mode)
        staged.write(content)
    return Path(staged.name)


def save(path, fragment, request):
    migration = request is None
    if migration and not fragment.is_file():
        return
    if not os.access(path, os.W_OK) or not os.access(path.parent, os.W_OK):
        raise ValueError("Open a writable Niri configuration before saving.")
    with (path.parent / ".minflair-settings.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        original = path.read_text(encoding="utf-8")
        previous = fragment.read_text(encoding="utf-8") if fragment.exists() else None
        if migration and (not previous or not previous.startswith(HEADER)):
            return
        if previous is not None and not previous.startswith(HEADER):
            raise ValueError(
                f"{fragment.name} already exists and is not managed by Minflair."
            )
        settings = (
            json.loads(previous.splitlines()[0][len(HEADER) :]) if previous else {}
        )
        custom_nodes = list(read_nodes(path, skip=fragment))
        if not migration:
            original_settings = settings.copy()
            update_override(settings, request, custom_nodes)
            if request["key"] == "touchpad" and settings == original_settings:
                return

        include = f'include "{fragment.name}"'
        include_lines = re.compile(
            r'(?m)^[ \t]*include[ \t]+(?:optional=true[ \t]+)?'
            + re.escape(f'"{fragment.name}"') + r"[ \t]*$"
        )
        installed = bool(include_lines.search(original))
        if migration and not installed:
            return
        mode = path.stat().st_mode & 0o777
        fragment_content = render(settings, custom_nodes)
        if installed and fragment_content == previous:
            return
        new_fragment = staged_file(path, fragment_content, 0o600)
        new_config = None
        try:
            # Keep staged files alongside the originals so relative includes resolve.
            candidate_include = f'include "{new_fragment.name}"'
            # Niri uses the first matching output rule, so display overrides go first.
            if installed:
                candidate = include_lines.sub(candidate_include, original)
            elif fragment.name == DISPLAYS:
                candidate = candidate_include + "\n\n" + original
            else:
                candidate = original + "\n\n" + candidate_include + "\n"
            new_config = staged_file(path, candidate, mode)
            result = subprocess.run(
                ["niri", "validate", "-c", str(new_config)],
                capture_output=True,
                text=True,
                timeout=10,
                env={**os.environ, "NO_COLOR": "1"},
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
                    candidate.replace(candidate_include, include, 1), encoding="utf-8"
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
        if sys.argv[1:2] == ["--migrate"]:
            save(path, fragment, None)
        elif sys.argv[1:2] == ["--touchpad"]:
            save(path, fragment, {"key": "touchpad", "value": sys.argv[2]})
            print(
                "Disabled" if touchpad_disabled(list(read_nodes(path))) else "Enabled"
            )
        else:
            request = json.loads(sys.argv[1]) if len(sys.argv) > 1 else None
            display_request = request is not None and request["key"] in ("mode", "scale", "position")
            if request is not None:
                target = path.with_name(DISPLAYS) if display_request else fragment
                save(path, target, request)
            if request is None or display_request:
                values = describe(path, fragment)
            else:
                values = settings_values(path, list(read_nodes(path, skip=fragment)))
            print(json.dumps(values))
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        IndexError,
        subprocess.TimeoutExpired,
    ) as error:
        if sys.argv[1:2] in (["--touchpad"], ["--migrate"]):
            print(error, file=sys.stderr)
            sys.exit(1)
        print(json.dumps({"error": str(error)}))
