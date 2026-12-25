#!/usr/bin/env python3
"""Lô A9: the Brood Mother, 80x80, and the Hollow Foreman, 96x96, in three phases. Phong cách v2.

What nothing else in the game has:
- Brood Mother: a dome of split coal plates, wide as three beetles, with a clutch of eggs glowing
  through the splits; long hooked mandibles and a crown of three horns. On her back she shows the
  soft egg belly.
- Hollow Foreman: a walrus moustache of ash under a wide foreman's hat with a dead lamp, a blue
  company coat with brass buttons, the shift ledger chained to his chest, and a coal furnace
  strapped to his back with a chimney higher than the hat.
  Phase 1: buttoned up, furnace banked. Phase 2 (Night Shift): the lamp is lit cold, the ledger
  hangs open, the furnace door is open. Phase 3 (Cave-in): the hat is split, the coat burnt off one
  shoulder, the furnace has burst and burns over his head.

Phase art is played through SpriteAnimator ("idle_p2_down", see BossEnemy.art_phase).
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
import draw_ruins_minibosses as mini  # noqa: E402
from draw_ruins_enemies_v2 import hem, write_all  # noqa: E402

GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
thick, flame = mini.thick, mini.flame
DIRS = ("down", "up", "side")


# ------------------------------------------------------------------------------- Brood Mother
FOOT_B = 77
COAL, COAL_L, COAL_D = pal.STONE_COLD, pal.SLATE, pal.SHADOW_PURPLE


def egg(c, x, y, r, hot):
    """A dark shell with an ember curled inside. Mostly red: bright colours burn out under the glow."""
    c.ellipse(x, y, r, r * 1.15, pal.WARM_SHADOW)
    c.ellipse(x, y, r * 0.86, r, pal.WINE)
    c.ellipse(x - 0.3, y + 0.4, r * 0.62, r * 0.72, pal.EMBER_RED)
    c.ellipse(x - 0.5, y + 0.8, r * 0.34, r * 0.4, pal.FIRE_ORANGE if hot else pal.EMBER_RED)
    c.set(round(x - r * 0.45), round(y - r * 0.6), pal.SKIN_DARK)


def leg(c, x0, y0, x1, y1, x2, y2):
    thick(c, x0, y0, x1, y1, 4, COAL_L, pal.STONE_LIGHT)
    thick(c, x1, y1, x2, y2, 3, COAL_D, COAL_L)
    c.set(x2, y2, pal.ASH_BLACK)


def plate(c, pts, edge_from, edge_to):
    c.poly(pts, COAL)
    c.line(*edge_from, *edge_to, pal.STONE_LIGHT)


def mandible(c, x, y, s, open_, long_=11):
    """A hooked jaw; `s` mirrors it. Points along +y."""
    o = open_
    c.poly([(x, y), (x + s * 4, y), (x + s * (6 + o), y + long_ // 2), (x + s * (1 + o // 2), y + long_ + 1), (x + s * (2 + o), y + long_ // 2 + 1)], pal.ASH_LIGHT)
    c.line(x + s * 4, y, x + s * (6 + o), y + long_ // 2, pal.ASH_WHITE)


def brood(d, *, bob=0, sway=0, step=0, jaw=1, hot=False, pose="stand", flash=False, dim=False):
    c = Canvas(80, 80)
    f = FOOT_B
    legs = [round(2 * math.sin(step * 1.05 + k * 2.1)) for k in range(6)]
    if pose == "flip":                                         # on her back: soft belly, legs in the air
        cx, y = 40, f - 13 + bob
        c.ellipse(cx, y + 3, 32, 11, COAL)
        c.ellipse(cx, y + 1, 32, 9, COAL_L)
        c.ellipse(cx, y - 1, 28, 9, pal.BRICK)
        c.ellipse(cx, y - 2, 26, 8, pal.WOOD_MID)
        for k, (ex, ey) in enumerate(((-18, 0), (-10, 3), (-9, -4), (0, 1), (2, -6), (9, 3), (11, -4), (18, 0))):
            egg(c, cx + ex, y - 2 + ey, 4, (k + step) % 2 == 0)
        for k, (lx, s) in enumerate(((-20, -1), (-10, -1), (0, -1), (6, 1), (14, 1), (22, 1))):
            w = legs[k]
            thick(c, cx + lx, y - 5, cx + lx + s * 3 + w, y - 18, 4, COAL_L, pal.STONE_LIGHT)
            thick(c, cx + lx + s * 3 + w, y - 18, cx + lx - s * 4 + w * 2, y - 27, 3, COAL_D, COAL_L)
        c.ellipse(cx + 32, y + 1, 6, 5, COAL_D)
        c.line(cx + 36, y - 2, cx + 39, y - 9, pal.ASH_LIGHT)
        c.rect(cx + 32, y, 2, 2, GLOW)
        return base.finish(c, 80, 30, flash, dim, foot=f)
    if d == "side":
        cx, y = 34 + sway, f - 24 + bob
        for k, (hx, kx, tx) in enumerate(((-14, -26, -29), (0, -3, -7), (15, 23, 27))):
            leg(c, cx + hx, y + 8, cx + kx + legs[k], y + 9 - (3 if k != 1 else 0), cx + tx + legs[k], f - max(legs[k], 0))
        # Clutch inside, then the split dome over it.
        c.ellipse(cx - 2, y - 4, 30, 23, pal.ASH_BLACK)
        for k, (ex, ey, r) in enumerate(((-22, 4, 5), (-13, 9, 5), (-12, -3, 5), (-2, 7, 6), (-1, -9, 5), (9, 8, 5), (10, -3, 5), (18, 3, 4))):
            egg(c, cx + ex, y + ey, r, hot or (k + step) % 3 == 0)
        for pts, a, b in (
            ([(-32, 0), (-27, -13), (-19, -21), (-17, -9), (-22, 0), (-29, 6)], (-32, 0), (-19, -21)),
            ([(-16, -22), (-3, -27), (-4, -13), (-14, -7)], (-16, -22), (-3, -27)),
            ([(0, -27), (13, -22), (9, -11), (0, -14)], (0, -27), (13, -22)),
            ([(16, -20), (26, -9), (28, 2), (17, -1), (13, -10)], (16, -20), (26, -9)),
            ([(-20, 4), (-7, -5), (-5, 3), (-16, 13)], (-20, 4), (-7, -5)),
            ([(0, -8), (7, -7), (6, 3), (1, 3)], (0, -8), (7, -7)),
        ):
            plate(c, [(cx + px, y + py) for px, py in pts], (cx + a[0], y + a[1]), (cx + b[0], y + b[1]))
        for a in ((-28, -4, -23, -10), (-12, -19, -9, -12), (3, -23, 6, -16), (20, -12, 22, -5)):
            c.line(cx + a[0], y + a[1], cx + a[2], y + a[3], COAL_D)
        # Head low in front, three horns, jaws.
        hx, hy = cx + 31, y + 7 + (4 if pose == "low" else 0)
        for dx, dy, bx in ((-3, -24, -4), (6, -18, 1), (13, -11, 5)):
            c.poly([(hx + bx - 3, hy - 4), (hx + dx + 1, hy + dy), (hx + bx + 3, hy - 5)], pal.ASH)
            c.line(hx + bx - 3, hy - 5, hx + dx, hy + dy, pal.ASH_WHITE)
        c.ellipse(hx, hy, 9, 8, COAL)
        c.ellipse(hx - 1, hy - 3, 8, 4, COAL_L)
        c.rect(hx + 3, hy - 2, 4, 2, pal.ASH_BLACK)
        c.rect(hx + 4, hy - 2, 3, 2, GLOW)
        c.set(hx + 1, hy + 2, GLOW_D)
        for s, o in ((-1, 0), (1, jaw)):
            c.poly([(hx + 6, hy + 2 + s), (hx + 13, hy + 1 + s * (3 + o)), (hx + 14 - o // 2, hy + 7 + s * o), (hx + 11, hy + 4 + s * (1 + o)), (hx + 5, hy + 5 + s)], pal.ASH_LIGHT if s > 0 else pal.ASH)
    else:
        up = d == "up"
        cx, y = 40 + sway, f - 27 + bob
        for k in range(6):
            s = -1 if k < 3 else 1
            r = k % 3
            leg(c, cx + s * 20, y + 2 + r * 5, cx + s * (33 - r), y - 4 + r * 9 + legs[k] // 2, cx + s * (36 - r * 3), f - 13 + r * 6 - max(legs[k], 0))
        c.ellipse(cx, y, 27, 24, pal.ASH_BLACK)
        eggs = ((-16, -8), (0, -15), (15, -8), (-19, 4), (19, 4), (0, -2), (-9, 9), (10, 9)) if up else ((-18, -6), (-7, -15), (8, -15), (18, -6), (0, -5), (-20, 5), (20, 5))
        for k, (ex, ey) in enumerate(eggs):
            egg(c, cx + ex, y + ey, 5, hot or (k + step) % 3 == 0)
        for s in (-1, 1):                                      # wing cases, split down the middle
            for pts, a, b in (
                ([(2, -24), (13, -22), (11, -12), (3, -10)], (2, -24), (13, -22)),
                ([(16, -20), (25, -9), (17, -4), (12, -9)], (16, -20), (25, -9)),
                ([(4, -7), (13, -5), (14, 5), (4, 3)], (4, -7), (13, -5)),
                ([(18, -1), (27, -4), (26, 9), (17, 15), (16, 7)], (18, -1), (27, -4)),
                ([(4, 7), (13, 9), (12, 20), (3, 23)], (4, 7), (13, 9)),
            ):
                plate(c, [(cx + s * px, y + py) for px, py in pts], (cx + s * a[0], y + a[1]), (cx + s * b[0], y + b[1]))
                if s > 0:
                    c.line(cx + b[0], y + b[1], cx + pts[2][0], y + pts[2][1], COAL_D)
        if up:
            for dx, h in ((-8, 9), (0, 14), (8, 9)):
                c.poly([(cx + dx - 3, y - 21), (cx + dx + dx // 3, y - 23 - h), (cx + dx + 3, y - 21)], pal.ASH)
                c.line(cx + dx - 3, y - 22, cx + dx + dx // 3, y - 23 - h, pal.ASH_LIGHT)
            c.ellipse(cx, y - 22, 9, 5, COAL_L)
        else:
            hy = y + 13 + (4 if pose == "low" else 0)
            for dx, h in ((-13, 17), (0, 23), (13, 17)):
                c.poly([(cx + dx // 2 - 3, hy - 5), (cx + dx, hy - 7 - h), (cx + dx // 2 + 3, hy - 5)], pal.ASH)
                c.line(cx + dx // 2 - 3, hy - 5, cx + dx, hy - 7 - h, pal.ASH_WHITE)
            c.ellipse(cx, hy, 13, 8, COAL)
            c.ellipse(cx, hy - 3, 12, 4, COAL_L)
            for s in (-1, 1):
                c.rect(cx + s * 6 - 2, hy - 1, 4, 3, pal.ASH_BLACK)
                c.rect(cx + s * 6 - 1, hy - 1, 3, 2, GLOW)
                c.set(cx + s * 3, hy + 2, GLOW)
                mandible(c, cx + s * 4, hy + 5, s, jaw, 9)
    return base.finish(c, 80, 27, flash, dim, foot=f)


def brood_lay(d, k):
    """Laying: she squats, the split back swells and glows, and an egg slides out behind her."""
    c = brood(d, bob=(1, 3, 4, 2)[k], step=0, jaw=1, hot=k > 0)
    f, r = FOOT_B, (2, 4, 6, 6)[k]
    if d == "side":
        x, y = (9, 7, 6, 5)[k], f - (14, 11, 7, 4)[k]
        c.ellipse(x + 5, y - 2, 7, 6, COAL_D)
        egg(c, x, y, r, True)
        for i in range(3 if k > 1 else 0):
            c.set(x - 3 + i * 3, f + 1 - i % 2, GLOW)
    else:
        x, y = 40, f - (3 if d == "down" else 26) + (0 if d == "down" else -k)
        if d == "down":
            for s in (-1, 1):
                egg(c, x + s * (15 + k * 2), f - 4 + k // 2, r, True)
        else:
            egg(c, x, y + 23, r + 1, True)
    return c


def brood_chew(d, k):
    """Eating the vein: head down in the ore, shards and embers jumping."""
    c = brood(d, bob=2, sway=(0, 2, 1, 3)[k], step=k, jaw=(6, 1, 5, 0)[k], pose="low", hot=k % 2 == 1)
    x, y = (70, FOOT_B - 8) if d == "side" else (40, FOOT_B - 6)
    if d != "up":
        for i, (dx, dy) in enumerate(((-9, -5), (-5, -12), (1, -8), (5, -14), (8, -4), (-2, -17))):
            j = (i + k) % 6
            c.rect(min(x + dx, 77), y + dy - j, 2 + (i + k) % 2, 2, (pal.FIRE_YELLOW, pal.FIRE_ORANGE, pal.STONE_LIGHT, COAL_L)[(i + k) % 4])
        for dx in range(-8, 9, 4):
            c.rect(min(x + dx, 76), y + 5, 3, 3, COAL_L if (dx // 4 + k) % 2 else COAL)
    return c


def brood_dig(d, k):
    """Going under: the body sinks line by line into a boiling heap of earth."""
    src = brood(d, bob=0, step=k * 2, jaw=4, pose="low")
    c, down = Canvas(80, 80), (6, 18, 32, 46)[k]
    f = FOOT_B
    for y in range(80 - down):
        if y + down > f + 1:
            break
        for x in range(80):
            v = src.get(x, y)
            if v is not None and v >= 0:
                c.set(x, y + down, v)
    wide = (26, 32, 34, 28)[k]
    c.ellipse(40, f - 1, wide, 6, pal.ASH_BLACK)
    c.ellipse(40, f - 2, wide - 2, 5, pal.WOOD_DARK)
    c.ellipse(40, f - 4, wide - 8, 3, pal.BRICK)
    for i in range(12):
        a = math.pi * (i + 0.5) / 12
        h = (10, 18, 22, 12)[k] * (0.6 + 0.4 * math.sin(i * 2.3 + k))
        x, y = int(40 - math.cos(a) * (wide - 3)), int(f - 5 - math.sin(a) * h)
        c.rect(x, y, 3 if i % 2 else 2, 3 if i % 3 else 2, (pal.WOOD_MID, pal.BRICK, pal.STONE_LIGHT)[i % 3])
    return c


def brood_anims():
    f, out = brood, {}
    for d in DIRS:
        out[("idle", d)] = [f(d), f(d, step=1, dim=True), f(d, bob=1, jaw=2, step=1), f(d, bob=1, step=2)]
        out[("walk", d)] = [f(d, step=i, bob=i % 2, jaw=1 + i % 2) for i in range(6)]
        out[("windup", d)] = [f(d, bob=1, jaw=3, pose="low"), f(d, bob=2, sway=-1, jaw=5, pose="low", hot=True), f(d, bob=2, sway=-3, jaw=6, pose="low", hot=True, flash=True)]
        out[("attack", d)] = [f(d, bob=1, sway=2, step=1, jaw=6, pose="low", hot=True, flash=True), f(d, bob=2, sway=3, step=3, jaw=5, pose="low", hot=True, flash=True), f(d, bob=1, sway=2, step=5, jaw=6, pose="low", hot=True)]
        out[("hurt", d)] = [f(d, bob=2, sway=-3, jaw=5, flash=True), f(d, bob=1, sway=-1, jaw=3)]
        out[("stunned", d)] = [f(d, bob=3, jaw=0, dim=True), f(d, bob=3, sway=1, jaw=1, dim=True)]
        out[("lay", d)] = [brood_lay(d, k) for k in range(4)]
        out[("chew", d)] = [brood_chew(d, k) for k in range(4)]
        out[("dig", d)] = [brood_dig(d, k) for k in range(4)]
    out[("flipped", "-")] = [f("side", pose="flip", step=i, bob=i % 2) for i in range(4)]
    out[("death", "-")] = base.crumble_death(f("side", pose="flip", flash=True), FOOT_B, 40)
    return out


# ----------------------------------------------------------------------------- Hollow Foreman
FOOT = 93
COAT, COAT_L, COAT_D = pal.STONE_COLD, pal.SLATE, pal.NIGHT      # D1: the blue has gone to ash
IRON, IRON_L, IRON_D = pal.STONE_COLD, pal.STONE_LIGHT, pal.ASH_BLACK
BRASS, BRASS_D = pal.WOOD_LIGHT, pal.WOOD_MID


def furnace(c, x, y, d, ph, phase, life=None):
    """The boiler on his back. (x, y) = top centre of the drum."""
    w, h = (13, 34) if d == "side" else (31, 38)
    x0 = x - w // 2
    # Chimney.
    cx = x + (0 if d == "side" else 11 if d == "down" else -11)
    top = y - 27
    c.rect(cx - 4, top + 3, 8, 28, IRON)
    c.rect(cx - 4, top + 3, 2, 28, IRON_L)
    c.rect(cx - 5, top, 10, 4, pal.SLATE)
    c.rect(cx - 5, top, 10, 1, pal.METAL)
    c.rect(cx - 4, top + 14, 8, 2, pal.BRICK)
    if ph == 3:                                                # burst: the pipe is split and burning
        c.line(cx + 1, top + 5, cx - 1, top + 20, pal.FIRE_YELLOW)
        c.line(cx + 2, top + 5, cx, top + 20, pal.FIRE_ORANGE)
        flame(c, cx, top + 2, 6, phase)
    else:
        for k in range(4) if life is not None else ():         # A10: puffs that climb, widen and thin out
            up = (k * 4 + life * 0.5 * (1 if ph == 1 else 2)) % 16
            r = 1.4 + up * 0.17
            c.ellipse(cx + 2.4 * math.sin(up * 0.45) - up * 0.2, top - 1 - up, r, r * 0.8, (pal.ASH_LIGHT, pal.ASH, pal.ASH, pal.SLATE)[int(up // 4)])
        for k in range(3 if ph == 1 else 4) if life is None else ():     # smoke
            r = 2 + k * 0.8
            c.ellipse(cx + 2 * math.sin(phase * 0.9 + k) - k, top - 3 - k * 4, r, r * 0.8, pal.ASH if k % 2 else pal.SLATE)
        if ph == 2:
            c.rect(cx - 2, top - 1, 4, 2, pal.FIRE_ORANGE)
    if life is not None and ph > 1:                            # sparks thrown out of the pipe
        for k in range(ph):
            up = (life * 2 + k * 5) % 16
            c.set(cx + round(3 * math.sin(up * 0.5 + k * 2)) + k - 1, top - 2 - up, pal.FIRE_YELLOW if up < 6 else pal.FIRE_ORANGE if up < 11 else pal.EMBER_RED)
    # Drum.
    c.rect(x0, y + 3, w, h - 5, IRON)
    c.poly([(x0 + 2, y), (x0 + w - 2, y), (x0 + w, y + 4), (x0, y + 4)], pal.SLATE)
    c.rect(x0, y + 3, 3, h - 5, pal.SLATE)
    c.rect(x0 + 2, y, w - 4, 1, IRON_L)
    for yy in (y + 8, y + h - 7):
        c.rect(x0 - 1, yy, w + 2, 2, pal.BRICK)
        for k in range(x0 + 1, x0 + w, 5):
            c.set(k, yy, BRASS)
    if d == "up":                                              # the door, and what burns behind it
        gx, gy = x - 8, y + 12
        c.rect(gx - 1, gy - 1, 18, 17, IRON_D)
        a, b, core = (pal.EMBER_RED, pal.WARM_SHADOW, pal.EMBER_RED) if ph == 1 else (pal.FIRE_ORANGE, pal.EMBER_RED, pal.FIRE_YELLOW)
        c.rect(gx + 1, gy + 5, 14, 9, b)
        for k in range(4):
            hh = 4 + (k * 3 + phase) % 5 + (ph - 1) * 2
            c.poly([(gx + 1 + k * 4, gy + 14), (gx + 3 + k * 4, gy + 14 - hh), (gx + 5 + k * 4, gy + 14)], a)
            c.poly([(gx + 2 + k * 4, gy + 14), (gx + 3 + k * 4, gy + 14 - hh // 2), (gx + 4 + k * 4, gy + 14)], core)
        for k in range(gx + 3, gx + 15, 4) if ph < 3 else ():
            c.rect(k, gy, 1, 15, IRON_D)
        if ph == 2:                                            # door hanging open
            c.poly([(gx + 17, gy), (gx + 22, gy + 2), (gx + 22, gy + 17), (gx + 17, gy + 15)], pal.SLATE)
        if ph == 3:
            for a_ in ((x - 13, y + 5, x - 9, y + 12), (x + 9, y + 30, x + 14, y + 36), (x + 10, y + 4, x + 13, y + 14)):
                c.line(*a_, pal.FIRE_YELLOW)
                c.line(a_[0] + 1, a_[1], a_[2] + 1, a_[3], pal.FIRE_ORANGE)
    else:
        seam = pal.EMBER_RED if ph == 1 else pal.FIRE_ORANGE
        c.rect(x0 + 1, y + 14, 1 + ph // 2, 12, seam)
        if d == "side":
            c.rect(x0 + 1, y + 13, 5, 12, IRON_D)
            for k in range(3):
                c.rect(x0 + 1, y + 15 + k * 3, 4, 1 + (ph > 1), seam if ph < 3 else pal.FIRE_YELLOW)
        if ph == 3:
            c.line(x0 + 1, y + 5, x0 + 4, y + 11, pal.FIRE_YELLOW)
            c.line(x0 + w - 3, y + 4, x0 + w - 1, y + 10, pal.FIRE_ORANGE)


def hat(c, x, y, d, ph):
    """Wide stiff brim, tall crown, brass band, a miner's lamp. (x, y) = brim centre."""
    b = 14 if d != "side" else 13
    left, right = x - b, x + b
    crown = [(x - 8, y), (x - 7, y - 9), (x - 4, y - 11), (x + 5, y - 11), (x + 8, y - 8), (x + 8, y)]
    if ph == 3:                                                # split: a bite out of brim and crown
        right = x + b - 7
        crown = [(x - 8, y), (x - 7, y - 9), (x - 4, y - 11), (x + 1, y - 11), (x + 2, y - 5), (x + 5, y - 7), (x + 8, y)]
    c.poly([(left, y), (left + 2, y - 2), (right - 2, y - 2), (right, y), (right - 1, y + 2), (left + 1, y + 2)], pal.WOOD_DARK)
    c.rect(left + 2, y - 2, right - left - 4, 1, pal.WOOD_MID)
    for k in (3, 9, 17, 22):                                   # D1: ash has eaten notches into the brim
        if left + k < right - 1:
            c.set(left + k, y + 2, pal.ASH)
            c.set(left + k + 1, y + 1, pal.WARM_SHADOW)
    c.poly(crown, pal.WOOD_DARK)
    c.line(x + 3, y - 10, x + 6, y - 5, pal.WARM_SHADOW)
    c.line(x - 7, y - 9, x - 4, y - 11, pal.WOOD_LIGHT)
    c.rect(x - 7, y - 8, 2, 5, pal.BRICK)
    c.rect(x - 8, y - 4, 16 if ph < 3 else 14, 2, BRASS)
    if d != "up":
        lx = x + (6 if d == "side" else 0)
        c.rect(lx - 3, y - 8, 6, 5, pal.METAL)
        c.rect(lx - 2, y - 7, 4, 3, pal.SLATE if ph == 1 else GLOW)
        if ph >= 2:
            c.set(lx - 1, y - 7, pal.HUSH_BRIGHT)
    if ph == 3:
        for k in range(3):
            c.set(x + 3 + k * 2, y - 6 + k, pal.FIRE_ORANGE if k % 2 else pal.EMBER_RED)


