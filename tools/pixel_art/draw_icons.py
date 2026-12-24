#!/usr/bin/env python3
"""Bootstraps the trial-slice icons and HUD pieces (Lô Art Thử Nghiệm):

- itm_*: 4 weapons (ASSET-020/021/022/108) and 6 main ingredients (ASSET-050/052/053/054/104/105),
  16x16, same names as the placeholders without "_placeholder";
- ui_skill_<id>: the 10 Tàn Lửa skills (ASSET-116), 16x16;
- ui_heart_<state>: health pips full / empty / buff / buff_empty (ASSET-061), 8x8;
- ui_warmth_bar_<empty|full> (ASSET-118), 100x4.

Writes source_art/pixel/ui/*.pxl (kind image); those grids are the source of truth afterwards
(edit by hand, run build_art.py; --force overwrites hand edits). Light from the top-left.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "source_art", "pixel", "ui")


def icon():
    return Canvas(16, 16)


def done(c):
    c.outline(P.ASH_BLACK)
    return c


def thick(c, x0, y0, x1, y1, color, shade):
    """2 px diagonal-friendly stroke: main line plus a shade line one pixel lower-right."""
    c.line(x0 + 1, y0 + 1, x1 + 1, y1 + 1, shade)
    c.line(x0, y0, x1, y1, color)


# --- weapons -------------------------------------------------------------------------------------
def pickaxe():
    c = icon()
    thick(c, 3, 13, 10, 6, P.WOOD_MID, P.WOOD_DARK)
    c.set(3, 13, P.WOOD_DARK)
    # Curved rusty head across the top of the handle.
    for x, y, v in [(5, 3, P.ASH), (6, 3, P.STONE_LIGHT), (7, 3, P.STONE_LIGHT), (8, 4, P.STONE_LIGHT),
                    (9, 5, P.SLATE), (10, 5, P.SLATE), (11, 6, P.SLATE), (11, 7, P.SLATE), (12, 8, P.SLATE),
                    (12, 9, P.BRICK), (13, 10, P.BRICK), (4, 4, P.ASH_LIGHT), (9, 4, P.ASH),
                    (10, 6, P.STONE_COLD), (11, 8, P.BRICK), (8, 5, P.BRICK)]:
        c.set(x, y, v)
    return done(c)


def cleaver():
    c = icon()
    # Bright steel blade, top-left light; dark handle bottom-right.
    c.rect(2, 3, 8, 7, P.ASH_LIGHT)
    c.rect(2, 3, 8, 1, P.ASH_WHITE)
    c.rect(2, 3, 1, 7, P.ASH_WHITE)
    c.rect(3, 8, 7, 2, P.STONE_LIGHT)
    c.line(2, 10, 9, 10, P.ASH)
    c.set(8, 4, P.STONE_COLD)  # hanging hole
    c.rect(10, 4, 1, 4, P.SLATE)  # bolster
    thick(c, 11, 6, 13, 8, P.WOOD_MID, P.WOOD_DARK)
    c.set(13, 9, P.WOOD_DARK)
    c.set(12, 6, P.WOOD_LIGHT)
    return done(c)


def hammer():
    c = icon()
    thick(c, 3, 13, 8, 8, P.WOOD_MID, P.WOOD_DARK)
    # Heavy block head, tilted.
    c.poly([(6, 4), (10, 1), (14, 6), (10, 9)], P.SLATE)
    c.line(6, 4, 10, 1, P.STONE_LIGHT)
    c.line(7, 4, 10, 2, P.ASH)
    c.line(10, 9, 14, 6, P.STONE_COLD)
    c.set(10, 1, P.ASH_LIGHT)
    c.set(9, 5, P.STONE_COLD)
    return done(c)


def axe():
    c = icon()
    thick(c, 2, 14, 10, 4, P.WOOD_MID, P.WOOD_DARK)
    c.set(9, 4, P.WOOD_LIGHT)
    # Wide single blade with a blue-grey edge.
    c.poly([(9, 3), (13, 1), (15, 6), (11, 7)], P.STONE_LIGHT)
    c.line(13, 1, 15, 6, P.HUSH_MAGIC)
    c.line(14, 2, 15, 5, P.ASH_LIGHT)
    c.line(9, 3, 11, 6, P.SLATE)
    c.set(12, 2, P.ASH_LIGHT)
    return done(c)


# --- ingredients ---------------------------------------------------------------------------------
def mushroom():
    c = icon()
    c.rect(6, 8, 4, 6, P.ASH_WHITE)
    c.rect(9, 8, 1, 6, P.ASH_LIGHT)
    c.rect(6, 13, 4, 1, P.ASH)
    c.ellipse(8, 6, 6, 3.6, P.ASH_LIGHT)
    c.ellipse(7, 5, 4, 2.2, P.ASH_WHITE)
    c.line(3, 8, 13, 8, P.ASH)
    for x, y in [(5, 5), (10, 4), (11, 6)]:
        c.set(x, y, P.HUSH_MAGIC)  # faint pale spots
    return done(c)


def ember_coal():
    c = icon()
    c.poly([(3, 9), (6, 4), (11, 3), (14, 8), (12, 13), (5, 13)], P.NIGHT)
    c.poly([(4, 9), (6, 5), (10, 4), (9, 8)], P.STONE_COLD)
    for (x0, y0), (x1, y1) in [((6, 10), (9, 8)), ((9, 8), (12, 10)), ((9, 8), (10, 5))]:
        c.line(x0, y0, x1, y1, P.FIRE_ORANGE)
    c.set(9, 8, P.FIRE_YELLOW)
    c.set(7, 11, P.EMBER_RED)
    c.set(11, 11, P.EMBER_RED)
    c.set(6, 5, P.SLATE)
    return done(c)


def bat_wing():
    c = icon()
    c.poly([(2, 4), (13, 2), (14, 4), (12, 9), (10, 7), (8, 11), (6, 8), (3, 10)], P.SLATE)
    c.line(2, 4, 13, 2, P.ASH)
    for x0, y0, x1, y1 in [(4, 4, 3, 9), (7, 4, 7, 10), (10, 3, 11, 8)]:
        c.line(x0, y0, x1, y1, P.STONE_COLD)
    c.set(13, 2, P.ASH_LIGHT)
    c.set(5, 6, P.HUSH_MAGIC)
    return done(c)


def glow_moss():
    c = icon()
    c.ellipse(8, 10, 6, 3.5, P.CLOTH_MOSS)
    c.ellipse(7, 9, 4.5, 2.5, P.HEAL)
    c.ellipse(6, 8, 2.5, 1.5, P.GLOW_MOSS)
    for x, y in [(4, 6), (8, 5), (11, 7), (12, 10)]:
        c.set(x, y, P.GLOW_MOSS)
    c.line(3, 12, 13, 12, P.MOSS_STONE)
    return done(c)


def ash_wood():
    c = icon()
    for y, x in ((9, 2), (4, 4)):
        c.rect(x, y, 10, 4, P.ASH)
        c.rect(x, y, 10, 1, P.ASH_LIGHT)
        c.rect(x, y + 3, 10, 1, P.SLATE)
        c.line(x + 3, y + 1, x + 6, y + 1, P.STONE_LIGHT)
        # Pale cut end with a ring.
        c.ellipse(x + 10, y + 2, 1.6, 2.2, P.WOOD_LIGHT)
        c.set(x + 10, y + 2, P.WOOD_MID)
    return done(c)


def night_berry():
    c = icon()
    c.poly([(8, 2), (13, 3), (10, 6)], P.CLOTH_MOSS)
    c.line(9, 3, 12, 3, P.HEAL)
    c.line(8, 3, 8, 6, P.WOOD_DARK)
    for cx, cy in ((6, 9), (10, 9), (8, 12)):
        c.ellipse(cx, cy, 2.6, 2.6, P.CLOTH_BLUE)
        c.set(cx - 1, cy - 1, P.HUSH_MAGIC)
        c.set(cx + 1, cy + 1, P.NIGHT)
    return done(c)


# --- skills (ASSET-116) --------------------------------------------------------------------------
def ash_step():
    c = icon()
    # Two ash footprints dashing to the right, with speed streaks behind them.
    for cx, cy in ((10, 5), (12, 11)):
        c.ellipse(cx, cy, 2.2, 1.6, P.ASH_LIGHT)
        c.set(cx - 1, cy - 1, P.ASH_WHITE)
        c.set(cx + 2, cy, P.ASH)
        c.set(cx - 3, cy + 1, P.ASH)  # heel
    for y, x0, x1 in ((4, 1, 6), (7, 3, 7), (10, 1, 8), (13, 4, 8)):
        c.line(x0, y, x1, y, P.ASH if y % 2 else P.SLATE)
    return done(c)


def chain_hook():
    c = icon()
    for i in range(4):
        x, y = 2 + i * 2, 13 - i * 2
        c.frame(x, y, 2, 2, P.STONE_LIGHT if i % 2 else P.SLATE)
    c.line(10, 5, 12, 3, P.METAL)
    c.line(12, 3, 14, 4, P.METAL)
    c.line(14, 4, 14, 7, P.ASH_LIGHT)
    c.set(13, 7, P.ASH_LIGHT)
    return done(c)


def coal_bridge():
    c = icon()
    for i in range(4):
        x = 1 + i * 4 - (1 if i == 3 else 0)
        c.rect(x, 7 - (1 if i in (1, 2) else 0), 3, 3, P.NIGHT)
        c.set(x + 1, 7 - (1 if i in (1, 2) else 0), P.FIRE_ORANGE)
        c.set(x + 1, 8 - (1 if i in (1, 2) else 0), P.EMBER_RED)
    c.line(1, 12, 14, 12, P.STONE_COLD)
    c.line(1, 13, 14, 13, P.ASH_BLACK)
    return done(c)


def fire_parry():
    c = icon()
    c.poly([(3, 3), (12, 3), (12, 9), (7, 14), (3, 9)], P.SLATE)
    c.poly([(4, 4), (11, 4), (11, 9), (7, 13), (4, 9)], P.STONE_LIGHT)
    c.line(4, 4, 4, 9, P.ASH_LIGHT)
    for x, y, v in [(7, 6, P.FIRE_ORANGE), (8, 7, P.FIRE_YELLOW), (7, 8, P.FIRE_ORANGE), (8, 9, P.FIRE_CORE),
                    (6, 9, P.FIRE_ORANGE), (9, 8, P.EMBER_RED), (8, 5, P.FIRE_ORANGE), (13, 2, P.FIRE_YELLOW),
                    (14, 4, P.FIRE_ORANGE), (2, 2, P.FIRE_YELLOW)]:
        c.set(x, y, v)
    return done(c)


def coal_blast():
    c = icon()
    for x0, y0, x1, y1 in [(8, 8, 2, 2), (8, 8, 14, 2), (8, 8, 2, 14), (8, 8, 14, 14), (8, 8, 8, 1), (8, 8, 1, 8), (8, 8, 15, 8), (8, 8, 8, 15)]:
        c.line(x0, y0, x1, y1, P.FIRE_ORANGE)
    c.ellipse(8, 8, 3.5, 3.5, P.FIRE_YELLOW)
    c.ellipse(8, 8, 2, 2, P.FIRE_CORE)
    for x, y in [(2, 2), (14, 2), (2, 14), (14, 14)]:
        c.set(x, y, P.NIGHT)
    return done(c)


def ember_mark():
    c = icon()
    c.ellipse(8, 8, 6, 6, P.EMBER_RED)
    c.ellipse(8, 8, 4.5, 4.5, P.NIGHT)
    for x0, y0, x1, y1 in [(5, 5, 11, 11), (11, 5, 5, 11)]:
        c.line(x0, y0, x1, y1, P.FIRE_ORANGE)
    c.set(8, 8, P.FIRE_YELLOW)
    c.set(4, 4, P.FIRE_ORANGE)
    return done(c)


def fire_ring():
    c = icon()
    c.ellipse(8, 8, 7, 6, P.FIRE_ORANGE)
    c.ellipse(8, 8, 5, 4, None)
    for x, y, v in [(3, 3, P.FIRE_YELLOW), (8, 1, P.FIRE_YELLOW), (13, 3, P.FIRE_YELLOW), (2, 8, P.EMBER_RED),
                    (14, 8, P.EMBER_RED), (8, 15, P.EMBER_RED), (5, 2, P.FIRE_CORE), (11, 2, P.FIRE_CORE)]:
        c.set(x, y, v)
    c.ellipse(8, 8, 1.5, 1.5, P.ASH)
    return done(c)


def fire_eye():
    c = icon()
    c.ellipse(8, 8, 7, 3.5, P.ASH_WHITE)
    c.line(1, 8, 15, 8, P.ASH_LIGHT)
    c.ellipse(8, 8, 3, 3, P.FIRE_ORANGE)
    c.ellipse(8, 8, 1.5, 1.5, P.FIRE_YELLOW)
    c.set(8, 8, P.ASH_BLACK)
    c.set(7, 7, P.FIRE_CORE)
    c.line(3, 4, 6, 3, P.FIRE_ORANGE)
    c.line(10, 3, 13, 4, P.FIRE_ORANGE)
    return done(c)


def root_torch():
    c = icon()
    c.line(7, 6, 7, 13, P.WOOD_MID)
    c.line(8, 6, 8, 13, P.WOOD_DARK)
    for x0, y0, x1, y1 in [(7, 13, 3, 14), (8, 13, 12, 14), (7, 12, 4, 11)]:
        c.line(x0, y0, x1, y1, P.WOOD_DARK)
    c.ellipse(7.5, 4, 2.6, 3, P.FIRE_ORANGE)
    c.ellipse(7.5, 4.5, 1.5, 1.8, P.FIRE_YELLOW)
    c.set(7, 1, P.FIRE_YELLOW)
    c.set(7, 5, P.FIRE_CORE)
    return done(c)


def warm_spread():
    c = icon()
    c.ellipse(8, 9, 7, 5, P.FIRE_ORANGE)
    c.ellipse(8, 9, 5.5, 3.6, None)
    c.ellipse(8, 9, 3, 2, P.FIRE_YELLOW)
    c.set(8, 9, P.FIRE_CORE)
    for x, y in [(5, 3), (9, 2), (12, 4)]:
        c.set(x, y, P.FIRE_YELLOW)
        c.set(x, y + 1, P.FIRE_ORANGE)
    return done(c)


# --- Weapon specials (A10, the RMB slot) ----------------------------------------------------------
def armor_break():
    """Pickaxe: the point comes down and a cold plate splits."""
    c = icon()
    for y, (x0, x1) in enumerate([(3, 12), (3, 12), (4, 11), (4, 11), (5, 10), (6, 9)]):
        c.line(x0, 9 + y, x1, 9 + y, P.SLATE if y else P.ASH)
    c.line(8, 8, 7, 11, P.FIRE_CORE)
    c.line(7, 11, 9, 14, P.FIRE_YELLOW)
    c.line(12, 1, 8, 6, P.WOOD_MID)
    c.line(4, 2, 8, 7, P.ASH_LIGHT)
    c.line(5, 1, 9, 6, P.ASH_WHITE)
    c.set(8, 8, P.ASH_WHITE)
    for x, y in [(2, 7), (14, 8), (4, 6), (12, 6)]:
        c.set(x, y, P.FIRE_ORANGE)
    return done(c)


def knife_throw():
    """Cleaver: the blade flying up to the right, speed lines behind it."""
    c = icon()
    c.poly([(7, 5), (11, 1), (15, 5), (10, 10)], P.ASH_LIGHT)
    c.line(11, 1, 15, 5, P.ASH_WHITE)
    c.line(7, 5, 10, 9, P.SLATE)
    c.line(5, 11, 7, 9, P.WOOD_LIGHT)
    c.line(5, 12, 8, 9, P.WOOD_MID)
    for x, y, n in [(1, 8, 3), (0, 11, 3), (4, 15, 2)]:
        c.line(x, y, x + n, y - n, P.ASH)
    return done(c)


def ground_slam():
    """Hammer: the head on the ground, the shock running out both ways."""
    c = icon()
    c.line(8, 0, 8, 5, P.WOOD_MID)
    c.line(9, 0, 9, 5, P.WOOD_DARK)
    c.rect(4, 5, 9, 5, P.ASH)
    c.rect(4, 5, 9, 1, P.ASH_WHITE)
    c.rect(4, 9, 9, 1, P.SLATE)
    c.line(0, 13, 15, 13, P.EMBER_RED)
    c.line(3, 12, 12, 12, P.FIRE_ORANGE)
    c.line(6, 11, 10, 11, P.FIRE_YELLOW)
    for x, y in [(1, 10), (2, 8), (14, 10), (13, 8)]:
        c.set(x, y, P.FIRE_ORANGE)
    c.line(5, 13, 3, 15, P.FIRE_YELLOW)
    c.line(10, 13, 12, 15, P.FIRE_YELLOW)
    return done(c)


def axe_spin():
    """Axe: the blade at the head of a full turn."""
    c = icon()
    for i in range(40):
        a = math.radians(-20 + i * 7.4)
        c.set(round(7.5 + math.cos(a) * 6.5), round(8 + math.sin(a) * 6.5), P.ASH_WHITE if i > 28 else P.ASH if i > 14 else P.SLATE)
        if i > 20:
            c.set(round(7.5 + math.cos(a) * 5.5), round(8 + math.sin(a) * 5.5), P.ASH_LIGHT)
    c.line(5, 11, 11, 5, P.WOOD_MID)
    c.line(5, 12, 11, 6, P.WOOD_DARK)
    c.poly([(9, 2), (13, 2), (14, 7), (11, 6)], P.ASH_LIGHT)
    c.line(13, 2, 14, 7, P.ASH_WHITE)
    c.set(11, 5, P.FIRE_ORANGE)
    return done(c)


SPECIALS = {"armor_break": armor_break, "knife_throw": knife_throw, "ground_slam": ground_slam, "axe_spin": axe_spin}
SKILLS = {
    "ash_step": ash_step, "chain_hook": chain_hook, "coal_bridge": coal_bridge, "fire_parry": fire_parry,
    "coal_blast": coal_blast, "ember_mark": ember_mark, "fire_ring": fire_ring, "fire_eye": fire_eye,
    "root_torch": root_torch, "warm_spread": warm_spread,
}
ITEMS = {
    "rusty_pickaxe": pickaxe, "kitchen_cleaver": cleaver, "smith_hammer": hammer, "woodcutter_axe": axe,
    "cave_mushroom": mushroom, "ember_coal": ember_coal, "bat_wing": bat_wing, "glow_moss": glow_moss,
    "ash_wood": ash_wood, "night_berry": night_berry,
}


# --- HUD ------------------------------------------------------------------------------------------
def heart(fill, light, shade):
    c = Canvas(8, 8)
    rows = [
        ".##..##.",
        "#LL##FF#",
        "#LFFFFF#",
        "#FFFFFS#",
        ".#FFFS#.",
        "..#FS#..",
        "...##...",
        "........",
    ]
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            c.set(x, y, {"#": P.ASH_BLACK, "L": light, "F": fill, "S": shade}.get(ch))
    return c


def warmth_bar(full):
    c = Canvas(100, 4)
    for x in range(100):
        if full:
            top, mid, low = P.FIRE_YELLOW, P.FIRE_ORANGE, P.EMBER_RED
        else:
            top, mid, low = P.WOOD_DARK, P.WARM_SHADOW, P.WARM_SHADOW
        c.set(x, 0, top)
        c.set(x, 1, mid)
        c.set(x, 2, mid)
        c.set(x, 3, low)
        if full and x % 7 == 3:
            c.set(x, 1, P.FIRE_CORE)  # ember sparkle along the bar
    for mark in (25, 50, 75):
        for y in range(4):
            c.set(mark, y, P.ASH_BLACK)
    return c


def main():
    force = "--force" in sys.argv
    files = []
    items = PxlFile("ASSET-020 ASSET-021 ASSET-022 ASSET-108 ASSET-050 ASSET-052 ASSET-053 ASSET-054 ASSET-104 ASSET-105 itm_icons",
                    "image", "the-last-hearth/assets/items/itm_{name}.png", (16, 16))
    for name, fn in ITEMS.items():
        items.add(name, fn())
    files.append(("itm_icons.pxl", items))
    skills = PxlFile("ASSET-116 ui_skill_icons", "image", "the-last-hearth/assets/ui/skills/ui_skill_{name}.png", (16, 16))
    for name, fn in SKILLS.items():
        skills.add(name, fn())
    files.append(("ui_skill_icons.pxl", skills))
    specials = PxlFile("ASSET-152 ui_special_icons", "image", "the-last-hearth/assets/ui/skills/ui_special_{name}.png", (16, 16))
    for name, fn in SPECIALS.items():
        specials.add(name, fn())
    files.append(("ui_special_icons.pxl", specials))
    hearts = PxlFile("ASSET-061 ui_heart", "image", "the-last-hearth/assets/ui/hud/ui_heart_{name}.png", (8, 8))
    hearts.add("full", heart(P.DANGER, P.SKIN_LIGHT, P.WINE))
    hearts.add("empty", heart(P.NIGHT, P.STONE_COLD, P.SHADOW_PURPLE))
    hearts.add("buff", heart(P.FIRE_YELLOW, P.FIRE_CORE, P.FIRE_ORANGE))
    hearts.add("buff_empty", heart(P.WARM_SHADOW, P.WOOD_DARK, P.WARM_SHADOW))
    files.append(("ui_heart.pxl", hearts))
    bar = PxlFile("ASSET-118 ui_warmth_bar", "image", "the-last-hearth/assets/ui/hud/ui_warmth_bar_{name}.png", (100, 4))
    bar.add("empty", warmth_bar(False))
    bar.add("full", warmth_bar(True))
    files.append(("ui_warmth_bar.pxl", bar))
    for file, pxl in files:
        path = os.path.join(SRC, file)
        if os.path.exists(path) and not force:
            print(f"{path} exists (hand edits?); use --force to overwrite")
            continue
        pxl.save(path, f"{pxl.asset} (Lô Art Thử Nghiệm). Grid characters: tools/pixel_art/palette.py.")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
