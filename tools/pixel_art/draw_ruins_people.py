#!/usr/bin/env python3
"""Lô D3: the new creatures of the Vael Ruins, Phong cách v2.

- hollow_watchman (48x48): a street watchman under a wide hat, a long pole with a hooked lantern over
  one shoulder, a hand bell at the belt that he lifts to call the street.
- living_pages (48x48): a flock of torn leaves. No body: a cloud, a ring of edges, a bird.
- baker_dorrin (64x64): broad as his oven, flour to the elbows, a long oven peel full of coals.
- baker_maeve (64x64): small and quick, a kerchief, an apron held up full of flour.
- blind_librarian (80x80): very tall, a cloth over her eyes, keys and cards hanging in chains, a
  reading pole; the shelf she guards has grown over her back.
Writes source_art/pixel/enemies/enm_<id>_v2.pxl (--force overwrites hand edits).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as pal  # noqa: E402
from canvas import Canvas  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402
from draw_ruins_enemies_v2 import hem, write_all  # noqa: E402
from draw_ruins_minibosses import thick, flame  # noqa: E402

GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID


def eyes(c, hx, hy, d, wide=2):
    for ex in ((-wide, wide) if d == "down" else (1, 1 + wide)):
        c.set(hx + ex, hy, GLOW)


# ---------------------------------------------------------------------------------- watchman
def pole_lantern(c, x, y, lit, phase):
    c.line(x, y - 4, x, y, pal.METAL)
    c.rect(x - 3, y, 7, 1, pal.STONE_LIGHT)
    c.rect(x - 3, y + 1, 7, 7, pal.STONE_COLD)
    c.rect(x - 2, y + 2, 5, 5, pal.FIRE_ORANGE if lit else pal.WARM_SHADOW)
    c.rect(x - 1, y + 3 - phase % 2, 3, 3 + phase % 2, pal.FIRE_YELLOW if lit else pal.EMBER_RED)
    if lit:
        c.set(x, y + 4, pal.FIRE_CORE)
    c.rect(x - 3, y + 8, 7, 1, pal.STONE_LIGHT)


def hand_bell(c, x, y, swing=0):
    c.rect(x - 1 + swing, y - 4, 2, 3, pal.WOOD_LIGHT)
    c.poly([(x - 2 + swing, y - 1), (x + 2 + swing, y - 1), (x + 4 + swing * 2, y + 5), (x - 4 + swing * 2, y + 5)], pal.GOLD)
    c.rect(x - 4 + swing * 2, y + 5, 9, 1, pal.WOOD_LIGHT)
    c.set(x - swing * 2, y + 7, pal.METAL)


def watchman(d, *, bob=0, sway=0, legs=(0, 0), pose="walk", phase=0, flash=False, dim=False):
    c = Canvas(48, 48)
    foot, cx, top = 45, 24 + sway, 11 + bob
    f = 2 if d == "side" else 0
    for k, lx in enumerate((cx - 5, cx + 2) if d != "side" else (cx - 4, cx + 1)):
        c.rect(lx, top + 26, 4, foot - top - 26 - legs[k], BODY_D)
        c.rect(lx - (0 if d != "side" else 0), foot - 4 - legs[k], 5, 5, pal.WARM_SHADOW)
    # greatcoat, double-breasted, a wine band on the sleeve (the watch)
    c.poly([(cx - 7 + f, top + 9), (cx + 6 + f, top + 9), (cx + 8, top + 31), (cx - 8, top + 31)], pal.SLATE)
    c.poly([(cx - 7 + f, top + 9), (cx - 4 + f, top + 9), (cx - 5, top + 31), (cx - 8, top + 31)], pal.STONE_COLD)
    if d != "up":
        for y in range(top + 12, top + 24, 4):
            c.set(cx - 1 + f, y, pal.GOLD)
            c.set(cx + 3 + f, y, pal.GOLD)
        c.line(cx + 4 + f, top + 17, cx + 2 + f, top + 23, GLOW_D)
        c.set(cx + 3 + f, top + 20, GLOW)
    c.rect(cx - 8 + f // 2, top + 22, 16, 2, pal.WOOD_DARK)
    hem(c, cx - 8, cx + 9, top + 31, phase)
    c.ellipse(cx + f, top + 10, 8, 3, pal.STONE_LIGHT)     # cape collar
    hx, hy = cx + (3 if d == "side" else 0), top + 2
    if d != "up":
        c.ellipse(hx, hy + 3, 4, 4, BODY)
        c.ellipse(hx + (1 if d == "side" else 0), hy + 4, 3, 3, pal.ASH_BLACK)
        eyes(c, hx, hy + 3, d)
        c.rect(hx - 4, hy + 6, 9, 2, pal.WINE)
    else:
        c.ellipse(hx, hy + 3, 4, 4, BODY_D)
    c.rect(hx - 9, hy, 19, 2, pal.STONE_COLD)               # wide hat, one side pinned up
    c.rect(hx - 9, hy, 19, 1, pal.ASH)
    c.rect(hx - 4, hy - 5, 9, 5, pal.SLATE)
    c.rect(hx - 4, hy - 2, 9, 1, pal.WINE)
    c.rect(hx + (6 if d != "side" else -9), hy - 3, 3, 4, pal.STONE_COLD)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 3, pal.STONE_COLD, pal.STONE_LIGHT), c.rect(x1 - 1, y1 - 1, 3, 3, BODY))  # noqa: E731
    sh, sl = (cx + 6 + f, top + 11), (cx - 7 + f, top + 11)
    pole = lambda x0, y0, x1, y1: thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)  # noqa: E731
    if pose == "walk":
        x = cx + 12
        pole(x, foot, x, 6)
        c.line(x, 6, x + 4, 4, pal.METAL)
        pole_lantern(c, x + 4, 8 + phase % 2, True, phase)
        arm(*sh, x, top + 17)
        if d != "side":
            arm(*sl, cx - 9, top + 20)
            hand_bell(c, cx - 9, top + 25)
    elif pose == "raise":
        pole(cx + 12, top + 22, cx - 10, 3)
        pole_lantern(c, cx + 13, top + 24, True, phase)
        arm(*sh, cx + 8, top + 17)
        arm(cx + f, top + 11, cx - 3, top + 9)
    elif pose == "swing":
        y = top + (22 if d != "up" else 10)
        for k in range(9):
            a = math.pi * (0.05 + 0.88 * k / 8.0)
            c.set(round(cx + math.cos(a) * 21), round(y + math.sin(a) * (9 if d != "up" else -7)), GLOW if k > 3 else GLOW_D)
        pole(cx - 8, y - 5, cx + 21, y + 1)
        arm(*sh, cx + 9, y - 1)
        arm(cx + f - 2, top + 11, cx, y - 3)
        pole_lantern(c, cx - 9, y - 2, True, phase)
    elif pose == "bell":
        pole(cx + 12, foot, cx + 12, 10)
        pole_lantern(c, cx + 16, 14, True, phase)
        arm(*sh, cx + 11, top + 20)
        arm(cx + f - 4, top + 11, cx - 9, top - 1)
        s = (-2, 2)[phase % 2]
        hand_bell(c, cx - 10, top - 7, s)
        for r in (8, 11):
            c.set(cx - 10 + (r if s > 0 else -r), top - 3, pal.FIRE_YELLOW)
            c.set(cx - 10 + (r if s > 0 else -r), top, pal.FIRE_YELLOW)
    elif pose == "limp":
        pole(cx - 8, foot, cx + 18, foot - 12)
        pole_lantern(c, cx + 18, foot - 12, False, phase)
        arm(*sh, cx + 9 + f, top + 24)
        if d != "side":
            arm(*sl, cx - 9, top + 24)
    return base.finish(c, 48, 9, flash, dim, foot=foot)


def watchman_anims():
    f, out = watchman, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i, dim=i % 2 == 1) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, legs=l, bob=b, sway=s, phase=i) for i, (l, b, s) in enumerate((((0, 3), 0, 1), ((0, 1), 1, 0), ((0, 0), 0, 0), ((3, 0), 0, -1), ((1, 0), 1, 0), ((0, 0), 0, 0)))]
        out[("windup", d)] = [f(d, pose="raise"), f(d, bob=1, sway=-1, pose="raise", phase=1, flash=True), f(d, bob=1, sway=-1, pose="raise", phase=2, flash=True)]
        out[("attack", d)] = [f(d, sway=1, pose="swing", flash=True), f(d, bob=1, sway=2, pose="swing", phase=1), f(d, bob=1, pose="walk")]
        out[("bell", d)] = [f(d, pose="bell", phase=i, flash=i % 2 == 0) for i in range(4)]
        out[("hurt", d)] = [f(d, sway=-2, bob=1, pose="limp", flash=True), f(d, sway=-1, pose="limp", phase=1)]
        out[("stunned", d)] = [f(d, bob=3, pose="limp", dim=True), f(d, bob=3, sway=1, pose="limp", phase=1)]
    out[("death", "-")] = base.crumble_death(f("side", pose="limp", flash=True), foot := 45, 12)
    return out


# ------------------------------------------------------------------------------------- pages
def leaf(c, x, y, wide, tilt=0, back=False):
    """One sheet seen turning: `wide` 1..7 px, written lines in blue ink, a glow along one edge."""
    x, y = round(x), round(y)
    h = 8
    page, edge = (pal.ASH, pal.SLATE) if back else (pal.ASH_WHITE, pal.ASH_LIGHT)
    for r in range(h):
        off = round(tilt * (r - h / 2) / h)
        c.rect(x - wide // 2 + off, y - h // 2 + r, max(wide, 1), 1, page if r < h - 1 else edge)
        if not back and wide >= 4 and r in (2, 4) :
            c.rect(x - wide // 2 + off + 1, y - h // 2 + r, wide - 2, 1, pal.CLOTH_BLUE)
        if r == 1 and wide >= 3:
            c.set(x + wide // 2 + off, y - h // 2 + r, GLOW)


def flock(kind, i, *, flash=False, ang=0.0, foot=45):
    c = Canvas(48, 48)
    n = 12
    items = []
    for k in range(n):
        a = i * 0.55 + math.tau * k / n
        if kind == "cloud":
            r = 9 + (k * 7 % 6)
            x, y = 24 + math.cos(a) * r, 24 + math.sin(a * 1.0) * 7 + (k * 5 % 9) - 4
        elif kind == "ring":
            x, y = 24 + math.cos(a * 1.0 + i * 0.6) * 18, 30 + math.sin(a + i * 0.6) * 9
        elif kind == "scatter":
            r = 12 + i * 4
            x, y = 24 + math.cos(a) * r, 24 + math.sin(a) * r * 0.8
        elif kind == "bird":
            wing = k - n / 2 + 0.5
            flap = (0.5, 1.0, 0.7, 0.2)[i % 4]
            along, across = -abs(wing) * 1.9 + 9, wing * 3.2 * (0.55 + 0.45 * flap)
            if ang == "side":
                x, y = 24 + along, 25 + across
            elif ang == "down":
                x, y = 24 + across, 26 + along
            else:
                x, y = 24 + across, 24 - along
        items.append((y, x, a, k))
    for y, x, a, k in sorted(items):
        wide = max(1, round(2 + 5 * abs(math.cos(a * 1.5 + k))))
        leaf(c, x, y, wide if kind != "bird" else 5, tilt=round(3 * math.sin(a + k)), back=math.sin(a * 1.5 + k) < -0.55)
    if kind != "scatter":                                  # what is left of a face in the middle
        c.set(22, 24, GLOW)
        c.set(26, 24, GLOW)
    return base.finish(c, 48, 9 if kind != "scatter" else 5, flash, False, foot=foot)


def pages_anims():
    out = {("idle", "-"): [flock("cloud", i) for i in range(6)], ("walk", "-"): [flock("cloud", i * 1.2) for i in range(6)]}
    out[("windup", "-")] = [flock("cloud", i * 2, flash=i % 2 == 0) for i in range(4)]
    out[("ring", "-")] = [flock("ring", i, flash=i % 2 == 0) for i in range(6)]
    out[("attack", "-")] = [flock("cloud", 8 + i * 2, flash=i == 1) for i in range(3)]
    for d in ("down", "up", "side"):
        out[("bird", d)] = [flock("bird", i, ang=d, flash=i == 1) for i in range(4)]
    out[("scatter", "-")] = [flock("scatter", i) for i in range(4)]
    out[("hurt", "-")] = [flock("scatter", 0, flash=True), flock("cloud", 1)]
    out[("death", "-")] = base.crumble_death(flock("cloud", 0), 45, 10)
    return out


# ------------------------------------------------------------------------------ baker couple
def peel(c, x0, y0, x1, y1, coals, phase):
    """An oven peel: long handle, a flat blade, coals on it."""
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    px, py = -uy, ux
    tip = [(x1 - ux * 2 + px * 5, y1 - uy * 2 + py * 5), (x1 + ux * 10 + px * 5, y1 + uy * 10 + py * 5), (x1 + ux * 12, y1 + uy * 12), (x1 + ux * 10 - px * 5, y1 + uy * 10 - py * 5), (x1 - ux * 2 - px * 5, y1 - uy * 2 - py * 5)]
    c.poly([(round(a), round(b)) for a, b in tip], pal.WOOD_LIGHT)
    if coals:
        for k in range(7):
            x, y = x1 + ux * (1 + k % 4 * 2.4) + px * ((k * 3 % 5) - 2), y1 + uy * (1 + k % 4 * 2.4) + py * ((k * 3 % 5) - 2)
            c.rect(round(x), round(y) - (k + phase) % 2, 2, 2, (pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW)[(k + phase) % 3])


def dorrin(d, *, bob=0, sway=0, legs=(0, 0), pose="hold", phase=0, flash=False, dim=False, kneel=0):
    c = Canvas(64, 64)
    foot, cx = 61, 30 + sway
    top = 17 + bob + (0, 6, 11)[kneel]
    f = 3 if d == "side" else 0
    if kneel == 0:
        for k, lx in enumerate((cx - 8, cx + 3) if d != "side" else (cx - 6, cx + 1)):
            c.rect(lx, top + 32, 6, foot - top - 32 - legs[k], BODY_D)
            c.rect(lx - 1, foot - 3 - legs[k], 8, 4, pal.WOOD_DARK)
    else:
        c.ellipse(cx - 7, foot - 4, 7, 5, BODY_D)
        c.ellipse(cx + 7, foot - 4, 7, 5, pal.SLATE)
    bottom = min(top + 36, foot - 2)
    # a barrel of a man
    c.ellipse(cx + f, top + 20, 14, 14, pal.ASH)
    c.poly([(cx - 12 + f, top + 11), (cx + 12 + f, top + 11), (cx + 13, bottom - 4), (cx - 13, bottom - 4)], pal.ASH)
    c.poly([(cx - 12 + f, top + 11), (cx - 7 + f, top + 11), (cx - 8, bottom - 4), (cx - 13, bottom - 4)], pal.ASH_LIGHT)
    if d != "up":
        c.poly([(cx - 8 + f, top + 14), (cx + 8 + f, top + 14), (cx + 10 + f // 2, bottom), (cx - 10 + f // 2, bottom)], pal.ASH_WHITE)
        c.line(cx + 6 + f, top + 16, cx + 8 + f // 2, bottom - 1, pal.ASH_LIGHT)
        for x, y in ((-5, 24), (2, 28), (5, 21)):
            c.rect(cx + f + x, top + y, 2, 1, pal.WOOD_LIGHT)
        c.line(cx - 2 + f, top + 17, cx + 2 + f, top + 24, GLOW_D)
        c.set(cx + f, top + 20, GLOW)
        c.set(cx + 1 + f, top + 21, GLOW)
        c.rect(cx - 11 + f // 2, top + 27, 23, 2, pal.WOOD_MID)
    else:
        c.line(cx - 8, top + 12, cx + 7, top + 28, pal.ASH_WHITE)
        c.line(cx + 8, top + 12, cx - 7, top + 28, pal.ASH_WHITE)
        c.rect(cx - 12, top + 27, 25, 2, pal.ASH_WHITE)
    hx, hy = cx + (5 if d == "side" else 0), top + (3 if kneel < 2 else 6)
    c.ellipse(hx, hy + 4, 6, 6, BODY if d != "up" else BODY_D)
    if d != "up":
        c.ellipse(hx + (1 if d == "side" else 0), hy + 3, 4, 3, pal.ASH_BLACK)
        eyes(c, hx, hy + 3, d)
        c.rect(hx - 4, hy + 6, 9, 3, pal.ASH_WHITE)          # flour in the moustache
        c.set(hx, hy + 6, BODY_D)
    c.ellipse(hx, hy - 3, 8, 4, pal.ASH_WHITE)              # baker's cap, fallen in
    c.rect(hx - 6, hy - 1, 13, 2, pal.ASH_LIGHT)
    c.set(hx + 5, hy - 5, pal.ASH_LIGHT)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 5, pal.ASH_LIGHT, pal.ASH_WHITE), c.rect(x1 - 2, y1 - 2, 5, 5, BODY))  # noqa: E731
    sh, sl = (cx + 11 + f, top + 14), (cx - 12 + f, top + 14)
    if kneel:
        arm(*sh, cx + 13, top + 28)
        arm(*sl, cx - 12, top + 28)
        peel(c, cx - 22, foot, cx + 14, foot - 1, False, 0)
    elif pose == "hold":
        x = cx + 18
        peel(c, x, foot - 1, x, 18, True, phase)
        arm(*sh, x, top + 24)
        if d != "side":
            arm(*sl, cx - 15, top + 27)
    elif pose == "raise":
        peel(c, cx + 16, top + 26, cx - 12, 9, True, phase)
        arm(*sh, cx + 11, top + 22)
        arm(cx + f, top + 13, cx - 2, top + 10)
    elif pose == "swing":
        y = top + (28 if d != "up" else 14)
        for k in range(10):
            a = math.pi * (0.04 + 0.88 * k / 9.0)
            c.ellipse(cx + math.cos(a) * 27, y + math.sin(a) * (10 if d != "up" else -9), 1.5, 1.3, (pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW)[k % 3])
        peel(c, cx - 8, y - 6, cx + 19, y, True, phase)
        arm(*sh, cx + 11, y - 2)
        arm(cx + f - 2, top + 14, cx - 1, y - 4)
    elif pose == "tray":                                     # a baking tray held up in front
        c.rect(cx - 15 + f * 3, top + 9, 31 - f * 4, 20, pal.STONE_LIGHT)
        c.rect(cx - 14 + f * 3, top + 10, 29 - f * 4, 18, pal.SLATE)
        for k in range(3):
            c.ellipse(cx - 8 + f * 2 + k * 8, top + 19, 3, 2, pal.WOOD_DARK)
        arm(*sh, cx + 14, top + 22)
        arm(*sl, cx - 14, top + 22)
    elif pose == "limp":
        peel(c, cx - 14, foot, cx + 16, foot - 12, False, phase)
        arm(*sh, cx + 14 + f, top + 30)
        if d != "side":
            arm(*sl, cx - 14, top + 30)
    return base.finish(c, 64, 14, flash, dim, foot=foot)


def maeve(d, *, bob=0, sway=0, legs=(0, 0), pose="hold", phase=0, flash=False, dim=False, kneel=0):
    c = Canvas(64, 64)
    foot, cx = 61, 32 + sway
    top = 24 + bob + (0, 5, 9)[kneel]
    f = 3 if d == "side" else 0
    bottom = foot - (3 if kneel == 0 else 1)
    if kneel == 0:
        for k, lx in enumerate((cx - 5, cx + 2)):
            c.rect(lx, foot - 4 - legs[k], 4, 5, pal.WOOD_DARK)
    # wide skirt, patched
    c.poly([(cx - 5 + f, top + 9), (cx + 5 + f, top + 9), (cx + 11, bottom), (cx - 11, bottom)], pal.BRICK)
    c.poly([(cx - 5 + f, top + 9), (cx - 2 + f, top + 9), (cx - 5, bottom), (cx - 11, bottom)], pal.WINE)
    c.rect(cx + 4, bottom - 9, 4, 4, pal.WOOD_LIGHT)
    hem(c, cx - 11, cx + 12, bottom, phase)
    c.poly([(cx - 5 + f, top + 8), (cx + 5 + f, top + 8), (cx + 5 + f, top + 18), (cx - 5 + f, top + 18)], pal.SLATE)
    if d != "up":
        c.poly([(cx - 4 + f, top + 11), (cx + 4 + f, top + 11), (cx + 7, bottom - 3), (cx - 7, bottom - 3)], pal.ASH_WHITE)
        c.line(cx - 1 + f, top + 13, cx + 2 + f, top + 18, GLOW_D)
        c.set(cx + 1 + f, top + 16, GLOW)
    hx, hy = cx + (4 if d == "side" else 0), top + (1 if kneel < 2 else 4)
    c.ellipse(hx, hy + 3, 5, 5, BODY if d != "up" else pal.EMBER_RED)
    if d != "up":
        c.ellipse(hx + (1 if d == "side" else 0), hy + 4, 3, 3, pal.ASH_BLACK)
        eyes(c, hx, hy + 4, d)
    c.poly([(hx - 6, hy + 3), (hx - 4, hy - 3), (hx + 4, hy - 3), (hx + 6, hy + 3), (hx + 4, hy + 1), (hx - 4, hy + 1)], pal.EMBER_RED)
    c.poly([(hx - 6, hy + 2), (hx - 11, hy + 5 + phase % 2), (hx - 7, hy + 6)], pal.EMBER_RED)
    c.set(hx - 2, hy - 1, pal.ASH_WHITE)
    c.set(hx + 2, hy - 2, pal.ASH_WHITE)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 3, pal.SLATE, pal.ASH), c.rect(x1 - 1, y1 - 1, 3, 3, BODY))  # noqa: E731
    sh, sl = (cx + 5 + f, top + 10), (cx - 6 + f, top + 10)

    def puff(x, y, r):
        for k in range(9):
            c.ellipse(x + (k * 7 % 11 - 5) * r / 5, y + (k * 5 % 9 - 4) * r / 6, 2, 1.6, pal.ASH_WHITE if k % 3 else pal.ASH_LIGHT)
    if kneel:
        arm(*sh, cx + 9, top + 22)
        arm(*sl, cx - 8, top + 22)
    elif pose == "hold":                                     # the apron gathered up, full of flour
        c.ellipse(cx + f, top + 21, 8, 4, pal.ASH_WHITE)
        c.ellipse(cx + f, top + 19, 6, 2, pal.ASH_LIGHT)
        arm(*sh, cx + 8 + f, top + 20)
        arm(*sl, cx - 8 + f, top + 20)
    elif pose == "raise":
        arm(*sh, cx + 11, top + 1)
        puff(cx + 12, top - 3, 4)
        arm(*sl, cx - 9, top + 17)
    elif pose == "throw":
        arm(*sh, cx + 14 + f, top + 11)
        puff(cx + 21 + f, top + 12, 8)
        arm(*sl, cx - 9, top + 14)
    elif pose == "pin":                                      # a rolling pin
        arm(*sh, cx + 13 + f, top + 12)
        thick(c, cx + 13 + f, top + 4, cx + 13 + f, top + 20, 4, pal.WOOD_MID, pal.WOOD_LIGHT)
        arm(*sl, cx - 9, top + 12)
        c.line(cx + 19 + f, top + 4, cx + 20 + f, top + 18, GLOW)
    elif pose == "limp":
        arm(*sh, cx + 8 + f, top + 24)
        arm(*sl, cx - 9 + f, top + 24)
    return base.finish(c, 64, 10, flash, dim, foot=foot)


def couple_anims(f, extra):
    def make():
        out = {}
        for d in ("down", "up", "side"):
            out[("idle", d)] = [f(d, bob=b, phase=i, dim=i % 2 == 1) for i, b in enumerate((0, 0, 1, 1))]
            out[("walk", d)] = [f(d, legs=l, bob=b, sway=s, phase=i) for i, (l, b, s) in enumerate((((0, 4), 0, 1), ((0, 2), 1, 0), ((0, 0), 0, 0), ((4, 0), 0, -1), ((2, 0), 1, 0), ((0, 0), 0, 0)))]
            out[("windup", d)] = [f(d, pose="raise"), f(d, bob=1, sway=-1, pose="raise", phase=1, flash=True), f(d, bob=1, sway=-2, pose="raise", phase=2, flash=True)]
            swing = "swing" if f is dorrin else "throw"
            out[("attack", d)] = [f(d, sway=2, pose=swing, flash=True), f(d, bob=1, sway=3, pose=swing, phase=1), f(d, bob=1, sway=1, phase=1)]
            out[(extra[0], d)] = [f(d, bob=i % 2, sway=1, pose=extra[1], phase=i, flash=i == 0) for i in range(3)]
            out[("hurt", d)] = [f(d, sway=-3, bob=1, pose="limp", flash=True), f(d, sway=-1, pose="limp", phase=1)]
            out[("stunned", d)] = [f(d, bob=4, pose="limp", dim=True), f(d, bob=4, sway=1, pose="limp", phase=1)]
        out[("kneel", "down")] = [f("down", kneel=k, dim=k > 1) for k in (1, 2)]
        out[("death", "-")] = base.crumble_death(f("side", pose="limp", flash=True), 61, 18)
        return out
    return make


# --------------------------------------------------------------------------------- librarian
def librarian(d, *, bob=0, sway=0, pose="listen", phase=0, flash=False, dim=False, kneel=0):
    c = Canvas(80, 80)
    foot, cx = 77, 38 + sway
    top = 13 + bob + (0, 9, 17)[kneel]
    f = 4 if d == "side" else 0
    bottom = foot - 1
    # the shelf grown over her back: pigeonholes full of cards
    bw, bx = (12, cx - 17) if d == "side" else (34, cx - 17)
    if d != "down":
        c.rect(bx, top + 8, bw, 34, pal.WOOD_DARK)
        for yy in range(top + 10, top + 40, 6):
            for xx in range(bx + 2, bx + bw - 4, 7):
                c.rect(xx, yy, 5, 4, pal.WARM_SHADOW)
                c.rect(xx + (yy // 6 + xx) % 2, yy + 1, 3, 3, pal.ASH_WHITE if (xx + yy) % 3 else pal.CLOTH_BLUE)
        c.rect(bx, top + 8, bw, 1, pal.WOOD_LIGHT)
    else:
        for s in (-17, 12):
            c.rect(cx + s, top + 8, 6, 30, pal.WOOD_DARK)
            for yy in range(top + 10, top + 36, 6):
                c.rect(cx + s + 1, yy, 4, 4, pal.ASH_WHITE if yy % 4 else pal.CLOTH_BLUE)
    # a long straight gown, ink risen from the hem
    c.poly([(cx - 8 + f, top + 14), (cx + 8 + f, top + 14), (cx + 13, bottom), (cx - 13, bottom)], pal.SHADOW_PURPLE)
    c.poly([(cx - 8 + f, top + 14), (cx - 4 + f, top + 14), (cx - 6, bottom), (cx - 13, bottom)], pal.CLOTH_BLUE)
    for k in range(-12, 13, 3):
        c.rect(cx + k, bottom - 6 - (k * k % 7), 3, 7 + (k * k % 7), pal.NIGHT)
    for k in (-8, -1, 6):
        c.set(cx + k, bottom - 9 + (phase + k) % 3, GLOW)
    hem(c, cx - 13, cx + 14, bottom, phase)
    if d != "up":
        c.line(cx + f, top + 16, cx + 1, bottom - 14, pal.WOOD_LIGHT)
        for i, x in enumerate((-6, -2, 3, 7)):               # keys and cards on chains
            y = top + 30 + (i * 5 % 7) + (phase + i) % 2
            c.line(cx + x + f // 2, top + 25, cx + x + f // 2, y, pal.METAL)
            if i % 2:
                c.rect(cx + x - 1 + f // 2, y, 4, 5, pal.ASH_WHITE)
                c.set(cx + x + f // 2, y + 2, pal.CLOTH_BLUE)
            else:
                c.frame(cx + x - 1 + f // 2, y, 3, 3, pal.GOLD)
                c.rect(cx + x + f // 2, y + 3, 1, 4, pal.GOLD)
        c.rect(cx - 9 + f // 2, top + 24, 18, 2, pal.WOOD_MID)
    # high lace collar
    c.poly([(cx - 8 + f, top + 15), (cx - 10 + f, top + 9), (cx + 10 + f, top + 9), (cx + 8 + f, top + 15)], pal.ASH_LIGHT)
    hx = cx + (6 if d == "side" else 0)
    hy = top + (4 if kneel == 2 else 0) + (1 if pose == "bend" else 0)
    c.ellipse(hx, hy + 5, 6, 7, BODY if d != "up" else pal.ASH)
    c.ellipse(hx - (3 if d == "side" else 0), hy, 7, 5, pal.ASH)      # grey hair, a high bun
    c.ellipse(hx - (3 if d == "side" else 0), hy - 5, 4, 3, pal.ASH_LIGHT)
    c.line(hx - 6, hy - 6, hx + 5, hy - 4, pal.WOOD_LIGHT)            # a quill through it
    if d != "up":
        c.rect(hx - 6, hy + 4, 13, 4, pal.ASH_WHITE)                  # the cloth over her eyes
        c.rect(hx - 6, hy + 7, 13, 1, pal.ASH_LIGHT)
        for ex in ((-3, 3) if d == "down" else (1, 5)):               # ink wept through it
            c.rect(hx + ex, hy + 6, 1, 6 + (phase + ex) % 2, pal.CLOTH_BLUE)
            c.set(hx + ex, hy + 5, GLOW_D)
        c.rect(hx - 1, hy + 10, 3, 1, pal.ASH_BLACK)
    c.line(hx - 6, hy + 5, hx - 12, hy + 9 + phase % 2, pal.ASH_WHITE)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 3, pal.CLOTH_BLUE, pal.HOLLOW_MID), c.rect(x1 - 1, y1 - 2, 4, 5, BODY))  # noqa: E731
    pole = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT), c.ellipse(x1, y1, 3, 3, pal.GOLD), c.set(x1, y1, pal.WOOD_DARK))  # noqa: E731
    sh, sl = (cx + 8 + f, top + 17), (cx - 9 + f, top + 17)
    if kneel:
        arm(*sh, cx + 11, top + 32)
        arm(*sl, cx - 11, top + 32)
        pole(cx - 28, foot, cx + 22, foot - 1)
    elif pose == "listen":                                   # one hand cupped to her ear
        pole(cx + 18, foot, cx + 18, 12)
        arm(*sh, cx + 18, top + 27)
        arm(*sl, hx - 9, hy + 5)
    elif pose == "raise":
        pole(cx + 18, top + 30, cx - 16, 5)
        arm(*sh, cx + 11, top + 24)
        arm(cx + f, top + 16, cx - 5, top + 13)
    elif pose == "sweep":
        y = top + (34 if d != "up" else 18)
        for k in range(12):
            a = math.pi * (0.04 + 0.88 * k / 11.0)
            c.ellipse(cx + math.cos(a) * 34, y + math.sin(a) * (12 if d != "up" else -11), 1.4, 1.2, GLOW if k > 4 else GLOW_D)
        pole(cx - 8, y - 6, cx + 34, y + 1)
        arm(*sh, cx + 13, y - 2)
        arm(cx + f - 2, top + 17, cx, y - 5)
    elif pose == "bend":                                     # rushing at a sound, both hands out
        arm(*sh, cx + 22 + f, top + 21)
        arm(cx + 3 + f, top + 18, cx + 19 + f, top + 28)
        pole(cx - 16, top + 18, cx - 20, top + 44)
    elif pose == "cards":
        for k in range(8):
            a = math.pi * (1.05 + 0.9 * k / 7.0)
            x, y = cx + math.cos(a) * 24, top + 20 + math.sin(a) * 18 + (phase + k) % 2
            c.rect(round(x) - 2, round(y) - 3, 4, 6, pal.ASH_WHITE)
            c.set(round(x), round(y), pal.CLOTH_BLUE)
        arm(*sh, cx + 16, top + 7)
        arm(*sl, cx - 16, top + 7)
    elif pose == "limp":
        pole(cx - 14, foot, cx + 24, foot - 14)
        arm(*sh, cx + 12 + f, top + 36)
        if d != "side":
            arm(*sl, cx - 11, top + 36)
    return base.finish(c, 80, 14, flash, dim, foot=foot)


def librarian_anims():
    f, out = librarian, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i, dim=i % 2 == 1) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, bob=b, sway=s, phase=i) for i, (b, s) in enumerate(((0, 1), (1, 1), (0, 0), (0, -1), (1, -1), (0, 0)))]
        out[("windup", d)] = [f(d, pose="raise"), f(d, bob=1, sway=-1, pose="raise", phase=1, flash=True), f(d, bob=1, sway=-2, pose="raise", phase=2, flash=True)]
        out[("attack", d)] = [f(d, sway=2, pose="sweep", flash=True), f(d, bob=1, sway=3, pose="sweep", phase=1), f(d, bob=1, sway=1, phase=1)]
        out[("rush", d)] = [f(d, bob=2 + i % 2, sway=2, pose="bend", phase=i, flash=i == 0) for i in range(3)]
        out[("cards", d)] = [f(d, bob=i % 2, pose="cards", phase=i, flash=i == 1) for i in range(3)]
        out[("hurt", d)] = [f(d, sway=-3, bob=1, pose="limp", flash=True), f(d, sway=-1, pose="limp", phase=1)]
        out[("stunned", d)] = [f(d, bob=5, pose="limp", dim=True), f(d, bob=5, sway=1, pose="limp", phase=1)]
    out[("kneel", "down")] = [f("down", kneel=k, dim=k > 1) for k in (1, 2)]
    out[("death", "-")] = base.crumble_death(f("side", pose="limp", flash=True), 77, 22)
    return out


base.DARK.update({pal.CLOTH_BLUE: pal.NIGHT, pal.WOOD_LIGHT: pal.WOOD_DARK, pal.GOLD: pal.WOOD_DARK, pal.WINE: pal.NIGHT, pal.BRICK: pal.WARM_SHADOW,
                  pal.EMBER_RED: pal.WINE, pal.ASH_WHITE: pal.ASH, pal.SHADOW_PURPLE: pal.NIGHT})
base.ORDER = tuple(dict.fromkeys(tuple(base.ORDER) + ("bell", "ring", "bird", "scatter", "tray", "pin", "rush", "cards", "kneel")))

if __name__ == "__main__":
    write_all({"hollow_watchman": ("ASSET-170", watchman_anims, ["death=14", "walk=9", "bell=10"]),
               "living_pages": ("ASSET-171", pages_anims, ["idle=9", "walk=11", "ring=16", "bird=12", "death=14"])}, 48, "D3")
    write_all({"baker_dorrin": ("MB-11", couple_anims(dorrin, ("tray", "tray")), ["death=14", "walk=8"]),
               "baker_maeve": ("MB-12", couple_anims(maeve, ("pin", "pin")), ["death=14", "walk=10"])}, 64, "D3")
    write_all({"blind_librarian": ("MB-13", librarian_anims, ["death=14", "walk=7"])}, 80, "D3")
