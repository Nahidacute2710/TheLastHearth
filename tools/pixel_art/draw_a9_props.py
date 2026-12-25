#!/usr/bin/env python3
"""Lô A9: v2 art for the props that were still drawn by code or by placeholder textures.

Shared (Mine, Tavern, all areas): the Whispers altar, the page on the floor, lift, stuck coal cart,
hook ring, walls that can break, pits, valves, lectern, hiring board, boss brazier, boss-fight props.
Forest: lantern, dead tree, trunk, berry bush, campfire, exit, glowing heart, puzzle pieces.
Rule of the style: anything warm is something the Fire still owns; the rest is cold stone or dead
wood. Patches (`patch_*`, 48x48) are nine-slice: 16 px corners, the middle repeats (ArtStyle.draw_patch).
Writes source_art/pixel/props/env_<name>.pxl (--force overwrites hand edits).
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402
from draw_ruins_scene import done, flame  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "props")
FORCE = "--force" in sys.argv
W, L, M, D, K = P.ASH_WHITE, P.METAL, P.STONE_LIGHT, P.SLATE, P.ASH_BLACK
BARK, BARK_L, BARK_D = P.BRICK, P.WOOD_MID, P.WARM_SHADOW
DEAD, DEAD_L, DEAD_D = P.STONE_COLD, P.ASH, P.NIGHT          # ash-grey dead wood


def limb(c, x0, y0, x1, y1, w0, w1, col, light=None, dark=None):
    """A branch that tapers from w0 to w1, lit on its left/top edge, dark on the other."""
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    flat = abs(x1 - x0) > abs(y1 - y0)
    for k in range(n + 1):
        x, y = round(x0 + (x1 - x0) * k / n), round(y0 + (y1 - y0) * k / n)
        w = max(1, round(w0 + (w1 - w0) * k / n))
        for q in range(w):
            v = light if light is not None and q == 0 and w > 1 else dark if dark is not None and q == w - 1 and w > 2 else col
            c.set(x if flat else x - w // 2 + q, y - w // 2 + q if flat else y, v)


# ------------------------------------------------------------------------------ shared props
def altar(lit):
    """The Whispers of the Flame: a kneeling-stone with two cupped stone hands holding the fire."""
    c = Canvas(32, 48)
    c.rect(5, 41, 22, 4, D)
    c.rect(5, 41, 22, 1, M)
    c.rect(7, 38, 18, 3, M)
    c.rect(7, 38, 18, 1, L)
    c.poly([(11, 26), (21, 26), (23, 38), (9, 38)], M)       # waisted pedestal
    c.poly([(11, 26), (13, 26), (12, 38), (9, 38)], L)
    c.poly([(19, 26), (21, 26), (23, 38), (20, 38)], D)
    c.poly([(16, 28), (19, 32), (17, 36), (15, 36), (13, 32)], K)   # carved flame, inlaid
    c.poly([(16, 30), (18, 33), (16, 36), (14, 33)], P.FIRE_ORANGE if lit else P.WOOD_MID)
    # Two hands cupped around the bowl.
    for s in (-1, 1):
        x = 16 + s * 7
        c.poly([(x, 26), (x + s * 3, 21), (x + s * 3, 14), (x + s, 12), (x - s, 17), (x - s * 4, 24)], M if s < 0 else D)
        for k in range(3):
            fx = x + s * (2 - k * 2)
            c.rect(fx, 12 + k * 3, 1, 7, L if s < 0 else M)
    c.poly([(8, 22), (24, 22), (20, 27), (12, 27)], P.STONE_COLD)
    c.rect(8, 21, 17, 1, L)
    if lit:
        flame(c, 16, 23, 17)
        c.set(12, 7, P.FIRE_YELLOW)
        c.set(20, 4, P.FIRE_ORANGE)
        c.rect(10, 21, 13, 1, P.FIRE_ORANGE)
        for y in (15, 18):                                   # warm light on the palms
            c.set(11, y, P.FIRE_YELLOW)
            c.set(21, y, P.FIRE_ORANGE)
    else:
        c.rect(11, 20, 11, 2, P.ASH)
        c.rect(13, 19, 6, 1, P.ASH_LIGHT)
        c.set(15, 20, P.EMBER_RED)
        c.set(16, 17, P.ASH)
        c.set(17, 14, P.ASH)
    return done(c, 16, 45, 12)


def note():
    """A torn page with a red wax seal, one corner curled, lying on the floor."""
    c = Canvas(16, 16)
    c.poly([(3, 3), (12, 1), (14, 11), (5, 14)], P.ASH_WHITE)
    c.poly([(12, 1), (14, 11), (13, 11), (11, 2)], P.ASH_LIGHT)
    c.poly([(3, 3), (6, 2), (5, 6)], P.SKIN_LIGHT)            # curled corner
    c.set(6, 3, P.ASH)
    for y, a, b in ((5, 7, 11), (7, 6, 11), (9, 6, 10)):
        c.line(a, y, b, y - 1, P.WOOD_DARK)
    c.rect(10, 10, 3, 3, P.EMBER_RED)
    c.set(10, 10, P.DANGER)
    c.rect(4, 13, 3, 1, None)
    c.outline(P.WOOD_DARK)
    c.shadow(9, 15, 5, 0)
    return c


def lift(on):
    """Mine lift: a timber head-frame with a pulley wheel over an iron cage."""
    c = Canvas(32, 48)
    for x, col in ((3, BARK_L), (26, BARK)):
        c.rect(x, 8, 3, 37, col)
        c.rect(x, 8, 1, 37, P.WOOD_LIGHT if x == 3 else BARK_L)
    c.rect(2, 7, 28, 4, P.WOOD_MID)
    c.rect(2, 7, 28, 1, P.WOOD_LIGHT)
    c.rect(2, 10, 28, 1, BARK_D)
    c.ellipse(16, 8, 6, 6, D)                                 # pulley wheel
    c.ellipse(16, 8, 4, 4, K)
    for a in range(4):
        c.line(16, 8, round(16 + 5 * math.cos(a * 1.57 + 0.6)), round(8 + 5 * math.sin(a * 1.57 + 0.6)), M)
    c.rect(15, 7, 2, 2, L)
    c.rect(16, 13, 1, 7, L)                                   # cable
    c.rect(7, 19, 18, 25, K)
    c.rect(7, 19, 18, 3, D)
    c.rect(7, 19, 18, 1, L)
    c.rect(7, 41, 18, 3, D)
    for x in range(7, 25, 4):
        c.rect(x, 22, 1, 19, M)
    c.rect(24, 22, 1, 19, D)
    c.rect(7, 31, 18, 1, D)
    c.line(3, 24, 6, 20, BARK_D)
    c.line(28, 24, 25, 20, BARK_D)
    c.rect(27, 14, 4, 6, P.WOOD_DARK)                         # the lamp says whether it runs
    c.rect(28, 15, 2, 4, P.FIRE_YELLOW if on else P.STONE_COLD)
    if on:
        c.set(28, 15, P.FIRE_CORE)
        for x in (10, 14, 18):                                # warm light through the bars
            c.rect(x, 38, 2, 3, P.EMBER_RED)
    return done(c, 16, 45, 13)


def big_cart():
    """A coal cart jammed across the way, seen from above, iron rings for the hook on its side."""
    c = Canvas(48, 64)
    c.rect(9, 8, 30, 46, P.WOOD_DARK)
    c.rect(9, 8, 30, 2, BARK_L)
    c.rect(9, 8, 2, 46, BARK_L)
    c.rect(37, 10, 2, 44, BARK_D)
    c.rect(9, 52, 30, 4, BARK_D)
    c.rect(12, 11, 24, 40, K)
    rng = random.Random(4)
    for k in range(26):                                       # heaped coal, cold glints
        x, y, r = rng.randrange(14, 33), rng.randrange(13, 48), rng.choice((2, 3, 3, 4))
        c.ellipse(x, y, r, r - 0.5, P.SHADOW_PURPLE if k % 3 else P.NIGHT)
        c.set(x - 1, y - r + 1, P.SLATE)
        if k % 6 == 0:
            c.set(x, y - 1, P.HUSH_MAGIC)
    for y in (17, 32, 46):
        c.rect(8, y, 32, 3, D)
        c.rect(8, y, 32, 1, M)
        for x in (10, 37):
            c.set(x, y + 1, L)
    for y in (14, 44):
        for x in (4, 39):
            c.rect(x, y, 5, 9, D)
            c.rect(x, y, 5, 1, L)
            c.rect(x + 1, y + 3, 3, 3, K)
    for x in (14, 34):
        c.ellipse(x, 28, 4.5, 4.5, P.GOLD)
        c.ellipse(x, 28, 2.5, 2.5, K)
        c.set(x - 2, 25, P.FIRE_CORE)
    c.line(20, 50, 26, 57, BARK_L)                            # a snapped plank under a wheel
    return done(c, 24, 58, 17)


def hook_ring():
    c = Canvas(16, 24)
    c.rect(5, 1, 6, 7, D)
    c.rect(5, 1, 6, 1, L)
    c.rect(5, 1, 1, 7, M)
    c.set(6, 6, K)
    c.set(9, 6, K)
    c.ellipse(8, 14, 5.5, 5.5, M)
    c.ellipse(8, 14, 3.2, 3.2, None)
    c.line(4, 11, 6, 9, W)
    c.rect(7, 7, 2, 3, L)
    c.set(12, 17, P.WOOD_MID)
    c.set(11, 18, P.WOOD_MID)
    return done(c)


def patch_pit(warm):
    """Hole with a broken rock lip; depth fades to black. Warm = embers breathe under the ash."""
    c = Canvas(48, 48, K)
    rng = random.Random(9 if warm else 5)
    lip, lip_l, lip_d = (P.WOOD_DARK, BARK, BARK_D) if warm else (P.STONE_COLD, D, P.NIGHT)
    for i in range(48):
        for side in range(4):
            depth = 3 + (i * 7 + side * 5) % 4 + (1 if rng.random() < 0.3 else 0)
            for q in range(depth):
                x, y = [(i, q), (i, 47 - q), (q, i), (47 - q, i)][side]
                if side == 1 and q > 1:
                    continue
                v = lip_l if q == 0 else lip if q < depth - 1 else lip_d
                if c.get(x, y) in (K, None, lip_d):
                    c.set(x, y, v)
    for i in range(3, 45):                                    # the far wall of the hole
        for q in range(6, 6 + (i * 5) % 5 + 3):
            if c.get(i, q) == K:
                c.set(i, q, P.NIGHT if (i + q) % 3 else lip_d)
    if warm:
        for _ in range(34):
            x, y = rng.randrange(7, 41), rng.randrange(12, 43)
            c.set(x, y, rng.choice((P.EMBER_RED, P.EMBER_RED, P.WARM_SHADOW, P.FIRE_ORANGE)))
        for y in (18, 30, 38):
            for x in range(8, 40):
                if (x * 3 + y) % 7 < 3:
                    c.set(x, y + (x // 6) % 2, P.WARM_SHADOW)
    return c


def patch_rock(kind):
    """Loose rock wall. cracked: light leaks through the cracks. illusion: a wall a little too even."""
    c = Canvas(48, 48, P.STONE_COLD)
    rng = random.Random(2 if kind == "cracked" else 3)
    y = 0
    r = 0
    while y < 48:
        h = 8
        x = -4 if r % 2 else 0
        while x < 48:
            w = 8 if kind == "illusion" else rng.choice((6, 8, 10))
            c.rect(x, y, w - 1, h - 1, D if (x // 8 + r) % 3 else P.STONE_COLD)
            c.rect(x, y, w - 1, 1, M)
            c.rect(x, y, 1, h - 1, P.ASH if kind == "cracked" else D)
            c.rect(x, y + h - 1, w, 1, P.NIGHT)
            c.rect(x + w - 1, y, 1, h, P.NIGHT)
            x += w
        y += h
        r += 1
    if kind == "cracked":
        for pts in ([(24, 0), (20, 11), (27, 19), (22, 30), (25, 47)], [(20, 11), (8, 17), (0, 15)], [(27, 19), (38, 24), (47, 22)], [(22, 30), (12, 38), (3, 37)]):
            for a, b in zip(pts, pts[1:]):
                c.line(*a, *b, K)
                c.line(a[0] + 1, a[1], b[0] + 1, b[1], P.EMBER_RED)
        for x, y2 in ((21, 11), (27, 20), (23, 30), (38, 24), (9, 17)):
            c.set(x, y2, P.FIRE_ORANGE)
    else:
        for _ in range(26):                                   # faint shimmer: ash that hangs still
            c.set(rng.randrange(48), rng.randrange(48), P.HOLLOW_LIGHT)
    return c


def rubble(n):
    c = Canvas(24, 16)
    rng = random.Random(n)
    for x, y, w, h in ((3, 7, 8, 6), (11, 5, 9, 8), (7, 2, 7, 6), (17, 10, 5, 4)) if n == 0 else ((2, 10, 5, 4), (9, 11, 4, 3), (15, 9, 6, 5)):
        c.poly([(x, y + h), (x + 1, y + 1), (x + w // 2, y), (x + w, y + 2), (x + w, y + h)], D)
        c.line(x + 1, y + 1, x + w // 2, y, L)
        c.rect(x + 1, y + 2, 2, 2, M)
        c.rect(x + 1, y + h - 1, w - 1, 1, P.STONE_COLD)
        if rng.random() < 0.6:
            c.set(x + w // 2, y + h // 2, K)
    return done(c, 12, 14, 9)


def valve(i):
    """Pipe stub with a spoked wheel; notches under it say which gauge it turns."""
    c = Canvas(24, 32)
    c.rect(9, 14, 6, 15, D)
    c.rect(9, 14, 2, 15, M)
    c.rect(7, 26, 10, 3, P.STONE_COLD)
    c.rect(7, 26, 10, 1, M)
    c.ellipse(12, 10, 8.5, 8.5, P.EMBER_RED)
    c.ellipse(12, 10, 6, 6, K)
    c.line(5, 10, 19, 10, P.EMBER_RED)
    c.line(12, 3, 12, 17, P.EMBER_RED)
    c.rect(11, 9, 3, 3, L)
    for a in range(200, 300, 12):
        c.set(round(12 + 7.6 * math.cos(math.radians(a))), round(10 + 7.6 * math.sin(math.radians(a))), P.FIRE_ORANGE)
    for n in range(i + 1):
        c.rect(12 - (i + 1) * 2 + n * 4 + 1, 20, 2, 5, W)
    return done(c, 12, 29, 7)


def gauge():
    c = Canvas(24, 24)
    c.ellipse(12, 12, 10, 10, P.WOOD_MID)
    c.ellipse(12, 12, 9, 9, P.WOOD_LIGHT)
    c.ellipse(12, 12.5, 8, 8, P.ASH_WHITE)
    c.ellipse(12, 13, 7, 7, P.ASH_LIGHT)
    for a in range(180, 361, 45):
        r = math.radians(a)
        c.set(round(12 + 6 * math.cos(r)), round(12 + 6 * math.sin(r)), P.HEAL if a == 270 else D)
    c.rect(11, 4, 2, 3, P.HEAL)
    c.rect(8, 17, 8, 2, M)
    c.outline(P.WOOD_DARK)
    return c


def lectern():
    c = Canvas(32, 32)
    c.rect(13, 17, 6, 11, P.WOOD_MID)
    c.rect(13, 17, 2, 11, P.WOOD_LIGHT)
    c.rect(18, 17, 1, 11, P.WOOD_DARK)
    c.rect(9, 27, 14, 3, P.WOOD_DARK)
    c.rect(9, 27, 14, 1, P.WOOD_MID)
    c.poly([(6, 11), (26, 11), (28, 18), (4, 18)], P.WOOD_DARK)
    c.poly([(7, 9), (15, 11), (15, 17), (5, 16)], W)
    c.poly([(17, 11), (25, 9), (27, 16), (17, 17)], P.ASH_LIGHT)
    c.rect(15, 10, 2, 8, P.EMBER_RED)
    for y in (12, 14):
        c.line(8, y, 13, y + 1, P.WOOD_MID)
        c.line(19, y + 1, 24, y, P.WOOD_MID)
    c.rect(16, 18, 1, 5, P.DANGER)                            # ribbon
    c.rect(24, 5, 2, 4, P.SKIN_LIGHT)                         # a candle stub on the edge
    c.set(24, 4, P.FIRE_YELLOW)
    c.set(25, 3, P.FIRE_ORANGE)
    return done(c, 16, 30, 9)


def hiring_board():
    c = Canvas(32, 32)
    for x in (6, 24):
        c.rect(x, 5, 2, 25, P.WOOD_DARK)
        c.rect(x, 5, 1, 25, P.WOOD_MID)
    c.poly([(2, 7), (16, 1), (30, 7), (30, 9), (2, 9)], P.WOOD_MID)
    c.line(2, 7, 16, 1, P.WOOD_LIGHT)
    c.rect(4, 9, 24, 14, P.BRICK)
    c.rect(4, 9, 24, 1, P.WOOD_DARK)
    c.rect(4, 22, 24, 1, P.WOOD_DARK)
    for x, y, w, h, col in ((6, 11, 6, 8, W), (13, 12, 6, 9, P.ASH_LIGHT), (20, 11, 6, 7, P.SKIN_LIGHT)):
        c.rect(x, y, w, h, col)
        c.set(x + w // 2, y, P.DANGER)
        c.rect(x + 1, y + 2, 2, 2, P.WOOD_MID)
        c.rect(x + 1, y + h - 3, w - 2, 1, P.WOOD_MID)
        c.rect(x + 1, y + h - 2, w - 3, 1, P.WOOD_MID)
    return done(c, 16, 30, 11)


def boss_brazier():
    """10x20: a skull-headed iron brazier at a boss's door (same canvas as its placeholder)."""
    c = Canvas(10, 20)
    c.line(4, 12, 2, 18, D)
    c.line(5, 12, 7, 18, D)
    c.rect(1, 8, 8, 4, D)
    c.rect(1, 8, 8, 1, L)
    c.rect(3, 10, 1, 1, K)
    c.rect(6, 10, 1, 1, K)
    c.poly([(1, 8), (3, 3), (5, 0), (7, 3), (9, 8)], P.EMBER_RED)
    c.poly([(2, 8), (4, 4), (5, 2), (7, 5), (8, 8)], P.FIRE_ORANGE)
    c.poly([(3, 8), (5, 4), (7, 8)], P.FIRE_YELLOW)
    c.set(5, 7, P.FIRE_CORE)
    return c


