#!/usr/bin/env python3
"""
High-performance terminal cover art renderer.
Renders 24-bit RGB cover art using Unicode half-blocks (▀) with exact dimensions and zero latency.
"""
import os
import sys
from PIL import Image

def render(img_path, width, height, pad_spaces=""):
    if not os.path.isfile(img_path):
        return []
    try:
        im = Image.open(img_path).convert("RGB")
        # For half blocks, 1 column = 1 pixel wide; 1 row = 2 pixels high
        im = im.resize((width, height * 2), Image.Resampling.BILINEAR)
        pixels = im.load()
        lines = []
        for y in range(0, height * 2, 2):
            row_parts = [pad_spaces]
            last_fg = None
            last_bg = None
            for x in range(width):
                r1, g1, b1 = pixels[x, y]
                r2, g2, b2 = pixels[x, y + 1]
                fg = (r1, g1, b1)
                bg = (r2, g2, b2)
                if fg != last_fg:
                    row_parts.append(f"\033[38;2;{r1};{g1};{b1}m")
                    last_fg = fg
                if bg != last_bg:
                    row_parts.append(f"\033[48;2;{r2};{g2};{b2}m")
                    last_bg = bg
                row_parts.append("▀")
            row_parts.append("\033[0m")
            lines.append("".join(row_parts))
        return lines
    except Exception:
        return []

if __name__ == "__main__":
    if len(sys.argv) < 4:
        sys.exit(1)
    img_path = sys.argv[1]
    w = int(sys.argv[2])
    h = int(sys.argv[3])
    pad = sys.argv[4] if len(sys.argv) > 4 else ""
    output = render(img_path, w, h, pad)
    if output:
        print("\n".join(output))
