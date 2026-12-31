#!/usr/bin/env python3
"""D7 (part 3): bootstraps the .pxl grids of what makes the inn grow with the Hearth Flame, and of the
seats and tableware the guests use (scenes/tavern/tavern_decor.gd and table_dish.gd place them).

    python3 -B tools/pixel_art/draw_tavern_life.py [name...]   (OVERWRITES the grids it draws)

Same rules as draw_tavern_decor.py: warm group, lit from the top left, outline in warm shadow.
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "props")
DECOR = "the-last-hearth/assets/environments/tavern/decor/env_decor_{name}.png"
LINE = P.WARM_SHADOW


# --- the poor beginning ---------------------------------------------------------------------------

def cobweb():
    c = Canvas(30, 24)
    for x1, y1 in ((29, 1), (24, 12), (14, 20), (1, 23)):
        c.line(0, 0, x1, y1, P.ASH)
    for r in (8, 14, 21):
        last = None
        for a in (0.03, 0.46, 0.96, 1.53):
            p = (round(math.cos(a) * r * 1.05), round(math.sin(a) * r))
            if last:
                mid = ((last[0] + p[0]) // 2 - 1, (last[1] + p[1]) // 2 - 1)
                c.line(*last, *mid, P.ASH_LIGHT if r == 14 else P.ASH)
                c.line(*mid, *p, P.ASH)
            last = p
    c.line(17, 15, 17, 19, P.ASH_LIGHT)
    c.rect(16, 19, 3, 2, P.ASH_BLACK)
    return c


def boards():
    """Nailed over a window."""
    c = Canvas(28, 22)
    for y, tilt, tone in ((2, 1, P.WOOD_MID), (9, -2, P.WOOD_LIGHT), (15, 1, P.WOOD_MID)):
        for x in range(28):
            y0 = y + round(tilt * x / 27)
            c.rect(x, y0, 1, 5, tone)
            c.set(x, y0, P.WOOD_LIGHT)
            c.set(x, y0 + 4, P.WOOD_DARK)
        c.set(2, y + 2, P.METAL)
        c.set(25, y + 2 + tilt, P.METAL)
        c.line(8, y + 2, 13, y + 2, P.WOOD_DARK)
    c.outline(LINE)
    return c


def dust():
    """Ash that nobody has swept yet; flat on the boards."""
    c = Canvas(56, 26)
    rng = random.Random(4)
    for _ in range(430):
        a, r = rng.random() * math.tau, math.sqrt(rng.random())
        x, y = int(28 + math.cos(a) * r * 27), int(13 + math.sin(a) * r * 12)
        if rng.random() > r * 0.75:
            c.set(x, y, rng.choice((P.ASH, P.ASH, P.SLATE)))
    return c


def bucket():
    c = Canvas(14, 14)
    c.poly([(1, 4), (12, 4), (11, 13), (2, 13)], P.WOOD_MID)
    c.rect(1, 4, 12, 1, P.WOOD_LIGHT)
    c.rect(2, 8, 10, 1, P.METAL)
    c.ellipse(6, 4, 5, 1, P.STONE_COLD)
    c.set(5, 4, P.HUSH_BRIGHT)
    c.line(1, 4, 6, 0, P.METAL)
    c.line(12, 4, 7, 0, P.METAL)
    c.outline(LINE)
    return c


def bare_shelf():
    """D7.1: the bar shelf nobody has filled yet: three bottles, a mug on its side, a broken board."""
    c = Canvas(96, 34)
    c.rect(0, 0, 96, 34, P.WARM_SHADOW)
    for x in range(0, 96, 8):
        c.rect(x, 0, 1, 34, P.ASH_BLACK)
    c.rect(0, 14, 60, 2, P.WOOD_DARK)
    c.rect(0, 14, 60, 1, P.WOOD_MID)
    c.line(60, 14, 88, 24, P.WOOD_MID)          # hangs by one nail
    c.line(60, 15, 88, 25, P.WOOD_DARK)
    c.rect(0, 30, 96, 2, P.WOOD_DARK)
    c.rect(0, 30, 96, 1, P.WOOD_MID)
    for x, y, tone in ((9, 14, P.MOSS_STONE), (37, 14, P.STONE_COLD), (70, 30, P.MOSS_STONE)):
        c.rect(x, y - 7, 4, 7, tone)
        c.rect(x + 1, y - 10, 2, 3, tone)
        c.set(x, y - 6, P.ASH)
    c.rect(22, 27, 6, 3, P.BRICK)
    c.set(21, 28, P.ASH)
    for x1, y1 in ((12, 1), (7, 8), (1, 12)):
        c.line(0, 0, x1, y1, P.SLATE)
    c.outline(LINE)
    return c


def bare_dish_shelf():
    c = Canvas(48, 24)
    for y in (10, 21):
        c.rect(0, y, 48, 2, P.WOOD_MID)
        c.rect(0, y + 2, 48, 1, P.WARM_SHADOW)
    c.rect(1, 0, 2, 24, P.WOOD_DARK)
    c.rect(45, 0, 2, 24, P.WOOD_DARK)
    c.ellipse(12, 6, 3, 3.5, P.ASH)
    c.ellipse(12, 6, 1.5, 2, P.ASH_LIGHT)
    c.rect(30, 18, 6, 3, P.ASH)
    c.outline(LINE)
    return c


def dust_sheet():
    """D7.1: over a table nobody needs yet. Covers the table's own art (32 x 27)."""
    c = Canvas(40, 34)
    c.poly([(4, 5), (35, 4), (38, 30), (31, 33), (24, 30), (17, 33), (9, 30), (2, 32)], P.SLATE)
    c.poly([(5, 5), (34, 4), (35, 17), (4, 18)], P.ASH)
    c.poly([(7, 6), (30, 5), (22, 11), (8, 14)], P.STONE_LIGHT)
    c.poly([(13, 5), (17, 1), (24, 1), (27, 5)], P.ASH)        # something left standing under it
    c.line(17, 1, 23, 1, P.STONE_LIGHT)
    for x0, x1 in ((8, 6), (14, 16), (21, 20), (27, 30), (33, 35)):   # folds
        c.line(x0, 18, x1, 30, P.STONE_COLD)
        c.line(x0 + 1, 18, x1 + 1, 29, P.STONE_LIGHT)
    c.line(5, 18, 35, 17, P.STONE_COLD)
    c.outline(LINE)
    return c


