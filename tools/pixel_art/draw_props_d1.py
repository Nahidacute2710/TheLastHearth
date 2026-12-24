#!/usr/bin/env python3
"""Lô D1: props of the Mine mini-bosses and the Name Wall (ASSET-156).
Writes source_art/pixel/props/env_<name>.pxl (--force overwrites hand edits)."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

SRC = os.path.join(os.path.dirname(os.path.dirname(HERE)), "source_art", "pixel", "props")
FORCE = "--force" in sys.argv


def dynamite():
    """Three red sticks tied with cord, the fuse curling off to the right."""
    c = Canvas(20, 16)
    for i in range(3):
        y = 4 + i * 3
        c.rect(3, y, 11, 3, P.WINE)
        c.rect(3, y, 11, 1, P.DANGER)
        c.rect(3, y, 1, 3, P.WOOD_LIGHT)
        c.rect(13, y, 1, 3, P.EMBER_RED)
    c.set(5, 4, P.SKIN_LIGHT)
    for x in (6, 10):
        c.rect(x, 4, 1, 9, P.WOOD_LIGHT)
        c.set(x, 12, P.WOOD_MID)
    c.line(14, 8, 16, 6, P.WOOD_LIGHT)
    c.set(17, 5, P.FIRE_YELLOW)
    c.outline(P.ASH_BLACK)
    return c


def trip_mine(lit):
    """A dug-in iron dish with a pressure cap; its eye blinks."""
    c = Canvas(18, 14)
    c.ellipse(9, 8, 7, 4, P.WARM_SHADOW)
    c.ellipse(9, 7, 6, 3, P.SLATE)
    c.ellipse(9, 6, 5, 3, P.ASH)
    c.ellipse(9, 6, 3, 2, P.STONE_COLD)
    c.line(5, 4, 8, 3, P.STONE_LIGHT)
    for x, y in ((3, 7), (15, 7), (6, 10), (12, 10)):
        c.set(x, y, P.WOOD_LIGHT)
    c.rect(8, 5, 3, 2, P.DANGER if lit else P.WINE)
    if lit:
        c.set(8, 5, P.INTERACT)
        c.set(9, 5, P.FIRE_YELLOW)
    c.outline(P.ASH_BLACK)
    return c


def name_wall(w, h):
    """A timber board framed in old pit props, iron corners, three lines to carve on."""
    c = Canvas(w, h)
    c.rect(1, 1, w - 2, h - 3, P.WOOD_DARK)
    for y in range(3, h - 4):
        for x in range(3, w - 3):
            plank = (y - 3) // 9
            grain = (x * 7 + plank * 31 + ((y * 5) % 9) * 11) % 37
            c.set(x, y, P.BRICK if grain > 3 else P.WOOD_DARK)
        if (y - 3) % 9 == 8:
            c.rect(3, y, w - 6, 1, P.WARM_SHADOW)
        if (y - 3) % 9 == 0:
            c.rect(3, y, w - 6, 1, P.WOOD_MID)
    c.rect(0, 0, w, 3, P.WOOD_MID)
    c.rect(0, 0, w, 1, P.WOOD_LIGHT)
    c.rect(0, h - 5, w, 3, P.WOOD_MID)
    c.rect(0, h - 5, w, 1, P.WOOD_LIGHT)
    c.rect(0, h - 2, w, 1, P.WARM_SHADOW)
    for x in (0, w - 3):
        c.rect(x, 0, 3, h - 2, P.WOOD_MID)
        c.rect(x, 0, 1, h - 2, P.WOOD_LIGHT)
    for x in (0, w - 5):
        for y in (0, h - 7):
            c.rect(x, y, 5, 5, P.SLATE)
            c.rect(x, y, 5, 1, P.STONE_LIGHT)
            c.set(x + 2, y + 2, P.METAL)
    # A miner's lamp hook and two candle stubs on the lower ledge.
    for x in (8, w - 10):
        c.rect(x, h - 8, 2, 3, P.ASH_WHITE)
        c.set(x, h - 9, P.FIRE_YELLOW)
    c.frame(0, 0, w, h - 1, P.ASH_BLACK)
    return c


PROPS = {
    "dynamite": ("mine", dynamite),
    "trip_mine_on": ("mine", lambda: trip_mine(True)),
    "trip_mine_off": ("mine", lambda: trip_mine(False)),
    "name_wall": ("tavern", lambda: name_wall(76, 40)),
}

if __name__ == "__main__":
    for name, (folder, make) in PROPS.items():
        out = os.path.join(SRC, f"env_{name}.pxl")
        if os.path.exists(out) and not FORCE:
            continue
        c = make()
        pxl = PxlFile(f"ASSET-156 env_{name}", "image", f"the-last-hearth/assets/environments/{folder}/env_{name}.png", (c.w, c.h))
        pxl.add(name, c)
        pxl.save(out, f"D1 {name} (draw_props_d1.py).")
