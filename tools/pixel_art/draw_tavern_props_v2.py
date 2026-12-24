#!/usr/bin/env python3
"""Phong cách v2 S2 (A3): bootstraps the .pxl grids of the tavern props, drawn at the size of their
placeholders so collisions and interaction spots stay where they are (ArtStyle.TEXTURES swaps them):
env_fireplace 48x40, env_stove / env_forge / env_inn_ledger / env_map_board / env_obstacle 32x32,
env_weapon_rack_wide 40x24, env_weapon_rack 16x24, env_cellar_hatch 32x16.
Warm group (the tavern is the warm place): oak, brick, iron warmed by the fire; lit from the top
left, outlines per material (dark wood, warm shadow), never pure black. The fireplace keeps its arch
where the placeholder had it: the hearth flame sprite burns inside it.
Running this again OVERWRITES hand edits (use --force).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "props")
OUT = "the-last-hearth/assets/environments/tavern/env_{name}.png"
WOOD_LINE = P.WARM_SHADOW
IRON, IRON_LIGHT, IRON_DARK = P.STONE_COLD, P.SLATE, P.NIGHT


def planks(c, x, y, w, h, vertical=False):
    c.rect(x, y, w, h, P.WOOD_MID)
    if vertical:
        for xx in range(x, x + w, 4):
            c.rect(xx, y, 1, h, P.WOOD_DARK)
            c.rect(xx + 1, y, 1, h, P.WOOD_LIGHT)
    else:
        for yy in range(y, y + h, 4):
            c.rect(x, yy, w, 1, P.WOOD_LIGHT)
            c.rect(x, yy + 3, w, 1, P.WOOD_DARK)


# --- fireplace 48x40 ------------------------------------------------------------------------
def fireplace():
    c = Canvas(48, 40)
    c.rect(1, 6, 46, 34, P.STONE_LIGHT)
    # Stone courses, each block lit top-left, mortar warm.
    for row, y0 in enumerate(range(6, 40, 5)):
        c.rect(1, y0 + 4, 46, 1, P.ASH)
        for x in range(1 + (row % 2) * 4, 47, 8):
            c.rect(x, y0, 1, 4, P.ASH)
            c.set(x + 1, y0, P.ASH_LIGHT)
        for x in range(1, 47, 3):
            if c.get(x, y0 + 3) == P.STONE_LIGHT and (x + row) % 4 == 0:
                c.set(x, y0 + 3, P.ASH)
    # Soot above the mouth.
    for y in range(8, 14):
        for x in range(16 - (14 - y), 32 + (14 - y)):
            if (x + y) % 2 == 0 and c.get(x, y) == P.STONE_LIGHT:
                c.set(x, y, P.ASH)
    # Mantel beam with a candle, two mugs and a small framed letter.
    c.rect(0, 2, 48, 5, P.WOOD_MID)
    c.rect(0, 2, 48, 1, P.WOOD_LIGHT)
    c.rect(0, 6, 48, 1, P.WOOD_DARK)
    c.rect(4, 0, 2, 2, P.ASH_WHITE)
    c.set(4, 0, P.FIRE_YELLOW)
    c.rect(36, 0, 3, 2, P.METAL)
    c.rect(40, 0, 3, 2, P.WOOD_LIGHT)
    c.rect(20, 0, 8, 2, P.SKIN_LIGHT)
    c.set(27, 1, P.DANGER)
    # Arch (same place as the placeholder: 12..36, from y 14 down).
    c.rect(12, 18, 24, 22, P.ASH_BLACK)
    c.ellipse(24, 19, 12, 6, P.ASH_BLACK)
    c.rect(14, 22, 20, 18, P.SHADOW_PURPLE)
    c.ellipse(24, 22, 10, 5, P.SHADOW_PURPLE)
    # Glowing back wall and embers on the grate.
    c.rect(16, 34, 16, 3, P.EMBER_RED)
    for x in range(17, 31, 3):
        c.set(x, 34, P.FIRE_ORANGE)
    c.rect(13, 37, 22, 1, IRON)
    c.rect(13, 38, 22, 1, IRON_DARK)
    c.rect(15, 35, 2, 3, IRON_LIGHT)
    c.rect(31, 35, 2, 3, IRON_LIGHT)
    # Keystone + rim light from the fire on the inner jambs.
    c.rect(22, 12, 4, 2, P.ASH_LIGHT)
    c.rect(11, 20, 1, 20, P.WOOD_LIGHT)
    c.rect(36, 20, 1, 20, P.FIRE_ORANGE)
    c.rect(0, 6, 1, 34, P.ASH)
    c.rect(47, 6, 1, 34, P.ASH)
    return c


# --- stove 32x32 ----------------------------------------------------------------------------
def stove():
    c = Canvas(32, 32)
    c.rect(4, 2, 4, 8, IRON)                         # pipe
    c.rect(4, 2, 1, 8, IRON_LIGHT)
    c.rect(3, 1, 6, 2, IRON_DARK)
    c.rect(5, 10, 23, 2, IRON_LIGHT)                 # top plate
    c.rect(4, 12, 25, 17, IRON)
    c.rect(4, 12, 25, 1, IRON_LIGHT)
    c.rect(4, 12, 1, 17, IRON_LIGHT)
    c.rect(28, 12, 1, 17, IRON_DARK)
    c.rect(4, 28, 25, 2, IRON_DARK)
    c.rect(5, 30, 3, 2, IRON_DARK)
    c.rect(25, 30, 3, 2, IRON_DARK)
    # Fire window with a grid.
    c.rect(9, 17, 15, 8, P.WARM_SHADOW)
    c.rect(10, 18, 13, 6, P.FIRE_ORANGE)
    c.rect(11, 21, 11, 3, P.FIRE_YELLOW)
    c.rect(13, 22, 6, 1, P.FIRE_CORE)
    for x in range(12, 23, 3):
        c.rect(x, 18, 1, 6, P.EMBER_RED)
    c.rect(9, 25, 15, 1, P.METAL)
    c.set(26, 15, P.GOLD)                             # brass knob
    # Pot of stew on the plate, steam curling up.
    c.rect(14, 4, 11, 6, IRON_DARK)
    c.rect(15, 4, 9, 1, P.WOOD_DARK)
    c.rect(15, 5, 9, 4, IRON)
    c.rect(15, 5, 2, 4, IRON_LIGHT)
    c.rect(13, 5, 1, 2, IRON_LIGHT)
    c.rect(25, 5, 1, 2, IRON_LIGHT)
    c.rect(16, 3, 7, 1, P.FIRE_ORANGE)
    for x, y in ((18, 1), (19, 0), (21, 2), (22, 1)):
        c.set(x, y, P.ASH_LIGHT)
    c.outline(IRON_DARK)
    return c


# --- forge 32x32 ----------------------------------------------------------------------------
def forge():
    c = Canvas(32, 32)
    c.rect(10, 1, 4, 4, P.WARM_SHADOW)               # chimney
    c.rect(10, 1, 1, 4, P.BRICK)
    c.rect(2, 4, 18, 24, P.BRICK)
    for row, y0 in enumerate(range(4, 28, 3)):
        c.rect(2, y0 + 2, 18, 1, P.WARM_SHADOW)
        for x in range(2 + (row % 2) * 3, 20, 6):
            c.set(x, y0, P.WARM_SHADOW)
            c.set(x, y0 + 1, P.WARM_SHADOW)
            c.set(x + 1, y0, P.EMBER_RED)
    c.rect(2, 4, 1, 24, P.EMBER_RED)
    # Mouth with coals.
    c.rect(6, 13, 10, 8, P.ASH_BLACK)
    c.rect(7, 16, 8, 5, P.EMBER_RED)
    c.rect(8, 17, 6, 3, P.FIRE_ORANGE)
    c.rect(9, 18, 4, 1, P.FIRE_YELLOW)
    c.rect(5, 21, 12, 2, P.STONE_LIGHT)
    c.rect(5, 21, 12, 1, P.ASH_LIGHT)
    # Bellows on the left side.
    c.poly([(0, 18), (5, 16), (5, 24), (0, 22)], P.WOOD_MID)
    c.rect(0, 19, 4, 1, P.WOOD_LIGHT)
    # Anvil on a stump, lower right.
    c.rect(21, 25, 7, 5, P.WOOD_MID)
    c.rect(21, 25, 7, 1, P.WOOD_LIGHT)
    c.rect(27, 26, 1, 4, P.WOOD_DARK)
    c.rect(18, 20, 13, 3, IRON)
    c.rect(18, 20, 13, 1, P.METAL)
    c.rect(16, 20, 2, 2, IRON)
    c.rect(22, 23, 5, 2, IRON_DARK)
    c.set(20, 20, P.ASH_WHITE)
    # Tongs leaning on the forge.
    c.line(19, 5, 23, 19, IRON_LIGHT)
    c.line(21, 5, 24, 19, IRON)
    c.outline(P.WARM_SHADOW)
    return c


# --- inn ledger desk 32x32 ------------------------------------------------------------------
def inn_ledger():
    c = Canvas(32, 32)
    # Key board on the wall behind: hooks and three room keys.
    c.rect(5, 1, 22, 9, P.WOOD_DARK)
    c.rect(5, 1, 22, 1, P.WOOD_MID)
    for i, x in enumerate((9, 15, 21)):
        c.set(x, 3, P.METAL)
        c.rect(x, 4, 1, 3, P.GOLD)
        c.set(x + 1, 6, P.GOLD)
        c.set(x - 1, 4, P.FIRE_YELLOW if i == 1 else P.GOLD)
    # Desk.
    c.rect(2, 16, 28, 4, P.WOOD_LIGHT)
    c.rect(2, 19, 28, 1, P.WOOD_MID)
    c.rect(3, 20, 26, 7, P.WOOD_MID)
    c.rect(3, 20, 26, 1, P.WOOD_DARK)
    c.rect(15, 21, 2, 5, P.WOOD_DARK)
    c.set(9, 23, P.GOLD)
    c.set(22, 23, P.GOLD)
    c.rect(4, 27, 3, 4, P.WOOD_DARK)
    c.rect(25, 27, 3, 4, P.WOOD_DARK)
    # Open ledger, quill and a candle.
    c.rect(9, 11, 14, 6, P.ASH_WHITE)
    c.rect(16, 11, 1, 6, P.ASH_LIGHT)
    c.rect(9, 16, 14, 1, P.SKIN_DARK)
    for y in (12, 14):
        c.rect(10, y, 5, 1, P.ASH)
        c.rect(18, y, 4, 1, P.ASH)
    c.line(23, 10, 26, 15, P.ASH_WHITE)
    c.set(23, 10, P.DANGER)
    c.rect(4, 12, 2, 4, P.ASH_WHITE)
    c.set(4, 11, P.FIRE_YELLOW)
    c.set(4, 10, P.FIRE_CORE)
    c.rect(3, 16, 4, 1, P.METAL)
    c.outline(P.WARM_SHADOW)
    return c


# --- map board 32x32 ------------------------------------------------------------------------
def map_board():
    c = Canvas(32, 32)
    c.rect(6, 20, 2, 11, P.WOOD_DARK)                # easel legs
    c.rect(24, 20, 2, 11, P.WOOD_DARK)
    c.rect(6, 20, 1, 11, P.WOOD_MID)
    c.rect(3, 3, 26, 18, P.WOOD_MID)                 # frame
    c.rect(3, 3, 26, 1, P.WOOD_LIGHT)
    c.rect(3, 3, 1, 18, P.WOOD_LIGHT)
    c.rect(5, 5, 22, 14, P.SKIN_LIGHT)               # parchment
    c.rect(5, 18, 22, 1, P.SKIN_DARK)
    c.rect(26, 5, 1, 14, P.SKIN_DARK)
    # Mine mouth (left), forest (right, needles), ruins far top; a dashed road links them.
    c.poly([(7, 15), (10, 9), (13, 15)], P.ASH)
    c.rect(9, 13, 2, 2, P.ASH_BLACK)
    for x, y in ((19, 12), (22, 13), (24, 10)):
        c.poly([(x - 2, y + 3), (x, y - 1), (x + 2, y + 3)], P.CLOTH_MOSS)
    c.rect(15, 6, 4, 2, P.ASH_LIGHT)
    c.set(16, 6, P.SKIN_DARK)
    for x, y in ((12, 16), (14, 15), (16, 14), (18, 14), (16, 11), (16, 9)):
        c.set(x, y, P.WOOD_DARK)
    c.rect(9, 7, 2, 2, P.DANGER)                     # red pin on the mine
    c.set(9, 7, P.FIRE_YELLOW)
    c.rect(14, 0, 4, 4, P.DANGER)                    # ribbon on top (as the placeholder's)
    c.rect(14, 0, 4, 1, P.EMBER_RED)
    c.outline(P.WARM_SHADOW)
    return c


# --- table (tavern obstacle) 32x32 ----------------------------------------------------------
def table():
    c = Canvas(32, 32)
    c.rect(4, 22, 3, 8, P.WOOD_DARK)                 # legs
    c.rect(25, 22, 3, 8, P.WOOD_DARK)
    c.rect(14, 23, 4, 6, P.WOOD_DARK)
    c.rect(1, 5, 30, 17, P.WOOD_MID)                 # top, three boards
    for y in (5, 11, 17):
        c.rect(1, y, 30, 1, P.WOOD_LIGHT)
    for y in (10, 16):
        c.rect(1, y, 30, 1, P.WOOD_DARK)
    c.rect(1, 22, 30, 2, P.WOOD_DARK)                # front edge
    c.rect(1, 22, 30, 1, P.WARM_SHADOW)
    # A mug of ale, a bowl and spilt crumbs.
    c.rect(6, 7, 5, 6, P.WOOD_LIGHT)
    c.rect(6, 7, 5, 1, P.ASH_WHITE)
    c.rect(7, 8, 3, 1, P.GOLD)
    c.rect(11, 9, 1, 3, P.WOOD_LIGHT)
    c.rect(6, 12, 5, 1, P.WOOD_DARK)
    c.ellipse(21, 12, 5, 3, P.ASH_LIGHT)
    c.ellipse(21, 12, 4, 2, P.SKIN_DARK)
    c.rect(19, 11, 3, 1, P.FIRE_ORANGE)
    c.set(15, 18, P.SKIN_DARK)
    c.set(17, 19, P.SKIN_DARK)
    c.outline(P.WARM_SHADOW)
    return c


# --- weapon racks ---------------------------------------------------------------------------
def weapon_rack(w):
    c = Canvas(w, 24)
    c.rect(1, 1, 2, 22, P.WOOD_MID)
    c.rect(w - 3, 1, 2, 22, P.WOOD_MID)
    c.rect(1, 1, 1, 22, P.WOOD_LIGHT)
    c.rect(1, 3, w - 2, 2, P.WOOD_MID)
    c.rect(1, 3, w - 2, 1, P.WOOD_LIGHT)
    c.rect(1, 15, w - 2, 2, P.WOOD_MID)
    c.rect(1, 16, w - 2, 1, P.WOOD_DARK)
    for x in range(6, w - 4, 8):                     # pegs
        c.rect(x, 5, 1, 2, P.METAL)
    c.rect(1, 22, w - 2, 1, P.WOOD_DARK)
    c.outline(P.WARM_SHADOW)
    return c


# --- cellar hatch 32x16 ---------------------------------------------------------------------
def cellar_hatch():
    c = Canvas(32, 16)
    c.rect(1, 1, 30, 14, P.WOOD_MID)
    for x in range(1, 31, 6):
        c.rect(x, 1, 1, 14, P.WOOD_DARK)
        c.rect(x + 1, 1, 1, 14, P.WOOD_LIGHT)
    for y in (3, 11):
        c.rect(1, y, 30, 2, IRON)
        c.rect(1, y, 30, 1, IRON_LIGHT)
        for x in range(3, 31, 6):
            c.set(x, y, P.METAL)
    c.ellipse(16, 8, 2.5, 2, IRON_LIGHT)             # ring
    c.ellipse(16, 8, 1.5, 1, P.WOOD_MID)
    c.set(15, 9, IRON_DARK)
    c.rect(1, 14, 30, 1, P.WARM_SHADOW)
    c.outline(P.WARM_SHADOW)
    return c


# --- powder barrel 12x14 (Hollow Demolisher, Mine floor 2; drawn over FuseLine's boxes) ----------
def powder_barrel():
    c = Canvas(12, 14)
    c.rect(1, 2, 10, 11, P.WOOD_MID)
    c.rect(2, 1, 8, 1, P.WOOD_MID)
    c.rect(2, 13, 8, 1, P.WOOD_DARK)
    for x in (3, 6, 9):
        c.rect(x, 2, 1, 11, P.WOOD_DARK)
    c.rect(1, 2, 1, 11, P.WOOD_LIGHT)
    c.rect(2, 2, 1, 11, P.WOOD_LIGHT)
    for y in (3, 10):
        c.rect(1, y, 10, 1, IRON)
        c.set(1, y, IRON_LIGHT)
    c.rect(3, 6, 6, 3, P.ASH_WHITE)                   # painted warning mark
    c.rect(5, 6, 2, 2, P.DANGER)
    c.set(5, 8, P.DANGER)
    c.rect(5, 0, 2, 1, P.ASH)                         # fuse hole with a twist of fuse
    c.outline(P.WARM_SHADOW)
    return c


PROPS = [
    ("fireplace", (48, 40), fireplace),
    ("stove", (32, 32), stove),
    ("forge", (32, 32), forge),
    ("inn_ledger", (32, 32), inn_ledger),
    ("map_board", (32, 32), map_board),
    ("obstacle", (32, 32), table),
    ("weapon_rack_wide", (40, 24), lambda: weapon_rack(40)),
    ("weapon_rack", (16, 24), lambda: weapon_rack(16)),
    ("cellar_hatch", (32, 16), cellar_hatch),
    ("powder_barrel", (12, 14), powder_barrel, "the-last-hearth/assets/environments/mine/env_{name}.png"),
]


def main():
    os.makedirs(SRC, exist_ok=True)
    for name, size, draw, *out in PROPS:
        path = os.path.join(SRC, f"env_{name}.pxl")
        if os.path.exists(path) and "--force" not in sys.argv:
            print(f"skip {path} (exists; --force overwrites hand edits)")
            continue
        pxl = PxlFile(f"S2-A3 env_{name}", "image", out[0] if out else OUT, size)
        pxl.add(name, draw())
        pxl.save(path, f"Phong cách v2 S2 (A3) env_{name}. Grid characters: tools/pixel_art/palette.py.")
        print(path)


if __name__ == "__main__":
    main()
