#!/usr/bin/env python3
"""Lô D2: the people of the Ash Forest who went Hollow, Phong cách v2.

- hollow_burner (48x48): bent under a wicker frame of oil flasks, straw cap singed to the brim, a
  leather apron, a torch that is still warm. The only warm thing on him is what he does.
- lamp_snuffer (mini-boss, 64x64): the last lamplighter, as thin as his own pole. The pole ends in a
  brass snuffing bell; a row of dead lanterns hangs from his belt; a ladder rung across his back.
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


# ------------------------------------------------------------------------------------- burner
def flask(c, x, y, full=True):
    c.rect(x, y + 2, 4, 5, pal.STONE_COLD)
    c.rect(x + 1, y, 2, 2, pal.WOOD_LIGHT)
    if full:
        c.rect(x + 1, y + 4, 2, 2, pal.WOOD_MID)
    c.set(x, y + 3, pal.STONE_LIGHT)


def small_torch(c, x0, y0, x1, y1, phase, ang=0.0, size=4):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    c.rect(x1 - 2, y1 - 1, 5, 3, pal.WOOD_DARK)
    flame(c, x1, y1 - 1, size, phase, ang)


def burner(d, *, bob=0, sway=0, legs=(0, 0), pose="hold", phase=0, flash=False, dim=False):
    c = Canvas(48, 48)
    foot = 45
    cx, top = 24 + sway, 15 + bob
    f = 3 if d == "side" else 0
    # frame of flasks on the back
    if d == "side":
        c.rect(cx - 13, top + 5, 9, 16, pal.WOOD_DARK)
        for y in (top + 5, top + 12, top + 20):
            c.rect(cx - 14, y, 11, 1, pal.WOOD_LIGHT)
        flask(c, cx - 13, top - 2)
        flask(c, cx - 9, top - 1)
        flask(c, cx - 13, top + 13)
        flask(c, cx - 9, top + 13)
    elif d == "down":
        for s in (-10, -5, 2, 7):
            flask(c, cx + s, top - 2 + (1 if s in (-10, 7) else 0))
    # legs, wrapped in rags
    for k, lx in enumerate((cx - 6, cx + 2) if d != "side" else (cx - 4, cx + 1)):
        h = foot - (top + 21) - legs[k]
        c.rect(lx, top + 21, 4, h, BODY_D if k == 0 else BODY)
        c.rect(lx, top + 26, 4, 1, pal.ASH)
        c.rect(lx, foot - 2 - legs[k], 5, 3, pal.STONE_COLD)
    # hunched body and the leather apron
    c.poly([(cx - 7 + f, top + 7), (cx + 6 + f, top + 7), (cx + 7, top + 24), (cx - 7, top + 24)], pal.SLATE)
    c.ellipse(cx + f - 1, top + 9, 8, 4, pal.SLATE)
    if d != "up":
        c.poly([(cx - 4 + f, top + 11), (cx + 5 + f, top + 11), (cx + 6 + f // 2, top + 28), (cx - 5 + f // 2, top + 28)], pal.WOOD_DARK)
        c.rect(cx - 3 + f, top + 13, 1, 12, pal.WOOD_MID)
        c.rect(cx - 4 + f, top + 17, 9, 1, pal.WARM_SHADOW)
        for x, y in ((0, 21), (3, 24), (-2, 26)):       # burn holes
            c.set(cx + f + x, top + y, pal.EMBER_RED)
        c.line(cx + 1 + f, top + 9, cx + 4 + f, top + 14, GLOW_D)
        c.set(cx + 2 + f, top + 11, GLOW)
    else:
        c.rect(cx - 9, top + 7, 18, 16, pal.WOOD_DARK)
        for y in (top + 7, top + 14, top + 22):
            c.rect(cx - 10, y, 20, 1, pal.WOOD_LIGHT)
        for s in (-9, -4, 1, 6):
            flask(c, cx + s, top)
            flask(c, cx + s, top + 15, s != 1)
    hem(c, cx - 7, cx + 8, top + 24 if d == "up" else top + 28, phase)
    # head: low, a black hollow under a singed straw cap
    hx, hy = cx + (6 if d == "side" else 0), top + 1
    if d == "up":
        c.ellipse(hx, hy + 1, 5, 4, pal.WOOD_MID)
    else:
        c.ellipse(hx, hy + 4, 5, 5, BODY_D)
        c.ellipse(hx + (1 if d == "side" else 0), hy + 5, 4, 4, pal.ASH_BLACK)
        if d == "side":
            c.set(hx + 1, hy + 5, GLOW)
            c.set(hx + 4, hy + 5, GLOW)
        else:
            c.set(hx - 2, hy + 5, GLOW)
            c.set(hx + 2, hy + 5, GLOW)
        c.rect(hx - 3, hy + 8, 7, 2, pal.BRICK)          # scarf over the mouth
    c.ellipse(hx, hy - 1, 5, 3, pal.WOOD_MID)
    c.rect(hx - 8, hy + 1, 17, 2, pal.WOOD_LIGHT)
    c.rect(hx - 8, hy + 2, 17, 1, pal.WOOD_MID)
    for x in (-8, -5, 3, 7):                             # charred brim
        c.set(hx + x, hy + 2, None if x in (-5, 7) else pal.ASH_BLACK)
    c.set(hx + 8, hy + 1, pal.EMBER_RED)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 3, BODY, pal.HOLLOW_LIGHT), c.rect(x1 - 1, y1 - 1, 3, 3, pal.STONE_COLD))  # noqa: E731
    lift = 6 + f
    if pose == "hold":
        tx = cx + (12 if d != "up" else 12)
        arm(cx + lift, top + 10, tx, top + 16)
        small_torch(c, tx, top + 20, tx + 1, top + 7, phase)
        if d != "side":
            arm(cx - 7, top + 10, cx - 9, top + 20)
    elif pose == "raise":
        x = cx + (-3 if d == "side" else 9)
        arm(cx + lift - 2, top + 9, x + 2, top - 1)
        small_torch(c, x + 2, top, x - 2, top - 8, phase, -0.3, 5)
        if d != "side":
            arm(cx - 7, top + 10, cx - 10, top + 18)
    elif pose == "swing":
        y = top + (18 if d != "up" else 8)
        for k in range(9):
            a = math.pi * (0.05 + 0.9 * k / 8.0)
            c.ellipse(cx + f + math.cos(a) * 17, y + math.sin(a) * (8 if d != "up" else -6), 1.6 + k * 0.12, 1.4 + k * 0.1, (pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW)[min(k // 3, 2)])
        arm(cx + lift, top + 10, cx + 10 + f, y)
        small_torch(c, cx + 9 + f, y, cx + 17 + f // 2, y - 1, phase, 0.6, 4)
    elif pose == "lob":
        arm(cx + lift - 2, top + 9, cx + 4, top - 4)
        flask(c, cx + 3, top - 11)
        small_torch(c, cx - 9, top + 22, cx - 10, top + 10, phase, 0.0, 3)
        if d != "side":
            arm(cx - 7, top + 10, cx - 9, top + 18)
    elif pose == "limp":
        arm(cx + lift, top + 11, cx + 9 + f, top + 24)
        if d != "side":
            arm(cx - 7, top + 11, cx - 9, top + 24)
        small_torch(c, cx + 8 + f, top + 26, cx + 16, foot - 3, phase, 0.0, 2)
    return base.finish(c, 48, 9, flash, dim, foot=foot)


def burner_anims():
    f, out = burner, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i, dim=i % 2 == 1) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, legs=l, bob=b, sway=s, phase=i) for i, (l, b, s) in enumerate((((0, 3), 0, 1), ((0, 1), 1, 0), ((0, 0), 0, 0), ((3, 0), 0, -1), ((1, 0), 1, 0), ((0, 0), 0, 0)))]
        out[("windup", d)] = [f(d, pose="raise", phase=0), f(d, bob=1, sway=-1, pose="raise", phase=1, flash=True), f(d, bob=1, sway=-1, pose="raise", phase=2, flash=True)]
        out[("attack", d)] = [f(d, sway=1, pose="swing", phase=0, flash=True), f(d, bob=1, sway=2, pose="swing", phase=1), f(d, bob=1, sway=1, pose="hold", phase=2)]
        out[("lob", d)] = [f(d, pose="lob", phase=0), f(d, bob=-1, pose="lob", phase=1, flash=True), f(d, bob=-1, pose="lob", phase=2, flash=True)]
        out[("hurt", d)] = [f(d, sway=-2, bob=-1, pose="limp", flash=True), f(d, sway=-1, pose="limp", phase=1)]
        out[("stunned", d)] = [f(d, bob=3, pose="limp", dim=True), f(d, bob=3, sway=1, pose="limp", phase=1)]
    out[("death", "-")] = base.crumble_death(f("side", pose="limp", flash=True), 45, 12)
    return out


# ------------------------------------------------------------------------------- lamp snuffer
def dead_lantern(c, x, y, s=0):
    c.set(x + 2, y, pal.METAL)
    c.rect(x + 1 + s, y + 1, 3, 1, pal.STONE_LIGHT)
    c.rect(x + s, y + 2, 5, 5, pal.STONE_COLD)
    c.rect(x + 1 + s, y + 3, 3, 3, pal.ASH_BLACK)
    c.rect(x + s, y + 7, 5, 1, pal.STONE_LIGHT)


def bell(c, x, y, ang):
    """The brass snuffing bell, mouth pointing along `ang` (0 = right, pi/2 = down)."""
    ux, uy = math.cos(ang), math.sin(ang)
    px, py = -uy, ux
    pts = [(x - ux * 5 + px * 2, y - uy * 5 + py * 2), (x + ux * 4 + px * 6, y + uy * 4 + py * 6), (x + ux * 4 - px * 6, y + uy * 4 - py * 6), (x - ux * 5 - px * 2, y - uy * 5 - py * 2)]
    c.poly([(round(a), round(b)) for a, b in pts], pal.WOOD_LIGHT)
    c.line(round(x - ux * 4 - px * 2), round(y - uy * 4 - py * 2), round(x + ux * 3 - px * 5), round(y + uy * 3 - py * 5), pal.GOLD)
    c.line(round(x + ux * 4 + px * 6), round(y + uy * 4 + py * 6), round(x + ux * 4 - px * 6), round(y + uy * 4 - py * 6), pal.WOOD_DARK)
    c.ellipse(x + ux * 5, y + uy * 5, 2, 2, pal.ASH_BLACK)


def snuffer(d, *, bob=0, sway=0, legs=(0, 0), pose="hold", phase=0, flash=False, dim=False, kneel=0):
    c = Canvas(64, 64)
    foot = 61
    cx, top = 32 + sway, 12 + bob + (0, 8, 14, 14)[kneel]
    f = 3 if d == "side" else 0
    body_h = foot - top
    # the ladder on his back
    if d != "down":
        for x in ((cx - 9, cx - 3) if d == "side" else (cx - 5, cx + 4)):
            c.rect(x, top + 4, 2, 32 if kneel < 2 else 26, pal.WOOD_DARK)
        for y in range(top + 6, top + (34 if kneel < 2 else 28), 6):
            c.rect(cx - 9 if d == "side" else cx - 5, y, 8 if d == "side" else 11, 2, pal.WOOD_MID)
    else:
        for x in (cx - 10, cx + 9):
            c.rect(x, top + 3, 2, 14, pal.WOOD_DARK)
        c.rect(cx - 10, top + 5, 21, 2, pal.WOOD_MID)
    # legs like sticks
    if kneel == 0:
        for k, lx in enumerate((cx - 5, cx + 2) if d != "side" else (cx - 3, cx + 1)):
            c.rect(lx, top + 34, 3, foot - top - 34 - legs[k], BODY_D)
            c.rect(lx - 1, foot - 2 - legs[k], 6, 3, pal.STONE_COLD)
    else:
        c.ellipse(cx - 6, foot - 3, 6, 4, pal.STONE_COLD)
        c.ellipse(cx + 6, foot - 3, 6, 4, pal.SLATE)
        c.rect(cx - 12, foot - 1, 24, 2, pal.ASH_BLACK)
    # long lamplighter's coat, buttoned to the chin, narrow
    bottom = min(top + 38, foot - 3)
    c.poly([(cx - 6 + f, top + 11), (cx + 6 + f, top + 11), (cx + 8, bottom), (cx - 8, bottom)], pal.CLOTH_BLUE)
    c.poly([(cx + 2 + f, top + 11), (cx + 6 + f, top + 11), (cx + 8, bottom), (cx + 3, bottom)], pal.STONE_COLD)
    c.line(cx - 5 + f, top + 13, cx - 7, bottom - 2, pal.SLATE)
    if d != "up":
        for y in range(top + 14, bottom - 6, 5):
            c.set(cx + f - (0 if d == "down" else -3), y, pal.WOOD_LIGHT)
        c.line(cx - 3 + f, top + 17, cx - 1 + f, top + 23, GLOW_D)
        c.set(cx - 2 + f, top + 20, GLOW)
    hem(c, cx - 8, cx + 9, bottom, phase)
    # capelet
    c.ellipse(cx + f, top + 12, 9, 4, pal.SLATE)
    c.rect(cx - 8 + f, top + 11, 17, 1, pal.ASH)
    # dead lanterns along the belt
    for i, lx in enumerate((-11, -5, 1, 7) if d != "side" else (-7, -1, 5)):
        dead_lantern(c, cx + lx, top + 24 + (i % 2) * 2, (phase + i) % 2 if kneel == 0 else 0)
    # head: long bowed face, wide-brimmed hat with a dead lamp for a crown
    hx = cx + (5 if d == "side" else 0)
    hy = top + (2 if kneel == 3 else 0)
    if d != "up":
        c.ellipse(hx, hy + 6, 4, 6, BODY)
        c.ellipse(hx + (1 if d == "side" else 0), hy + 6, 3, 4, pal.ASH_BLACK)
        for ex in ((-2, 2) if d == "down" else (0, 3)):
            c.set(hx + ex, hy + 6, GLOW)
            c.set(hx + ex, hy + 7, GLOW_D)
        c.rect(hx - 2, hy + 11, 5, 3, pal.ASH)           # a stiff grey beard
        c.set(hx, hy + 14, pal.ASH)
    else:
        c.ellipse(hx, hy + 5, 4, 5, BODY_D)
    c.rect(hx - 10, hy + 1, 21, 2, pal.STONE_COLD)
    c.rect(hx - 10, hy + 1, 21, 1, pal.STONE_LIGHT)
    c.rect(hx - 4, hy - 5, 9, 6, pal.SLATE)
    c.rect(hx - 4, hy - 1, 9, 1, pal.WINE)
    c.rect(hx - 4, hy - 5, 2, 5, pal.ASH)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 3, pal.SLATE, pal.ASH), c.rect(x1 - 1, y1 - 1, 3, 3, BODY))  # noqa: E731
    pole = lambda x0, y0, x1, y1: thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)  # noqa: E731
    sh = (cx + 6 + f, top + 13)
    sl = (cx - 7 + f, top + 13)
    if kneel:                                             # the pole lies in front of him
        arm(*sh, cx + 9 + f, top + 26)
        if d != "side":
            arm(*sl, cx - 9, top + 26)
        pole(cx - 24, foot, cx + 18, foot - 1)
        bell(c, cx + 22, foot - 3, 0.2)
    elif pose == "hold":
        x = cx + (15 if d != "up" else -14)
        pole(x, foot - 1, x, 9)
        c.line(x, 10, x + 5, 6, pal.METAL)
        bell(c, x + 6, 10, math.pi / 2)
        arm(*(sh if d != "up" else sl), x, top + 22)
        if d != "side":
            arm(*(sl if d != "up" else sh), cx + (-10 if d != "up" else 10), top + 27)
    elif pose == "raise":
        pole(cx + 14, top + 28, cx - 12, 6)
        bell(c, cx - 15, 7, math.pi * 1.1)
        arm(*sh, cx + 8, top + 21)
        arm(cx + f, top + 13, cx - 3, top + 11)
    elif pose == "sweep":
        y = top + (30 if d != "up" else 16)
        for k in range(12):
            a = math.pi * (0.04 + 0.86 * k / 11.0)
            c.ellipse(cx + math.cos(a) * 27, y - 2 + math.sin(a) * (11 if d != "up" else -10), 1.2 + k * 0.12, 1.0 + k * 0.1, pal.HOLLOW_GLOW_DEEP if k < 6 else pal.HOLLOW_GLOW)
        pole(cx - 6, y - 6, cx + 24, y + 1)
        bell(c, cx + 26, y + 2, 0.1)
        arm(*sh, cx + 9, y - 3)
        arm(cx + f - 2, top + 13, cx, y - 5)
    elif pose == "snuff":                                 # bell pressed down, darkness poured out
        pole(cx - 2, top + 4, cx + 18, foot - 12)
        bell(c, cx + 20, foot - 7, math.pi / 2)
        for k in range(5):
            c.ellipse(cx + 20 + (k - 2) * 5, foot - 1 - (phase + k) % 3, 3, 2, pal.NIGHT)
        arm(*sh, cx + 9, top + 20)
        arm(cx + f - 2, top + 13, cx + 3, top + 12)
    elif pose == "throw":
        pole(cx - 13, foot - 1, cx - 13, 12)
        bell(c, cx - 13, 10, math.pi / 2)
        arm(*sh, cx + 9 + f, top + 2)
        dead_lantern(c, cx + 8 + f, top - 6)
        c.set(cx + 10 + f, top - 2, GLOW)
        if d != "side":
            arm(*sl, cx - 12, top + 22)
    elif pose == "limp":
        pole(cx - 12, foot, cx + 22, foot - 16)
        bell(c, cx + 24, foot - 17, -0.4)
        arm(*sh, cx + 11 + f, top + 28)
        if d != "side":
            arm(*sl, cx - 9, top + 29)
    return base.finish(c, 64, 11 if kneel == 0 else 15, flash, dim, foot=foot)


def snuffer_anims():
    f, out = snuffer, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i, dim=i % 2 == 1) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, legs=l, bob=b, sway=s, phase=i) for i, (l, b, s) in enumerate((((0, 4), 0, 1), ((0, 2), 1, 0), ((0, 0), 0, 0), ((4, 0), 0, -1), ((2, 0), 1, 0), ((0, 0), 0, 0)))]
        out[("windup", d)] = [f(d, pose="raise"), f(d, bob=1, sway=-1, pose="raise", phase=1, flash=True), f(d, bob=1, sway=-2, pose="raise", phase=1, flash=True)]
        out[("attack", d)] = [f(d, sway=2, pose="sweep", flash=True), f(d, bob=1, sway=3, pose="sweep", phase=1), f(d, bob=1, sway=1, pose="hold", phase=1)]
        out[("snuff", d)] = [f(d, bob=2, pose="snuff", phase=i, flash=i == 1) for i in range(3)]
        out[("lob", d)] = [f(d, pose="throw"), f(d, bob=-1, pose="throw", phase=1, flash=True)]
        out[("hurt", d)] = [f(d, sway=-3, bob=1, pose="limp", flash=True), f(d, sway=-1, pose="limp", phase=1)]
        out[("stunned", d)] = [f(d, bob=5, pose="limp", dim=True), f(d, bob=5, sway=1, pose="limp", phase=1)]
    out[("kneel", "down")] = [f("down", kneel=k, dim=k > 1) for k in (1, 2, 3)]
    out[("death", "-")] = base.crumble_death(f("side", pose="limp", flash=True), 61, 18)
    return out


base.DARK.update({pal.CLOTH_BLUE: pal.NIGHT, pal.WOOD_LIGHT: pal.WOOD_DARK, pal.GOLD: pal.WOOD_DARK, pal.WINE: pal.NIGHT, pal.BRICK: pal.WARM_SHADOW})
base.ORDER = tuple(dict.fromkeys(tuple(base.ORDER) + ("lob", "snuff", "kneel")))

if __name__ == "__main__":
    write_all({"hollow_burner": ("ASSET-160", burner_anims, ["death=14", "walk=9"])}, 48, "D2")
    write_all({"lamp_snuffer": ("MB-10", snuffer_anims, ["death=14", "walk=8", "snuff=8"])}, 64, "D2")
