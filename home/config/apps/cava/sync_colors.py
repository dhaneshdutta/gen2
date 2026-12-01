#!/usr/bin/env python3
"""
Sync CAVA visualizer gradient colors to match the current album art palette.
"""

import os
import subprocess
import sys
from PIL import Image

COVER_PATH = "/tmp/album_cover.png"
CAVA_CONF = os.path.expanduser("~/.config/cava/ncmpcpp_cava.conf")

def extract_colors(img_path):
    if not os.path.isfile(img_path):
        return "#00e5ff", "#ffd600", "#ff4081"
    try:
        im = Image.open(img_path).convert("RGB")
        im = im.resize((64, 64), Image.Resampling.LANCZOS)
        result = im.quantize(colors=12)
        palette = result.getpalette()[:36]
        colors = [tuple(palette[i:i+3]) for i in range(0, len(palette), 3)]

        def brightness(c):
            return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]

        def saturation(c):
            mx = max(c)
            mn = min(c)
            return (mx - mn) / mx if mx > 0 else 0

        # Filter out extreme blacks and whites
        vibrant = [c for c in colors if 25 < brightness(c) < 240]
        if not vibrant:
            vibrant = colors

        vibrant.sort(key=lambda c: (saturation(c), brightness(c)), reverse=True)
        primary = vibrant[0] if vibrant else (0, 229, 255)

        # Base (deep/dark tone of the primary color)
        c1 = (max(10, int(primary[0] * 0.45)), max(10, int(primary[1] * 0.45)), max(10, int(primary[2] * 0.45)))
        # Mid (vibrant primary)
        c2 = primary
        # Peak / Highlight (bright accent tone)
        c3 = (
            min(255, int(primary[0] * 1.35 + 35)),
            min(255, int(primary[1] * 1.35 + 35)),
            min(255, int(primary[2] * 1.35 + 35))
        )

        hex1 = "#{:02x}{:02x}{:02x}".format(*c1)
        hex2 = "#{:02x}{:02x}{:02x}".format(*c2)
        hex3 = "#{:02x}{:02x}{:02x}".format(*c3)
        return hex1, hex2, hex3
    except Exception:
        return "#00e5ff", "#ffd600", "#ff4081"

def update_cava_config(hex1, hex2, hex3):
    conf_content = f"""# =============================================================================
# CAVA CONFIGURATION FOR NCMPCPP SPLIT
# Dynamically synced to album art colors
# =============================================================================

[general]
framerate = 60
autosens = 1
bars = 0
bar_width = 1
bar_spacing = 1

[input]
method = pipewire
source = auto

[output]
method = noncurses
style = stereo

[color]
gradient = 1
gradient_count = 3
gradient_color_1 = '{hex1}'
gradient_color_2 = '{hex2}'
gradient_color_3 = '{hex3}'
"""
    try:
        os.makedirs(os.path.dirname(CAVA_CONF), exist_ok=True)
        with open(CAVA_CONF, "w") as f:
            f.write(conf_content)
        # Signal cava to reload colors without audio reinitialization
        subprocess.run(["pkill", "-USR2", "-x", "cava"], stderr=subprocess.DEVNULL)
    except Exception:
        pass

if __name__ == "__main__":
    img = sys.argv[1] if len(sys.argv) > 1 else COVER_PATH
    h1, h2, h3 = extract_colors(img)
    update_cava_config(h1, h2, h3)
