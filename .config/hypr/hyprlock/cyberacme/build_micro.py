#!/usr/bin/env python3
"""Draw the placeholder graphics in micro/.

Only creates files that are missing, so your own PNGs are never overwritten.
Pass --force to redraw every placeholder (this DOES replace your own files).
Needs rsvg-convert (librsvg).
"""
import os
import subprocess
import sys
from pathlib import Path

INK, BONE, STEEL, ACID, SIGNAL = "#0B0C0E", "#E6E8E3", "#8B959A", "#C8FF00", "#FF4B1F"
HERE = Path(__file__).resolve().parent
OUT = HERE / "micro"
FONTS = {**os.environ, "FONTCONFIG_FILE": str(HERE / "fonts/fonts.conf")}


def icon(body, colour=BONE, width=2.2):
    return 24, 24, f'<g fill="none" stroke="{colour}" stroke-width="{width}">{body}</g>'


def barcode(text, bar=1.5, height=16):
    bits = "".join(f"{byte:08b}"[::-1] for byte in text.encode())
    rects = "".join(
        f'<rect x="{i * bar}" width="{bar}" height="{height}"/>' for i, b in enumerate(bits) if b == "1"
    )
    return round(len(bits) * bar), height, f'<g fill="{STEEL}">{rects}</g>'


# name: (width, height, svg body)
MICRO = {
    # Full-screen frame laid over the wallpaper. Transparent where the wallpaper shows.
    "frame": (1920, 1080, f'''<g fill="{INK}">
        <path fill-rule="evenodd" d="M0 0H1920V1080H0ZM72 24H1240L1264 48H1896V1000L1872 1024H1300L1276 1056H700L676 1032H48V48Z"/>
        <path d="M1896 48V206H1560L1534 180V48z"/>
        <path d="M48 884H646L676 914V1032H48z"/></g>'''),
    "logo": (48, 48, f'''<path d="M0 0H48V34L34 48H0z" fill="{BONE}"/>
        <path d="M24 11L36 38Q29 33 24 33Q19 33 12 38Z" fill="{INK}"/>
        <path d="M24 27l4 7q-4 -2 -8 0z" fill="{BONE}"/>'''),
    "password": (616, 84, f'''<path d="M8 8H584L608 32V76H8z" fill="{BONE}"/>
        <rect x="8" y="8" width="68" height="68" fill="{ACID}"/>
        <g transform="translate(27 27) scale(1.25)" fill="none" stroke="{INK}" stroke-width="2.4">
          <path d="M5 11h14v10H5zM8 11V7a4 4 0 0 1 8 0v4"/></g>
        <path d="M2.500 34V2.500H34M613.500 50V81.500H582" fill="none" stroke="{ACID}" stroke-width="5"/>'''),
    # Only shown while Caps Lock is on.
    "caps": (160, 32, f'''<path d="M0 0H148L160 12V32H0z" fill="{SIGNAL}"/>
        <path d="M20 6L29 16H24.500V20H15.500V16H11zM15.500 23h9v3h-9z" fill="{INK}"/>
        <text x="42" y="21.500" font-family="PP Fraktion Mono" font-weight="700" font-size="16" fill="{INK}">Caps Lock</text>'''),
    "barcode": barcode("arch linux"),
    "cross": (22, 22, f'''<path d="M11 0V22M0 11H22" stroke="{INK}" stroke-width="4"/>
        <path d="M11 1V21M1 11H21" stroke="{BONE}" stroke-width="2"/>'''),
    "volume": icon('<path d="M3 9h4l6-5v16l-6-5H3zM17 8a6 6 0 0 1 0 8"/>'),
    "network": icon('<path d="M2 9a15 15 0 0 1 20 0M6 13.500a9 9 0 0 1 12 0"/><path d="M10 18h4v3h-4z"/>'),
    "bluetooth": icon('<path d="M6 7l12 10-6 4V3l6 4L6 17"/>'),
    "bell": icon('<path d="M5 17V10a7 7 0 0 1 14 0v7h2H3zM10 21h4"/>', INK),
    "media": icon('<path d="M4 9v6M9 4v16M14 7v10M19 10v4"/>', BONE, 2.4),
}

OUT.mkdir(exist_ok=True)
for name, (w, h, body) in MICRO.items():
    target = OUT / f"{name}.png"
    if target.exists() and "--force" not in sys.argv:
        print(f"kept     {target.name}")
        continue
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'
    scale = 1 if name == "frame" else 2
    subprocess.run(["rsvg-convert", "-z", str(scale), "-o", str(target)], input=svg.encode(), env=FONTS, check=True)
    print(f"created  {target.name} ({w}x{h})")
