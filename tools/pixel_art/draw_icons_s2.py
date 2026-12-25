#!/usr/bin/env python3
"""Phong cách v2 S2 (A7): bootstraps source_art/pixel/ui/itm_icons_s2.pxl, the item icons still on
placeholders after the art trial: the 5 Mine dishes and the lost mail bag (demo), then the Forest
ingredients and dishes (full game). 16x16, same names as the placeholders without "_placeholder"
(ArtStyle.apply_item_icons picks them up). Same rules as draw_icons.py: light from the top left,
ASH_BLACK outline, dishes warm (food is Fire's side), served in the tavern's own bowls and plates.
Running this again OVERWRITES hand edits (use --force).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "ui", "itm_icons_s2.pxl")


def icon():
    return Canvas(16, 16)


def done(c):
    c.outline(P.ASH_BLACK)
    return c


def bowl(c, soup, soup_light, y=8):
    """Wooden bowl seen slightly from above, filled with `soup`."""
    c.ellipse(8, y + 1, 6.5, 2.2, soup)
    c.ellipse(7, y + 0.5, 4, 1.2, soup_light)
    c.poly([(1, y + 2), (15, y + 2), (12, y + 6), (4, y + 6)], P.WOOD_MID)
    c.line(2, y + 2, 14, y + 2, P.WOOD_LIGHT)
    c.line(4, y + 6, 12, y + 6, P.WOOD_DARK)
    c.line(12, y + 3, 11, y + 5, P.WOOD_DARK)


def steam(c, xs, top=1):
    for i, x in enumerate(xs):
        c.set(x, top + 1 + i % 2, P.ASH_LIGHT)
        c.set(x + 1, top + i % 2, P.ASH_WHITE)


def plate(c, y=11):
    c.ellipse(8, y, 7, 2.5, P.ASH_LIGHT)
    c.ellipse(8, y - 0.5, 5, 1.5, P.ASH_WHITE)
    c.line(3, y + 2, 13, y + 2, P.ASH)


# --- Mine dishes (demo) --------------------------------------------------------------------------
def mushroom_stew():
    c = icon()
    bowl(c, P.WOOD_LIGHT, P.SKIN_LIGHT)
    for x, y in ((5, 8), (9, 8), (11, 9)):
        c.set(x, y, P.ASH_WHITE)                    # pale mushroom slices
        c.set(x + 1, y, P.ASH_LIGHT)
    steam(c, (5, 8, 11), 3)
    return done(c)


def thin_soup():
    """D2.1: mostly water: a grey broth, one slice, a single thread of steam."""
    c = icon()
    bowl(c, P.STONE_COLD, P.ASH_LIGHT)
    c.set(9, 8, P.ASH_WHITE)
    steam(c, (8,), 1)
    return done(c)


def glow_moss_tea():
    c = icon()
    c.rect(4, 6, 8, 8, P.ASH_LIGHT)                 # clay cup
    c.rect(4, 6, 2, 8, P.ASH_WHITE)
    c.rect(4, 13, 8, 1, P.ASH)
    c.rect(12, 8, 2, 1, P.ASH_LIGHT)
    c.rect(13, 8, 1, 4, P.ASH_LIGHT)
    c.rect(12, 11, 2, 1, P.ASH)
    c.rect(5, 6, 6, 2, P.GLOW_MOSS)                 # glowing green tea
    c.rect(6, 6, 2, 1, P.HEAL)
    steam(c, (6, 9), 2)
    return done(c)


def moss_cake():
    c = icon()
    plate(c, 12)
    c.rect(3, 6, 10, 5, P.SKIN_LIGHT)               # sponge
    c.rect(3, 6, 10, 2, P.GLOW_MOSS)                # moss icing
    c.rect(3, 6, 4, 1, P.HEAL)
    c.rect(3, 10, 10, 1, P.SKIN_DARK)
    c.set(8, 5, P.DANGER)                           # a berry on top
    c.set(8, 4, P.CLOTH_MOSS)
    c.rect(12, 7, 1, 4, P.SKIN_DARK)
    return done(c)


def bat_wing_skewer():
    c = icon()
    c.line(1, 14, 14, 1, P.WOOD_LIGHT)              # skewer
    c.line(2, 14, 14, 2, P.WOOD_DARK)
    for cx, cy in ((5, 10), (8, 7), (11, 4)):
        c.ellipse(cx, cy, 2.2, 1.8, P.BRICK)        # grilled wing bits
        c.set(cx - 1, cy - 1, P.WOOD_LIGHT)
        c.set(cx + 1, cy + 1, P.WARM_SHADOW)
    c.set(12, 2, P.ASH_WHITE)
    return done(c)


def ember_hotpot():
    c = icon()
    c.rect(2, 7, 12, 6, P.STONE_COLD)               # iron pot
    c.rect(2, 7, 12, 1, P.SLATE)
    c.rect(2, 8, 1, 5, P.SLATE)
    c.rect(1, 8, 1, 2, P.SLATE)
    c.rect(14, 8, 1, 2, P.SLATE)
    c.rect(3, 13, 10, 1, P.NIGHT)
    c.ellipse(8, 7, 5.5, 1.5, P.EMBER_RED)          # red hot broth
    c.rect(5, 6, 3, 1, P.FIRE_ORANGE)
    c.set(10, 7, P.FIRE_YELLOW)
    c.rect(5, 14, 6, 1, P.FIRE_ORANGE)              # coals under the pot
    c.set(7, 14, P.FIRE_YELLOW)
    steam(c, (4, 8, 11), 1)
    return done(c)


def lost_mail_bag():
    c = icon()
    c.poly([(2, 6), (13, 6), (14, 14), (1, 14)], P.WOOD_MID)   # satchel
    c.line(2, 6, 13, 6, P.WOOD_LIGHT)
    c.line(1, 14, 14, 14, P.WOOD_DARK)
    c.poly([(2, 6), (13, 6), (12, 10), (3, 10)], P.WOOD_DARK)  # flap
    c.line(3, 7, 12, 7, P.WOOD_MID)
    c.set(8, 10, P.GOLD)                            # buckle
    c.rect(4, 3, 5, 3, P.ASH_WHITE)                 # letters sticking out
    c.rect(8, 2, 4, 4, P.SKIN_LIGHT)
    c.set(10, 3, P.DANGER)                          # wax seal
    c.line(1, 6, 4, 1, P.WOOD_DARK)                 # strap
    return done(c)


# --- Forest ingredients and dishes (full game) ---------------------------------------------------
def ash_wolf_meat():
    c = icon()
    c.ellipse(8, 9, 6, 4, P.WINE)
    c.ellipse(7, 8, 4, 2.5, P.DANGER)
    c.ellipse(6, 7, 1.5, 1, P.SKIN_LIGHT)           # fat marbling
    c.set(10, 9, P.SKIN_LIGHT)
    c.rect(12, 4, 2, 5, P.ASH_WHITE)                # bone
    c.rect(12, 3, 3, 2, P.ASH_LIGHT)
    return done(c)


def tree_sap():
    c = icon()
    c.rect(5, 5, 6, 9, P.ASH_WHITE)                 # small jar
    c.rect(5, 7, 6, 7, P.FIRE_ORANGE)               # amber sap
    c.rect(6, 8, 1, 4, P.FIRE_YELLOW)
    c.rect(5, 13, 6, 1, P.EMBER_RED)
    c.rect(4, 3, 8, 2, P.WOOD_MID)                  # cork
    c.rect(4, 3, 8, 1, P.WOOD_LIGHT)
    c.set(12, 9, P.FIRE_ORANGE)                     # drip
    return done(c)


def ash_road_tin():
    c = icon()
    c.rect(2, 6, 12, 7, P.METAL)                    # tin box
    c.rect(2, 6, 12, 1, P.ASH_WHITE)
    c.rect(2, 12, 12, 1, P.SLATE)
    c.rect(1, 5, 14, 2, P.STONE_LIGHT)              # lid
    c.rect(1, 5, 14, 1, P.ASH_WHITE)
    c.rect(5, 8, 6, 3, P.WINE)                      # faded label with a road mark
    c.line(6, 10, 10, 8, P.GOLD)
    return done(c)


def night_berry_tart():
    c = icon()
    plate(c, 12)
    c.ellipse(8, 9, 6, 2.8, P.WOOD_LIGHT)           # crust
    c.ellipse(8, 8.5, 4.5, 1.8, P.HUSH_MAGIC)       # berry filling
    for x, y in ((6, 8), (9, 8), (8, 9), (10, 9)):
        c.set(x, y, P.HUSH_BRIGHT)
    c.line(3, 10, 13, 10, P.WOOD_MID)
    return done(c)


def sap_glazed_meat():
    c = icon()
    plate(c, 12)
    c.ellipse(8, 9, 5, 3, P.BRICK)
    c.ellipse(7, 8, 3.5, 1.8, P.FIRE_ORANGE)        # glossy glaze
    c.set(6, 7, P.FIRE_YELLOW)
    c.set(5, 8, P.FIRE_CORE)
    c.rect(12, 6, 2, 4, P.ASH_WHITE)
    return done(c)


def smoked_wolf_stew():
    c = icon()
    bowl(c, P.BRICK, P.WOOD_LIGHT)
    for x, y in ((5, 8), (9, 8)):
        c.rect(x, y, 2, 1, P.WINE)                  # meat chunks
    c.set(11, 9, P.CLOTH_MOSS)
    for x, y in ((4, 2), (7, 1), (10, 3), (12, 1)):  # thick smoke
        c.set(x, y + 2, P.ASH)
        c.set(x + 1, y + 1, P.ASH_LIGHT)
    return done(c)


# --- Ruins (D3) -----------------------------------------------------------------------------------
def ash_rye():
    c = icon()
    for x0, y0, x1, y1 in ((8, 14, 4, 3), (8, 14, 8, 2), (8, 14, 12, 4)):  # three grey-gold ears
        c.line(x0, y0, x1, y1, P.WOOD_LIGHT)
    for x, y in ((3, 3), (4, 5), (5, 7), (8, 2), (8, 4), (8, 6), (12, 4), (11, 6), (10, 8)):
        c.rect(x, y, 2, 1, P.SKIN_LIGHT)
        c.set(x, y + 1, P.ASH_LIGHT)
    c.rect(6, 11, 5, 2, P.DANGER)                 # tied with a strip of festival cloth
    return done(c)


def temple_honey():
    c = icon()
    c.rect(4, 6, 9, 8, P.FIRE_ORANGE)                  # squat jar
    c.rect(5, 6, 3, 8, P.FIRE_YELLOW)
    c.rect(6, 7, 1, 4, P.ASH_WHITE)
    c.rect(4, 12, 9, 2, P.WOOD_LIGHT)
    c.rect(3, 4, 11, 2, P.ASH_LIGHT)                 # waxed cloth lid
    c.rect(4, 3, 9, 1, P.ASH_WHITE)
    c.set(12, 6, P.FIRE_YELLOW)
    c.rect(12, 7, 1, 3, P.FIRE_YELLOW)               # one slow drop
    return done(c)


def lantern_bread():
    c = icon()
    c.ellipse(8, 9, 6, 5, P.WOOD_LIGHT)              # round loaf, a lantern cut into its crust
    c.ellipse(7, 7.5, 4.5, 3, P.SKIN_LIGHT)
    c.rect(6, 6, 5, 6, P.WOOD_DARK)
    c.rect(7, 7, 3, 4, P.FIRE_YELLOW)
    c.set(8, 8, P.ASH_WHITE)
    c.set(8, 5, P.WOOD_DARK)
    steam(c, (4, 11), 1)
    return done(c)


def honey_wine():
    c = icon()
    c.poly([(3, 4), (13, 4), (11, 12), (5, 12)], P.FIRE_ORANGE)  # wide temple cup, gold inside
    c.rect(3, 4, 11, 2, P.FIRE_YELLOW)
    c.rect(5, 4, 4, 1, P.ASH_WHITE)
    c.line(4, 7, 6, 11, P.FIRE_YELLOW)
    c.rect(7, 12, 3, 2, P.STONE_COLD)
    c.rect(5, 14, 7, 1, P.ASH_LIGHT)
    steam(c, (6, 10), 1)
    return done(c)


def name_soup():
    c = icon()
    bowl(c, P.FIRE_ORANGE, P.FIRE_YELLOW)
    for x, y in ((4, 8), (6, 9), (8, 8), (10, 9), (11, 8)):  # little letters of dough
        c.set(x, y, P.ASH_WHITE)
    c.set(6, 8, P.ASH_WHITE)
    c.set(9, 9, P.ASH_WHITE)
    steam(c, (5, 10), 3)
    return done(c)


ICONS = {
    "ash_rye": ash_rye,
    "temple_honey": temple_honey,
    "lantern_bread": lantern_bread,
    "honey_wine": honey_wine,
    "name_soup": name_soup,
    "mushroom_stew": mushroom_stew,
    "glow_moss_tea": glow_moss_tea,
    "moss_cake": moss_cake,
    "bat_wing_skewer": bat_wing_skewer,
    "ember_hotpot": ember_hotpot,
    "lost_mail_bag": lost_mail_bag,
    "ash_wolf_meat": ash_wolf_meat,
    "tree_sap": tree_sap,
    "ash_road_tin": ash_road_tin,
    "night_berry_tart": night_berry_tart,
    "sap_glazed_meat": sap_glazed_meat,
    "smoked_wolf_stew": smoked_wolf_stew,
    "thin_soup": thin_soup,
}


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        sys.exit(f"{OUT} exists (hand edits?); use --force to overwrite")
    pxl = PxlFile("S2-A7 itm_icons_s2", "image", "the-last-hearth/assets/items/itm_{name}.png", (16, 16))
    for name, fn in ICONS.items():
        pxl.add(name, fn())
    pxl.save(OUT, "Phong cách v2 S2 (A7) item icons. Grid characters: tools/pixel_art/palette.py.")
    print(OUT)


if __name__ == "__main__":
    main()
