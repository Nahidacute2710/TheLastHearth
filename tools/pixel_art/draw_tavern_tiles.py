#!/usr/bin/env python3
"""Phong cách v2 S2 (A3): bootstraps source_art/pixel/tilesets/tls_tavern.pxl, the tavern's tiles.

Same atlas layout as tls_mine (scenes/main/art_tiles.gd picks the tile from the neighbours):
  0-3 plank floor, 4 worn pale planks, 5 knot + nails, 6 scuffs, 7 spilt straw,
  8-9 floor under a wall face, 10-15 spare floor variants (unused by ArtTiles),
  16-23 wall top (open sides N=1 E=2 W=4), 24-27 wall face (open ends E=1 W=2),
  28-31 wall face with a timber post (same ends).
Warm group only (ART_BIBLE 10.11: the tavern is the warm, lived-in place): oak planks, brick and
plaster walls over a wood wainscot, dark old beams. Low contrast floor so people stay readable.
Running this again OVERWRITES hand edits (use --force).
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "source_art", "pixel", "tilesets", "tls_tavern.pxl")

PLANK = P.WOOD_MID
PLANK_DARK = P.WOOD_DARK
PLANK_LIGHT = P.WOOD_LIGHT
SEAM = P.WARM_SHADOW
BEAM = P.WARM_SHADOW
BEAM_LIGHT = P.WOOD_DARK
BRICK = P.BRICK
MORTAR = P.WARM_SHADOW
PLASTER = P.SKIN_DARK


def floor(seed):
    """Wide oak planks running east-west, two per tile (8 px), few joints, quiet grain: the floor
    is the backdrop of the tavern and must not fight the people on it."""
    rng = random.Random(seed)
    c = Canvas(16, 16, PLANK)
    for row in range(2):
        y0 = row * 8
        c.rect(0, y0 + 7, 16, 1, SEAM)                     # gap between planks
        c.rect(0, y0 + 6, 16, 1, PLANK_DARK)               # plank edge in shade
        if (seed + row) % 3 == 0:                          # a plank end now and then
            joint = (seed * 5 + row * 7) % 16
            c.rect(joint, y0, 1, 7, SEAM)
            c.set((joint + 1) % 16, y0 + 1, PLANK_LIGHT)
        for _ in range(rng.randint(1, 2)):               # grain streaks
            gx, gy = rng.randrange(12), y0 + rng.randint(1, 4)
            c.rect(gx, gy, rng.randint(3, 5), 1, PLANK_DARK)
    return c


def worn(seed):
    """Plank worn pale where feet pass."""
    c = floor(seed)
    rng = random.Random(seed * 13)
    for y in (2, 3, 10, 11):
        x0 = rng.randrange(3, 7)
        for x in range(x0, x0 + rng.randint(5, 8)):
            if c.get(x, y) == PLANK:
                c.set(x, y, PLANK_LIGHT)
    return c


def knot(seed):
    c = floor(seed)
    c.set(6, 5, SEAM)
    c.set(7, 5, PLANK_DARK)
    c.set(6, 6, PLANK_DARK)
    c.set(2, 1, P.METAL)
    c.set(13, 1, P.METAL)
    c.set(2, 9, P.METAL)
    return c


def scuffs(seed):
    c = floor(seed)
    rng = random.Random(seed * 3)
    for _ in range(3):
        x, y = rng.randrange(15), rng.randrange(16)
        if c.get(x, y) != SEAM:
            c.set(x, y, PLANK_LIGHT)
            c.set(x + 1, y, PLANK_LIGHT)
    return c


def straw(seed):
    c = floor(seed)
    rng = random.Random(seed * 11)
    for _ in range(3):
        x, y = rng.randrange(14), rng.randrange(15)
        c.set(x, y, P.GOLD)
        c.set(x + 1, y + (1 if rng.random() < 0.5 else 0), P.FIRE_YELLOW if rng.random() < 0.3 else P.GOLD)
    return c


def floor_shadow(seed):
    c = floor(seed)
    c.rect(0, 0, 16, 2, SEAM)
    c.rect(0, 2, 16, 1, PLANK_DARK)
    for x in range(0, 16, 2):
        c.set(x, 3, PLANK_DARK)
    return c


def wall_top(mask):
    """The top of a wall seen from above: an old dark beam with grain; lit rims on open sides."""
    c = Canvas(16, 16, BEAM)
    for y in (3, 8, 12):
        c.rect(1, y, 14, 1, BEAM_LIGHT)
    c.rect(0, 15, 16, 1, P.NIGHT)
    if mask & 1:
        c.rect(0, 0, 16, 1, P.WOOD_MID)
        c.rect(0, 1, 16, 1, BEAM_LIGHT)
    if mask & 2:
        c.rect(15, 0, 1, 16, P.NIGHT)
    if mask & 4:
        c.rect(0, 0, 1, 16, P.WOOD_MID)
    return c


def wall_face(ends, post=False):
    """Front of a wall: dark beam, brick and plaster band, wood wainscot, shadow at the foot."""
    c = Canvas(16, 16, PLASTER)
    c.rect(0, 0, 16, 2, BEAM)
    c.rect(0, 2, 16, 1, BEAM_LIGHT)
    for y0 in (3, 6):                                   # two brick courses, staggered
        c.rect(0, y0 + 2, 16, 1, MORTAR)
        shift = 0 if y0 == 3 else 3
        for x in range(shift, 16, 6):
            c.rect(x, y0, 1, 2, MORTAR)
        for x in range(16):
            if c.get(x, y0) == PLASTER:
                c.set(x, y0, BRICK)
                c.set(x, y0 + 1, BRICK)
        for x in range(shift + 1, 16, 6):
            c.set(x, y0, P.WOOD_MID)                   # lit top-left of each brick
    c.rect(0, 9, 16, 1, PLANK_LIGHT)                   # wainscot rail
    c.rect(0, 10, 16, 5, PLANK)
    for x in (0, 5, 10, 15):
        c.rect(x, 10, 1, 5, PLANK_DARK)
    c.rect(0, 15, 16, 1, SEAM)
    if ends & 1:
        c.rect(15, 0, 1, 16, P.NIGHT)
    if ends & 2:
        c.rect(0, 0, 1, 16, BEAM_LIGHT)
    if post:
        c.rect(6, 0, 4, 16, BEAM)
        c.rect(6, 0, 1, 16, P.WOOD_MID)
        c.rect(9, 0, 1, 16, P.NIGHT)
        c.set(7, 4, P.METAL)
        c.set(7, 11, P.METAL)
    return c


def cells():
    out = [(f"floor_{i}", floor(i + 1)) for i in range(4)]
    out += [("worn", worn(5)), ("knot", knot(6)), ("scuffs", scuffs(7)), ("straw", straw(8))]
    out += [("floor_shadow_0", floor_shadow(9)), ("floor_shadow_1", floor_shadow(10))]
    out += [(f"spare_{i}", floor(11 + i)) for i in range(6)]
    out += [(f"wall_top_{m}", wall_top(m)) for m in range(8)]
    out += [(f"wall_face_{e}", wall_face(e)) for e in range(4)]
    out += [(f"wall_face_post_{e}", wall_face(e, True)) for e in range(4)]
    return out


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        sys.exit(f"{OUT} exists (hand edits?); use --force to overwrite")
    pxl = PxlFile("ASSET-045 tls_tavern", "atlas", "the-last-hearth/assets/tilesets/tls_tavern.png", (16, 16), 8)
    for name, c in cells():
        pxl.add(name, c)
    pxl.save(OUT, __doc__.split("\n")[0] + "\nGrid characters: see tools/pixel_art/palette.py.")
    print(OUT)


if __name__ == "__main__":
    main()
