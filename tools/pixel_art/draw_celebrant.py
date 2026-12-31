#!/usr/bin/env python3
"""C6.4: the Hollow Celebrant, 96x96, and his Keepers, 48x48. Phong cách v2.

The head of the Order on the night of the rite. What nothing else in the game has:
- a mitre that is a crown of five gold flames, taller than a man's torso;
- a train so long it fills the frame behind him, wine and dull gold, burnt along the hem;
- a processional staff with a censer on a chain that swings late, its coals gone cold blue
  until he reads (then it burns warm: the only warm thing he carries);
- the chest split open: a cold furnace where a heart should be.

Extra animations (SpriteAnimator.art_action): rite (reading at a furnace), blow (calling the ash).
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
import draw_ruins_minibosses as mini  # noqa: E402  (extends base.ORDER and base.DARK)
import draw_ruins_enemies_v2 as common  # noqa: E402
from draw_ruins_enemies_v2 import hem, spear, write_all  # noqa: E402

FOOT = 93
GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
GILT, GILT_D = pal.WOOD_LIGHT, pal.WOOD_MID
thick, flame = mini.thick, mini.flame


def mitre(c, x, y, d, lit, sway):
    """Five flames of beaten gold; the middle one is as long as his arm."""
    spikes = ((-9, 11), (-5, 17), (0, 25), (5, 17), (9, 11)) if d != "side" else ((-7, 14), (-3, 21), (2, 25), (6, 15))
    for k, (dx, h) in enumerate(spikes):
        tip = x + dx + (dx // 3) + (sway if h > 15 else 0)
        c.poly([(x + dx - 4, y), (x + dx - 3, y - h // 2), (tip, y - h), (x + dx + 2, y - h // 2), (x + dx + 4, y)], GILT)
        c.poly([(x + dx + 1, y), (tip, y - h), (x + dx + 2, y - h // 2), (x + dx + 4, y)], GILT_D)
        c.line(x + dx - 3, y - 2, tip - 1, y - h + 3, pal.FIRE_YELLOW if lit else pal.GOLD if k % 2 == 0 else GILT)
        if d != "up":
            c.line(x + dx, y - 3, x + dx, y - h // 2, pal.FIRE_CORE if lit else GLOW_D)
    c.rect(x - 11, y - 1, 23, 4, GILT)
    c.rect(x - 11, y + 2, 23, 1, pal.WOOD_DARK)
    for k in range(-9, 11, 4):
        c.set(x + k, y, pal.FIRE_CORE if lit else GLOW)


def censer(c, x, y, lit, phase):
    c.poly([(x - 4, y), (x + 4, y), (x + 5, y + 4), (x + 2, y + 9), (x - 2, y + 9), (x - 5, y + 4)], GILT_D)
    c.rect(x - 5, y + 3, 11, 2, GILT)
    c.poly([(x - 4, y), (x, y - 5), (x + 4, y)], GILT)
    a, b = (pal.FIRE_YELLOW, pal.FIRE_ORANGE) if lit else (GLOW, GLOW_D)
    c.rect(x - 2, y + 1, 5, 2, a)
    c.rect(x - 1, y + 6, 3, 2, b)
    for k in range(5):                         # smoke, or sparks when lit
        sx = x + round(2.5 * math.sin((phase + k) * 1.3))
        c.set(sx, y - 7 - k * 3, (pal.FIRE_ORANGE if lit else pal.ASH_LIGHT) if k % 2 else pal.ASH)
        if k < 3:
            c.set(sx + 1, y - 7 - k * 3, pal.ASH)


def staff(c, x0, y0, x1, y1, lit, phase, swing=0):
    """Long shaft, a gold flame-ring at the head, the censer hanging from it on a chain."""
    thick(c, x0, y0, x1, y1, 3, pal.WOOD_DARK, GILT_D)
    for a in range(0, 360, 12):
        r = math.radians(a)
        c.rect(round(x1 + 6 * math.cos(r)), round(y1 - 5 + 6 * math.sin(r)), 2, 2, GILT if a > 180 else GILT_D)
    c.poly([(x1 - 2, y1 - 4), (x1, y1 - 10), (x1 + 3, y1 - 4), (x1, y1)], pal.FIRE_ORANGE if lit else GLOW_D)
    c.set(x1, y1 - 5, pal.FIRE_CORE if lit else GLOW)
    cx, cy = x1 + 7 + swing, y1 + 11 - abs(swing) // 3
    for t in range(0, 9):
        if t % 2 == 0:
            c.set(round(x1 + 5 + (cx - x1 - 5) * t / 8), round(y1 - 2 + (cy - y1 - 3) * t / 8), pal.METAL)
    censer(c, cx, cy, lit, phase)


def celebrant(d, *, bob=0, sway=0, phase=0, pose="stand", flash=False, dim=False):
    c = Canvas(96, 96)
    kneel = pose == "kneel"
    lit = pose == "read"
    cx, top = 48, 31 + bob + (15 if kneel else 0)
    hx = cx + sway
    robe, robe_l, robe_d = pal.WINE, pal.DANGER, pal.WARM_SHADOW
    pale, pale_m = pal.ASH_LIGHT, pal.ASH
    wv = round(2 * math.sin(phase * 1.05))
    # Train.
    if d == "side":
        c.poly([(hx - 8, top + 14), (hx - 2, top + 14), (cx - 6, FOOT), (4 + wv, FOOT), (10 + wv, FOOT - 7)], robe)
        c.poly([(hx - 8, top + 16), (hx - 5, top + 16), (cx - 20, FOOT - 3), (12 + wv, FOOT - 3), (12 + wv, FOOT - 7)], robe_d)
        c.line(hx - 8, top + 15, 9 + wv, FOOT - 7, GILT)
        c.rect(5 + wv, FOOT - 2, 40, 1, GILT_D)
        hem(c, 4, 40, FOOT, phase)
    else:
        w = 33 if d == "up" else 27
        c.poly([(hx - 11, top + 14), (hx + 11, top + 14), (cx + w + wv, FOOT), (cx - w + wv, FOOT)], robe if d == "up" else robe_d)
        c.line(hx - 11, top + 14, cx - w + wv, FOOT - 1, GILT)
        c.line(hx + 11, top + 14, cx + w + wv, FOOT - 1, GILT_D)
        if d == "up":
            for k in (-18, -8, 9, 19):
                c.line(hx + k // 3, top + 22, cx + k + wv, FOOT - 5, robe_d)
            c.poly([(hx, top + 24), (hx + 8, top + 37), (hx + 5, top + 47), (hx - 5, top + 47), (hx - 8, top + 37)], GILT_D)
            c.poly([(hx, top + 31), (hx + 4, top + 39), (hx, top + 45), (hx - 4, top + 39)], robe_d)
            c.rect(cx - w + 3 + wv, FOOT - 4, w * 2 - 6, 2, GILT_D)
        hem(c, cx - w, cx + w, FOOT, phase)
        hem(c, cx - w, cx + w, FOOT - 1, phase + 2)
    for k in range(6):                         # embers along the burnt hem, gone cold
        x = cx - 26 + (k * 11 + phase) % 52 if d != "side" else 8 + (k * 7 + phase) % 36
        c.set(x, FOOT - 1 - k % 2, GLOW_D if k % 2 else pal.EMBER_RED)
    # Under-robe: pale vestment, narrow, long.
    b = 8 if d == "side" else 11
    if d != "up":
        c.poly([(hx - b, top + 14), (hx + b, top + 14), (cx + b + 1, FOOT - 1), (cx - b - 1, FOOT - 1)], pale)
        c.poly([(hx + b - 5, top + 14), (hx + b, top + 14), (cx + b + 1, FOOT - 1), (cx + b - 4, FOOT - 1)], pale_m)
        for k in range(-b + 3, b - 2, 5):
            c.line(hx + k, top + 40, cx + k + (phase + k) % 2, FOOT - 3, pale_m)
        # Stole, two bands of wine and gilt.
        for s in ((-1, 1) if d == "down" else (1,)):
            sx = hx + s * 6 - 2
            c.rect(sx, top + 14, 5, FOOT - top - 24, robe)
            c.rect(sx, top + 14, 1, FOOT - top - 24, robe_l)
            c.rect(sx, FOOT - 14, 5, 4, GILT)
            for yy in range(top + 36, FOOT - 18, 8):
                c.poly([(sx + 2, yy - 2), (sx + 4, yy + 1), (sx + 2, yy + 3), (sx, yy + 1)], GILT)
        # The split chest: a furnace mouth with ribs for bars.
        gx = hx + (3 if d == "side" else 0)
        c.poly([(gx, top + 16), (gx + 5, top + 22), (gx + 4, top + 31), (gx, top + 36), (gx - 4, top + 31), (gx - 5, top + 22)], pal.ASH_BLACK)
        hot, deep = (pal.FIRE_YELLOW, pal.FIRE_ORANGE) if lit else (GLOW, GLOW_D)
        c.ellipse(gx, top + 28, 3, 5 + phase % 2, deep)
        c.ellipse(gx, top + 29, 1.6, 3, hot)
        for yy in (20, 24, 28, 32):
            c.line(gx - 4, top + yy, gx - 1, top + yy + 1, BODY)
            c.line(gx + 4, top + yy, gx + 1, top + yy + 1, BODY_D)
        c.line(gx - 4, top + 34, gx - 7, top + 43, GLOW_D)
        c.line(gx - 7, top + 43, gx - 4, top + 50, GLOW)
        c.line(gx + 3, top + 35, gx + 5, top + 42, GLOW_D)
    # Shoulder mantle, wide, with a gilt edge and hanging tongues.
    m = 13 if d == "side" else 19
    c.poly([(hx - 6, top + 9), (hx + 6, top + 9), (hx + m, top + 17), (hx + m - 2, top + 23), (hx + 7, top + 19), (hx - 7, top + 19), (hx - m + 2, top + 23), (hx - m, top + 17)], robe)
    c.line(hx - 6, top + 9, hx - m, top + 17, robe_l)
    c.line(hx - m + 2, top + 23, hx - 7, top + 19, GILT)
    c.line(hx + 7, top + 19, hx + m - 2, top + 23, GILT)
    for k in range(-m + 3, m - 1, 6):
        c.line(hx + k, top + 20 + abs(k) // 6, hx + k, top + 23 + abs(k) // 5, GILT_D)
    # Head: long, grey, hollow-cheeked; the eyes are the only thing awake.
    if d == "down":
        c.ellipse(hx, top + 5, 7, 8, BODY)
        c.poly([(hx - 5, top + 9), (hx + 5, top + 9), (hx + 2, top + 16), (hx - 2, top + 16)], BODY)
        c.ellipse(hx - 3, top + 5, 2, 2.4, pal.ASH_BLACK)
        c.ellipse(hx + 3, top + 5, 2, 2.4, pal.ASH_BLACK)
        c.set(hx - 3, top + 5, GLOW)
        c.set(hx + 3, top + 5, GLOW)
        c.set(hx - 3, top + 6, GLOW)
        c.set(hx + 3, top + 6, GLOW)
        c.rect(hx, top + 7, 1, 3, BODY_D)
        c.line(hx - 6, top + 9, hx - 3, top + 12, BODY_D)
        c.line(hx + 6, top + 9, hx + 3, top + 12, BODY_D)
        if pose in ("read", "blow"):
            c.ellipse(hx, top + 12, 2, 2.5, pal.ASH_BLACK)
        else:
            c.rect(hx - 2, top + 12, 5, 1, pal.ASH_BLACK)
    elif d == "side":
        c.ellipse(hx + 1, top + 5, 7, 8, BODY)
        c.poly([(hx + 2, top + 8), (hx + 9, top + 8), (hx + 7, top + 15), (hx + 3, top + 14)], BODY)
        c.ellipse(hx + 5, top + 5, 2, 2.4, pal.ASH_BLACK)
        c.set(hx + 5, top + 5, GLOW)
        c.set(hx + 6, top + 6, GLOW)
        c.rect(hx + 9, top + 6, 1, 3, BODY)
        c.rect(hx + 5, top + 11, 4, 3 if pose in ("read", "blow") else 1, pal.ASH_BLACK)
    else:
        c.ellipse(hx, top + 5, 7, 8, pal.SLATE)
        c.rect(hx - 6, top + 4, 13, 11, robe)
        c.rect(hx - 6, top + 4, 1, 11, robe_l)
        c.rect(hx - 6, top + 13, 13, 1, GILT)
    mitre(c, hx + (1 if d == "side" else 0), top, d, lit, wv // 2)

    def arm(x0, y0, x1, y1):
        """Wide sleeve falling open at the wrist, then a long thin hand."""
        thick(c, x0, y0, x1, y1, 6, robe, robe_l)
        c.poly([(x1 - 4, y1 - 2), (x1 + 4, y1 - 2), (x1 + 2, y1 + 9), (x1 - 3, y1 + 7)], robe)
        c.line(x1 - 3, y1 + 7, x1 + 2, y1 + 9, GILT)
        c.rect(x1 - 2, y1 - 3, 5, 4, BODY)

    s = -1 if d == "up" else 1
    sw = [0, 2, 3, 2, 0, -2][phase % 6]
    if pose == "stand":
        px = hx + s * (24 if d != "side" else 18)
        staff(c, px, FOOT - 1, px, top - 6, False, phase, sw)
        arm(hx + s * (14 if d != "side" else 5), top + 18, px, top + 27)
        if d != "side":
            arm(hx - s * 14, top + 18, hx - s * 17, top + 34)
    elif pose == "cock":                       # staff drawn back over the shoulder
        if d == "side":
            staff(c, hx + 16, top + 34, hx - 24, top + 2, False, phase, -5)
            arm(hx + 4, top + 18, hx + 8, top + 26)
            arm(hx - 4, top + 17, hx - 8, top + 12)
        else:
            staff(c, hx - s * 16, top + 36, hx + s * 26, top - 4, False, phase, s * 5)
            arm(hx + s * 14, top + 17, hx + s * 17, top + 4)
            arm(hx - s * 14, top + 18, hx - s * 9, top + 30)
    elif pose == "sweep":                      # smear across the front, censer flung out
        y = top + (44 if d != "up" else 26)
        for k in range(30):
            a = math.pi * (0.02 + 0.96 * k / 29.0)
            r = 38 if d != "side" else 34
            x, yy = cx + (6 if d == "side" else 0) + math.cos(a) * r, y + math.sin(a) * (16 if d != "up" else -14)
            t = 1 + k // 8
            c.rect(round(x), round(yy), t + 1, t, GLOW_D if k < 10 else GLOW if k < 22 else pal.HUSH_BRIGHT)
        if d == "side":
            staff(c, hx - 6, top + 36, hx + 32, top + 34, False, phase, 3)
            arm(hx + 5, top + 18, hx + 14, top + 33)
        else:
            staff(c, hx + s * 12, top + 36, hx - s * 30, top + 38, False, phase, -s * 3)
            arm(hx + s * 14, top + 18, hx + s * 8, top + 33)
            arm(hx - s * 14, top + 18, hx - s * 14, top + 34)
    elif pose == "read":                       # one hand to the fire, the staff held high and lit
        px = hx + s * (24 if d != "side" else -16)
        staff(c, px, FOOT - 1, px, top - 10, True, phase, sw)
        arm(hx + s * (14 if d != "side" else -6), top + 18, px, top + 14)
        if d == "side":
            arm(hx + 6, top + 18, hx + 21, top + 20)
            hand = (hx + 24, top + 15)
        else:
            arm(hx - s * 14, top + 18, hx - s * 26, top + 11)
            hand = (hx - s * 26, top + 6)
        flame(c, hand[0], hand[1], 5, phase)
    elif pose == "blow":                       # both arms wide, chest open, the mantle lifted
        for q in ((-1, 1) if d != "side" else (1, -1)):
            reach = 30 if d != "side" else 22
            arm(hx + q * (13 if d != "side" else 5), top + 18, hx + q * reach, top + 6 - (phase % 2))
            for k in range(7):
                x = hx + q * (reach + 2) + round(4 * math.sin(k + phase))
                c.rect(x, top - 2 - k * 4, 2, 2, (GLOW, pal.ASH_LIGHT, pal.ASH)[(k + phase) % 3])
        staff(c, cx - (20 if d != "side" else 26), FOOT - 1, cx - (20 if d != "side" else 26), top + 12, False, phase, -sw)
    elif kneel:
        staff(c, cx - 34, FOOT - 2, cx + 26, FOOT - 5, False, phase, 4)
        arm(hx - (13 if d != "side" else 6), top + 18, cx - 17, FOOT - 9)
        arm(hx + (13 if d != "side" else 8), top + 18, cx + 18, FOOT - 9)
    return base.finish(c, 96, 26, flash, dim, foot=FOOT)


def celebrant_anims():
    f, out = celebrant, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i) for i, b in enumerate((0, 0, 1, 1, 1, 0))]
        out[("walk", d)] = [f(d, bob=b, sway=s, phase=i) for i, (b, s) in enumerate(((0, 0), (1, 1), (1, 1), (0, 0), (1, -1), (1, -1)))]
        out[("windup", d)] = [f(d, bob=1, pose="cock", phase=0), f(d, bob=2, sway=-1, pose="cock", phase=1), f(d, bob=2, sway=-2, pose="cock", phase=2, flash=True), f(d, bob=2, sway=-2, pose="cock", phase=3, flash=True)]
        out[("attack", d)] = [f(d, bob=2, sway=2, pose="sweep", phase=0, flash=True), f(d, bob=3, sway=3, pose="sweep", phase=1), f(d, bob=2, sway=1, pose="sweep", phase=2, dim=True)]
        out[("rite", d)] = [f(d, bob=b, pose="read", phase=i) for i, b in enumerate((0, -1, -1, 0))]
        out[("blow", d)] = [f(d, bob=2, pose="blow", phase=0), f(d, bob=0, pose="blow", phase=1), f(d, bob=-1, pose="blow", phase=2, flash=True), f(d, bob=-2, pose="blow", phase=3, flash=True)]
        out[("hurt", d)] = [f(d, sway=-4, bob=2, flash=True), f(d, sway=-2, bob=1, phase=1)]
        out[("stunned", d)] = [f(d, pose="kneel", dim=True), f(d, pose="kneel", bob=1, dim=True, phase=1), f(d, pose="kneel", bob=1, dim=True, phase=2)]
    out[("death", "-")] = base.crumble_death(f("side", pose="kneel", flash=True), FOOT, 44)
    return out


# --------------------------------------------------------------------------------- Hollow Keeper
VESTMENT = {pal.ASH_LIGHT: pal.DANGER, pal.ASH: pal.WINE, pal.SLATE: pal.WARM_SHADOW, pal.WINE: pal.WOOD_LIGHT}


def keeper(d, *, bob=0, sway=0, step=0, pose="guard", flash=False, dim=False):
    """One of the Order: the townsfolk's bell of cloth, in the Order's wine, a gilt flame on the hood
    and a rite-spear."""
    c = common.townsfolk(d, bob=bob, sway=sway, step=step, pose="bare" if pose == "bare" else "hold")
    c.recolor({pal.SHADOW: None, pal.NIGHT: None, pal.ASH_BLACK: pal.ASH_BLACK})
    c.recolor(VESTMENT)
    top, hx = 17 + bob, 24 + sway + (4 if d == "side" else 0)
    c.poly([(hx - 3, top), (hx, top - 9), (hx + 3, top)], GILT)
    c.line(hx + 1, top - 5, hx + 2, top - 1, GILT_D)
    c.rect(hx - 5, top, 11, 2, GILT)
    if pose == "guard":
        sx = 35 if d != "side" else 36
        spear(c, sx, FOOT_K, sx, 6)
    elif pose == "back":
        if d == "side":
            spear(c, 4, top + 13, 32, top + 13)
        else:
            spear(c, 34, top - 6 if d == "down" else top + 26, 34, top + 12 if d == "down" else top + 6)
    elif pose != "bare":
        if d == "side":
            spear(c, 16, top + 13, 41, top + 13)
            c.line(22, top + 10, 40, top + 10, GLOW)
        elif d == "down":
            spear(c, 32, top + 8, 32, FOOT_K - 6)
            c.line(35, top + 8, 35, FOOT_K - 4, GLOW)
        else:
            spear(c, 32, top + 14, 32, 5)
    return base.finish(c, 48, 11, flash, dim, foot=FOOT_K)


FOOT_K = 45


def keeper_anims():
    f, out = keeper, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, dim=True), f(d, bob=1), f(d, bob=1, dim=True)]
        out[("walk", d)] = [f(d, step=0), f(d, bob=1, sway=1, step=1), f(d, sway=1, step=2), f(d, step=3), f(d, bob=1, sway=-1, step=4), f(d, sway=-1, step=5)]
        out[("windup", d)] = [f(d, bob=1, pose="back"), f(d, bob=2, sway=-1, pose="back"), f(d, bob=2, sway=-2, pose="back", flash=True)]
        out[("attack", d)] = [f(d, bob=1, sway=2, pose="thrust", flash=True), f(d, bob=1, sway=1, pose="thrust"), f(d, bob=1, pose="thrust")]
        out[("hurt", d)] = [f(d, bob=1, sway=-3, flash=True), f(d, bob=1, sway=-1)]
    out[("death", "-")] = base.crumble_death(f("side", flash=True), FOOT_K, 14)
    return out


base.ORDER = tuple(base.ORDER) + ("blow",)

if __name__ == "__main__":
    write_all({"hollow_celebrant": ("BOSS-03", celebrant_anims, [])}, 96, "Phong cách v2 / C6.4")
    write_all({"hollow_keeper": ("ENM-16", keeper_anims, [])}, 48, "Phong cách v2 / C6.4")
