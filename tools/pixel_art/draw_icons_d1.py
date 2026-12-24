#!/usr/bin/env python3
"""Lô D1: icons of the six new Tàn Lửa skills (ASSET-155), 16x16, same rules as draw_icons.py.
Writes source_art/pixel/ui/ui_skill_icons_d1.pxl (--force overwrites hand edits)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "ui", "ui_skill_icons_d1.pxl")


def done(c):
    c.outline(P.ASH_BLACK)
    return c


def calling():
    c = Canvas(16, 16)                                  # a mouth-side profile and three waves
    c.ellipse(4, 6, 3, 3.6, P.SKIN_LIGHT)
    c.rect(2, 10, 4, 4, P.DANGER)                      # the red scarf
    c.rect(1, 2, 5, 2, P.WOOD_DARK)
    c.set(5, 6, P.ASH_BLACK)
    c.set(7, 8, P.WINE)
    for r, tone in ((3, P.FIRE_CORE), (5, P.FIRE_YELLOW), (7, P.FIRE_ORANGE)):
        x = 7 + r
        c.line(x, 8 - r // 2 - 1, x, 8 + r // 2 + 1, tone)
        c.set(x - 1, 8 - r // 2 - 2, tone)
        c.set(x - 1, 8 + r // 2 + 2, tone)
    return done(c)


def coal_leap():
    c = Canvas(16, 16)                                  # a boot coming down on a burst
    c.rect(6, 1, 4, 6, P.WOOD_MID)
    c.rect(6, 6, 7, 3, P.WOOD_DARK)
    c.rect(6, 1, 1, 6, P.WOOD_LIGHT)
    for x0, y0, x1, y1 in ((2, 9, 4, 12), (14, 9, 12, 12), (8, 11, 8, 14), (5, 12, 4, 14), (11, 12, 12, 14)):
        c.line(x0, y0, x1, y1, P.FIRE_ORANGE)
    c.rect(4, 13, 9, 2, P.EMBER_RED)
    c.rect(6, 12, 5, 2, P.FIRE_YELLOW)
    c.set(8, 11, P.FIRE_CORE)
    return done(c)


def ash_pull():
    c = Canvas(16, 16)                                  # a spiral closing on a dark knot
    pts = [(14, 7), (13, 11), (9, 14), (4, 13), (1, 9), (2, 4), (6, 2), (10, 3), (12, 6), (11, 9), (8, 11), (5, 9), (5, 6), (8, 5)]
    for i in range(len(pts) - 1):
        c.line(*pts[i], *pts[i + 1], P.ASH_WHITE if i < 4 else (P.ASH_LIGHT if i < 9 else P.ASH))
    c.rect(7, 7, 3, 2, P.HOLLOW_GLOW_DEEP)
    c.set(8, 7, P.HOLLOW_GLOW)
    return done(c)


def memory_shade():
    c = Canvas(16, 16)                                  # her shape twice: ash behind, herself in front
    for x, body, head in ((8, P.HOLLOW_MID, P.HOLLOW_LIGHT), (3, P.WOOD_MID, P.SKIN_LIGHT)):
        c.ellipse(x + 2, 4, 2, 2.2, head)
        c.rect(x, 7, 5, 6, body)
        c.rect(x, 13, 2, 2, body)
        c.rect(x + 3, 13, 2, 2, body)
    c.rect(3, 6, 5, 2, P.DANGER)
    c.rect(9, 7, 4, 1, P.HOLLOW_GLOW)
    c.set(12, 4, P.HOLLOW_GLOW)
    return done(c)


def fire_chain():
    c = Canvas(16, 16)                                  # two rings and burning links between
    for x, y in ((3, 12), (12, 3)):
        c.ellipse(x, y, 2.6, 2.6, P.STONE_LIGHT)
        c.set(x, y, None)
        c.set(x + 1, y, None)
    for i in range(4):
        c.rect(5 + i * 2, 9 - i * 2, 2, 2, P.FIRE_YELLOW if i % 2 else P.FIRE_ORANGE)
    for x, y in ((5, 6), (8, 3), (10, 9)):
        c.line(x, y, x, y + 1, P.EMBER_RED)
    return done(c)


def orbit_lantern():
    c = Canvas(16, 16)                                  # three lamps on a ring
    for a in ((2, 9), (4, 13), (8, 14), (12, 13), (14, 9), (13, 5), (3, 5)):
        c.set(*a, P.FIRE_ORANGE)
    for x, y in ((6, 1), (0, 8), (11, 8)):
        c.rect(x, y, 5, 6, P.WOOD_DARK)
        c.rect(x + 1, y + 1, 3, 4, P.FIRE_YELLOW)
        c.rect(x + 2, y + 2, 1, 2, P.FIRE_CORE)
    return done(c)


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(f"{OUT} exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-155 ui_skill_icons_d1", "image", "the-last-hearth/assets/ui/skills/ui_skill_{name}.png", (16, 16))
    for fn in (calling, coal_leap, ash_pull, memory_shade, fire_chain, orbit_lantern):
        pxl.add(fn.__name__, fn())
    pxl.save(OUT, "D1 skill icons (draw_icons_d1.py).")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
