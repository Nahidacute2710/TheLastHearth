#!/usr/bin/env python3
"""Art S3: bootstraps source_art/pixel/props/env_decor_*.pxl, the tavern's set dressing.

Pure decoration (scenes/tavern/tavern_decor.gd places it, no collision): bar shelf with bottles,
barrels, sacks, crates, dish shelf, chairs, windows (cold night glass), wall lantern, candle,
painting, antlers, herb and garlic strings, two rugs. Warm group, lit from the top left, outlines in
warm shadow; the rugs are flat (no outline) and low in contrast so people stay readable on them.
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
SRC = os.path.join(ROOT, "source_art", "pixel", "props")
OUT = "the-last-hearth/assets/environments/tavern/decor/env_decor_{name}.png"
LINE = P.WARM_SHADOW
BOTTLES = [P.CLOTH_MOSS, P.WINE, P.FIRE_ORANGE, P.CLOTH_BLUE, P.GOLD, P.EMBER_RED]


def bottle(c, x, y, colour, tall=True):
    h = 7 if tall else 5
    c.rect(x, y - h, 3, h, colour)
    c.set(x, y - h, P.ASH_WHITE)                 # glint
    c.rect(x + 1, y - h - 2, 1, 2, colour)        # neck
    c.set(x + 1, y - h - 3, P.WOOD_MID)           # cork


def bar_shelf():
    c = Canvas(96, 34)
    c.rect(0, 0, 96, 34, P.WOOD_DARK)            # back board
    for x in range(0, 96, 8):
        c.rect(x, 0, 1, 34, P.WARM_SHADOW)
    rng = random.Random(7)
    for shelf_y in (14, 30):
        c.rect(0, shelf_y, 96, 2, P.WOOD_LIGHT)
        c.rect(0, shelf_y + 2, 96, 1, P.WARM_SHADOW)
        x = 3
        while x < 90:
            if rng.random() < 0.18:
                c.rect(x, shelf_y - 4, 5, 4, P.WOOD_MID)   # a mug
                c.rect(x, shelf_y - 4, 5, 1, P.ASH_WHITE)
                c.set(x + 5, shelf_y - 3, P.WOOD_MID)
                x += 8
                continue
            bottle(c, x, shelf_y, rng.choice(BOTTLES), rng.random() < 0.7)
            x += rng.choice((4, 5, 6))
    c.rect(0, 0, 96, 1, P.WOOD_MID)
    c.outline(LINE)
    return c


def barrel():
    c = Canvas(16, 20)
    c.rect(2, 3, 12, 15, P.WOOD_MID)
    c.rect(3, 2, 10, 1, P.WOOD_MID)
    c.rect(3, 18, 10, 1, P.WOOD_DARK)
    c.ellipse(8, 3, 6, 2, P.WOOD_LIGHT)          # top lid
    c.ellipse(8, 3, 4, 1, P.WOOD_MID)
    for x in (5, 8, 11):
        c.rect(x, 5, 1, 13, P.WOOD_DARK)
    c.rect(2, 5, 2, 13, P.WOOD_LIGHT)
    for y in (6, 14):
        c.rect(2, y, 12, 1, P.STONE_COLD)
        c.set(2, y, P.METAL)
    c.rect(12, 5, 2, 13, P.WOOD_DARK)
    c.outline(LINE)
    return c


def sack():
    c = Canvas(16, 15)
    c.poly([(2, 14), (1, 8), (4, 3), (12, 3), (15, 8), (14, 14)], P.SKIN_DARK)
    c.poly([(3, 12), (3, 8), (5, 5), (8, 5), (7, 12)], P.SKIN_LIGHT)
    c.rect(6, 1, 4, 3, P.SKIN_DARK)                # tied neck
    c.rect(5, 3, 6, 1, P.WOOD_DARK)               # string
    c.line(10, 7, 12, 12, P.WOOD_MID)             # fold
    c.rect(2, 14, 12, 1, P.WOOD_DARK)
    c.set(13, 13, P.GOLD)                          # spilt grain
    c.set(14, 14, P.GOLD)
    c.outline(LINE)
    return c


def crate():
    c = Canvas(16, 16)
    c.rect(1, 4, 14, 11, P.WOOD_MID)
    c.rect(1, 1, 14, 3, P.WOOD_LIGHT)             # top face
    c.rect(1, 4, 14, 1, P.WOOD_DARK)
    for y in (7, 11):
        c.rect(1, y, 14, 1, P.WOOD_DARK)
    c.line(2, 5, 13, 13, P.WOOD_LIGHT)            # cross brace
    c.rect(1, 4, 1, 11, P.WOOD_LIGHT)
    c.rect(14, 4, 1, 11, P.WOOD_DARK)
    c.outline(LINE)
    return c


def dish_shelf():
    c = Canvas(48, 24)
    for y in (10, 21):
        c.rect(0, y, 48, 2, P.WOOD_LIGHT)
        c.rect(0, y + 2, 48, 1, P.WARM_SHADOW)
    c.rect(1, 0, 2, 24, P.WOOD_MID)
    c.rect(45, 0, 2, 24, P.WOOD_MID)
    for x in range(5, 42, 7):                     # plates standing up
        c.ellipse(x + 2.5, 6, 3, 3.5, P.ASH_LIGHT)
        c.ellipse(x + 2.5, 6, 1.5, 2, P.ASH_WHITE)
    for x in range(5, 42, 9):                     # bowls and cups below
        c.rect(x, 18, 6, 3, P.ASH_LIGHT)
        c.rect(x, 18, 6, 1, P.ASH_WHITE)
        c.rect(x + 7 - 1, 16, 2, 5, P.WOOD_MID)
    c.outline(LINE)
    return c


def chair(facing):
    c = Canvas(12, 16)
    c.rect(1, 8, 10, 3, P.WOOD_LIGHT)            # seat
    c.rect(1, 10, 10, 1, P.WOOD_DARK)
    c.rect(2, 11, 2, 5, P.WOOD_DARK)
    c.rect(8, 11, 2, 5, P.WOOD_DARK)
    if facing == "up":                            # back rest seen from behind (chair below a table)
        c.rect(1, 1, 10, 7, P.WOOD_MID)
        c.rect(1, 1, 10, 1, P.WOOD_LIGHT)
        for x in (3, 6, 9):
            c.rect(x, 3, 1, 4, P.WOOD_DARK)
    else:                                         # back rest seen from the front (chair above a table)
        c.rect(1, 2, 10, 2, P.WOOD_MID)
        c.rect(1, 2, 10, 1, P.WOOD_LIGHT)
        c.rect(1, 4, 2, 4, P.WOOD_MID)
        c.rect(9, 4, 2, 4, P.WOOD_MID)
    c.outline(LINE)
    return c


def window():
    c = Canvas(24, 22)
    c.rect(0, 0, 24, 22, P.WOOD_DARK)            # frame
    c.rect(2, 2, 20, 16, P.NIGHT)                 # night outside
    c.rect(2, 2, 20, 6, P.CLOTH_BLUE)
    c.rect(2, 8, 20, 4, P.STONE_COLD)
    c.set(17, 4, P.ASH_WHITE)                     # a star / the moon's edge
    c.set(6, 3, P.HUSH_BRIGHT)
    for x, y in ((4, 14), (9, 13), (15, 15), (19, 12)):
        c.set(x, y, P.HUSH_MAGIC)                 # falling ash outside
    c.rect(11, 2, 2, 16, P.WOOD_MID)              # mullions
    c.rect(2, 9, 20, 1, P.WOOD_MID)
    c.rect(2, 2, 9, 1, P.HUSH_BRIGHT)             # cold light on the glass edge
    c.rect(0, 18, 24, 4, P.WOOD_LIGHT)            # sill
    c.rect(0, 21, 24, 1, P.WOOD_DARK)
    c.rect(3, 16, 3, 2, P.CLOTH_MOSS)             # a little potted herb
    return c


def wall_lantern():
    c = Canvas(10, 16)
    c.rect(4, 0, 2, 3, P.STONE_COLD)              # bracket
    c.rect(2, 3, 6, 1, P.STONE_COLD)
    c.rect(2, 4, 6, 8, P.FIRE_YELLOW)
    c.rect(3, 6, 4, 5, P.FIRE_CORE)
    c.rect(2, 4, 1, 8, P.STONE_COLD)
    c.rect(7, 4, 1, 8, P.STONE_COLD)
    c.rect(2, 12, 6, 2, P.STONE_COLD)
    c.set(4, 9, P.FIRE_ORANGE)
    c.outline(P.NIGHT)
    return c


def candle():
    c = Canvas(6, 10)
    c.rect(1, 8, 4, 2, P.METAL)                   # holder
    c.rect(2, 3, 2, 5, P.ASH_WHITE)
    c.rect(3, 3, 1, 5, P.ASH_LIGHT)
    c.set(2, 2, P.FIRE_ORANGE)
    c.set(2, 1, P.FIRE_YELLOW)
    c.set(2, 0, P.FIRE_CORE)
    c.set(4, 6, P.ASH_WHITE)                      # wax drip
    return c


def painting():
    c = Canvas(22, 16)
    c.rect(0, 0, 22, 16, P.GOLD)
    c.rect(1, 1, 20, 14, P.WOOD_DARK)
    c.rect(2, 2, 18, 12, P.CLOTH_BLUE)            # an old landscape: hills, a lit house
    c.rect(2, 9, 18, 5, P.CLOTH_MOSS)
    c.poly([(2, 10), (8, 6), (13, 10)], P.MOSS_STONE)
    c.rect(14, 8, 4, 3, P.WOOD_MID)
    c.set(15, 9, P.FIRE_YELLOW)
    c.set(5, 4, P.ASH_WHITE)
    c.rect(0, 0, 22, 1, P.FIRE_YELLOW)
    c.outline(LINE)
    return c


def antlers():
    c = Canvas(30, 16)
    c.ellipse(15, 12, 4, 3, P.WOOD_DARK)          # plaque
    c.ellipse(15, 11, 3, 2, P.WOOD_MID)
    for side in (-1, 1):
        pts = [(15 + side * 2, 10), (15 + side * 7, 6), (15 + side * 12, 2)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            c.line(x0, y0, x1, y1, P.ASH_LIGHT)
            c.line(x0, y0 + 1, x1, y1 + 1, P.SKIN_DARK)
        for bx, by in ((15 + side * 6, 6), (15 + side * 10, 3)):
            c.line(bx, by, bx, by - 4, P.ASH_LIGHT)
    c.outline(LINE)
    return c


def herb_string():
    c = Canvas(12, 22)
    c.line(6, 0, 6, 20, P.WOOD_DARK)
    for i, y in enumerate(range(3, 20, 4)):
        col = P.CLOTH_MOSS if i % 2 == 0 else P.MOSS_STONE
        c.rect(3, y, 6, 3, col)
        c.set(3 + (i % 3) * 2, y, P.HEAL)
        c.set(8 - i % 2, y + 2, P.WOOD_DARK)
    c.outline(LINE)
    return c


def garlic_string():
    c = Canvas(10, 22)
    c.line(5, 0, 5, 21, P.SKIN_DARK)
    for i, y in enumerate(range(3, 21, 4)):
        x = 2 + (i % 2) * 2
        c.ellipse(x + 2.5, y + 2, 2.5, 2, P.ASH_WHITE)
        c.set(x + 3, y + 3, P.ASH_LIGHT)
        c.set(x + 2, y, P.SKIN_LIGHT)
    c.outline(LINE)
    return c


def rug(w, h, field, border, accent):
    c = Canvas(w, h, border)
    c.rect(2, 2, w - 4, h - 4, field)
    c.frame(4, 4, w - 8, h - 8, accent)
    # Diamonds along the middle, a quiet worn pattern.
    for x in range(14, w - 10, 16):
        cy = h // 2
        c.poly([(x, cy - 4), (x + 4, cy), (x, cy + 4), (x - 4, cy)], accent)
        c.set(x, cy, border)
    rng = random.Random(w)
    for _ in range(w * h // 600):                 # a few worn spots
        x, y = rng.randrange(3, w - 3), rng.randrange(3, h - 3)
        if c.get(x, y) == field:
            c.set(x, y, accent)
    for x in range(0, w, 2):                      # fringe
        c.set(x, 0, P.SKIN_DARK)
        c.set(x, h - 1, P.SKIN_DARK)
    return c


def bar_counter():
    """Front of the bar, drawn over the Counter's table art (same spot, same collision)."""
    c = Canvas(42, 32)
    c.rect(1, 6, 40, 5, P.WOOD_LIGHT)            # polished top
    c.rect(1, 6, 40, 1, P.FIRE_YELLOW)
    c.rect(1, 10, 40, 1, P.WOOD_DARK)
    c.rect(2, 11, 38, 19, P.WOOD_MID)            # panelled front
    for x in (2, 15, 28):
        c.frame(x + 1, 13, 11, 14, P.WOOD_DARK)
        c.rect(x + 2, 14, 1, 12, P.WOOD_LIGHT)
    c.rect(2, 29, 38, 2, P.WARM_SHADOW)
    c.rect(3, 27, 36, 1, P.METAL)                # brass foot rail
    c.rect(5, 2, 4, 4, P.WOOD_LIGHT)             # tankards and a tap
    c.rect(5, 2, 4, 1, P.ASH_WHITE)
    c.rect(11, 3, 3, 3, P.WOOD_LIGHT)
    c.rect(28, 1, 2, 5, P.METAL)
    c.rect(26, 1, 5, 1, P.GOLD)
    c.rect(34, 3, 4, 3, P.ASH_LIGHT)             # a cloth
    c.outline(LINE)
    return c


