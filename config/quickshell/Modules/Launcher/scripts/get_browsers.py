#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import json

from desktop_entries import iter_desktop_entries


def get_browsers():
    browsers = []
    seen_names = set()

    for path, entry in iter_desktop_entries(sort_files=True):
        categories = entry.get("Categories", "")
        mime_types = entry.get("MimeType", "")
        is_browser = (
            "WebBrowser" in categories
            or "x-scheme-handler/https" in mime_types
            or "x-scheme-handler/http" in mime_types
        )
        if not is_browser:
            continue

        name = entry.get("Name", "").strip()
        raw_exec = entry.get("Exec", "").strip()
        if not name or not raw_exec or name in seen_names:
            continue

        browsers.append(
            {
                "id": path.stem,
                "name": name,
                "exec": raw_exec,
                "icon": entry.get("Icon", "").strip(),
            }
        )
        seen_names.add(name)

    return sorted(browsers, key=lambda b: b["name"].lower())


if __name__ == "__main__":
    print(json.dumps(get_browsers()))
