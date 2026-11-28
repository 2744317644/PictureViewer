"""Pick a modern iPhone simulator from the Xcode 26 runtime installed on CI."""

from __future__ import annotations

import json
import re
import subprocess
import sys


def runtime_version(identifier: str) -> tuple[int, int]:
    match = re.search(r"iOS-(\d+)(?:-(\d+))?", identifier)
    if not match:
        return (0, 0)
    major = int(match.group(1))
    minor = int(match.group(2) or 0)
    return (major, minor)


def main() -> int:
    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"],
        text=True,
    )
    payload = json.loads(raw)
    runtimes = payload.get("devices", {})

    ordered_runtimes = sorted(runtimes, key=runtime_version, reverse=True)
    preferred_names = [
        "iPhone 17 Pro",
        "iPhone 17",
        "iPhone 16 Pro",
        "iPhone 16",
        "iPhone 15 Pro",
        "iPhone 15",
    ]

    for runtime in ordered_runtimes:
        devices = runtimes[runtime]
        for preferred in preferred_names:
            for device in devices:
                if device.get("name") == preferred:
                    print(device["udid"])
                    return 0

    for runtime in ordered_runtimes:
        for device in runtimes[runtime]:
            if str(device.get("name", "")).startswith("iPhone"):
                print(device["udid"])
                return 0

    print("No available iPhone simulator was found.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