# --- seats and tableware ----------------------------------------------------------------------------

def stool():
    c = Canvas(18, 11)
    c.rect(2, 5, 2, 6, P.WOOD_DARK)
    c.rect(14, 5, 2, 6, P.WOOD_DARK)
    c.rect(1, 1, 16, 4, P.WOOD_MID)
    c.rect(1, 1, 16, 1, P.WOOD_LIGHT)
    c.rect(1, 4, 16, 1, P.WOOD_DARK)
    c.outline(LINE)
    return c


def bench():
    c = Canvas(50, 13)
    for x in (4, 23, 43):
        c.rect(x, 6, 3, 7, P.WOOD_DARK)
    c.rect(1, 1, 48, 5, P.WOOD_MID)
    c.rect(1, 1, 48, 1, P.WOOD_LIGHT)
    c.rect(1, 5, 48, 1, P.WOOD_DARK)
    c.line(9, 3, 17, 3, P.WOOD_DARK)
    c.line(30, 3, 40, 3, P.WOOD_DARK)
    c.outline(LINE)
    return c


def empty_bowl():
    c = Canvas(12, 8)
    c.ellipse(6, 3, 5, 2, P.ASH_LIGHT)
    c.ellipse(6, 3, 3, 1, P.SKIN_DARK)
    c.rect(3, 5, 6, 2, P.STONE_LIGHT)
    c.line(8, 2, 11, 0, P.METAL)
    c.outline(LINE)
    return c


# --- what the fire brings back ------------------------------------------------------------------------