def warmth_chunk():
    c = Canvas(16, 16)
    c.poly([(3, 12), (4, 6), (8, 3), (12, 6), (13, 12)], P.WARM_SHADOW)
    c.poly([(5, 10), (6, 6), (9, 5), (11, 9)], P.EMBER_RED)
    c.rect(6, 7, 3, 2, P.FIRE_ORANGE)
    c.set(7, 7, P.FIRE_YELLOW)
    c.line(9, 9, 11, 11, P.FIRE_ORANGE)
    return done(c, 8, 13, 5)


def coal_sack():
    c = Canvas(16, 16)
    c.ellipse(8, 9, 6, 5.5, P.BRICK)
    c.ellipse(6, 7, 3, 3, P.WOOD_MID)
    c.rect(5, 2, 6, 3, P.NIGHT)
    c.set(6, 1, P.SLATE)
    c.set(9, 2, P.FIRE_ORANGE)
    c.rect(4, 5, 8, 1, P.WOOD_LIGHT)
    c.rect(9, 9, 2, 3, P.WOOD_DARK)
    return done(c)


def snag_post():
    """The post the Overseer's chain is caught on."""
    c = Canvas(24, 32)
    c.rect(9, 6, 6, 23, P.WOOD_MID)
    c.rect(9, 6, 2, 23, P.WOOD_LIGHT)
    c.rect(14, 6, 1, 23, P.WOOD_DARK)
    c.ellipse(12, 6, 3.5, 2, P.SKIN_DARK)
    for y in (12, 16, 20):
        for x in range(6, 18):
            c.set(x, y + (x // 3) % 2, L if (x // 2) % 2 else D)
            c.set(x, y + 1 + (x // 3) % 2, D)
    for x, y in ((6, 13), (17, 17), (6, 21)):
        c.set(x, y, P.HOLLOW_GLOW)
    c.line(9, 25, 14, 22, P.WOOD_DARK)
    return done(c, 12, 29, 7)


def coal_egg(stage, hot=False):
    """Clutch of the Brood Mother: a ribbed coal egg whose cracks heat up as it nears hatching."""
    c = Canvas(16, 16)
    c.ellipse(8, 8.5, 5.6, 6.2, P.SHADOW_PURPLE)
    c.ellipse(6.5, 7, 3, 3.6, P.STONE_COLD)
    c.set(6, 4, P.SLATE)
    c.rect(4, 13, 9, 2, P.WARM_SHADOW)
    cracks = [[(8, 4), (7, 8), (9, 12)], [(7, 8), (4, 9)], [(9, 9), (12, 7)], [(9, 12), (6, 13)]]
    tone = [P.EMBER_RED, P.EMBER_RED, P.FIRE_ORANGE, P.FIRE_YELLOW][stage]
    for pts in cracks[:stage + 1]:
        for a, b in zip(pts, pts[1:]):
            c.line(*a, *b, tone)
    if stage == 3:
        c.rect(7, 7, 3, 3, P.FIRE_CORE)
    return done_col(c, P.DANGER if hot else P.NIGHT)


def done_col(c, col):
    c.outline(col)
    c.shadow(8, 15, 5, 0)
    return c


# ------------------------------------------------------------------------------------ Forest
def forest_lantern(lit):
    """16x32, same canvas as the placeholder: a crooked branch with a caged lamp hanging off it."""
    c = Canvas(16, 32)
    limb(c, 4, 30, 5, 12, 3, 2, DEAD, DEAD_L, DEAD_D)
    limb(c, 5, 12, 8, 3, 2, 2, DEAD, DEAD_L)
    limb(c, 8, 3, 12, 4, 2, 1, DEAD, DEAD_L)
    c.line(4, 18, 1, 14, DEAD)
    c.rect(11, 5, 1, 3, L)
    c.poly([(11, 8), (15, 12), (8, 12)], P.WOOD_MID)
    c.rect(8, 12, 7, 8, P.WOOD_DARK)
    c.rect(9, 13, 5, 6, P.FIRE_ORANGE if lit else P.NIGHT)
    if lit:
        c.rect(10, 14, 3, 4, P.FIRE_YELLOW)
        c.rect(11, 15, 1, 2, P.FIRE_CORE)
    else:
        c.set(10, 14, P.STONE_LIGHT)
        c.set(11, 17, P.EMBER_RED)
    c.rect(11, 13, 1, 1, P.WOOD_DARK)
    c.rect(8, 20, 7, 1, P.WOOD_MID)
    c.rect(1, 29, 7, 2, P.STONE_COLD)
    c.rect(2, 29, 3, 1, P.ASH)
    c.outline(K)
    return c


def puzzle_lantern(lit):
    """Carved post of the Order's old road: a stone foot, a gilt band, a bigger lamp."""
    c = Canvas(24, 40)
    c.rect(7, 33, 10, 4, D)
    c.rect(7, 33, 10, 1, L)
    limb(c, 12, 33, 12, 17, 4, 4, DEAD, DEAD_L, DEAD_D)
    c.rect(9, 24, 6, 2, P.WOOD_LIGHT)
    c.poly([(12, 1), (19, 6), (5, 6)], P.WOOD_MID)
    c.line(12, 1, 5, 6, P.WOOD_LIGHT)
    c.rect(6, 6, 12, 11, P.WOOD_DARK)
    c.rect(8, 7, 8, 9, P.FIRE_ORANGE if lit else P.NIGHT)
    if lit:
        flame(c, 12, 16, 9)
    else:
        c.rect(10, 14, 4, 1, P.ASH)
        c.line(9, 9, 11, 7, P.STONE_LIGHT)
    c.rect(11, 6, 1, 10, P.WOOD_DARK)
    c.rect(5, 17, 14, 2, P.WOOD_MID)
    return done(c, 12, 37, 7)


def dead_tree():
    """Dry as tinder: a split bone-pale trunk with ember veins, bare crooked arms."""
    c = Canvas(64, 80)
    limb(c, 32, 76, 30, 48, 13, 10, DEAD, DEAD_L, DEAD_D)
    limb(c, 30, 48, 34, 26, 10, 6, DEAD, DEAD_L, DEAD_D)
    limb(c, 34, 26, 29, 6, 6, 1, DEAD, DEAD_L)
    for x0, y0, x1, y1, w in ((31, 44, 13, 27, 5), (13, 27, 8, 13, 3), (14, 28, 4, 27, 2), (34, 36, 50, 24, 5), (50, 24, 57, 10, 3), (49, 25, 61, 24, 2), (33, 22, 42, 9, 3), (21, 34, 20, 21, 2), (43, 29, 44, 17, 2)):
        limb(c, x0, y0, x1, y1, w, 1, DEAD, DEAD_L)
    for x0, x1 in ((27, 15), (36, 50), (31, 24), (35, 40)):    # roots
        limb(c, x0, 72, x1, 77, 4, 1, DEAD, DEAD_L)
    c.poly([(28, 46), (33, 50), (32, 62), (27, 58)], K)       # hollow in the trunk
    c.rect(29, 55, 3, 4, P.EMBER_RED)
    c.set(30, 57, P.FIRE_ORANGE)
    for pts in ([(33, 74), (31, 67), (34, 62)], [(34, 48), (32, 40), (35, 33), (33, 27)], [(28, 42), (22, 36)], [(39, 33), (45, 27)]):
        for a, b in zip(pts, pts[1:]):
            c.line(*a, *b, P.FIRE_ORANGE)
            c.line(a[0] + 1, a[1], b[0] + 1, b[1], P.EMBER_RED)
    return done(c, 32, 77, 16)


def tree_fallen():
    """The felled tree lying along +x from its stump (drawn rotated the way it fell)."""
    c = Canvas(64, 32)
    c.ellipse(7, 16, 6, 7, DEAD)
    c.ellipse(8, 16, 4, 5, BARK_L)
    c.ellipse(8, 16, 2, 2.5, P.WOOD_LIGHT)
    limb(c, 15, 17, 48, 15, 9, 5, DEAD, DEAD_L, DEAD_D)
    limb(c, 48, 15, 60, 11, 4, 1, DEAD, DEAD_L)
    for x0, y0, x1, y1 in ((30, 13, 40, 3), (38, 18, 50, 28), (44, 14, 52, 6), (24, 20, 30, 28)):
        limb(c, x0, y0, x1, y1, 3, 1, DEAD, DEAD_L)
    c.line(18, 17, 34, 16, P.EMBER_RED)
    for x in (13, 15, 14):
        c.set(x, 12 + x % 5, P.WOOD_LIGHT)
    c.outline(K)
    return c


def ash_trunk():
    """32x32: a fallen trunk to chop for Ash Wood: warm heartwood shows at the cut."""
    c = Canvas(32, 32)
    limb(c, 6, 20, 27, 18, 12, 10, DEAD, DEAD_L, DEAD_D)
    for x in (11, 16, 22):
        c.line(x, 15, x + 1, 24, DEAD_D)
    c.ellipse(6, 20, 4, 6.5, P.WOOD_MID)
    c.ellipse(6, 20, 3, 5, P.WOOD_LIGHT)
    c.ellipse(6, 20, 1.6, 2.6, P.SKIN_LIGHT)
    c.set(6, 20, P.WOOD_DARK)
    limb(c, 19, 14, 23, 6, 3, 1, DEAD, DEAD_L)
    limb(c, 25, 14, 30, 10, 2, 1, DEAD, DEAD_L)
    for x, y in ((13, 14), (15, 13), (24, 14), (9, 13)):      # ash lying along it
        c.rect(x, y, 3, 1, P.ASH_LIGHT)
    c.rect(20, 20, 3, 2, P.CLOTH_MOSS)
    return done(c, 16, 28, 13)


def berry_bush(full):
    """32x32: black thorns; full = night berries that glow faintly blue-violet."""
    c = Canvas(32, 32)
    for x0, y0, x1, y1 in ((16, 28, 5, 14), (16, 28, 27, 13), (16, 28, 11, 7), (16, 28, 21, 6), (16, 28, 16, 9), (12, 22, 3, 21), (20, 22, 29, 21)):
        limb(c, x0, y0, x1, y1, 2, 1, P.STONE_COLD, D)
    leaf = [(6, 13), (11, 8), (20, 7), (26, 13), (16, 11), (9, 18), (23, 18), (4, 20), (28, 20), (15, 17), (19, 14), (12, 14)]
    for i, (x, y) in enumerate(leaf):
        c.ellipse(x, y, 3.6, 2.6, P.CLOTH_MOSS if i % 3 else P.NIGHT)
        c.set(x - 2, y - 1, P.SLATE)
        c.set(x + 1, y + 1, P.NIGHT)
    if full:
        for i, (x, y) in enumerate(((7, 15), (12, 10), (20, 9), (25, 15), (16, 14), (10, 20), (22, 20), (17, 19))):
            c.rect(x, y, 3, 3, P.CLOTH_BLUE if i % 2 else P.HOLLOW_GLOW_DEEP)
            c.set(x, y, P.HOLLOW_GLOW if i % 3 == 0 else P.HUSH_MAGIC)
    return done(c, 16, 29, 9)


def campfire(lit):
    c = Canvas(40, 40)
    for k in range(9):                                        # ring of stones
        a = math.radians(k * 40 + 10)
        x, y = 20 + 13 * math.cos(a), 29 + 6 * math.sin(a)
        c.ellipse(x, y, 3.2, 2.6, D)
        c.rect(round(x) - 2, round(y) - 2, 3, 1, L if not lit else P.WOOD_LIGHT)
    c.ellipse(20, 29, 9, 4, P.WARM_SHADOW if lit else P.ASH)
    limb(c, 11, 31, 28, 25, 4, 3, BARK, BARK_L, BARK_D)
    limb(c, 29, 31, 12, 25, 4, 3, BARK, BARK_L, BARK_D)
    if lit:
        flame(c, 20, 30, 24)
        flame(c, 14, 30, 12)
        flame(c, 26, 30, 13)
        for x, y in ((12, 10), (27, 6), (23, 2)):
            c.set(x, y, P.FIRE_YELLOW)
        c.rect(12, 32, 16, 1, P.FIRE_ORANGE)
    else:
        c.rect(16, 27, 9, 2, P.ASH_LIGHT)
        c.set(19, 28, P.EMBER_RED)
        c.set(20, 23, P.ASH)
        c.set(21, 19, P.ASH)
    return done(c, 20, 37, 15)


def forest_exit():
    """16x32: a waystone with the inn's flame painted on it and a strip of red cloth."""
    c = Canvas(16, 32)
    c.poly([(3, 29), (2, 11), (6, 4), (11, 5), (14, 12), (13, 29)], D)
    c.poly([(3, 29), (2, 11), (6, 4), (7, 6), (5, 12), (6, 29)], M)
    c.line(6, 4, 2, 11, L)
    c.rect(11, 13, 2, 15, P.STONE_COLD)
    c.poly([(8, 9), (11, 15), (9, 19), (6, 19), (5, 15)], P.FIRE_ORANGE)
    c.poly([(8, 13), (9, 16), (8, 18), (7, 16)], P.FIRE_CORE)
    c.rect(3, 22, 11, 2, P.DANGER)
    c.rect(11, 24, 2, 4, P.EMBER_RED)
    for x in (3, 6, 10):
        c.rect(x, 28, 3, 1, P.CLOTH_MOSS)
    return done(c, 8, 30, 6)


def heart_root(lit):
    """The Elder Root's heart above ground: a knot of roots around an amber core."""
    c = Canvas(40, 32)
    for x0, y0, x1, y1, w in ((20, 18, 3, 26, 4), (20, 18, 36, 27, 4), (18, 18, 6, 14, 3), (22, 18, 34, 13, 3), (20, 20, 15, 30, 3), (21, 20, 27, 30, 3)):
        limb(c, x0, y0, x1, y1, w, 1, BARK, BARK_L, BARK_D)
    c.ellipse(20, 16, 9.5, 9, BARK)
    c.ellipse(18, 13, 6, 5, BARK_L)
    c.ellipse(20, 17, 6, 6, K)
    c.ellipse(20, 17, 5, 5, P.FIRE_ORANGE if lit else P.WARM_SHADOW)
    if lit:
        c.ellipse(20, 17, 3.6, 3.8, P.FIRE_YELLOW)
        c.ellipse(19, 16, 1.8, 2, P.FIRE_CORE)
        for a, b in (((15, 14), (6, 14)), ((25, 15), (34, 13)), ((16, 21), (6, 25)), ((24, 21), (33, 26))):
            c.line(*a, *b, P.FIRE_ORANGE)
    else:
        c.set(20, 17, P.EMBER_RED)
        c.set(18, 19, P.EMBER_RED)
    for k in range(-1, 2):                                    # roots laced over the core
        c.line(20 + k * 4, 9, 20 + k * 5, 24, BARK_D if k else BARK)
    return done(c, 20, 29, 13)


def dry_roots(burning):
    """Nine-slice curtain of dead roots across a way."""
    c = Canvas(48, 48)
    rng = random.Random(11)
    for i in range(9):
        x = 2 + i * 5 + rng.randrange(3)
        col, light = (P.FIRE_ORANGE, P.FIRE_YELLOW) if burning and i % 2 else (P.EMBER_RED, P.FIRE_ORANGE) if burning else (BARK, BARK_L) if i % 3 else (P.WOOD_DARK, BARK)
        px = x
        for y in range(48):
            if rng.random() < 0.22:
                px = max(0, min(45, px + rng.choice((-1, 1))))
            c.rect(px, y, 3, 1, col)
            c.set(px, y, light)
            c.set(px + 2, y, BARK_D)
    for y in (9, 24, 38):
        for x in range(48):
            yy = y + round(2 * math.sin(x * 0.35 + y))
            c.rect(x, yy, 1, 2, P.WOOD_DARK if not burning else P.EMBER_RED)
            c.set(x, yy, BARK_L if not burning else P.FIRE_YELLOW)
    for _ in range(10):
        c.set(rng.randrange(48), rng.randrange(48), P.ASH_LIGHT if not burning else P.FIRE_CORE)
    return c


def moon_branch(cut):
    """A canopy branch: whole = a dark mass of leaves; cut = the stump of the bough."""
    c = Canvas(48, 48)
    limb(c, 24, 46, 24, 22, 4, 3, DEAD, DEAD_L, DEAD_D)
    if cut:
        c.rect(21, 20, 7, 3, P.WOOD_LIGHT)
        c.rect(22, 20, 4, 1, P.SKIN_LIGHT)
        limb(c, 24, 32, 32, 27, 2, 1, DEAD, DEAD_L)
    else:
        # D2: leaves of the Heart of the Forest: night-dark clumps, moonlight on their upper left.
        clumps = ((24, 24, 9), (12, 20, 9), (36, 20, 9), (24, 15, 12), (17, 9, 8), (31, 9, 8))
        rng = random.Random(6)
        for x, y, r in clumps:
            c.ellipse(x, y, r, r * 0.75, P.ASH_BLACK)
            c.ellipse(x - 1, y - 1, r - 1, r * 0.75 - 1, P.NIGHT)
            for _ in range(r * 5):
                a, d = rng.uniform(2.6, 5.4), rng.uniform(0.35, 0.95)
                px, py = round(x + math.cos(a) * r * d), round(y + math.sin(a) * r * 0.75 * d)
                c.rect(px, py, 2, 1, P.CLOTH_BLUE if d > 0.6 else P.STONE_COLD)
                if d > 0.86 and rng.random() < 0.5:
                    c.set(px, py, P.HUSH_MAGIC)
    return done(c)


def moon_stone(lit):
    c = Canvas(24, 24)
    c.ellipse(12, 13, 10, 8, D if not lit else M)
    c.ellipse(12, 11, 9, 6.5, M if not lit else L)
    c.ellipse(12, 11, 6, 4.2, P.STONE_COLD if not lit else P.HUSH_MAGIC)
    c.ellipse(14, 10, 4.6, 3.4, M if not lit else L)         # a crescent carved in the top
    if lit:
        c.set(8, 11, P.HUSH_BRIGHT)
        c.set(9, 13, P.HUSH_BRIGHT)
    return done(c, 12, 21, 9)


def floor_plate(lit):
    """Pressure plate for the badge puzzles; code draws the badge on top."""
    c = Canvas(24, 24)
    c.rect(2, 4, 20, 18, P.NIGHT)
    c.rect(3, 4, 18, 16, M if not lit else P.WOOD_LIGHT)
    c.rect(3, 4, 18, 1, W if not lit else P.FIRE_CORE)
    c.rect(3, 4, 1, 16, L if not lit else P.FIRE_YELLOW)
    c.rect(5, 6, 14, 12, D if not lit else P.WOOD_MID)
    c.rect(5, 6, 14, 1, K)
    for x, y in ((4, 5), (19, 5), (4, 18), (19, 18)):
        c.set(x, y, P.STONE_COLD)
    c.rect(3, 20, 18, 1, P.STONE_COLD)
    return c


def sap_tree():
    c = Canvas(40, 48)
    limb(c, 20, 44, 19, 20, 15, 12, BARK, BARK_L, BARK_D)
    c.poly([(12, 20), (15, 13), (18, 18), (21, 10), (24, 17), (27, 14), (26, 22)], BARK)
    for x0, x1 in ((14, 4), (25, 35)):
        limb(c, x0, 40, x1, 45, 4, 1, BARK, BARK_L)
    c.poly([(18, 24), (24, 27), (23, 35), (17, 32)], P.WARM_SHADOW)
    c.rect(20, 28, 3, 13, P.FIRE_YELLOW)
    c.rect(20, 28, 1, 13, P.FIRE_CORE)
    c.ellipse(22, 42, 5, 2, P.WOOD_LIGHT)
    c.ellipse(21, 42, 2, 1, P.FIRE_YELLOW)
    return done(c, 20, 45, 14)


def sap_mould():
    """The key mould: a stone tray with a key-shaped hollow (the sap is drawn in by code)."""
    c = Canvas(32, 24)
    c.rect(2, 3, 28, 18, M)
    c.rect(2, 3, 28, 1, W)
    c.rect(2, 3, 1, 18, L)
    c.rect(29, 4, 1, 17, D)
    c.rect(2, 19, 28, 2, D)
    c.rect(5, 6, 22, 12, P.STONE_COLD)
    c.rect(5, 6, 22, 1, K)
    return done(c)


def root_gate(is_open):
    """A root across a channel: up = the sap runs under it; down = blocked."""
    c = Canvas(24, 24)
    if is_open:
        limb(c, 5, 20, 7, 5, 4, 3, BARK, BARK_L, BARK_D)
        limb(c, 7, 5, 14, 3, 3, 1, BARK, BARK_L)
        limb(c, 19, 20, 18, 11, 3, 2, BARK, BARK_L)
    else:
        limb(c, 3, 13, 21, 12, 6, 5, BARK, BARK_L, BARK_D)
        limb(c, 5, 13, 3, 20, 3, 2, BARK, BARK_L)
        limb(c, 19, 12, 21, 20, 3, 2, BARK, BARK_L)
        c.rect(9, 11, 4, 1, P.CLOTH_MOSS)
    return done(c)


PROPS = {
    # name: (folder under assets/environments, maker)
    "whisper_altar_lit": ("world", lambda: altar(True)), "whisper_altar_cold": ("world", lambda: altar(False)),
    "story_note": ("world", note), "hook_ring": ("world", hook_ring),
    "patch_chasm": ("world", lambda: patch_pit(False)), "patch_ash_pit": ("world", lambda: patch_pit(True)),
    "patch_cracked": ("world", lambda: patch_rock("cracked")), "patch_illusion": ("world", lambda: patch_rock("illusion")),
    "patch_roots": ("world", lambda: dry_roots(False)), "patch_roots_burning": ("world", lambda: dry_roots(True)),
    "floor_plate_on": ("world", lambda: floor_plate(True)), "floor_plate_off": ("world", lambda: floor_plate(False)),
    "rubble": ("world", lambda: rubble(0)), "rubble_low": ("world", lambda: rubble(1)),
    "lift_on": ("mine", lambda: lift(True)), "lift_off": ("mine", lambda: lift(False)),
    "stuck_cart": ("mine", big_cart), "valve_1": ("mine", lambda: valve(0)), "valve_2": ("mine", lambda: valve(1)),
    "valve_3": ("mine", lambda: valve(2)), "gauge": ("mine", gauge), "boss_brazier": ("mine", boss_brazier),
    "warmth_chunk": ("mine", warmth_chunk), "coal_sack": ("mine", coal_sack), "snag_post": ("mine", snag_post),
    "coal_egg_0": ("mine", lambda: coal_egg(0)), "coal_egg_1": ("mine", lambda: coal_egg(1)),
    "coal_egg_2": ("mine", lambda: coal_egg(2)), "coal_egg_3": ("mine", lambda: coal_egg(3)),
    "lectern": ("tavern", lectern), "hiring_board": ("tavern", hiring_board),
    "forest_lantern_lit": ("forest", lambda: forest_lantern(True)), "forest_lantern_unlit": ("forest", lambda: forest_lantern(False)),
    "forest_post_lit": ("forest", lambda: puzzle_lantern(True)), "forest_post_unlit": ("forest", lambda: puzzle_lantern(False)),
    "dead_tree": ("forest", dead_tree), "dead_tree_fallen": ("forest", tree_fallen), "ash_trunk": ("forest", ash_trunk),
    "berry_bush_full": ("forest", lambda: berry_bush(True)), "berry_bush_picked": ("forest", lambda: berry_bush(False)),
    "campfire_lit": ("forest", lambda: campfire(True)), "campfire_out": ("forest", lambda: campfire(False)),
    "forest_exit": ("forest", forest_exit), "heart_root_lit": ("forest", lambda: heart_root(True)),
    "heart_root_dark": ("forest", lambda: heart_root(False)), "moon_branch": ("forest", lambda: moon_branch(False)),
    "moon_branch_cut": ("forest", lambda: moon_branch(True)), "moon_stone_lit": ("forest", lambda: moon_stone(True)),
    "moon_stone_dark": ("forest", lambda: moon_stone(False)), "sap_tree": ("forest", sap_tree), "sap_mould": ("forest", sap_mould),
    "root_gate_open": ("forest", lambda: root_gate(True)), "root_gate_shut": ("forest", lambda: root_gate(False)),
}


def main():
    for name, (folder, make) in PROPS.items():
        out = os.path.join(SRC, f"env_{name}.pxl")
        if os.path.exists(out) and not FORCE:
            print(f"{out} exists; use --force to overwrite")
            continue
        c = make()
        pxl = PxlFile(f"ASSET-070 env_{name}", "image", f"the-last-hearth/assets/environments/{folder}/env_{name}.png", (c.w, c.h))
        pxl.add(name, c)
        pxl.save(out, f"A9 {name} (draw_a9_props.py).")


if __name__ == "__main__":
    main()
