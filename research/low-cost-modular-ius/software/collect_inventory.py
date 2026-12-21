"""Read-only local Linux inventory for educational computing-module comparison.
No hardware control, network transfer, installation or privileged operations.
Usage: python3 collect_inventory.py > inventory.json
"""
import json
import platform
from pathlib import Path
import subprocess

def command(args):
    try:
        result = subprocess.run(args, capture_output=True, text=True, timeout=10)
        return {"returncode": result.returncode, "stdout": result.stdout.strip()}
    except (OSError, subprocess.TimeoutExpired) as exc:
        return {"error": type(exc).__name__}

def read_text(path):
    try:
        return Path(path).read_text(errors="replace").strip()
    except OSError:
        return None

def temperatures():
    result = []
    for zone in sorted(Path("/sys/class/thermal").glob("thermal_zone*")):
        raw = read_text(zone / "temp")
        if raw is not None:
            try:
                result.append({"zone": zone.name, "type": read_text(zone / "type"),
                               "raw_value": int(raw), "unit": "millidegree_C_per_linux_thermal_sysfs"})
            except ValueError:
                pass
    return result

def main():
    report = {
        "architecture": platform.machine(),
        "kernel": platform.release(),
        "os_release": read_text("/etc/os-release"),
        "cpu": command(["lscpu", "-J"]),
        "memory": read_text("/proc/meminfo"),
        "storage": command(["lsblk", "-J", "-o", "NAME,SIZE,TYPE,RO,TRAN"]),
        "thermal_zones": temperatures(),
    }
    print(json.dumps(report, ensure_ascii=False, indent=2))

if __name__ == "__main__":
    main()
