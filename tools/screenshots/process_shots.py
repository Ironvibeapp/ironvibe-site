#!/usr/bin/env python3
"""Convert harness PNG captures into site JPGs + review contact sheets.

Input: directory with files named  {lang}_{theme}_{NN}_{name}.png
       e.g. en_light_01_home.png, ru_dark_10_session.png
Output: screenshots/{lang}/{theme}/{NN}.jpg  (NN -> int, site index)
        tools/screenshots/sheets/{lang}_{theme}.jpg  (review grid)
"""
import re
import sys
import io
from pathlib import Path

from PIL import Image

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

ROOT = Path(__file__).resolve().parents[2]
SHOT_RE = re.compile(r"^([a-z]{2})_(light|dark)_(\d{2})_[a-z_]+\.png$")
JPEG_QUALITY = 88


def main():
    src = Path(sys.argv[1])
    only_lang = sys.argv[2] if len(sys.argv) > 2 else None

    shots = {}  # (lang, theme) -> {nn: Path}
    for p in sorted(src.glob("*.png")):
        m = SHOT_RE.match(p.name)
        if not m:
            print("skip", p.name)
            continue
        lang, theme, nn = m.group(1), m.group(2), int(m.group(3))
        if only_lang and lang != only_lang:
            continue
        shots.setdefault((lang, theme), {})[nn] = p

    sheets_dir = ROOT / "tools" / "screenshots" / "sheets"
    sheets_dir.mkdir(parents=True, exist_ok=True)

    total = 0
    for (lang, theme), files in sorted(shots.items()):
        out_dir = ROOT / "screenshots" / lang / theme
        out_dir.mkdir(parents=True, exist_ok=True)
        thumbs = []
        for nn in sorted(files):
            img = Image.open(files[nn]).convert("RGB")
            # Normalize to a consistent long edge so every JPG matches.
            if img.height > img.width:
                img = img.resize((img.width, img.height), Image.LANCZOS)
            img.save(out_dir / f"{nn}.jpg", quality=JPEG_QUALITY, optimize=True)
            thumbs.append((nn, img.copy()))
            total += 1
        # Contact sheet: 5 columns, scaled to ~360px wide each.
        cols = 5
        tw = 360
        th = int(tw * thumbs[0][1].height / thumbs[0][1].width) if thumbs else 0
        rows = (len(thumbs) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * tw, rows * (th + 28)), "white")
        from PIL import ImageDraw

        draw = ImageDraw.Draw(sheet)
        for i, (nn, im) in enumerate(thumbs):
            x = (i % cols) * tw
            y = (i // cols) * (th + 28)
            sheet.paste(im.resize((tw, th), Image.LANCZOS), (x, y + 28))
            draw.text((x + 6, y + 8), f"{lang}/{theme}/{nn}", fill="black")
        sheet.save(sheets_dir / f"{lang}_{theme}.jpg", quality=90)
        print(f"{lang}/{theme}: {len(files)} shots -> {out_dir}")

    print(f"total jpgs written: {total}")


if __name__ == "__main__":
    main()
