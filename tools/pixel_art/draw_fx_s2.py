#!/usr/bin/env python3
"""Phong cách v2 S2 (A8): bootstraps the last demo effects and small props still on placeholders.

- vfx_hearth_flame: the Hearth Flame in the tavern fireplace, 16x24, 6 frames looping ("idle -"),
  drawn at the placeholder's size so HearthFlame's level scale, flicker and light still apply;
- vfx_thrown_rock: the Hollow Thrower's rock, 8x8 (cold stone with a chipped lit edge);
- env_mine_ladder: the ladder between Mine floors, 16x32 (old timber, cold rungs).
Fire keeps the warm core / orange body / red tips order (ART_BIBLE 10.11). Running this again
OVERWRITES hand edits (use --force).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel")

TONGUES = [(4, 3), (11, 5), (6, 8), (10, 2), (5, 6), (12, 7)]


def flame(frame):
    """Body from wavy left/right edges (independent waves that travel up), three tips that take
    turns being tallest, two loose tongues breaking off."""
    c = Canvas(16, 24)
    phase = frame * math.tau / 6.0
    tips = [(5, 9), (8, 3), (11, 8)]
    tall = frame % 3
    for y in range(2, 22):
        t = (y - 2) / 19.0
        half = 1.2 + 5.6 * t ** 0.7
        left = 8 - half + math.sin(y * 0.8 - phase) * (1.3 - t)
        right = 8 + half + math.sin(y * 0.7 - phase + 2.0) * (1.3 - t)
        for x in range(int(round(left)), int(round(right))):
            edge = min(x - left, right - 1 - x)
            if t > 0.6 and edge >= 2.5:
                colour = P.FIRE_CORE
            elif t > 0.35 and edge >= 1.5:
                colour = P.FIRE_YELLOW
            elif y < 8:
                colour = P.EMBER_RED if edge < 1 else P.FIRE_ORANGE
            else:
                colour = P.FIRE_ORANGE
            c.set(x, y, colour)
    for i, (tx, top) in enumerate(tips):
        top = top - (3 if i == tall else 0) + (1 if i == (tall + 1) % 3 else 0)
        dx = int(round(math.sin(phase + i * 2.1)))
        for y in range(max(top, 0), 10):
            c.set(tx + dx, y, P.FIRE_ORANGE if y > top + 1 else P.EMBER_RED)
    for i in range(2):
        tx, ty = TONGUES[(frame + i * 3) % len(TONGUES)]
        c.set(tx, ty - 2, P.FIRE_ORANGE)
        c.set(tx, ty - 1, P.EMBER_RED)
    # Logs at the base, lit from the fire.
    c.rect(2, 21, 12, 2, P.WOOD_DARK)
    c.rect(3, 21, 10, 1, P.WOOD_MID)
    c.rect(1, 23, 14, 1, P.WARM_SHADOW)
    c.set(5 + frame % 3, 22, P.FIRE_ORANGE)
    c.set(10 - frame % 2, 22, P.EMBER_RED)
    return c


def thrown_rock():
    c = Canvas(8, 8)
    c.poly([(1, 3), (3, 1), (6, 1), (7, 4), (5, 7), (2, 6)], P.STONE_COLD)
    c.poly([(2, 3), (3, 2), (5, 2), (4, 4)], P.SLATE)
    c.set(3, 2, P.STONE_LIGHT)
    c.set(5, 5, P.NIGHT)
    c.outline(P.NIGHT)
    return c


def mine_ladder():
    c = Canvas(16, 32)
    for x in (2, 12):                                 # rails
        c.rect(x, 0, 2, 32, P.CLOTH_MOSS)
        c.rect(x, 0, 1, 32, P.ASH)
    for y in range(3, 31, 5):                         # rungs, one cracked
        c.rect(4, y, 8, 2, P.CLOTH_MOSS)
        c.rect(4, y, 8, 1, P.ASH)
        c.set(3, y, P.METAL)
        c.set(12, y, P.METAL)
    c.set(8, 18, P.SHADOW_PURPLE)
    c.set(9, 19, P.SHADOW_PURPLE)
    c.rect(2, 31, 12, 1, P.SHADOW_PURPLE)
    c.outline(P.SHADOW_PURPLE)
    return c


def main():
    force = "--force" in sys.argv
    files = []
    fl = PxlFile("S2-A8 vfx_hearth_flame", "sheet", "the-last-hearth/assets/effects/vfx_hearth_flame", (16, 24))
    fl.fps = ["idle=10"]
    for f in range(6):
        fl.add(f"idle - {f}", flame(f))
    files.append(("effects/vfx_hearth_flame.pxl", fl))
    rock = PxlFile("S2-A8 vfx_thrown_rock", "image", "the-last-hearth/assets/effects/vfx_{name}.png", (8, 8))
    rock.add("thrown_rock", thrown_rock())
    files.append(("effects/vfx_thrown_rock.pxl", rock))
    ladder = PxlFile("S2-A8 env_mine_ladder", "image", "the-last-hearth/assets/environments/mine/env_{name}.png", (16, 32))
    ladder.add("mine_ladder", mine_ladder())
    files.append(("props/env_mine_ladder.pxl", ladder))
    for rel, pxl in files:
        path = os.path.join(SRC, rel)
        if os.path.exists(path) and not force:
            print(f"skip {path} (exists; --force overwrites hand edits)")
            continue
        pxl.save(path, f"Phong cách v2 S2 (A8) {pxl.asset.split()[-1]}. Grid characters: tools/pixel_art/palette.py.")
        print(path)


if __name__ == "__main__":
    main()
