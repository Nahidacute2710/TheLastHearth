#!/usr/bin/env python3
"""Lô A9: tiles of Mine floor 3 and of the three Ash Forest floors (Phong cách v2).

Same atlas layout as tls_mine (scenes/main/art_tiles.gd). One idea per place, readable at a glance:
- tls_mine_f3, the Foreman's floor: black basalt over fire. Iron plates bolted on the floor, seams
  that glow deep red, riveted ribs in the walls. The only Mine floor with warm light in the ground.
- tls_forest_f1, the Ash Road: grey-brown ash earth, dead grass, grey thickets (trees: draw_forest_trees.py).
- tls_forest_f2, the Sap Wood: wine-dark loam laced with roots, black-green thickets.
- tls_forest_f3, the Moon Clearing: ash like blue snow, night-blue thickets.
Writes source_art/pixel/tilesets/<name>.pxl and the TileSet .tres (--force overwrites hand edits).
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402
from draw_ruins_scene import TRES  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
K = P.ASH_BLACK


def speckle(c, rng, n, cols):
    for _ in range(n):
        c.set(rng.randrange(16), rng.randrange(16), rng.choice(cols))
    return c


def shade_top(c, dark):
    c.rect(0, 0, 16, 2, K)
    for x in range(16):
        if x % 2 == 0:
            c.set(x, 2, K)
        elif c.get(x, 3) is not None:
            c.set(x, 3, dark)
    return c


# -------------------------------------------------------------------------------- Mine floor 3
def basalt(seed):
    rng = random.Random(300 + seed)
    c = Canvas(16, 16, P.SHADOW_PURPLE)
    speckle(c, rng, 14, (P.NIGHT, P.NIGHT, K))
    for _ in range(2):                                         # broad worn facets
        x, y = rng.randrange(1, 11), rng.randrange(1, 12)
        c.rect(x, y, rng.randrange(3, 6), 1, P.STONE_COLD)
    if seed % 4 == 1:
        c.line(0, 10, 5, 8, K)
        c.line(5, 8, 9, 11, K)
    if seed % 4 == 2:
        c.line(11, 0, 9, 5, K)
        c.line(9, 5, 13, 9, K)
    return c


def iron_plate(seed):
    c = Canvas(16, 16, P.STONE_COLD)
    c.rect(0, 0, 16, 1, P.SLATE)
    c.rect(0, 0, 1, 16, P.SLATE)
    c.rect(0, 15, 16, 1, K)
    c.rect(15, 0, 1, 16, K)
    for x, y in ((2, 2), (12, 2), (2, 12), (12, 12)):
        c.rect(x, y, 2, 2, P.NIGHT)
        c.set(x, y, P.STONE_LIGHT)
    for k in range(3):                                         # tread
        c.line(5 + k * 3, 10, 7 + k * 3, 6, P.NIGHT)
    rng = random.Random(seed)
    for _ in range(5):                                         # rust
        c.set(rng.randrange(1, 15), rng.randrange(1, 15), P.WOOD_DARK)
    return c


def ember_seam(c, seed, bright):
    rng = random.Random(seed)
    x, y = 0, rng.randrange(4, 12)
    while x < 16:
        c.set(x, y, P.EMBER_RED if rng.random() < 0.75 else P.FIRE_ORANGE if bright else P.EMBER_RED)
        c.set(x, y - 1, K)
        c.set(x, y + 1, P.WARM_SHADOW)
        x += 1
        if rng.random() < 0.45:
            y = max(2, min(13, y + rng.choice((-1, 1))))
    return c


def cinders(c):
    for x, y, w in ((3, 5, 4), (9, 8, 5), (5, 11, 3)):
        c.rect(x, y, w, 3, K)
        c.rect(x, y, w, 1, P.STONE_COLD)
        c.set(x + w // 2, y + 1, P.EMBER_RED)
    c.set(11, 9, P.FIRE_ORANGE)
    return c


def mine3_top(mask, seed):
    rng = random.Random(seed)
    c = Canvas(16, 16, K)
    speckle(c, rng, 6, (P.SHADOW_PURPLE, P.NIGHT))
    if mask & 1:
        c.rect(0, 0, 16, 2, P.STONE_COLD)
        c.rect(rng.randrange(10), 0, 4, 1, P.SLATE)
    if mask & 2:
        c.rect(14, 0, 2, 16, P.NIGHT)
        c.rect(15, 0, 1, 16, P.STONE_COLD)
    if mask & 4:
        c.rect(0, 0, 1, 16, P.SLATE)
        c.rect(1, 0, 1, 16, P.NIGHT)
    return c


def mine3_face(ends, seed, rib):
    rng = random.Random(seed)
    c = Canvas(16, 16, P.NIGHT)
    for y in range(0, 14, 5):                                  # split basalt columns
        for x in range(-2, 16, 5):
            xx = x + (y // 5) % 2 * 2
            c.rect(xx, y, 4, 4, P.SHADOW_PURPLE if (x + y) % 3 else P.STONE_COLD)
            c.rect(xx, y, 4, 1, P.STONE_COLD if (x + y) % 3 else P.SLATE)
    c.rect(0, 0, 16, 1, P.SLATE)
    if ends == 0:                                              # fire seen through a crack, not a stripe
        for x, y in ((4, 9), (5, 9), (6, 8), (7, 8), (8, 9), (9, 10), (10, 10)):
            c.set(x, y - 1, K)
            c.set(x, y, P.FIRE_ORANGE if x in (6, 7) else P.EMBER_RED)
            c.set(x, y + 1, P.WARM_SHADOW)
    c.rect(0, 14, 16, 2, K)
    for x in range(16):
        if rng.random() < 0.4:
            c.set(x, 14, P.WARM_SHADOW)
    if rib:                                                    # riveted iron rib, rusted
        c.rect(4, 0, 8, 16, P.STONE_COLD)
        c.rect(4, 0, 1, 16, P.STONE_LIGHT)
        c.rect(11, 0, 1, 16, K)
        c.rect(2, 0, 12, 3, P.SLATE)
        c.rect(2, 0, 12, 1, P.METAL)
        for y in (5, 9, 13):
            c.rect(7, y, 2, 2, K)
            c.set(7, y, P.METAL)
        c.line(9, 3, 9, 12, P.WOOD_DARK)
        c.set(9, 7, P.EMBER_RED)
    if ends & 1:
        c.rect(15, 0, 1, 15, K)
    if ends & 2:
        c.rect(0, 0, 1, 15, P.SLATE)
    return c


# ------------------------------------------------------------------------------------- Forest
FOREST = {
    "tls_forest_f1": dict(base=P.STONE_COLD, spots=(P.NIGHT, P.SLATE, P.SLATE), light=P.SLATE, drift=(P.ASH, P.ASH_LIGHT),
                          grass=P.STONE_LIGHT, root=P.NIGHT, trunk=(P.SLATE, P.ASH, P.NIGHT), glow=None, under=(P.SHADOW_PURPLE, P.NIGHT, P.STONE_COLD)),
    "tls_forest_f2": dict(base=P.WARM_SHADOW, spots=(P.WOOD_DARK, P.SHADOW_PURPLE, P.SHADOW_PURPLE), light=P.WOOD_DARK, drift=(P.BRICK, P.WOOD_MID),
                          grass=P.CLOTH_MOSS, root=P.BRICK, trunk=(P.WOOD_DARK, P.WOOD_MID, K), glow=P.FIRE_ORANGE, under=(K, P.SHADOW_PURPLE, P.CLOTH_MOSS)),
    "tls_forest_f3": dict(base=P.CLOTH_BLUE, spots=(P.HOLLOW_MID, P.STONE_COLD, P.HOLLOW_MID), light=P.HOLLOW_MID, drift=(P.HOLLOW_LIGHT, P.HUSH_MAGIC),
                          grass=P.HOLLOW_GLOW_DEEP, root=P.NIGHT, trunk=(P.HOLLOW_LIGHT, P.HOLLOW_LIGHT, P.ASH_BLACK), glow=None, under=(P.NIGHT, P.STONE_COLD, P.HOLLOW_GLOW_DEEP)),
}


def earth(s, seed):
    rng = random.Random(500 + seed)
    c = Canvas(16, 16, s["base"])
    speckle(c, rng, 12, s["spots"])
    for _ in range(2):
        x, y = rng.randrange(0, 12), rng.randrange(1, 15)
        c.rect(x, y, rng.randrange(2, 5), 1, s["light"])
    if seed % 4 == 3:                                          # a root breaking the surface
        y = rng.randrange(5, 11)
        for x in range(16):
            yy = y + round(1.6 * math.sin(x * 0.5 + seed))
            c.set(x, yy, s["root"])
            if x % 3:
                c.set(x, yy - 1, s["light"])
    return c


def drift(c, s, seed):
    rng = random.Random(seed)
    for y in range(3, 14):
        for x in range(1, 15):
            d = ((x - 8) / 6.4) ** 2 + ((y - 8.5) / 4.4) ** 2
            if d < 0.4 or (d < 1.0 and (x + y) % 2 == 0):
                c.set(x, y, s["drift"][0])
    for _ in range(4):
        c.rect(rng.randint(5, 10), rng.randint(6, 10), 2, 1, s["drift"][1])
    return c


def tuft(c, s):
    for x, y, h in ((3, 9, 4), (5, 10, 6), (7, 9, 4), (11, 13, 4), (12, 13, 6), (14, 13, 3)):
        c.line(x, y, x + (1 if x % 2 else -1), y - h, s["grass"])
        c.set(x, y + 1, s["root"])
    return c


def roots(c, s, seed):
    rng = random.Random(seed)
    for k in range(3):
        y = 3 + k * 5
        for x in range(16):
            yy = y + round(2 * math.sin(x * 0.4 + k * 2 + seed))
            c.set(x, yy, s["root"])
            c.set(x, yy + 1, K if s["root"] != P.NIGHT else s["spots"][0])
        if s["glow"] is not None:
            c.set(rng.randrange(2, 14), y, s["glow"])
    return c


def twigs(c, s):
    for a in ((3, 4, 8, 7), (6, 5, 7, 9), (9, 11, 14, 9), (11, 10, 12, 13), (2, 12, 6, 13)):
        c.line(*a, s["trunk"][1])
        c.line(a[0], a[1] + 1, a[2], a[3] + 1, s["trunk"][2])
    return c


def dapple(c, s, seed):
    """Floor right under the trees: broken shade instead of a black bar."""
    for x in range(16):
        for y in range(3):
            if (x * 3 + y * 5 + seed) % (2 + y * 2) == 0:
                c.set(x, y, s["under"][1])
    return c


def thicket(s, seed, north=False, east=False, west=False, south=False):
    """A10: ground under the trees. Not a block: black undergrowth whose open sides fray into the
    earth, with roots and brush reaching over. The trees themselves are ForestTrees."""
    rng = random.Random(seed)
    c = earth(s, 20 + seed % 5)
    deep, mid, brush = s["under"]
    depth = lambda on, k, lo, hi: 0 if not on else lo + round((hi - lo) * (0.5 + 0.5 * math.sin(k * 0.9 + seed * 1.7)) + rng.uniform(-0.7, 0.7))  # noqa: E731
    top = [depth(north, k, 1, 5) for k in range(16)]
    bot = [depth(south, k + 5, 3, 7) for k in range(16)]
    lef = [depth(west, k + 9, 1, 4) for k in range(16)]
    rig = [depth(east, k + 3, 1, 4) for k in range(16)]
    inside = lambda x, y: y >= top[x] and y < 16 - bot[x] and x >= lef[y] and x < 16 - rig[y]  # noqa: E731
    for y in range(16):
        for x in range(16):
            if inside(x, y):
                edge = not all(inside(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= x + a < 16 and 0 <= y + b < 16)
                c.set(x, y, mid if edge else deep)
    for _ in range(9):                                         # leaf litter and brush in the dark
        x, y = rng.randrange(1, 15), rng.randrange(1, 15)
        if c.get(x, y) == deep:
            c.set(x, y, mid)
            c.set(x + 1, y, brush if rng.random() < 0.4 else mid)
    if south:
        for k in range(3):                                     # roots gripping the open ground
            x, y = 2 + k * 5 + rng.randrange(3), 9 + rng.randrange(2)
            for t in range(6):
                c.set(x, y + t, s["trunk"][0] if t < 4 else s["root"])
                x += rng.choice((-1, 0, 0, 1))
        for x in range(16):                                    # soft shade at the foot, no ruled line
            if (x + seed) % 3 == 0:
                c.set(x, 15 - bot[x] + 1, mid)
    return c


def atlas(name):
    pxl = PxlFile(f"ASSET-071 {name}", "atlas", f"the-last-hearth/assets/tilesets/{name}.png", (16, 16), 8)
    if name == "tls_mine_f3":
        cells = [basalt(i) for i in range(4)] + [cinders(basalt(4)), iron_plate(7), ember_seam(basalt(5), 21, True), ember_seam(basalt(8), 33, False)]
        cells += [shade_top(basalt(9 + i), P.NIGHT) for i in range(2)] + [basalt(12 + i) for i in range(6)]
        cells += [mine3_top(m, 40 + m) for m in range(8)] + [mine3_face(m, 60 + m, False) for m in range(4)] + [mine3_face(m, 70 + m, True) for m in range(4)]
    else:
        s = FOREST[name]
        cells = [earth(s, i) for i in range(4)] + [drift(earth(s, 4), s, 5), tuft(earth(s, 5), s), roots(earth(s, 6), s, 2), twigs(earth(s, 8), s)]
        cells += [dapple(earth(s, 9 + i), s, i) for i in range(2)] + [earth(s, 12 + i) for i in range(6)]
        cells += [thicket(s, 40 + m, bool(m & 1), bool(m & 2), bool(m & 4)) for m in range(8)] + [thicket(s, 60 + m, False, bool(m % 4 & 1), bool(m % 4 & 2), True) for m in range(8)]
    for i, c in enumerate(cells):
        pxl.add(f"tile_{i:02d}", c)
    return pxl


NAMES = ("tls_mine_f3", "tls_forest_f1", "tls_forest_f2", "tls_forest_f3")


def main():
    for name in NAMES:
        out = os.path.join(ROOT, "source_art", "pixel", "tilesets", name + ".pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists; use --force to overwrite")
        else:
            atlas(name).save(out, f"A9 {name} (draw_a9_tiles.py). Cell order: scenes/main/art_tiles.gd.")
        tres = os.path.join(ROOT, "the-last-hearth", "resources", "tilesets", name + ".tres")
        if not os.path.exists(tres):
            cells = "".join(f"{x}:{y}/0 = 0\n" for y in range(4) for x in range(8))
            with open(tres, "w", newline="\n") as f:
                f.write(TRES.format(n=name, cells=cells))


if __name__ == "__main__":
    main()
