#!/usr/bin/env python3
"""Bootstraps source_art/pixel/tilesets/tls_mine.pxl (ASSET-040 + ASSET-041, Mỏ tầng 1).

Run once to (re)generate the grids; afterwards the .pxl is the source and can be edited by hand.
Running this again OVERWRITES hand edits (use --force). Atlas layout = scenes/main/art_tiles.gd:
  0-3 floor, 4 ash patch, 5 pebbles, 6 crack, 7 small rubble,
  8-9 floor under a wall face, 10 rail E-W, 11 rail N-S, 12 rubble heap, 13 rail end,
  14 doorway sill E-W, 15 doorway sill N-S,
  16-23 wall top (open sides N=1 E=2 W=4), 24-27 wall face (open ends E=1 W=2),
  28-31 wall face with a timber prop (same ends).
Mine colours (ART_BIBLE 10.2): Hush group for stone; old timber in grey-green (no warm browns,
the warm group is kept for light sources in the mine).
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "source_art", "pixel", "tilesets", "tls_mine.pxl")

FLOOR = P.STONE_COLD
FLOOR_DARK = P.NIGHT
FLOOR_LIGHT = P.SLATE
ROCK = P.NIGHT
ROCK_DARK = P.ASH_BLACK
ROCK_LIGHT = P.STONE_COLD
FACE = P.SLATE
FACE_DARK = P.STONE_COLD
FACE_LIGHT = P.STONE_LIGHT
TIMBER = P.CLOTH_MOSS
TIMBER_DARK = P.SHADOW_PURPLE
TIMBER_LIGHT = P.ASH


def floor(seed):
    """Rough cave floor: packed stone with a few flat stones and dark pits, no straight seams
    (straight seams tiled into a brick wall). Low contrast so characters stay readable."""
    rng = random.Random(seed)
    c = Canvas(16, 16, FLOOR)
    # 2-3 flat stones: lit top-left edge, dark lower-right edge
    for _ in range(rng.randint(2, 3)):
        w, h = rng.randint(3, 5), rng.randint(2, 3)
        x, y = rng.randint(0, 15 - w), rng.randint(0, 15 - h)
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                corner = (xx in (x, x + w - 1)) and (yy in (y, y + h - 1))
                if not corner:
                    c.set(xx, yy, FLOOR)
        for xx in range(x + 1, x + w - 1):
            c.set(xx, y, FLOOR_LIGHT)
        c.set(x, y + 1, FLOOR_LIGHT)
        for xx in range(x + 1, x + w):
            c.set(xx, y + h, FLOOR_DARK)
        c.set(x + w - 1, y + h - 1, FLOOR_DARK)
    # small dark pits and grit (thin 2-colour dither)
    for _ in range(rng.randint(4, 7)):
        x, y = rng.randrange(16), rng.randrange(16)
        if c.get(x, y) == FLOOR:
            c.set(x, y, FLOOR_DARK)
    for _ in range(rng.randint(1, 3)):
        x, y = rng.randrange(16), rng.randrange(16)
        if c.get(x, y) == FLOOR:
            c.set(x, y, P.MOSS_STONE)
    return c


def ash_patch(seed):
    c = floor(seed)
    rng = random.Random(seed * 7)
    cx, cy = rng.randint(6, 9), rng.randint(6, 9)
    for y in range(16):
        for x in range(16):
            d = ((x - cx) / 5.5) ** 2 + ((y - cy) / 4.0) ** 2
            if d < 0.35:
                c.set(x, y, P.SLATE)
            elif d < 0.9 and (x + y) % 2 == 0:
                c.set(x, y, P.SLATE)
    for _ in range(3):
        c.set(cx + rng.randint(-2, 2), cy + rng.randint(-1, 1), P.ASH)
    return c


def pebbles(seed):
    c = floor(seed)
    rng = random.Random(seed * 11)
    for _ in range(4):
        x, y = rng.randint(2, 12), rng.randint(2, 12)
        w = rng.choice([1, 2])
        c.rect(x, y, w + 1, 1, FACE)
        c.set(x, y, FACE_LIGHT)
        c.rect(x, y + 1, w + 1, 1, FLOOR_DARK)
    return c


def crack(seed):
    c = floor(seed)
    rng = random.Random(seed * 13)
    x, y = rng.randint(2, 5), rng.randint(2, 4)
    while x < 15 and y < 15:
        c.set(x, y, P.ASH_BLACK)
        if rng.random() < 0.5:
            x += 1
        else:
            y += 1
        if rng.random() < 0.15:
            c.set(x + 1, y - 1, FLOOR_DARK)
    return c


def small_rubble(seed):
    c = floor(seed)
    for (x, y, w) in [(4, 7, 3), (8, 9, 4), (6, 11, 2), (10, 6, 2)]:
        c.rect(x, y, w, 2, FACE)
        c.rect(x, y, w, 1, FACE_LIGHT)
        c.rect(x, y + 2, w, 1, P.ASH_BLACK)
        c.set(x + w - 1, y + 1, FACE_DARK)
    return c


def floor_shadow(seed):
    c = floor(seed)
    for x in range(16):
        c.set(x, 0, P.ASH_BLACK)
        c.set(x, 1, FLOOR_DARK)
        if x % 2 == seed % 2:
            c.set(x, 2, FLOOR_DARK)
    return c


def rail(vertical):
    c = floor(31)
    # sleepers (grey-green timber), then two rails
    for i in range(0, 16, 4):
        if vertical:
            c.rect(2, i + 1, 12, 2, TIMBER)
            c.rect(2, i + 1, 12, 1, TIMBER_LIGHT)
            c.rect(2, i + 3, 12, 1, FLOOR_DARK)
        else:
            c.rect(i + 1, 2, 2, 12, TIMBER)
            c.rect(i + 1, 2, 1, 12, TIMBER_LIGHT)
            c.rect(i + 3, 2, 1, 12, FLOOR_DARK)
    for r in (4, 11):
        for t in range(16):
            if vertical:
                c.set(r, t, P.METAL)
                c.set(r + 1, t, P.SLATE)
            else:
                c.set(t, r, P.METAL)
                c.set(t, r + 1, P.SLATE)
    return c


def rail_end():
    c = rail(False)
    c.rect(9, 0, 7, 16, FLOOR)
    c.paste(floor(41).shifted(0, 0), 0, 0) if False else None
    for y in range(2, 14):
        c.set(9, y, TIMBER_DARK)
    c.rect(8, 3, 3, 10, TIMBER)
    c.rect(8, 3, 1, 10, TIMBER_LIGHT)
    c.rect(11, 3, 1, 10, P.ASH_BLACK)
    return c


def rubble_heap():
    c = floor(53)
    stones = [(3, 9, 5, 4), (7, 6, 6, 5), (2, 4, 4, 3), (10, 10, 4, 3), (6, 11, 4, 3)]
    for (x, y, w, h) in stones:
        c.rect(x, y, w, h, FACE)
        c.rect(x, y, w, 1, FACE_LIGHT)
        c.rect(x, y, 1, h, FACE_LIGHT)
        c.rect(x + w - 1, y + 1, 1, h - 1, FACE_DARK)
        c.rect(x, y + h, w, 1, P.ASH_BLACK)
    return c


def sill(vertical):
    c = floor(67)
    if vertical:
        c.rect(0, 0, 2, 16, TIMBER)
        c.rect(14, 0, 2, 16, TIMBER)
        c.rect(0, 0, 1, 16, TIMBER_LIGHT)
        c.rect(15, 0, 1, 16, TIMBER_DARK)
    else:
        c.rect(0, 0, 16, 2, TIMBER)
        c.rect(0, 14, 16, 2, TIMBER)
        c.rect(0, 0, 16, 1, TIMBER_LIGHT)
        c.rect(0, 15, 16, 1, TIMBER_DARK)
    return c


def rock_mass(seed):
    """Solid rock seen from above (the top of a wall)."""
    rng = random.Random(seed)
    c = Canvas(16, 16, ROCK)
    for _ in range(5):
        x, y = rng.randrange(16), rng.randrange(16)
        c.set(x, y, ROCK_DARK)
        c.set((x + 1) % 16, y, ROCK_DARK)
    for _ in range(3):
        x, y = rng.randrange(16), rng.randrange(16)
        c.set(x, y, P.SHADOW_PURPLE)
    return c


def wall_top(mask):
    c = rock_mass(100 + mask)
    if mask & 1:  # open to the north: lit rim
        for x in range(16):
            c.set(x, 0, FACE)
            c.set(x, 1, FACE_DARK)
    if mask & 4:  # open to the west: lit rim
        for y in range(16):
            c.set(0, y, FACE)
            c.set(1, y, FACE_DARK)
    if mask & 2:  # open to the east: shaded rim
        for y in range(16):
            c.set(15, y, FACE_DARK)
            c.set(14, y, ROCK_DARK)
    if mask & 1 and mask & 4:
        c.set(0, 0, FACE)
    return c


def wall_face(ends, beam=False):
    """6 px of rock top, then a 10 px stone face with strata, lit from the top-left."""
    rng = random.Random(200 + ends + (10 if beam else 0))
    c = rock_mass(300 + ends)
    c.rect(0, 5, 16, 1, FACE_LIGHT)          # top edge of the face catches the light
    c.rect(0, 6, 16, 10, FACE)
    for y in (9, 13):                         # strata lines
        for x in range(16):
            if rng.random() < 0.8:
                c.set(x, y, FACE_DARK)
        for x in range(16):
            if c.get(x, y - 1) == FACE and rng.random() < 0.3:
                c.set(x, y - 1, FACE_LIGHT)
    c.rect(0, 15, 16, 1, FACE_DARK)          # foot of the wall
    for _ in range(3):
        x, y = rng.randrange(16), rng.randint(7, 14)
        c.set(x, y, P.STONE_COLD)
    if ends & 2:  # open to the west: lit corner
        c.rect(0, 5, 1, 11, FACE_LIGHT)
    if ends & 1:  # open to the east: shaded corner
        c.rect(15, 5, 1, 11, FACE_DARK)
        c.rect(14, 6, 1, 10, P.STONE_COLD) if False else None
    if beam:
        for px in (2, 11):
            c.rect(px, 4, 3, 12, TIMBER)
            c.rect(px, 4, 1, 12, TIMBER_LIGHT)
            c.rect(px + 2, 5, 1, 11, TIMBER_DARK)
        c.rect(1, 4, 14, 2, TIMBER)
        c.rect(1, 4, 14, 1, TIMBER_LIGHT)
        c.rect(1, 6, 14, 1, TIMBER_DARK)
        c.set(3, 5, P.ASH_BLACK)   # bolts
        c.set(12, 5, P.ASH_BLACK)
    return c


def cells():
    out = []
    out += [(f"floor_{i}", floor(i + 1)) for i in range(4)]
    out += [("ash_patch", ash_patch(9)), ("pebbles", pebbles(10)), ("crack", crack(11)), ("small_rubble", small_rubble(12))]
    out += [("floor_shadow_0", floor_shadow(2)), ("floor_shadow_1", floor_shadow(3))]
    out += [("rail_ew", rail(False)), ("rail_ns", rail(True)), ("rubble_heap", rubble_heap()), ("rail_end", rail_end())]
    out += [("sill_ew", sill(False)), ("sill_ns", sill(True))]
    out += [(f"wall_top_{m}", wall_top(m)) for m in range(8)]
    out += [(f"wall_face_{e}", wall_face(e)) for e in range(4)]
    out += [(f"wall_face_beam_{e}", wall_face(e, True)) for e in range(4)]
    return out


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        sys.exit(f"{OUT} exists (hand edits?); use --force to overwrite")
    pxl = PxlFile("ASSET-040 tls_mine", "atlas", "the-last-hearth/assets/tilesets/tls_mine.png", (16, 16), 8)
    for name, c in cells():
        pxl.add(name, c)
    pxl.save(OUT, __doc__.split("\n")[1] + "\nGrid characters: see tools/pixel_art/palette.py.")
    print(OUT)


if __name__ == "__main__":
    main()
