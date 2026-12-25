#!/usr/bin/env python3
"""D2 (COMBAT_V2.md 8.6): the eight fully forged weapons, one icon per branch, drawn over the icon of
the plain weapon. Writes source_art/pixel/ui/itm_branches.pxl; then run build_art.py."""
import os
import sys

import palette as P
from canvas import Canvas, PxlFile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art/pixel/ui/itm_branches.pxl")

# weapon icon rows (from itm_icons.pxl), then per branch: colour swaps and single pixels.
BASE = {
    "rusty_pickaxe": "................|................|.....III........|....ICBBII......|...IAIIIBCI.....|....I..I6DDI....|........IIFDI...|........I5IDI...|.......I5I76DI..|......I5I7II6I..|.....I5I7I..I6I.|....I5I7I....I..|...I5I7I........|..I7I7I.........|...I7I..........|....I...........",
    "kitchen_cleaver": "................|................|..IIIIIIII......|.I99999999I.....|.I9AAAAAFADI....|.I9AAAAAAADII...|.I9AAAAAAAD54I..|.I9AAAAAAADI5I..|.I9BBBBBBBI.I5I.|.I9BBBBBBBI.I77I|.ICCCCCCCCI..II.|..IIIIIIII......|................|................|................|................",
    "smith_hammer": ".........II.....|........IDAI....|.......IBBCI....|......IBCCDDI...|.....IBCDDDDDI..|......IDDFDDDDI.|.......IDDDDDIFI|........IDDDFFI.|.......I5IDFII..|......I5I7FI....|.....I5I7II.....|....I5I7I.......|...I5I7I........|..I5I7I.........|...I7I..........|....I...........",
    "woodcutter_axe": "............II..|..........IIBSI.|.........IBBASAI|........IDBBBBAI|........I4DBBBSA|........I5DBBBBA|.......I5I7DBIIS|.......I57III..I|......I5I7I.....|.....I5I7I......|....I5I7I.......|...I5I7I........|...I57I.........|..I5I7I.........|.I5I7I..........|..I7I...........",
}
BRANCHES = {
    # the head glows, embers rise from the point
    "ember_tip": ("rusty_pickaxe", {"D": "3", "6": "2", "C": "2", "B": "1", "A": "0"}, [(3, 2, "1"), (13, 8, "1"), (2, 1, "2"), (14, 6, "2"), (9, 2, "2")]),
    # a barb behind the head and a rope round the handle
    "anchor": ("rusty_pickaxe", {"6": "D"}, [(2, 5, "B"), (3, 6, "I"), (12, 11, "B"), (11, 12, "B"), (10, 12, "I"), (5, 12, "4"), (7, 10, "4"), (4, 14, "S"), (6, 14, "S"), (7, 13, "S")]),
    # small blades under the big one
    "five_blades": ("kitchen_cleaver", {}, [(2, 12, "9"), (2, 13, "B"), (4, 12, "9"), (4, 13, "B"), (4, 14, "I"), (6, 12, "9"), (6, 13, "B"), (8, 12, "9"), (8, 13, "B"), (8, 14, "I"), (2, 14, "I"), (6, 14, "I")]),
    # a dark blade with a cold edge
    "shadow_blade": ("kitchen_cleaver", {"A": "H", "B": "I", "9": "S", "C": "D", "F": "S", "D": "F"}, [(12, 3, "H"), (13, 2, "H"), (0, 11, "H"), (11, 11, "H")]),
    # a coal furnace in the head
    "furnace_hammer": ("smith_hammer", {"D": "3", "F": "2"}, [(9, 4, "1"), (10, 5, "1"), (11, 6, "0"), (9, 5, "2"), (13, 3, "2"), (14, 4, "1"), (12, 2, "2")]),
    # bright, with rings of sound
    "ringing_hammer": ("smith_hammer", {"D": "B", "C": "A", "F": "D"}, [(3, 2, "9"), (4, 1, "9"), (2, 4, "B"), (3, 6, "B"), (13, 0, "9"), (14, 1, "9"), (15, 3, "B")]),
    # pale edge, wind curls
    "wind_axe": ("woodcutter_axe", {"B": "T", "A": "9"}, [(4, 2, "T"), (5, 1, "T"), (6, 1, "T"), (3, 4, "S"), (4, 5, "S"), (5, 5, "S"), (2, 7, "T"), (3, 7, "T")]),
    # red bindings on the handle, a gilded edge
    "beat_axe": ("woodcutter_axe", {"S": "U", "A": "1"}, [(8, 8, "P"), (7, 9, "P"), (6, 10, "P"), (4, 12, "P"), (3, 13, "P"), (9, 7, "P")]),
}


def main():
    pxl = PxlFile("ASSET-D2 itm branches", "image", "the-last-hearth/assets/items/itm_{name}.png", (16, 16))
    for name, (weapon, swaps, pixels) in BRANCHES.items():
        c = Canvas(16, 16)
        for y, row in enumerate(BASE[weapon].split("|")):
            for x, char in enumerate(row):
                index = P.index_of(swaps.get(char, char))
                if index is not None:
                    c.set(x, y, index)
        for x, y, char in pixels:
            c.set(x, y, P.index_of(char))
        pxl.add(name, c)
    pxl.save(OUT, "D2 branch icons (draw_icons_branches.py).")
    print("wrote", OUT)


if __name__ == "__main__":
    sys.exit(main())