def tablecloth():
    """Over a table top (30 px wide), hanging a little at the front."""
    c = Canvas(24, 20)
    c.rect(0, 0, 24, 17, P.WINE)
    for y in range(17):
        for x in range(24):
            if (x // 3 + y // 3) % 2 == 0:
                c.set(x, y, P.BRICK)
    c.rect(0, 0, 24, 1, P.SKIN_LIGHT)
    c.rect(0, 0, 1, 17, P.SKIN_LIGHT)
    c.rect(23, 0, 1, 17, P.SKIN_DARK)
    c.rect(0, 16, 24, 1, P.SKIN_LIGHT)
    for x in range(0, 24, 4):
        c.rect(x, 17, 2, 2, P.WINE)
    return c


def flowers():
    c = Canvas(12, 16)
    for x, y, tone in ((3, 3, P.GOLD), (8, 2, P.DANGER), (6, 5, P.ASH_WHITE), (10, 6, P.GOLD), (1, 6, P.DANGER)):
        c.line(6, 11, x, y, P.CLOTH_MOSS)
        c.rect(x - 1, y - 1, 3, 3, tone)
        c.set(x, y, P.FIRE_ORANGE)
    c.rect(4, 10, 5, 5, P.CLOTH_BLUE)
    c.rect(4, 10, 5, 1, P.HUSH_BRIGHT)
    c.rect(5, 15, 3, 1, P.CLOTH_BLUE)
    c.outline(LINE)
    return c


def curtain():
    """Both halves, drawn aside, on a rail over a window 24 wide."""
    c = Canvas(34, 26)
    for left in (True, False):
        for y in range(3, 24):
            w = 8 - round(3 * math.sin(min(1.0, (y - 3) / 14) * math.pi * 0.5)) + (2 if y > 18 else 0)
            for k in range(w):
                x = k + 1 if left else 32 - k
                c.set(x, y, (P.WINE, P.EMBER_RED, P.WINE)[k % 3])
        c.rect(1 if left else 28, 17, 5, 1, P.GOLD)
    c.rect(0, 1, 34, 2, P.WOOD_DARK)
    c.rect(0, 1, 34, 1, P.WOOD_LIGHT)
    c.rect(0, 0, 2, 4, P.GOLD)
    c.rect(32, 0, 2, 4, P.GOLD)
    return c


def pennants():
    """A string of little flags along the top wall."""
    c = Canvas(104, 16)
    sag = lambda x: round(1 + 5 * math.sin(math.pi * x / 103))  # noqa: E731
    for x in range(104):
        c.set(x, sag(x), P.WOOD_DARK)
    tones = (P.EMBER_RED, P.GOLD, P.CLOTH_MOSS, P.FIRE_ORANGE, P.CLOTH_BLUE)
    for k, x in enumerate(range(4, 96, 11)):
        y, tone = sag(x + 4) + 1, tones[k % 5]
        c.poly([(x, y), (x + 7, y), (x + 4, y + 8)], tone)
        c.line(x, y, x + 7, y, P.SKIN_LIGHT)
    return c


def plant():
    c = Canvas(20, 28)
    for x, y in ((3, 6), (7, 1), (12, 2), (16, 7), (1, 12), (18, 13), (10, 5), (5, 10), (14, 11)):
        c.line(10, 19, x, y, P.MOSS_STONE)
        c.ellipse(x, y, 2, 3, P.CLOTH_MOSS)
        c.set(x - 1, y - 1, P.HEAL)
    c.poly([(4, 18), (15, 18), (13, 27), (6, 27)], P.BRICK)
    c.rect(3, 17, 14, 3, P.WOOD_LIGHT)
    c.rect(6, 22, 8, 1, P.WARM_SHADOW)
    c.outline(LINE)
    return c


def copper_pans():
    c = Canvas(48, 20)
    c.rect(0, 1, 48, 2, P.WOOD_DARK)
    c.rect(0, 1, 48, 1, P.WOOD_LIGHT)
    for x, r in ((6, 5), (19, 4), (31, 5), (42, 3)):
        c.line(x, 3, x, 8, P.METAL)
        c.ellipse(x, 8 + r, r, r, P.FIRE_ORANGE)
        c.ellipse(x, 8 + r, r - 1, r - 1, P.WOOD_LIGHT)
        c.line(x - r + 2, 6 + r, x - 1, 4 + r + 2, P.FIRE_YELLOW)
    c.outline(LINE)
    return c


def runner():
    """The carpet inside the front door."""
    c = Canvas(40, 62)
    c.rect(0, 2, 40, 58, P.WINE)
    c.rect(2, 2, 1, 58, P.GOLD)
    c.rect(37, 2, 1, 58, P.GOLD)
    for y in range(8, 58, 12):
        c.poly([(20, y - 5), (26, y), (20, y + 5), (14, y)], P.BRICK)
        c.poly([(20, y - 2), (22, y), (20, y + 2), (18, y)], P.GOLD)
        c.rect(6, y - 1, 3, 3, P.EMBER_RED)
        c.rect(31, y - 1, 3, 3, P.EMBER_RED)
    for x in range(1, 40, 3):
        c.rect(x, 0, 1, 2, P.SKIN_DARK)
        c.rect(x, 60, 1, 2, P.SKIN_DARK)
    for y in range(3, 60, 2):
        for x in range(4, 36, 2):
            if c.get(x, y) == P.WINE and (x + y) % 6 == 0:
                c.set(x, y, P.WARM_SHADOW)
    return c


def tapestry():
    """The mark of the inn, a flame over a table, hung from a pole."""
    c = Canvas(34, 38)
    c.rect(3, 3, 28, 28, P.WINE)
    for k in range(4):
        c.poly([(3 + k * 7, 31), (9 + k * 7, 31), (6 + k * 7, 36)], P.WINE)
    c.rect(4, 4, 26, 1, P.GOLD)
    c.rect(4, 4, 1, 26, P.GOLD)
    c.rect(29, 4, 1, 26, P.GOLD)
    c.rect(4, 29, 26, 1, P.GOLD)
    c.poly([(17, 7), (23, 17), (21, 22), (13, 22), (11, 17)], P.FIRE_ORANGE)
    c.poly([(17, 12), (20, 18), (19, 21), (15, 21), (14, 18)], P.FIRE_YELLOW)
    c.rect(10, 24, 15, 2, P.SKIN_LIGHT)
    c.rect(12, 26, 1, 2, P.SKIN_LIGHT)
    c.rect(22, 26, 1, 2, P.SKIN_LIGHT)
    c.rect(0, 1, 34, 2, P.WOOD_LIGHT)
    c.rect(0, 2, 34, 1, P.WOOD_DARK)
    c.rect(0, 0, 2, 4, P.GOLD)
    c.rect(32, 0, 2, 4, P.GOLD)
    c.outline(LINE)
    return c


def candelabra():
    c = Canvas(20, 40)
    c.rect(9, 10, 2, 25, P.METAL)
    c.rect(9, 10, 1, 25, P.ASH_WHITE)
    c.rect(5, 35, 10, 2, P.METAL)
    c.rect(3, 37, 14, 2, P.STONE_COLD)
    c.line(3, 11, 9, 16, P.METAL)
    c.line(16, 11, 10, 16, P.METAL)
    for x, y in ((3, 10), (9, 8), (16, 10)):
        c.rect(x - 1, y - 4, 3, 5, P.ASH_WHITE)
        c.rect(x, y - 7, 1, 3, P.FIRE_ORANGE)
        c.set(x, y - 6, P.FIRE_YELLOW)
        c.rect(x - 1, y, 3, 1, P.GOLD)
    c.outline(LINE)
    return c


def carving():
    """The old beam over the bar, oiled and carved again: names are cut into it."""
    c = Canvas(120, 9)
    c.rect(0, 0, 120, 9, P.WOOD_MID)
    c.rect(0, 0, 120, 1, P.WOOD_LIGHT)
    c.rect(0, 8, 120, 1, P.WOOD_DARK)
    rng = random.Random(9)
    x = 5
    while x < 110:
        w = rng.choice((9, 11, 14))
        for k in range(0, w, 2):
            c.rect(x + k, 3 + (k // 2) % 2, 1, 3, P.WOOD_DARK)
        c.set(x + w + 1, 4, P.GOLD)
        x += w + 5
    c.outline(LINE)
    return c


def lamp_string():
    """Little lanterns on a line, lit one by one with the people who came home."""
    c = Canvas(120, 22)
    sag = lambda x: round(1 + 7 * math.sin(math.pi * x / 119))  # noqa: E731
    for x in range(120):
        c.set(x, sag(x), P.WOOD_LIGHT)
    for k, x in enumerate(range(9, 116, 17)):
        y = sag(x) + 1
        c.rect(x - 1, y, 3, 1, P.STONE_COLD)
        c.rect(x - 2, y + 1, 5, 6, (P.FIRE_ORANGE, P.GOLD)[k % 2])
        c.rect(x - 1, y + 2, 3, 4, P.FIRE_YELLOW)
        c.set(x, y + 3, P.FIRE_CORE)
        c.rect(x - 1, y + 7, 3, 1, P.STONE_COLD)
    return c


def wreath():
    c = Canvas(28, 26)
    for k in range(26):
        a = math.tau * k / 26
        x, y = round(14 + math.cos(a) * 10), round(12 + math.sin(a) * 9)
        c.ellipse(x, y, 2, 2, P.CLOTH_MOSS if k % 3 else P.MOSS_STONE)
        if k % 4 == 0:
            c.rect(x, y, 2, 2, P.DANGER)
        if k % 5 == 1:
            c.set(x, y - 1, P.HEAL)
    c.poly([(10, 20), (14, 22), (18, 20), (20, 25), (14, 23), (8, 25)], P.GOLD)
    c.outline(LINE)
    return c


def gold_flame():
    """Level 8: the sign of the fire that no longer goes out, over the hearth."""
    c = Canvas(30, 34)
    c.poly([(15, 0), (25, 14), (23, 25), (15, 30), (7, 25), (5, 14)], P.WOOD_LIGHT)
    c.poly([(15, 3), (23, 15), (21, 24), (15, 28), (9, 24), (7, 15)], P.GOLD)
    c.poly([(15, 9), (20, 17), (18, 24), (12, 24), (10, 17)], P.FIRE_YELLOW)
    c.poly([(15, 14), (17, 19), (15, 23), (13, 19)], P.FIRE_CORE)
    for x, y in ((2, 8), (27, 8), (1, 20), (28, 20)):
        c.rect(x, y, 1, 3, P.GOLD)
        c.rect(x - 1, y + 1, 3, 1, P.GOLD)
    c.outline(LINE)
    return c


PROPS = {"bare_shelf": bare_shelf, "bare_dish_shelf": bare_dish_shelf, "dust_sheet": dust_sheet,
         "cobweb": cobweb, "boards": boards, "dust": dust, "bucket": bucket, "stool": stool, "bench": bench,
         "empty_bowl": empty_bowl, "tablecloth": tablecloth, "flowers": flowers, "curtain": curtain, "pennants": pennants,
         "plant": plant, "copper_pans": copper_pans, "runner": runner, "tapestry": tapestry, "candelabra": candelabra,
         "carving": carving, "lamp_string": lamp_string, "wreath": wreath, "gold_flame": gold_flame}


def main():
    wanted = sys.argv[1:] or list(PROPS)
    for name in wanted:
        art = PROPS[name]()
        pxl = PxlFile(f"D7 env_decor_{name}", "image", DECOR, (art.w, art.h))
        pxl.add(name, art)
        pxl.save(os.path.join(SRC, f"env_decor_{name}.pxl"), f"D7 (quán lớn dần) env_decor_{name}. Bootstrapped by tools/pixel_art/draw_tavern_life.py.")
    print(len(wanted), "pieces")


if __name__ == "__main__":
    main()
