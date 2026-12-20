#!/usr/bin/env python3
"""Render the approved seasonal SVG without modifying the permanent brand.
Requires Inkscape, Pillow, and DejaVu Sans Bold (Linux path below).
"""
from pathlib import Path
from shutil import copyfile
from subprocess import run
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[2]
seasonal = root / "assets/brand/seasonal"
res = root / "android/app/src/main/res/drawable-nodpi"
res.mkdir(parents=True, exist_ok=True)
png = seasonal / "christmas.png"
run(["inkscape", str(seasonal / "christmas.svg"), "--export-width=512",
     "--export-height=512", f"--export-filename={png}"], check=True)
im = Image.open(png).convert("RGBA")
im.save(png, optimize=True)
copyfile(png, res / "christmas_launcher.png")
banner = Image.new("RGBA", (640, 360), (9, 17, 19, 255))
banner.alpha_composite(im.resize((292, 292), Image.Resampling.LANCZOS), (20, 34))
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 51)
ImageDraw.Draw(banner).text((315, 180), "PowerPlay", font=font, fill=(244, 247, 243, 255), anchor="lm")
banner.convert("RGB").save(res / "tv_banner_christmas.png", optimize=True)
splash = Image.new("RGBA", (512, 512))
splash.alpha_composite(im.resize((336, 336), Image.Resampling.LANCZOS), (88, 88))
splash.save(res / "splash_icon_christmas.png", optimize=True)