def shovel(c, x0, y0, x1, y1, hot=False):
    """Handle from (x0, y0), blade beyond (x1, y1)."""
    thick(c, x0, y0, x1, y1, 3, pal.BRICK, BRASS)
    n = max(math.hypot(x1 - x0, y1 - y0), 1)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    px, py = -uy, ux
    pt = lambda a, s: (round(x1 + ux * a + px * s), round(y1 + uy * a + py * s))  # noqa: E731
    c.poly([pt(0, -7), pt(0, 7), pt(12, 6), pt(17, 0), pt(12, -6)], pal.STONE_LIGHT if not hot else pal.EMBER_RED)
    c.poly([pt(2, 0), pt(2, 6), pt(11, 5), pt(15, 0)], pal.SLATE if not hot else pal.FIRE_ORANGE)
    c.line(*pt(0, -6), *pt(12, -5), pal.ASH_WHITE if not hot else pal.FIRE_YELLOW)
    c.line(*pt(1, 0), *pt(8, 0), pal.METAL)


def ledger(c, x, y, ph, side=False):
    """The shift book: shut and chained in phase 1, hanging open and written in after."""
    if ph == 1:
        c.rect(x - 5, y - 6, 10, 13, pal.WINE)
        c.rect(x - 5, y - 6, 2, 13, pal.DANGER)
        c.rect(x + 4, y - 5, 1, 12, pal.ASH_LIGHT)
        c.rect(x - 1, y - 3, 4, 3, BRASS)
    else:
        w = 7 if side else 10
        c.poly([(x - w, y - 5), (x, y - 3), (x + w, y - 5), (x + w, y + 8), (x, y + 10), (x - w, y + 8)], pal.WINE)
        c.poly([(x - w + 1, y - 6), (x, y - 4), (x, y + 7), (x - w + 1, y + 6)], pal.ASH_WHITE)
        c.poly([(x, y - 4), (x + w - 1, y - 6), (x + w - 1, y + 6), (x, y + 7)], pal.ASH_LIGHT)
        for k in range(4):
            c.rect(x - w + 3, y - 3 + k * 2, w - 5, 1, GLOW_D if k % 2 else pal.SLATE)
            c.rect(x + 2, y - 3 + k * 2, w - 5, 1, pal.SLATE if k % 2 else GLOW)
        if ph == 3:
            for k in range(3):
                c.rect(x + w - 3 - k, y + 4 + k, 3, 2, (pal.EMBER_RED, pal.FIRE_ORANGE, pal.WARM_SHADOW)[k])


