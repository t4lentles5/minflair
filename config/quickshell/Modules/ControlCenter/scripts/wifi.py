#!/usr/bin/env python3
import sys

sys.dont_write_bytecode = True

import json
import os
import re
import subprocess


def get_wifi_device():
    try:
        res = subprocess.run(
            ["nmcli", "-t", "-f", "DEVICE,TYPE", "device"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        for line in res.stdout.strip().splitlines():
            parts = line.split(":")
            if len(parts) >= 2 and parts[1] == "wifi":
                return parts[0]
    except Exception:
        pass
    return None


def get_saved_connections():
    saved = set()
    try:
        res = subprocess.run(
            ["nmcli", "-t", "-f", "NAME,TYPE,TIMESTAMP", "connection", "show"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        for line in res.stdout.strip().splitlines():
            parts = split_nmcli_fields(line)
            if len(parts) >= 2:
                name = parts[0]
                conn_type = parts[1]
                timestamp = 0
                if len(parts) >= 3:
                    try:
                        timestamp = int(parts[2])
                    except ValueError:
                        timestamp = 0
                if conn_type in ("802-11-wireless", "wifi") and timestamp > 0:
                    saved.add(name.strip())
    except Exception:
        pass
    return saved


def wifi_enabled():
    try:
        res = subprocess.run(
            ["nmcli", "radio", "wifi"],
            env={**os.environ, "LC_ALL": "C"},
            capture_output=True,
            text=True,
            timeout=5,
        )
        return res.stdout.strip() == "enabled"
    except (OSError, subprocess.SubprocessError):
        return False


def get_status():
    radio = wifi_enabled()
    connected_ssid = "Disconnected"
    if not radio:
        return {"radio": False, "connected_ssid": connected_ssid}

    try:
        res = subprocess.run(
            ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"],
            env={**os.environ, "LC_ALL": "C"},
            capture_output=True,
            text=True,
            timeout=5,
        )
        for line in res.stdout.strip().splitlines():
            if line.startswith("wifi:"):
                parts = line.split(":")
                if len(parts) >= 3 and parts[1] == "connected":
                    connected_ssid = parts[2]
                break
    except Exception:
        pass

    return {"radio": radio, "connected_ssid": connected_ssid}


def split_nmcli_fields(line):
    """Split nmcli's colon-separated output while unescaping escaped colons."""
    fields = []
    current = []
    escaped = False
    for char in line:
        if escaped:
            current.append(char)
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            fields.append("".join(current))
            current = []
        else:
            current.append(char)
    if escaped:
        current.append("\\")
    fields.append("".join(current))
    return fields


def frequency_band(frequency):
    try:
        match = re.fullmatch(r"\s*(\d+)\s*(?:MHz)?\s*", str(frequency), re.I)
        if not match:
            return ""
        mhz = int(match.group(1))
    except (TypeError, ValueError):
        return ""
    if 2400 <= mhz < 2500:
        return "2.4 GHz"
    if 4900 <= mhz < 5925:
        return "5 GHz"
    if 5925 <= mhz <= 7125:
        return "6 GHz"
    if 57000 <= mhz <= 71000:
        return "60 GHz"
    return ""


def scan_networks(rescan=True):
    saved = get_saved_connections()
    networks = []
    seen = {}

    cmd = [
        "nmcli",
        "-t",
        "-f",
        "SSID,SIGNAL,IN-USE,SECURITY,FREQ,DEVICE",
        "device",
        "wifi",
        "list",
    ]
    if rescan:
        cmd.extend(["--rescan", "yes"])
    else:
        cmd.extend(["--rescan", "no"])

    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
        for raw_line in res.stdout.strip().splitlines():
            if not raw_line:
                continue
            parts = split_nmcli_fields(raw_line)
            if len(parts) < 6:
                continue
            ssid = parts[0].strip()
            if not ssid:
                continue
            try:
                signal = int(parts[1])
            except ValueError:
                signal = 0
            in_use = parts[2].strip() == "*"
            security = parts[3].strip()
            frequency = parts[4].strip()
            device = parts[5].strip()

            is_saved = in_use or (ssid in saved)

            candidate = {
                "ssid": ssid,
                "signal": signal,
                "active": in_use,
                "saved": is_saved,
                "security": security,
                "frequency": frequency_band(frequency),
                "device": device,
            }
            if ssid not in seen:
                seen[ssid] = len(networks)
                networks.append(candidate)
                continue

            idx = seen[ssid]
            existing = networks[idx]
            # Select one AP as a unit: active wins, then strongest signal.
            if (candidate["active"], candidate["signal"]) > (
                existing["active"],
                existing["signal"],
            ):
                candidate["saved"] = candidate["saved"] or existing["saved"]
                networks[idx] = candidate
            else:
                existing["saved"] = existing["saved"] or candidate["saved"]
    except Exception:
        pass

    networks.sort(
        key=lambda x: (not x["active"], not x["saved"], -x["signal"], x["ssid"].lower())
    )
    return networks


def _device_is_on_ssid(device, ssid):
    """Use NetworkManager's cached scan to confirm the requested active link."""
    try:
        result = subprocess.run(
            [
                "nmcli",
                "-t",
                "-f",
                "SSID,IN-USE,DEVICE",
                "device",
                "wifi",
                "list",
                "--rescan",
                "no",
            ],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if result.returncode != 0:
            return False
        for line in result.stdout.splitlines():
            fields = split_nmcli_fields(line)
            if (
                len(fields) >= 3
                and fields[0] == ssid
                and fields[1] == "*"
                and fields[2] == device
            ):
                return True
    except Exception:
        pass
    return False


def _get_nm_bitrate(device):
    """Read NetworkManager's current wireless bitrate, in kilobits per second."""
    try:
        path_result = subprocess.run(
            ["nmcli", "-g", "GENERAL.DBUS-PATH", "device", "show", device],
            capture_output=True,
            text=True,
            timeout=5,
        )
        path = path_result.stdout.strip()
        if path_result.returncode != 0 or not path or not path.startswith("/"):
            return None
        import dbus

        bus = dbus.SystemBus()
        props = dbus.Interface(
            bus.get_object("org.freedesktop.NetworkManager", path),
            "org.freedesktop.DBus.Properties",
        )
        bitrate = int(
            props.Get("org.freedesktop.NetworkManager.Device.Wireless", "Bitrate")
        )
        return bitrate if bitrate > 0 else None
    except Exception:
        return None


def _get_iw_bitrate(device):
    try:
        result = subprocess.run(
            ["iw", "dev", device, "link"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if result.returncode != 0:
            return None
        match = re.search(
            r"(?:tx|rx) bitrate:\s*([0-9]+(?:\.[0-9]+)?)\s*MBit/s", result.stdout, re.I
        )
        return float(match.group(1)) if match else None
    except Exception:
        return None


def get_connection_details(device, ssid):
    details = {"ip": "", "speed": ""}
    if not device or not ssid or not _device_is_on_ssid(device, ssid):
        return details

    try:
        result = subprocess.run(
            ["nmcli", "-g", "IP4.ADDRESS", "device", "show", device],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if result.returncode == 0:
            for address in result.stdout.splitlines():
                ip = address.strip().split("/", 1)[0]
                if ip:
                    details["ip"] = ip
                    break
    except Exception:
        pass

    bitrate = _get_nm_bitrate(device)
    if bitrate is not None:
        details["speed"] = f"{int(round(bitrate / 1000.0))} Mbps"
    else:
        iw_bitrate = _get_iw_bitrate(device)
        if iw_bitrate is not None:
            details["speed"] = f"{int(round(iw_bitrate))} Mbps"
    return details


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "scan"

    if action == "status":
        print(json.dumps(get_status()))
    elif action == "scan":
        rescan = sys.argv[2] != "no" if len(sys.argv) > 2 else True
        print(json.dumps(scan_networks(rescan)))
    elif action == "details" and len(sys.argv) > 3:
        print(json.dumps(get_connection_details(sys.argv[2], sys.argv[3])))
    elif action == "toggle-radio":
        new_state = "off" if wifi_enabled() else "on"
        subprocess.run(["nmcli", "radio", "wifi", new_state])
        print(json.dumps({"radio": new_state == "on"}))
    elif action == "connect" and len(sys.argv) > 2:
        ssid = sys.argv[2]
        password = sys.argv[3] if len(sys.argv) > 3 else None
        saved = get_saved_connections()

        if ssid in saved and not password:
            res = subprocess.run(
                ["nmcli", "connection", "up", "id", ssid],
                capture_output=True,
                text=True,
            )
        else:
            cmd = ["nmcli", "device", "wifi", "connect", ssid]
            if password:
                cmd.extend(["password", password])
            res = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
            )

        if res.returncode != 0 and ssid not in saved:
            check = subprocess.run(
                ["nmcli", "-t", "-f", "NAME,TIMESTAMP", "connection", "show", ssid],
                capture_output=True,
                text=True,
            )
            for l in check.stdout.strip().splitlines():
                if ":" in l:
                    p = l.split(":", 1)
                    if p[0] == ssid and (p[1].strip() == "0" or p[1].strip() == ""):
                        subprocess.run(
                            ["nmcli", "connection", "delete", "id", ssid],
                            capture_output=True,
                        )
                        break

        print(
            json.dumps(
                {
                    "success": res.returncode == 0,
                    "output": res.stdout.strip() or res.stderr.strip(),
                }
            )
        )
    elif action == "disconnect":
        dev = get_wifi_device()
        if dev:
            subprocess.run(["nmcli", "device", "disconnect", dev])
        elif len(sys.argv) > 2:
            ssid = sys.argv[2]
            subprocess.run(["nmcli", "connection", "down", "id", ssid])
        print(json.dumps({"success": True}))
    elif action == "forget" and len(sys.argv) > 2:
        ssid = sys.argv[2]
        subprocess.run(["nmcli", "connection", "delete", "id", ssid])
        print(json.dumps({"success": True}))
    else:
        print(json.dumps(scan_networks(True)))


if __name__ == "__main__":
    main()
