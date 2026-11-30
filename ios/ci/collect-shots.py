#!/usr/bin/env python3
"""Turns a folder exported from an .xcresult bundle into named screenshots.

The UI tests attach every screenshot with a name like "home-light". `xcresulttool
export attachments` writes them under generated file names and records the readable
name in a manifest, so this script copies each one to <screen>-<appearance>.png and
prints what it found.

Usage: collect-shots.py <exported-folder> <output-folder>
"""
import json
import os
import re
import shutil
import sys


def walk(node):
    """Yields every dict inside a JSON value, whatever shape xcresulttool uses."""
    if isinstance(node, dict):
        yield node
        for value in node.values():
            yield from walk(value)
    elif isinstance(node, list):
        for item in node:
            yield from walk(item)


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    source, target = sys.argv[1], sys.argv[2]
    os.makedirs(target, exist_ok=True)

    manifests = []
    for root, _dirs, files in os.walk(source):
        for name in files:
            if name.endswith(".json"):
                try:
                    with open(os.path.join(root, name), encoding="utf-8") as handle:
                        manifests.append((root, json.load(handle)))
                except (OSError, ValueError):
                    continue

    copied = 0
    for root, data in manifests:
        for entry in walk(data):
            exported = entry.get("exportedFileName") or entry.get("exported_file_name")
            readable = (entry.get("suggestedHumanReadableName")
                        or entry.get("suggested_human_readable_name")
                        or entry.get("name"))
            if not exported or not readable:
                continue
            if not str(readable).lower().endswith(tuple([".png", ".jpg"])):
                base = str(readable)
            else:
                base = os.path.splitext(str(readable))[0]
            if not base or base == "Screenshot":
                continue
            # Keep the names predictable for the contact sheets.
            base = re.sub(r"[^A-Za-z0-9._-]+", "-", base).strip("-")
            for candidate in (os.path.join(root, exported), os.path.join(source, exported)):
                if os.path.exists(candidate):
                    destination = os.path.join(target, base + ".png")
                    shutil.copyfile(candidate, destination)
                    copied += 1
                    break

    found = sorted(name for name in os.listdir(target) if name.endswith(".png"))
    print(f"Collected {copied} screenshot(s):")
    for name in found:
        print("  " + name)
    if not found:
        print("No screenshots were attached by the UI tests.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
