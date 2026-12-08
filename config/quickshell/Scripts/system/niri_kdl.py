"""Read Niri KDL configuration and resolve its includes."""

import json
import os
import re
from collections import deque
from pathlib import Path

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


class KdlValue(str):
    def __new__(cls, value, literal):
        token = super().__new__(cls, value)
        token.literal = literal
        return token


def render_node(node):
    name, args, properties, children = node
    fields = [name.literal]
    fields.extend(arg.literal for arg in args)
    fields.extend(f"{key.literal}={value.literal}" for key, value in properties.items())
    if children:
        fields.append("{ " + "; ".join(map(render_node, children)) + "; }")
    return " ".join(fields)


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
            yield "value", KdlValue(value[hashes + 2 : -hashes - 1], value)
        elif kind == "string":
            # KDL also accepts a few escapes outside the JSON string grammar.
            try:
                decoded = json.loads(value)
            except json.JSONDecodeError:
                decoded = value[1:-1]
            yield "value", KdlValue(decoded, value)
        elif kind != "ignore":
            yield kind if kind == "word" else value, KdlValue(value, value)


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


def config_nodes(path, ancestors=frozenset(), skip=None):
    resolved = path.resolve()
    if resolved == skip:
        return
    if resolved in ancestors:
        raise ValueError(f"Circular Niri config include: {path}")
    tokens = deque(tokenize(path.read_text(encoding="utf-8")))
    for name, args, properties, children in read_nodes(tokens):
        if name != "include" or not args:
            yield resolved, (name, args, properties, children)
            continue
        included = path.parent / Path(args[0]).expanduser()
        if not included.is_file() and properties.get("optional") == "true":
            continue
        yield from config_nodes(included, ancestors | {resolved}, skip)


def config_path(home=None):
    if custom := os.environ.get("NIRI_CONFIG"):
        return Path(custom).expanduser()
    config_home = Path(os.environ.get("XDG_CONFIG_HOME") or (home or Path.home()) / ".config")
    user_config = config_home / "niri" / "config.kdl"
    return user_config if user_config.is_file() else Path("/etc/niri/config.kdl")
