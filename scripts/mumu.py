"""Read only selected MuMuManager fields on Windows. Never start an instance."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

KEYS = ("app_keptlive", "resolution_mode", "resolution_width.custom",
        "resolution_height.custom", "resolution_dpi.custom", "window_auto_rotate",
        "dynamic_adjust_frame_rate", "dynamic_low_frame_rate_limit", "max_frame_rate")
INFO = ("index", "error_code", "is_process_started", "is_android_started",
        "player_state", "launch_err_code", "adb_host_ip", "adb_port",
        "vt_enabled", "hyperv_enabled")


def query(exe, *args):
    result = subprocess.run([str(exe), *args], cwd=exe.parent, capture_output=True,
                            stdin=subprocess.DEVNULL, timeout=10, check=True)
    for encoding in ("utf-8-sig", "gb18030"):
        try:
            return json.loads(result.stdout.decode(encoding))
        except (UnicodeError, ValueError):
            pass
    raise ValueError("Unknown output format")


def instances(data):
    if isinstance(data, list):
        for item in data:
            yield from instances(item)
    elif isinstance(data, dict):
        if "index" in data:
            yield data
        else:
            for key, value in data.items():
                if str(key).isdigit() and isinstance(value, dict):
                    yield dict({"index": key}, **value)
                elif isinstance(value, (list, dict)):
                    yield from instances(value)


def clean(data, keys):
    return {k: data[k] for k in keys if k in data and
            isinstance(data[k], (str, bool, int, float)) and
            re.fullmatch(r"[a-zA-Z0-9_.:-]{1,64}", str(data[k]))}


def status(row):
    def flag(key):
        return str(row.get(key, "")).lower()
    if any(flag(k) not in ("", "0") for k in ("error_code", "launch_err_code")):
        return "check_error"
    if flag("is_process_started") == "false":
        return "stopped"
    if flag("is_process_started") != "true":
        return "unknown"
    if flag("is_android_started") == "false":
        return "android_not_ready"
    if flag("is_android_started") != "true":
        return "unknown"
    port = flag("adb_port")
    if not (flag("adb_host_ip") and port.isdigit() and 0 < int(port) <= 65535):
        return "check_address"
    return "android_ready"


def inspect(exe, vm, package):
    rows = [clean(r, INFO) for r in instances(query(exe, "info", "-v", vm))
            if vm == "all" or str(r.get("index")) == vm]
    if not rows or (vm != "all" and len(rows) != 1):
        raise ValueError("No unique match")
    for row in rows:
        row["stage"] = status(row)
    print(json.dumps(rows), flush=True)
    if vm == "all" or rows[0]["stage"] != "android_ready":
        return
    commands = [("settings", KEYS, ["setting", "-v", vm] +
                 [x for key in KEYS for x in ("-k", key)])]
    if package:
        commands.append(("app", ("state",), ["control", "-v", vm, "app", "info", "-pkg", package]))
    for label, keys, args in commands:
        try:
            item = query(exe, *args)
            if isinstance(item, dict) and vm in item:
                item = item[vm]
            if not isinstance(item, dict) or str(item.get("index", vm)) != vm:
                raise ValueError()
            result = clean(item, keys)
            print(json.dumps({label: result or "unknown"}))
        except (OSError, ValueError, subprocess.SubprocessError):
            print(json.dumps({label: "unknown"}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--manager", type=Path, required=True)
    parser.add_argument("--index", default="all")
    parser.add_argument("--package")
    args = parser.parse_args()
    exe = args.manager.resolve()
    if (sys.platform != "win32" or not args.manager.is_absolute() or
            exe.name.lower() != "mumumanager.exe" or not exe.is_file()):
        parser.error("Use the installed MuMuManager.exe on Windows")
    if not re.fullmatch(r"all|[0-9]{1,8}", args.index):
        parser.error("Expected one numeric instance index")
    if args.package and (args.index == "all" or not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_.]+", args.package)):
        parser.error("Expected a confirmed package and one index")
    try:
        inspect(exe, args.index, args.package)
    except (OSError, ValueError, subprocess.SubprocessError):
        sys.exit("Manager query unavailable. Check the instance in MuMu UI.")
