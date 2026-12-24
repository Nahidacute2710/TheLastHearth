#!/usr/bin/env python3
"""Phong cách v2 S2 (A4): Mine floor 2 tiles, derived from tls_mine.pxl (floor 1).

Floor 2 is deeper and richer in coal: the floor is darker with coal dust and grit, the walls carry
black coal seams with a few cold glints, and the timber props are older (darker). Same atlas
layout as tls_mine (scenes/main/art_tiles.gd). Writes source_art/pixel/tilesets/tls_mine_f2.pxl
(edit by hand afterwards; --force overwrites). Re-run after editing tls_mine.pxl to re-derive.
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "tilesets", "tls_mine.pxl")
OUT = os.path.join(ROOT, "source_art", "pixel", "tilesets", "tls_mine_f2.pxl")

DEEPER = {P.STONE_COLD: P.SHADOW_PURPLE, P.SLATE: P.STONE_COLD, P.MOSS_STONE: P.SLATE,
          P.CLOTH_MOSS: P.SHADOW_PURPLE, P.ASH: P.SLATE}


def coal_seam(c, rng, rows):
    """A wavy black coal seam across the tile with a few cold glints."""
    y = rng.choice(rows)
    for x in range(16):
        if rng.random() < 0.25:
            y = max(rows[0], min(rows[-1], y + rng.choice((-1, 1))))
        c.set(x, y - 1, P.NIGHT)
        c.set(x, y, P.ASH_BLACK)
        c.set(x, y + 1, P.ASH_BLACK)
        c.set(x, y + 2, P.NIGHT)
        if rng.random() < 0.32:  # art S3: glints brighter and more often (coal that sparkles)
            c.set(x, y, P.ASH_WHITE if rng.random() < 0.5 else P.STONE_LIGHT)


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        sys.exit(f"{OUT} exists (hand edits?); use --force to overwrite")
    src = PxlFile.load(SRC)
    pxl = PxlFile("ASSET-046 tls_mine_f2", "atlas", "the-last-hearth/assets/tilesets/tls_mine_f2.png", (16, 16), 8)
    for i, (name, cell) in enumerate(src.cells):
        c = cell.copy()
        rng = random.Random(1000 + i)
        if name.startswith("floor") or name in ("ash_patch", "pebbles", "crack", "small_rubble"):
            c.recolor({P.MOSS_STONE: P.NIGHT})
            for _ in range(3):  # coal dust
                x, y = rng.randrange(16), rng.randrange(16)
                c.set(x, y, P.ASH_BLACK if rng.random() < 0.7 else P.SHADOW_PURPLE)
            for _ in range(rng.randint(1, 2)):  # coal lumps, a cold glint on top
                x, y = rng.randrange(1, 14), rng.randrange(1, 14)
                c.rect(x, y, 2, 2, P.ASH_BLACK)
                c.set(x, y, P.SLATE)
                c.set(x, y + 2, P.NIGHT)
        elif name.startswith("wall_face"):
            c.recolor(DEEPER)
            coal_seam(c, rng, list(range(4, 10)))
        elif name.startswith("wall_top"):
            if rng.random() < 0.35:
                coal_seam(c, rng, list(range(3, 12)))
        else:
            c.recolor({P.MOSS_STONE: P.NIGHT})
        pxl.add(name, c)
    pxl.save(OUT, __doc__.split("\n")[0] + "\nGrid characters: see tools/pixel_art/palette.py.")
    print(OUT)


if __name__ == "__main__":
    main()
