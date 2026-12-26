#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import json

from desktop_entries import iter_desktop_entries


def get_apps():
    apps = []
    seen_execs = set()

    for path, entry in iter_desktop_entries():
        name = entry.get("Name", "").strip()
        raw_exec = entry.get("Exec", "").strip()
        executable = raw_exec.split(" %")[0].replace('"', "").strip()

        if executable.startswith("/usr/bin/"):
            executable = executable[9:]

        icon = entry.get("Icon", "").replace('"', "").strip()
        terminal = entry.get("Terminal", "false").lower() == "true"

        actions = []
        if "Actions" in entry:
            action_keys = entry.get("Actions", "").strip(";").split(";")
            for ak in action_keys:
                ak = ak.strip()
                if not ak:
                    continue
                action_group = f"Desktop Action {ak}"
                if action_group in entry.parser:
                    a_entry = entry.parser[action_group]
                    a_name = a_entry.get("Name", "").strip()
                    a_exec = a_entry.get("Exec", "").strip()
                    if a_name and a_exec:
                        actions.append(
                            {
                                "name": a_name,
                                "exec": a_exec.split(" %")[0].replace('"', "").strip(),
                            }
                        )

        if name and executable and executable not in seen_execs:
            apps.append(
                {
                    "id": path.name,
                    "name": name,
                    "description": entry.get("Comment", "").strip()
                    or entry.get("GenericName", "").strip(),
                    "exec": raw_exec.split(" %")[0].strip(),
                    "icon": icon,
                    "terminal": terminal,
                    "actions": actions,
                }
            )
            seen_execs.add(executable)

    return sorted(apps, key=lambda x: x["name"].lower())


if __name__ == "__main__":
    print(json.dumps(get_apps()))