def foreman(d, ph=1, *, bob=0, sway=0, step=-1, phase=0, pose="stand", flash=False, dim=False, life=None):
    """`life` = frame 0..7 of the standing loop (A10): chest, head, smoke, book and coat all move."""
    c = Canvas(96, 96)
    kneel = pose == "kneel"
    cx, top = 48, 33 + bob + (14 if kneel else 0)
    lean = {"charge": 9, "slam": 5, "sweep": 3, "cock": -3}.get(pose, 0) if d == "side" else 0
    if pose == "charge" and d != "side":
        top += 5
    hx = cx + sway + lean
    coat, coat_l, coat_d = COAT, COAT_L, COAT_D
    lifts = (0, 0)
    if step >= 0:
        lifts = ((0, 3), (0, 1), (0, 0), (3, 0), (1, 0), (0, 0))[step % 6]
    if d == "down":
        furnace(c, hx + 1, top + 6, d, ph, phase, life)
    elif d == "side":
        furnace(c, hx - 17, top + 9 - (3 if pose == "charge" else 0), d, ph, phase, life)
    # Boots and legs.
    if kneel:
        c.rect(cx - 13, FOOT - 9, 26, 9, COAT_D)
        c.rect(cx - 16, FOOT - 5, 13, 5, pal.WARM_SHADOW)
        c.rect(cx + 5, FOOT - 5, 12, 5, pal.WARM_SHADOW)
    else:
        spread = 4 if pose in ("cock", "slam", "sweep") else 0
        xs = (cx - 11 - spread, cx + 3 + spread) if d != "side" else (cx - 9 - spread + (lifts[1] - lifts[0]), cx + 1 + spread - (lifts[1] - lifts[0]))
        for k, lx in enumerate(xs):
            l = lifts[k]
            c.rect(lx, top + 38, 8, FOOT - top - 41 - l, COAT_D)
            c.rect(lx, top + 38, 2, FOOT - top - 41 - l, pal.STONE_COLD)
            c.rect(lx - 1, FOOT - 9 - l, 10 + (2 if d == "side" else 0), 9, pal.WARM_SHADOW)
            c.rect(lx - 1, FOOT - 9 - l, 9, 2, pal.SLATE)
            c.rect(lx - 1, FOOT - 1 - l, 11, 1, pal.ASH_BLACK)
    # Coat: broad, bell-skirted, brass-buttoned; a leather apron in front.
    sh = 11 if d == "side" else 16
    sk = 12 if d == "side" else 17
    bottom = FOOT - 12 if not kneel else FOOT - 5
    wv = round(math.sin(phase * 1.05)) if life is None else round(1.4 * math.sin(life * math.pi / 4))
    puff = 0 if life is None else (0, 0, 1, 1, 1, 1, 0, 0)[life]   # ribs open on the breath in
    sh, sk = sh + puff, sk
    c.poly([(hx - sh, top + 13), (hx + sh, top + 13), (hx + sh - 2, top + 32), (cx + sk + wv, bottom), (cx - sk + wv, bottom), (hx - sh + 2, top + 32)], coat)
    c.poly([(hx - sh, top + 13), (hx - sh + 4, top + 13), (hx - sh + 5, top + 32), (cx - sk + 5 + wv, bottom), (cx - sk + wv, bottom), (hx - sh + 2, top + 32)], coat_l)
    c.poly([(hx + sh - 5, top + 13), (hx + sh, top + 13), (hx + sh - 2, top + 32), (cx + sk + wv, bottom), (cx + sk - 5 + wv, bottom)], coat_d)
    if d != "up":
        c.poly([(hx - 5, top + 15), (hx + 7, top + 15), (cx + 9, bottom + 2), (cx - 7, bottom + 2)], pal.WARM_SHADOW)
        c.line(hx - 5, top + 16, cx - 7, bottom + 1, pal.WOOD_DARK)
        for k in range(3):
            c.rect(hx - 9, top + 18 + k * 6, 2, 2, pal.GOLD if k == 0 else BRASS)
            if d == "down":
                c.rect(hx + 10, top + 18 + k * 6, 2, 2, BRASS)
        c.rect(hx - sh + 2, top + 33, sh * 2 - 3, 3, pal.BRICK)
        c.rect(hx - 2, top + 32, 6, 5, BRASS)
        for k in range(5):                                     # the chain he sweeps with, looped at the hip
            c.set(hx - sh + 3 + k * 2, top + 37 + (0, 2, 3, 2, 0)[k], pal.METAL)
            c.set(hx - sh + 4 + k * 2, top + 38 + (0, 2, 3, 2, 0)[k], pal.STONE_LIGHT)
        for a, b in (((8, 22), (5, 27)), ((5, 27), (9, 31))) if ph > 1 else ():
            c.line(hx + a[0], top + a[1], hx + b[0], top + b[1], GLOW)
    hem(c, cx - sk, cx + sk, bottom, phase)
    if ph == 3 and d != "up":                                  # coat burnt off one shoulder: ribs over cold light
        c.poly([(hx + 5, top + 12), (hx + sh, top + 12), (hx + sh - 1, top + 27), (hx + 8, top + 31), (hx + 4, top + 22)], pal.ASH_BLACK)
        for k in range(4):
            c.line(hx + 6, top + 16 + k * 4, hx + sh - 2, top + 14 + k * 4, BODY)
            c.line(hx + 6, top + 17 + k * 4, hx + sh - 2, top + 15 + k * 4, GLOW_D)
        for k in range(4):
            c.set(hx + 4 + k * 3, top + 31 - k * 2, pal.FIRE_ORANGE if k % 2 else pal.EMBER_RED)
    if d == "up":
        c.poly([(hx - 12, top + 12), (hx - 8, top + 12), (cx - 9, top + 46), (cx - 13, top + 46)], pal.BRICK)
        c.poly([(hx + 8, top + 12), (hx + 12, top + 12), (cx + 13, top + 46), (cx + 9, top + 46)], pal.BRICK)
        furnace(c, hx, top + 9, d, ph, phase, life)
    # D1: the cracks of the Hollow, cold, wider with every phase; ash eats the edges of the coat.
    net = [((-10, 18), (-7, 23)), ((-7, 23), (-11, 29)), ((-7, 23), (-3, 26))]
    if ph > 1:
        net += [((-11, 29), (-8, 36)), ((-8, 36), (-12, 43)), ((-3, 26), (0, 31)), ((9, 36), (12, 44))]
    if ph > 2:
        net += [((0, 31), (-3, 38)), ((-3, 38), (2, 46)), ((-12, 43), (-9, 48))]
    if d == "up":
        net = [((-14, 40), (-10, 46)), ((-10, 46), (-13, 51)), ((11, 41), (14, 48))] if not kneel else []
    for a, b in net:
        if kneel and b[1] > 34:
            continue
        k = 0.75 if d == "side" else 1.0
        c.line(round(hx + a[0] * k) + 1, top + a[1], round(hx + b[0] * k) + 1, top + b[1], GLOW_D)
        c.line(round(hx + a[0] * k), top + a[1], round(hx + b[0] * k), top + b[1], GLOW)
    for k in range(5 + 2 * ph):                                # flakes letting go of hem and shoulder
        t = (k * 7 + phase * 2 + (life or 0)) % 23
        side = -1 if k % 2 else 1
        c.set(cx + side * (sk + 1 + (k * 5 + t) % 5), bottom - 4 - (k * 11 + t) % 34, pal.ASH_LIGHT if k % 3 else pal.ASH)
    # Shoulders.
    body_top = top
    top -= puff
    for s in ((-1, 1) if d != "side" else (0,)):
        px = hx + s * 14
        c.ellipse(px, top + 16, 7, 5, coat_l if s <= 0 else coat)
        c.rect(px - 5, top + 12, 9, 2, BRASS if not (ph == 3 and s == 1) else BODY)
    top = body_top + (0 if life is None else (0, 0, 0, -1, -1, 0, 0, 1)[life])      # the head follows late
    # Head: sunken, pale, an ash moustache; the hat hides the brow.
    if d == "down":
        # D1: a dead man's face: hollow sockets, caved cheeks, a jaw that hangs, a crack from brow to chin.
        c.ellipse(hx, top + 5, 8, 7, BODY)
        c.poly([(hx - 6, top + 9), (hx + 6, top + 9), (hx + 4, top + 17), (hx - 4, top + 17)], BODY)
        c.poly([(hx - 7, top + 8), (hx - 4, top + 10), (hx - 4, top + 15), (hx - 6, top + 12)], pal.STONE_COLD)
        c.poly([(hx + 7, top + 8), (hx + 4, top + 10), (hx + 4, top + 15), (hx + 6, top + 12)], pal.STONE_COLD)
        c.rect(hx - 7, top + 1, 15, 3, pal.ASH_BLACK)
        for s in (-1, 1):
            c.ellipse(hx + s * 4, top + 5, 3, 3, pal.ASH_BLACK)
            c.rect(hx + s * 4 - 1, top + 5, 2, 2, GLOW)
        c.rect(hx, top + 8, 1, 2, pal.ASH_BLACK)
        c.rect(hx - 3, top + 12, 7, 2 + 2 * (pose in ("slam", "charge", "sweep", "cock")), pal.ASH_BLACK)
        c.line(hx - 5, top + 11, hx - 1, top + 10, pal.ASH_LIGHT)      # what the ash left of the moustache
        c.line(hx + 1, top + 10, hx + 5, top + 11, pal.ASH_LIGHT)
        c.line(hx - 6, top + 12, hx - 6, top + 15, pal.ASH_LIGHT)
        c.line(hx + 6, top + 12, hx + 6, top + 14, pal.ASH)
        c.line(hx + 2, top + 7, hx + 4, top + 10, GLOW)
        c.line(hx + 4, top + 10, hx + 2, top + 16, GLOW_D if ph == 1 else GLOW)
    elif d == "side":
        c.ellipse(hx + 1, top + 5, 8, 7, BODY)
        c.poly([(hx - 1, top + 8), (hx + 9, top + 8), (hx + 9, top + 16), (hx + 4, top + 17)], BODY)
        c.poly([(hx, top + 8), (hx + 4, top + 10), (hx + 5, top + 15), (hx + 1, top + 12)], pal.STONE_COLD)
        c.rect(hx + 1, top + 1, 8, 3, pal.ASH_BLACK)
        c.ellipse(hx + 6, top + 5, 3, 3, pal.ASH_BLACK)
        c.rect(hx + 6, top + 5, 2, 2, GLOW)
        c.rect(hx + 9, top + 6, 1, 2, BODY)
        c.rect(hx + 6, top + 12, 5, 2 + (pose in ("slam", "charge", "sweep", "cock")), pal.ASH_BLACK)
        c.line(hx + 5, top + 11, hx + 9, top + 10, pal.ASH_LIGHT)
        c.line(hx + 4, top + 12, hx + 4, top + 15, pal.ASH_LIGHT)
        c.line(hx + 3, top + 7, hx + 1, top + 11, GLOW)
        c.line(hx + 1, top + 11, hx + 3, top + 15, GLOW_D if ph == 1 else GLOW)
    else:
        c.ellipse(hx, top + 5, 8, 7, BODY_D)
        c.rect(hx - 7, top + 8, 15, 4, coat_d)
    if d == "up":                                              # the chimney stands in front of the hat
        hat(c, hx, top + 1, d, ph)
        c.rect(hx - 15, top - 18, 8, 27, IRON)
        c.rect(hx - 15, top - 18, 2, 27, IRON_L)
        c.rect(hx - 15, top - 4, 8, 2, pal.BRICK)
        if ph == 3:
            c.line(hx - 10, top - 12, hx - 12, top + 2, pal.FIRE_YELLOW)
    else:
        hat(c, hx, top + 1, d, ph)

    top = body_top

    def arm(x0, y0, x1, y1, bare=False):
        thick(c, x0, y0, x1, y1, 7, coat if not bare else BODY_D, coat_l if not bare else BODY)
        mx, my = (x0 + x1) // 2, (y0 + y1) // 2
        c.line(mx - 2, my - 2, mx + 1, my + 1, GLOW_D)         # the sleeve has split along the arm
        c.line(mx + 1, my + 1, mx, my + 4, GLOW if ph > 1 else GLOW_D)
        c.ellipse(x1, y1, 4, 4, BODY)                          # D1: bare ash hands, no gloves
        c.rect(x1 - 3, y1 + 2, 7, 2, BODY_D)
        c.line(x1 - 1, y1 - 3, x1 + 1, y1 + 1, GLOW)

    s = 1 if d != "up" else -1
    bare = ph == 3
    off = 14 if d != "side" else 3
    hot = ph == 3
    sw = (0, 1, 1, 0, -1, -1)[phase % 6] if life is None else (0, 0, 1, 2, 2, 1, 1, 0)[life]
    bx, by = hx - s * (17 if d != "side" else -15), top + 31 + abs(sw)
    if pose == "stand":
        px = hx + s * (23 if d != "side" else 17)
        shovel(c, px, top + 2, px, FOOT - 19, hot)
        arm(hx + s * off, top + 18, px, top + 27, bare and d != "up")
        if d == "side":
            ledger(c, hx - 1, top + 26 + abs(sw), ph, True)
        elif d == "down":
            arm(hx - off, top + 18, bx, by - 3)
            ledger(c, bx + 2, by + 4, ph)
        else:
            arm(hx + off, top + 18, hx + 18, top + 32)
    elif pose == "cock":                                       # shovel over the head
        if d == "side":
            shovel(c, hx + 13, top - 1, hx - 16, top - 18, hot)
            arm(hx + 4, top + 17, hx + 12, top)
            arm(hx - 2, top + 17, hx + 2, top - 6)
        else:
            shovel(c, hx - s * 17, top - 2, hx + s * 19, top - 15, hot)
            arm(hx - s * off, top + 17, hx - s * 13, top - 1)
            arm(hx + s * off, top + 17, hx + s * 15, top - 8, bare and d != "up")
    elif pose == "slam":
        if d == "side":
            for k in range(22):                                # smear of the blade
                a = -1.9 + k * 0.115
                x, y = hx + 2 + math.cos(a) * 34, top + 20 + math.sin(a) * 34
                c.rect(round(x), round(y), 1 + k // 6, 2 + k // 7, GLOW_D if k < 9 else GLOW)
            shovel(c, hx + 6, top + 26, hx + 24, FOOT - 17, hot)
            arm(hx + 4, top + 18, hx + 13, top + 32)
            arm(hx, top + 18, hx + 8, top + 27)
        else:
            y1 = FOOT - 18 if d == "down" else top + 6
            y0 = top + 24 if d == "down" else top + 34
            for q in (-9, 9):
                c.line(cx + q, y0 - 6, cx + q + q // 3, y1 + 8, GLOW if q < 0 else GLOW_D)
            if d == "down":
                shovel(c, cx, y0, cx, y1, hot)
                arm(hx - off, top + 18, cx - 3, y0 + 9)
                arm(hx + off, top + 18, cx + 3, y0 + 3, bare)
            else:
                arm(hx - off, top + 18, hx - 19, top + 8)
                arm(hx + off, top + 18, hx + 19, top + 8)
        for k in range(8):
            c.rect(cx - 30 + k * 9 + (14 if d == "side" else 0), FOOT - 2 - (k * 5 + phase) % 5, 3, 2, pal.ASH_LIGHT if k % 2 else pal.ASH)
    elif pose == "sweep":                                      # chain whirled at arm's length
        yy0 = top + (33 if d != "up" else 22)
        for k in range(34):
            a = math.pi * (-0.05 + 1.1 * k / 33.0) + (phase * 0.25)
            r = 40 if d != "side" else 36
            x, yy = cx + math.cos(a) * r, yy0 + math.sin(a) * (19 if d != "up" else -16)
            c.rect(round(x) - 1, round(yy) - 1, 3, 3, pal.METAL if k % 2 else pal.STONE_COLD)
            if k % 3 == 0:
                c.set(round(x), round(yy) + 3, GLOW)
        px = hx + s * (27 if d != "side" else 18)
        arm(hx + s * off, top + 18, px, top + 26, bare and d != "up")
        if d != "side":
            arm(hx - s * off, top + 18, hx - s * 26, top + 24)
    elif pose == "charge":                                     # shoulder down, furnace stoked
        if d == "side":
            arm(hx + 4, top + 19, hx + 16, top + 22)
            shovel(c, hx - 2, top + 33, hx + 20, top + 31, hot)
            for k, yy in enumerate((18, 30, 42)):
                c.line(2 + k * 4, top + yy, hx - 27, top + yy, pal.FIRE_ORANGE if k == 0 else pal.ASH_LIGHT)
        else:
            shovel(c, cx - 20, top + 32, cx + 14, top + 32, hot) if d == "down" else None
            arm(hx - off, top + 19, cx - 13, top + 31)
            arm(hx + off, top + 19, cx + 9, top + 31, bare and d != "up")
    elif kneel:
        shovel(c, cx - 38, FOOT - 4, cx - 24, FOOT - 5)
        arm(hx - off, top + 18, cx - 19, FOOT - 6)
        arm(hx + off, top + 18, cx + 18, FOOT - 6, bare and d != "up")
        for k in range(4):
            c.ellipse(hx + (14 if d == "down" else -14) + 2 * math.sin(k + phase), top - 26 - k * 3, 3, 2, pal.ASH_LIGHT if k % 2 else pal.ASH)
    return base.finish(c, 96, 25, flash, dim, foot=FOOT)


def foreman_anims():
    out = {}
    for ph in (1, 2, 3):
        f = lambda d, _p=ph, **k: foreman(d, _p, **k)  # noqa: E731
        sfx = "" if ph == 1 else f"_p{ph}"
        for d in DIRS:
            out[("idle" + sfx, d)] = [f(d, bob=b, phase=i, life=i) for i, b in enumerate((1, 0, -1, -2, -2, -1, 0, 1))]
            out[("walk" + sfx, d)] = [f(d, bob=b, sway=s, step=i, phase=i) for i, (b, s) in enumerate(((0, 0), (1, 1), (1, 1), (0, 0), (1, -1), (1, -1)))]
            out[("windup" + sfx, d)] = [f(d, bob=1, pose="cock"), f(d, bob=0, sway=-1, pose="cock", phase=1), f(d, bob=0, sway=-2, pose="cock", phase=2, flash=True)]
            out[("attack" + sfx, d)] = [f(d, bob=4, sway=2, pose="slam", flash=True), f(d, bob=5, sway=1, pose="slam", phase=1)]
            out[("sweep" + sfx, d)] = [f(d, bob=2, pose="sweep", phase=0, flash=True), f(d, bob=2, sway=1, pose="sweep", phase=1)]
            out[("charge" + sfx, d)] = [f(d, bob=2, step=0, pose="charge", flash=True), f(d, bob=3, step=3, pose="charge", phase=1, flash=True)]
            out[("hurt" + sfx, d)] = [f(d, bob=2, sway=-4, flash=True), f(d, bob=1, sway=-2, phase=1)]
            out[("stunned" + sfx, d)] = [f(d, pose="kneel", dim=True), f(d, pose="kneel", bob=1, dim=True, phase=1)]
    out[("death", "-")] = base.crumble_death(foreman("side", 3, pose="kneel", flash=True), FOOT, 44)
    return out


ACTIONS = ("idle", "walk", "windup", "attack", "sweep", "charge", "hurt", "stunned")
base.ORDER = tuple(base.ORDER) + tuple(a for a in ("flipped", "lay", "chew", "dig", "sweep", "charge") if a not in base.ORDER) + tuple(f"{a}_p{p}" for p in (2, 3) for a in ACTIONS)

if __name__ == "__main__":
    write_all({"brood_mother": ("ENM-17", brood_anims, ["flipped=6", "lay=5", "chew=9", "dig=7"])}, 80, "Phong cách v2 / A9")
    write_all({"hollow_foreman": ("BOSS-01", foreman_anims, [f"idle{s}=7" for s in ("", "_p2", "_p3")] + [f"walk{s}=8" for s in ("_p2", "_p3")])}, 96, "Phong cách v2 / A9")