DECOR = {
    "bar_counter": bar_counter,
    "bar_shelf": bar_shelf,
    "barrel": barrel,
    "sack": sack,
    "crate": crate,
    "dish_shelf": dish_shelf,
    "chair_down": lambda: chair("down"),
    "chair_up": lambda: chair("up"),
    "window": window,
    "wall_lantern": wall_lantern,
    "candle": candle,
    "painting": painting,
    "antlers": antlers,
    "herb_string": herb_string,
    "garlic_string": garlic_string,
    "rug_large": lambda: rug(208, 72, P.WINE, P.WARM_SHADOW, P.BRICK),
    "rug_hearth": lambda: rug(80, 36, P.BRICK, P.WARM_SHADOW, P.WOOD_DARK),
}


def main():
    force = "--force" in sys.argv
    for name, draw in DECOR.items():
        path = os.path.join(SRC, f"env_decor_{name}.pxl")
        if os.path.exists(path) and not force:
            print(f"skip {path} (exists; --force overwrites hand edits)")
            continue
        c = draw()
        pxl = PxlFile(f"S3 env_decor_{name}", "image", OUT, (c.w, c.h))
        pxl.add(name, c)
        pxl.save(path, f"Art S3 tavern decor env_decor_{name}. Grid characters: tools/pixel_art/palette.py.")
        print(path)


if __name__ == "__main__":
    main()
