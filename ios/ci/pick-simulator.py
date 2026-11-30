#!/usr/bin/env python3
"""Prints the UDID of the best available iPhone simulator, preferring an iPhone 17.

The screenshot job needs a device that is already installed on the runner image.
Prints nothing and exits 1 when there is no iPhone simulator for iOS at all.
"""
import json
import subprocess
import sys

raw = subprocess.run(
    ["xcrun", "simctl", "list", "devices", "available", "--json"],
    check=True, capture_output=True, text=True,
).stdout

devices = json.loads(raw).get("devices", {})
best = None  # (score, udid)

for runtime, items in devices.items():
    if "iOS" not in runtime:
        continue
    for device in items:
        name = device.get("name", "")
        if "iPhone" not in name:
            continue
        score = 1
        if name.startswith("iPhone 17"):
            score = 3
        elif name.startswith("iPhone 16"):
            score = 2
        if best is None or score > best[0]:
            best = (score, device["udid"], name)

if best is None:
    print("No iPhone simulator available on this runner.", file=sys.stderr)
    sys.exit(1)

print(best[1], file=sys.stderr)
print(best[1])
