#!/usr/bin/env python3
"""Contact sheet of .pxl assets for review: every cell scaled 4x on a dark board, with gaps.

Usage: python3 tools/pixel_art/contact_sheet.py <out.png> <pxl path or filter> [...] [--scale 4]
       [--cols 8] [--tile]   (--tile: also a 6x4 patch of each atlas's floor tiles at 1x scale)
Review output only (not loaded by the game).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile, scaled, write_png  # noqa: E402
from build_art import all_sources  # noqa: E402


def sheet(cells, scale, cols, bg=P.ASH_BLACK, gap=2):
    if not cells:
        return Canvas(1, 1)
    cw = max(c.w for c in cells) * scale
    ch = max(c.h for c in cells) * scale
    cols = min(cols, len(cells))
    rows = (len(cells) + cols - 1) // cols
    out = Canvas(cols * (cw + gap * scale) + gap * scale, rows * (ch + gap * scale) + gap * scale, bg)
    for i, c in enumerate(cells):
        x = gap * scale + (i % cols) * (cw + gap * scale)
        y = gap * scale + (i // cols) * (ch + gap * scale)
        out.rect(x, y, cw, ch, P.NIGHT)
        out.paste(scaled(c, scale), x, y)
    return out


def main(argv):
    scale, cols, targets, out = 4, 8, [], None
    i = 0
    while i < len(argv):
        if argv[i] == "--scale":
            scale = int(argv[i + 1]); i += 2; continue
        if argv[i] == "--cols":
            cols = int(argv[i + 1]); i += 2; continue
        if out is None:
            out = argv[i]
        else:
            targets.append(argv[i])
        i += 1
    cells = []
    for path in sorted(all_sources()):
        if targets and not any(t in path for t in targets):
            continue
        cells += [c for _, c in PxlFile.load(path).cells]
    write_png(out, sheet(cells, scale, cols))
    print(out, len(cells), "cells")


if __name__ == "__main__":
    main(sys.argv[1:])
