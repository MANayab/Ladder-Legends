#!/usr/bin/env python3
"""Draws the Ladder Legends launcher icon (legacy PNGs for Android < 8).

Requires Pillow. If Pillow is missing the script exits quietly and the default
launcher icon is kept (Android 8+ always uses the vector adaptive icon).
"""
import math
import pathlib

try:
    from PIL import Image, ImageDraw
except Exception:  # noqa: BLE001
    print("[make_icons] Pillow not available - skipped")
    raise SystemExit(0)

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src" / "main" / "res"
if not RES.exists():
    raise SystemExit(0)

S = 1024
GOLD = (255, 193, 7, 255)
GOLD_LIGHT = (255, 224, 130, 255)


def star(draw, cx, cy, ro, ri, fill):
    pts = []
    for i in range(10):
        r = ro if i % 2 == 0 else ri
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    draw.polygon(pts, fill=fill)


def render():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, S - 1, S - 1), radius=int(S * 0.22), fill=(59, 29, 110, 255))
    for r, col in ((430, (72, 38, 135, 255)), (330, (90, 50, 160, 255)), (230, (112, 68, 185, 255))):
        d.ellipse((S / 2 - r, S * 0.40 - r, S / 2 + r, S * 0.40 + r), fill=col)
    # ladder rails (converging towards the top)
    d.polygon([(330, 900), (390, 900), (480, 400), (425, 400)], fill=GOLD)
    d.polygon([(694, 900), (634, 900), (544, 400), (599, 400)], fill=GOLD)
    for y in (820, 740, 660, 580, 500):
        k = (900 - y) / 500.0
        xl = 390 + (480 - 390) * k
        xr = 634 - (634 - 544) * k
        d.rounded_rectangle((xl, y - 16, xr, y + 16), radius=12, fill=GOLD_LIGHT)
    # crown / star
    d.polygon([(400, 400), (400, 270), (460, 330), (512, 240), (564, 330), (624, 270), (624, 400)], fill=GOLD)
    star(d, 512, 150, 90, 38, GOLD_LIGHT)
    # fox
    fx, fy = 612, 640
    d.polygon([(fx - 78, fy - 40), (fx - 70, fy - 130), (fx - 15, fy - 70)], fill=(255, 138, 61, 255))
    d.polygon([(fx + 78, fy - 40), (fx + 70, fy - 130), (fx + 15, fy - 70)], fill=(255, 138, 61, 255))
    d.ellipse((fx - 84, fy - 80, fx + 84, fy + 70), fill=(255, 138, 61, 255))
    d.ellipse((fx - 70, fy - 5, fx - 5, fy + 62), fill=(255, 241, 220, 255))
    d.ellipse((fx + 5, fy - 5, fx + 70, fy + 62), fill=(255, 241, 220, 255))
    d.ellipse((fx - 45, fy - 35, fx - 22, fy - 12), fill=(58, 34, 54, 255))
    d.ellipse((fx + 22, fy - 35, fx + 45, fy - 12), fill=(58, 34, 54, 255))
    d.ellipse((fx - 12, fy + 5, fx + 12, fy + 25), fill=(58, 34, 54, 255))
    return img


def main():
    base = render()
    resample = getattr(Image, "Resampling", Image).LANCZOS
    for folder, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        out_dir = RES / f"mipmap-{folder}"
        out_dir.mkdir(parents=True, exist_ok=True)
        base.resize((size, size), resample).save(out_dir / "ic_launcher.png")
    print("[make_icons] launcher icons written")


main()
