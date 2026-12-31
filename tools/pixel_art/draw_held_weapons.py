#!/usr/bin/env python3
"""D7: the four weapons as Maren holds them, turned to 32 directions, one look per forge step.

Every weapon has 5 looks: as found, forged once, forged twice or more, and its two branches; the
better it is forged, the more its shape and colours change. Drawn pointing right (the edge of a blade
below the shaft); rig.turned() turns them. Writes one sheet per look:
    the-last-hearth/assets/items/held/held_<weapon>_<look>.png   (8 x 4 cells of 48 px, 11.25 deg each)
Run: python3 -B tools/pixel_art/draw_held_weapons.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_maren_v2 as old  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
import rig  # noqa: E402
from canvas import Canvas, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "the-last-hearth", "assets", "items", "held")
CELL = 48
TURNS = 32
COLS = 8

M = {
    "W": pal.WOOD_LIGHT, "w": pal.WOOD_MID, "v": pal.WOOD_DARK, "x": pal.WARM_SHADOW,
    "M": pal.METAL, "l": pal.ASH_WHITE, "m": pal.STONE_LIGHT, "s": pal.SLATE, "d": pal.STONE_COLD, "n": pal.NIGHT,
    "b": pal.BRICK, "B": pal.EMBER_RED, "o": pal.FIRE_ORANGE, "y": pal.FIRE_YELLOW, "Y": pal.FIRE_CORE,
    "g": pal.GOLD, "R": pal.DANGER, "r": pal.WINE, "c": pal.HUSH_MAGIC, "C": pal.HUSH_BRIGHT,
    "p": pal.SHADOW_PURPLE, "k": pal.ASH_BLACK, "P": pal.CLOTH_BLUE, "i": pal.ASH_LIGHT,
}
DARK = {
    pal.METAL: pal.STONE_COLD, pal.ASH_WHITE: pal.SLATE, pal.STONE_LIGHT: pal.STONE_COLD, pal.SLATE: pal.NIGHT, pal.STONE_COLD: pal.NIGHT,
    pal.FIRE_ORANGE: pal.EMBER_RED, pal.FIRE_YELLOW: pal.EMBER_RED, pal.FIRE_CORE: pal.FIRE_ORANGE, pal.EMBER_RED: pal.WARM_SHADOW,
    pal.GOLD: pal.BRICK, pal.DANGER: pal.WINE, pal.WINE: pal.WARM_SHADOW, pal.HUSH_MAGIC: pal.CLOTH_BLUE, pal.HUSH_BRIGHT: pal.CLOTH_BLUE,
    pal.SHADOW_PURPLE: pal.ASH_BLACK, pal.CLOTH_BLUE: pal.NIGHT, pal.ASH_LIGHT: pal.SLATE, pal.ASH_BLACK: pal.CLOTH_BLUE,
}

# (rows, x of the grip, y of the grip)
WEAPONS = {
    "rusty_pickaxe": [
        (["...........bb....",
          "............sb...",
          ".............ms..",
          ".............Ms..",
          "..............Ms.",
          "vwwwwwwwwwwwwwMs.",
          "xvvvvvvvvvvvvvMs.",
          "..............bs.",
          ".............ms..",
          ".............bs..",
          "............ss...",
          "...........sb...."], 4, 5),
        (["...........l.....",
          "............lM...",
          ".............lM..",
          ".............MM..",
          "..............Mm.",
          "vRrwwRwwwwwwsMMm.",
          "xrRvvrvvvvvvsMMm.",
          "..............Mm.",
          ".............Mm..",
          ".............Ms..",
          "............Ms...",
          "...........m....."], 4, 5),
        (["..........l........",
          "...........lM......",
          "............lM.....",
          ".............lMM...",
          "..............MMm..",
          "gRrwwRwwwwwwggMMmm.",
          "gRrwwRwwwwwwggMMmmm",
          "xrRvvrvvvvvvggMMms.",
          "..............MMs..",
          ".............MMs...",
          "............Ms.....",
          "...........Ms......",
          "..........m........"], 4, 6),
        (["..........Y........",
          "...........yo......",
          "............yoB....",
          ".............oBs...",
          "..............Bss..",
          "gbbwwbwwwwwwggBdsd.",
          "gbbwwbwwwwwwgyBBds.",
          "xvbvvbvvvvvvggBdsd.",
          "..............Bss..",
          ".............oBs...",
          "............yoB....",
          "...........yo......",
          "..........Y........"], 4, 6),
        ([".........mM........",
          ".........lM........",
          "..........MM.......",
          "...........MMMs....",
          ".............MMms..",
          "sdswwswwwwwwddMMmss",
          "dMdwwdwwwwwwdPPMmms",
          "sdsvvsvvvvvvddMMmss",
          ".............MMms..",
          "...........MMMs....",
          "..........MM.......",
          ".........lM........",
          ".........mM........"], 4, 6),
    ],
    "kitchen_cleaver": [
        (["vwwwvsssssss.",
          "xvvvvMMMMMMd.",
          ".....MMMMMMM.",
          ".....mMMMMMM.",
          ".....llllllb."], 2, 1),
        (["vRwRgssssssss.",
          "xrvrgMMMMMMdM.",
          ".....MMMMMMMM.",
          ".....MMMMMMMM.",
          ".....lllllllll"], 2, 1),
        (["gRwRggsssssssss.",
          "grvrgsMMMMMMMkM.",
          ".....gMMMMMMMMM.",
          ".....MMmmmmMMMMM",
          ".....MMMMMMMMMM.",
          "......lllllllll."], 2, 1),
        (["gRwRggsssssssssl",
          "grvrgsMkMkMkMMl.",
          ".....gMMMMMMMMMl",
          ".....MmMmMmMmMl.",
          ".....llMMlMMlMMl",
          ".....l..l..l..l."], 2, 1),
        (["PpppPnnnnnnnnnn..",
          "kpppPkppppppppkP.",
          ".....pkkkkkkkkppP",
          ".....kkppppkkkkP.",
          "......PPccccccc.."], 2, 1),
    ],
    "smith_hammer": [
        (["...........mmmmmmm..",
          "...........MMMMMMMs.",
          "...........MmMMMMMs.",
          "...........MMMMMMss.",
          "vwwwwwwwwwwMMMMMMss.",
          "xvvvvvvvvvvMMMMmMss.",
          "...........MMMMMMss.",
          "...........sMMMMsss.",
          "...........sssssssd.",
          "............dddddd.."], 4, 4),
        (["...........lllllll..",
          "..........lMMMMMMMs.",
          "..........MMMMMMMMss",
          "..........MMMMMMMMss",
          "vRwRwwwwwgMMMMMMMMss",
          "xrvrvvvvvgMMMMMMMMss",
          "..........MMMMMMMMss",
          "..........MMMMMMMsss",
          "..........sssssssssd",
          "...........ddddddd.."], 4, 4),
        (["..........lllllllll..",
          ".........gMMMMMMMMgs.",
          ".........gMMMMMMMMgss",
          ".........gMMsyysMMgss",
          "gRwRwwwwggMMyYYyMMgss",
          "grvrvvvvggMMyYYyMMgss",
          ".........gMMsyysMMgss",
          ".........gMMMMMMMMgss",
          ".........gssssssssgsd",
          "..........ddddddddd.."], 4, 4),
        (["..........y.oy..yo...",
          ".........sBBoBBoBBs..",
          ".........sBoyoooyBss.",
          ".........soyYyyYyoss.",
          "gbwbwwwwsooYYYYYYoss.",
          "gbvbvvvvsooYYYYYYoss.",
          ".........soyYyyYyoss.",
          ".........sBoyoooyBss.",
          ".........sBBoBBoBBsd.",
          "..........oy..yo.y..."], 4, 4),
        (["..........iiiiiiii...",
          ".........lgggggggglg.",
          ".........iMMMMMMMMig.",
          ".........iMnMMMnMMig.",
          "gRwRwwwwsiMnMnMnMMigl",
          "grvrvvvvsiMnMnMnMMigl",
          ".........iMnMMMnMMig.",
          ".........iMMMMMMMMig.",
          ".........lgggggggglg.",
          "..........iiiiiiii..."], 4, 4),
    ],
    "woodcutter_axe": [
        (["............sss....",
          "vwwwwwwwwwwsMMMs...",
          "xvvvvvvvvvvsMMMM...",
          "...........MMMMMs..",
          "..........MMMMMMMs.",
          "..........MmMMMMMM.",
          "..........mMMMMMMM.",
          "...........lllllll."], 4, 1),
        (["............ssss....",
          "vRwRwwwwwwggMMMMs...",
          "xrvrvvvvvvggMMMMM...",
          "...........MMMMMMs..",
          "..........MMMMMMMMs.",
          ".........MMMMMMMMMMs",
          ".........mMMMMMMMMMM",
          "..........MMMMMMMMM.",
          "...........lllllll.."], 4, 1),
        (["............gsssg.....",
          "gRwRwwwwwwggMMMMMs....",
          "grvrvvvvvvggMMMMMMs...",
          "..........gMMMMMMMMs..",
          ".........gMMmmmmMMMMs.",
          "........MMMMMMMMMMMMMs",
          "........MMMMMMMMMMMMMM",
          ".........MMMMMMMMMMMM.",
          "..........llllllllll.."], 4, 1),
        (["............cCCCc......",
          "gPwPwwwwwwccMMMMMCC....",
          "xcvcvvvvvvccMMMMMMMC...",
          "..........CMMMMMMMMCC..",
          ".........CMMM...MMMMCC.",
          "........CMMMMM...MMMMCC",
          ".......CMMMMMMMMMMMMMMC",
          "........CC.CMMMMMMMMMC.",
          ".........C..CCCCCCCCC..",
          "..............CC.CC...."], 4, 1),
        ([".........llllllll...",
          ".........MMMMMMMMM..",
          "..........MMMMMMM...",
          "...........MMMMM....",
          "gRrRrRrRrRggRRRg....",
          "xrRrRrRrRrggRRRg....",
          "...........MMMMM....",
          "..........MMMMMMM...",
          ".........MMMMMMMMM..",
          "........MMMMMMMMMMM.",
          "........oyyyyyyyyyo.",
          "..........yyyyyyy..."], 4, 4),
    ],
}
_cache = {}


def for_action(action):
    names = {"pick": "rusty_pickaxe", "cleaver": "kitchen_cleaver", "hammer": "smith_hammer", "axe": "woodcutter_axe", "charge1": "smith_hammer",
             "charge2": "smith_hammer", "charge3": "smith_hammer", "spinning": "woodcutter_axe"}
    return names.get(action.split("_")[0], "rusty_pickaxe")


def picture(weapon, degrees, edge=1, look=0):
    """The weapon at `degrees` (0 = right, clockwise), blade side by `edge`, with the fist that holds it."""
    turn = r32(degrees if edge > 0 else -degrees)
    key = (weapon, look, turn, edge > 0)
    if key not in _cache:
        rows, gx, gy = WEAPONS[weapon][look]
        width = max(len(row) for row in rows)
        grid = fv.part([row.ljust(width, ".") for row in rows], M)
        c = rig.turned(padded(grid), (gx + 2, gy + 2), CELL, turn * math.tau / TURNS)
        fv.selective_outline(c, DARK, pal.WARM_SHADOW)
        if edge < 0:
            c = fv.vflip(c)
        _cache[key] = c
    return _cache[key]


def padded(grid):
    out = Canvas(grid.w + 4, grid.h + 4)
    out.paste(grid, 2, 2)
    return out


def r32(degrees):
    return int(math.floor(degrees / 360.0 * TURNS + 0.5)) % TURNS


def main():
    os.makedirs(OUT, exist_ok=True)
    fist = fv.part(["DDD", "SSs", "SSs"], old.M)
    for weapon, looks in WEAPONS.items():
        for look in range(len(looks)):
            sheet = Canvas(CELL * COLS, CELL * (TURNS // COLS))
            for turn in range(TURNS):
                cell = picture(weapon, turn * 360.0 / TURNS, 1, look)
                sheet.paste(cell, (turn % COLS) * CELL, (turn // COLS) * CELL)
            write_png(os.path.join(OUT, f"held_{weapon}_{look}.png"), sheet)
    print(f"wrote {sum(len(v) for v in WEAPONS.values())} sheets to {OUT}")


if __name__ == "__main__":
    main()
