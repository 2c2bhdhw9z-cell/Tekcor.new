#!/usr/bin/env python3
"""Builds one contact sheet per appearance so every screen can be looked at in one picture.

Usage: contact-sheets.py <screenshot-folder>
Writes sheet-light.jpg and sheet-dark.jpg next to the screenshots.
"""
import glob
import os
import sys

try:
    from PIL import Image, ImageDraw
except ImportError:
    print("Pillow is not installed; skipping the contact sheets.", file=sys.stderr)
    sys.exit(0)

COLUMNS = 4
CARD_WIDTH = 320


def main() -> int:
    folder = sys.argv[1] if len(sys.argv) > 1 else "shots"
    total = 0
    for mode in ("light", "dark"):
        files = sorted(glob.glob(os.path.join(folder, f"*{mode}*.png")))
        if not files:
            continue
        thumbs = []
        for path in files:
            with Image.open(path) as image:
                picture = image.convert("RGB")
                height = max(1, int(picture.height * CARD_WIDTH / max(1, picture.width)))
                thumbs.append((os.path.basename(path), picture.resize((CARD_WIDTH, height))))
        rows = (len(thumbs) + COLUMNS - 1) // COLUMNS
        row_height = max(item.height for _name, item in thumbs) + 26
        sheet = Image.new("RGB", (COLUMNS * (CARD_WIDTH + 10), rows * row_height), "white")
        draw = ImageDraw.Draw(sheet)
        for index, (name, picture) in enumerate(thumbs):
            x = (index % COLUMNS) * (CARD_WIDTH + 10)
            y = (index // COLUMNS) * row_height
            draw.text((x + 4, y + 5), name, fill="black")
            sheet.paste(picture, (x, y + 22))
        out = os.path.join(folder, f"sheet-{mode}.jpg")
        sheet.save(out, quality=85)
        total += 1
        print(f"Wrote {out}")
    return 0 if total else 1


if __name__ == "__main__":
    sys.exit(main())
