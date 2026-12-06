#!/usr/bin/env python3
"""Read the configured Niri shortcuts for the Keybinds Cheat Sheet."""

import json
import os
import re
import sys
from collections import deque
from pathlib import Path

sys.dont_write_bytecode = True
from parse_keybinds import parse_key

TOKENS = re.compile(
    r"(?P<ignore>//[^\n]*|\\[ \t]*(?://[^\n]*)?\r?\n|[^\S\n]+)"
    r"|(?P<comment>/\*)"
    r'|(?P<raw>r(?P<hashes>\#*)".*?"(?P=hashes))'
    r'|(?P<string>"(?:\\.|[^"\\])*")'
    r"|(?P<syntax>/-|[{}=;\n])"
    r'|(?P<word>(?:(?!//|/\*|/-)[^\s{}=;"])+)',
    re.DOTALL,
)
COMMENT_MARKER = re.compile(r"/\*|\*/")
KEY_LABELS = {
    "WheelScrollDown": "Scroll ↓",
    "WheelScrollUp": "Scroll ↑",
    "WheelScrollLeft": "Scroll ←",
    "WheelScrollRight": "Scroll →",
    "Page_Up": "Page Up",
    "Page_Down": "Page Down",
    "Slash": "/",
    "BracketLeft": "[",
    "BracketRight": "]",
}


def tokenize(source):
    offset = 0
    while offset < len(source):
        match = TOKENS.match(source, offset)
        if not match:
            raise ValueError(f"Unexpected KDL token at offset {offset}")
        offset = match.end()
        kind, value = match.lastgroup, match.group()
        if kind == "comment":
            depth = 1
            for marker in COMMENT_MARKER.finditer(source, offset):
                depth += 1 if marker.group() == "/*" else -1
                if depth == 0:
                    offset = marker.end()
                    break
            else:
                raise ValueError("Unclosed KDL block comment")
        elif kind == "raw":
            hashes = len(match["hashes"])
            yield "value", value[hashes + 2 : -hashes - 1]
        elif kind == "string":
            # KDL also accepts a few escapes outside the JSON string grammar.
            try:
                value = json.loads(value)
            except json.JSONDecodeError:
                value = value[1:-1]
            yield "value", value
        elif kind != "ignore":
            yield kind if kind == "word" else value, value


def read_nodes(tokens):
    while tokens:
        kind, name = tokens.popleft()
        if kind == "}":
            return
        if kind in ("\n", ";"):
            continue
        disabled = kind == "/-"
        if disabled:
            while tokens and tokens[0][0] == "\n":
                tokens.popleft()
            _, name = tokens.popleft()

        args, properties, children = [], {}, []
        while tokens and tokens[0][0] not in ("\n", ";", "}"):
            kind, value = tokens.popleft()
            omit = kind == "/-"
            if omit:
                while tokens and tokens[0][0] == "\n":
                    tokens.popleft()
                kind, value = tokens.popleft()
            if kind == "{":
                block = list(read_nodes(tokens))
                if not omit:
                    children = block
                break
            if tokens and tokens[0][0] == "=":
                tokens.popleft()
                _, prop_value = tokens.popleft()
                if not omit:
                    properties[value] = prop_value
            elif not omit:
                args.append(value)

        if not disabled:
            yield name, args, properties, children


def config_nodes(path, ancestors=frozenset()):
    resolved = path.resolve()
    if resolved in ancestors:
        raise ValueError(f"Circular Niri config include: {path}")
    tokens = deque(tokenize(path.read_text(encoding="utf-8")))
    for name, args, properties, children in read_nodes(tokens):
        if name != "include" or not args:
            yield name, children
            continue
        included = path.parent / Path(args[0]).expanduser()
        if not included.is_file() and properties.get("optional") == "true":
            continue
        yield from config_nodes(included, ancestors | {resolved})


def describe_action(action, args):
    if action in ("spawn", "spawn-sh"):
        return ("Applications", f"Run {' '.join(args)}")
    description = action.replace("-", " ").capitalize()
    if args:
        description += " " + " ".join(args)
    if "workspace" in action:
        return "Workspaces", description
    if (
        "screenshot" in action
        or "monitor" in action
        or action in ("quit", "switch-layout", "show-hotkey-overlay")
    ):
        return "System", description
    return "Windows", description


def read_keybinds(path):
    bindings = {}
    for name, children in config_nodes(path):
        if name != "binds":
            continue
        for shortcut, _, properties, actions in children:
            if not actions:
                continue
            *modifiers, key = shortcut.split("+")
            identity = (tuple(sorted(mod.lower() for mod in modifiers)), key.lower())
            action, args, _, _ = actions[0]
            section, description = describe_action(action, args)
            if args[:4] == ["qs", "ipc", "call", "widgets"]:
                section = "Quickshell"
            elif key.startswith("XF86"):
                section = "System"
            title = properties.get("hotkey-overlay-title")
            if title and title not in ("null", "#null"):
                description = title
            label = KEY_LABELS.get(
                key,
                parse_key(
                    key.lower() if key in ("Left", "Right", "Up", "Down") else key
                ),
            )
            bindings[identity] = section, {
                "keys": [*modifiers, label],
                "desc": description,
            }

    sections = {}
    for section, bind in bindings.values():
        sections.setdefault(section, []).append(bind)
    return [{"section": section, "binds": binds} for section, binds in sections.items()]


def config_path():
    if len(sys.argv) > 1:
        return Path(sys.argv[1]).expanduser()
    if custom := os.environ.get("NIRI_CONFIG"):
        return Path(custom).expanduser()
    config_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    user_config = config_home / "niri" / "config.kdl"
    return user_config if user_config.is_file() else Path("/etc/niri/config.kdl")


if __name__ == "__main__":
    try:
        print(json.dumps(read_keybinds(config_path())))
    except (OSError, ValueError, IndexError) as error:
        print(f"Could not read Niri keybinds: {error}", file=sys.stderr)
        print("[]")
