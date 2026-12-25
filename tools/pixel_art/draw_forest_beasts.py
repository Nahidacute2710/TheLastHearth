#!/usr/bin/env python3
"""Lô A9: the Ash Forest's creatures. Phong cách v2.

- Ash Wolf 48: ribs and hide, a mane of smouldering ash; low, long, always leaning forward.
- Ash-Eyed Alpha 80: pale as bone, a mane of standing ash-spikes from skull to tail, one ear gone,
  eyes that burn warm (the pack's are cold). Extra animation: howl.
- Hollow Root 48: a stump with a screaming hollow and two branch arms.
- Elder Root 80: a wide old trunk with a brow, a beard of hanging roots, a crown of dead boughs
  and a caged cold heart. Extra animation: line (both arms in the ground).
- Mother Wisp 80: a veiled woman of cold flame with four firefly wings, the lights of her young
  held in her belly. Extra animation: split.
- Ash Antler 96: a stag taller than a house door, lichen hanging from its neck, antlers full of
  small fires. Phase 2: the antlers blaze and the lichen is burnt off. Phase 3: one antler broken,
  the skull bare, the back on fire. Extra animations: charge, roar.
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
from draw_ruins_enemies_v2 import write_all  # noqa: E402

GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
thick, flame = mini.thick, mini.flame
DIRS = ("down", "up", "side")
WALK = ((0, 0), (1, 1), (1, 1), (0, 0), (1, -1), (1, -1))


# -------------------------------------------------------------------------------------- wolves
def wolf(d, *, big=False, bob=0, sway=0, step=-1, pose="stand", phase=0, flash=False, dim=False):
    size = 80 if big else 48
    s = 1.5 if big else 1.0
    f = 77 if big else 45
    c = Canvas(size, size)
    fur, fur_l, fur_d = (pal.ASH, pal.ASH_WHITE, pal.SLATE) if big else (pal.SLATE, pal.STONE_LIGHT, pal.STONE_COLD)
    ember, spark = (pal.FIRE_ORANGE, pal.FIRE_YELLOW) if big else (pal.EMBER_RED, pal.FIRE_ORANGE)
    eye = pal.FIRE_YELLOW if big else GLOW
    cx = size // 2 - (3 if big else 1) + sway
    low = {"crouch": 4, "leap": -5, "lie": 7}.get(pose, 0) * s
    p = lambda x, y: (cx + round(x * s), f + round(y * s + (bob + low if y < -7 else 0)))  # noqa: E731
    limb = lambda a, b, w, col, lt=None: thick(c, *a, *b, max(2, round(w * s)), col, lt)  # noqa: E731

    def mane(points, k0=0):
        """Spikes of ash: (x, y, dx, dy) root and lean; their tips smoulder."""
        for k, (x, y, dx, dy) in enumerate(points):
            w = 2.4
            wob = ((phase + k + k0) % 3) - 1
            a, b, t = p(x - w, y + 1), p(x + w, y + 1), p(x + dx + wob * 0.6, y + dy)
            c.poly([a, t, b], fur_l if k % 2 else pal.ASH_LIGHT if big else fur)
            c.line(*b, *t, fur_d)
            c.set(*t, ember if (k + phase) % 2 else spark)
            if big:
                c.set(t[0], t[1] + 1, ember)

    if d == "side":
        sw = [0, 0, 0, 0] if step < 0 else [round(3.4 * math.sin(step * 1.05 + q)) for q in (0, 3.1, 1.6, 4.7)]
        if pose == "leap":
            legs = ((8, -10, 17, -9, 21, -7), (6, -10, 14, -7, 18, -4), (-10, -12, -18, -8, -23, -5), (-8, -11, -15, -6, -20, -2))
        elif pose == "lie":
            legs = ((8, -6, 14, -2, 18, 0), (5, -6, 10, -2, 14, 0), (-10, -5, -14, -2, -8, 0), (-7, -5, -10, -2, -4, 0))
        else:
            wide = 3 if pose == "crouch" else 0
            legs = ((8, -12, 9 + sw[0] + wide, -6, 9 + sw[0] + wide, 0), (5, -12, 5 + sw[1], -6, 6 + sw[1], 0),
                    (-10, -13, -14 + sw[2] - wide, -7, -11 + sw[2] - wide, 0), (-8, -12, -10 + sw[3], -7, -7 + sw[3], 0))
        for k in (1, 3, 0, 2):
            a = legs[k]
            col, lt = (fur, fur_l) if k in (0, 2) else (fur_d, None)
            limb(p(a[0], a[1]), p(a[2], a[3]), 3, col, lt)
            limb(p(a[2], a[3]), p(a[4], a[5] - 0.5), 2, col, lt)
            q = p(a[4], a[5])
            c.rect(q[0] - 1, q[1] - 1, round(3 * s), 2, pal.ASH_BLACK)
        # Tail: smoke more than fur.
        for k in range(5):
            q = p(-13 - k * 2.2, -17 - k * (1.4 if pose != "leap" else 0.2) + ((phase + k) % 3 - 1) * 0.6)
            c.ellipse(q[0], q[1], (3.2 - k * 0.45) * s, (2.4 - k * 0.3) * s, fur_d if k % 2 else fur)
        c.set(*p(-23, -22), ember)
        # Trunk, tucked at the loins; the rib cage open to the cold inside.
        c.poly([p(-13, -18), p(-4, -18), p(6, -22), p(12, -18), p(10, -9), p(3, -8), p(-5, -12), p(-12, -11)], fur)
        c.poly([p(-12, -12), p(-5, -13), p(3, -10), p(9, -10), p(3, -8), p(-5, -11)], fur_d)
        c.line(*p(-13, -18), *p(-4, -18), fur_l)
        c.line(*p(-4, -18), *p(5, -21), fur_l)
        c.poly([p(-3, -16), p(5, -17), p(6, -11), p(0, -11)], pal.NIGHT)
        for k in range(4):
            c.line(*p(-2 + k * 2.3, -16.5), *p(-0.5 + k * 1.9, -11), pal.ASH_LIGHT if big else BODY)
        c.set(*p(1.6, -13), GLOW)
        c.set(*p(4, -13), GLOW_D)
        # Neck and head.
        hx, hy = {"crouch": (18, -15), "leap": (20, -21), "howl": (13, -28), "lie": (18, -11)}.get(pose, (18, -22))
        limb(p(9, -17), p(hx - 4, hy + 1), 7, fur, fur_l)
        spikes = [(-9, -17, -4, -5), (-5, -18, -4, -6), (-1, -19, -4, -8), (3, -20, -4, -9), (7, -21, -4, -9), (10, -20 + (hy + 22) * 0.6, -4, -9)]
        if not big:
            spikes = [(q[0], q[1], q[2], q[3] * 0.72) for q in spikes[2:]]
        mane(spikes + ([(hx - 5, hy, -5, -6)] if pose != "howl" else [(hx - 6, hy + 5, -6, -3)]))
        if pose == "howl":
            c.poly([p(hx - 4, hy + 5), p(hx - 4, hy - 1), p(hx + 1, hy - 9), p(hx + 4, hy - 8), p(hx + 3, hy - 1), p(hx + 2, hy + 4)], fur)
            c.poly([p(hx + 2, hy + 1), p(hx + 6, hy - 6), p(hx + 8, hy - 4), p(hx + 4, hy + 3)], fur_d)
            c.line(*p(hx - 4, hy - 1), *p(hx + 1, hy - 9), fur_l)
            c.set(*p(hx - 1, hy - 2), eye)
            c.poly([p(hx - 5, hy + 2), p(hx - 10, hy + 1), p(hx - 5, hy + 5)], fur_d)
        else:
            c.poly([p(hx - 5, hy - 3), p(hx, hy - 4), p(hx + 4, hy - 1), p(hx + 9, hy), p(hx + 9, hy + 2), p(hx + 2, hy + 4), p(hx - 4, hy + 4)], fur)
            c.line(*p(hx - 5, hy - 3), *p(hx, hy - 4), fur_l)
            c.line(*p(hx + 4, hy - 1), *p(hx + 9, hy), fur_l)
            c.rect(*p(hx + 8, hy - 0.5), 2, 2, pal.ASH_BLACK)
            jaw = 4 if pose in ("crouch", "leap") else 1
            c.poly([p(hx, hy + 3), p(hx + 7, hy + 2 + jaw * 0.7), p(hx + 6, hy + 3 + jaw * 0.9), p(hx - 1, hy + 5)], fur_d)
            for k in range(2 + big):
                c.set(*p(hx + 3 + k * 2, hy + 3), pal.ASH_WHITE)
            for k, (ex, h) in enumerate(((-4, 6), (-1, 7))):
                if big and k == 0:
                    h = 2                                      # the torn ear
                c.poly([p(hx + ex - 1.5, hy - 2), p(hx + ex - 1, hy - 3 - h), p(hx + ex + 2, hy - 3)], fur_d if k == 0 else fur)
            c.rect(*p(hx + 1.5, hy - 1.6), 1 + big, 1 + big, eye)
            if big:                                            # ash streams from the eye
                for k in range(4):
                    c.set(p(hx + 0.5 - k * 1.6, 0)[0], p(0, hy - 2 - k * 0.7)[1], eye if k < 2 else ember)
    else:
        up = d == "up"
        lift = (0, 0) if step < 0 else ((0, 2), (0, 1), (0, 0), (2, 0), (1, 0), (0, 0))[step % 6]
        for k, sx in enumerate((-1, 1)):
            limb(p(sx * 6.5, -10), p(sx * 7.5, -1 - (lift[1 - k] if not up else lift[k])), 2.6, fur_d)
            limb(p(sx * 4, -11), p(sx * (4.5 if pose != "crouch" else 7), -0.5 - lift[k]), 3, fur, fur_l if sx < 0 else None)
            q = p(sx * (4.5 if pose != "crouch" else 7), -lift[k])
            c.rect(q[0] - 1, q[1] - 1, round(3 * s), 2, pal.ASH_BLACK)
        if up:
            c.poly([p(-8, -9), p(-9, -17), p(-6, -24), p(6, -24), p(9, -17), p(8, -9), p(3, -6), p(-3, -6)], fur)
            c.poly([p(4, -8), p(7, -23), p(9, -17), p(8, -9)], fur_d)
            c.line(*p(-9, -17), *p(-6, -24), fur_l)
            for k in range(4):                                 # spine
                c.rect(*p(-0.6, -21 + k * 3.4), 2, 2, pal.ASH_LIGHT if big else BODY)
            hx, hy = 0, -28 if pose != "crouch" else -24
            for sx, h in ((-1, 6), (1, 6 if not big else 2)):
                c.poly([p(sx * 5, hy + 1), p(sx * 5.5, hy - h), p(sx * 1.5, hy - 1)], fur_d)
            c.ellipse(*p(hx, hy + 2), 5.5 * s, 4.5 * s, fur)
            mane([(-7, -18, -5, -5), (7, -18, 5, -5), (-5, -22, -4, -6), (5, -22, 4, -6), (-2, -24, -2, -7), (2, -24, 2, -7)])
            for k in range(6):
                q = p(math.sin(phase + k * 0.7) * 1.6, -11 + k * 1.7)
                c.ellipse(q[0], q[1], (2.8 - k * 0.3) * s, 1.6 * s, fur_d if k % 2 else fur_l)
        else:
            c.ellipse(*p(0, -15), 9 * s, 8 * s, fur_d)
            hy = {"crouch": -13, "leap": -16, "howl": -26}.get(pose, -19)
            ring = [(math.cos(a) * 5, hy + 2 + math.sin(a) * 4, math.cos(a) * 7, math.sin(a) * 7.5) for a in [math.pi * (0.92 + k * 0.166) for k in range(8)]]
            mane(ring if big else [(x, y, dx * 0.75, dy * 0.75) for x, y, dx, dy in ring])
            c.poly([p(-7, hy + 4), p(7, hy + 4), p(4, -6), p(0, -4), p(-4, -6)], fur)
            c.poly([p(1, hy + 4), p(7, hy + 4), p(4, -6), p(1, -5)], fur_d)
            for k in range(3):
                c.line(*p(-3.5, hy + 8 + k * 2.4), *p(-0.6, hy + 9 + k * 2.4), pal.ASH_LIGHT if big else BODY)
                c.line(*p(3.5, hy + 8 + k * 2.4), *p(0.6, hy + 9 + k * 2.4), BODY_D)
            c.set(*p(0, hy + 10), GLOW)
            for sx, h in ((-1, 7), (1, 7 if not big else 3)):
                c.poly([p(sx * 6, hy), p(sx * 6, hy - h), p(sx * 2, hy - 3)], fur)
                c.line(*p(sx * 5, hy - 1), *p(sx * 5.4, hy - h + 2), fur_d)
            if pose == "howl":
                c.ellipse(*p(0, hy), 5 * s, 6 * s, fur)
                c.ellipse(*p(0, hy - 2), 2 * s, 3 * s, pal.ASH_BLACK)
                c.set(*p(-3, hy + 2), eye)
                c.set(*p(3, hy + 2), eye)
            else:
                c.poly([p(-6, hy - 2), p(-2, hy - 4), p(2, hy - 4), p(6, hy - 2), p(4, hy + 3), p(2, hy + 8), p(-2, hy + 8), p(-4, hy + 3)], fur)
                c.line(*p(-6, hy - 2), *p(-2, hy - 4), fur_l)
                c.poly([p(-1, hy - 3), p(1, hy - 3), p(1.4, hy + 6), p(-1.4, hy + 6)], fur_l)
                c.rect(p(-1.4, 0)[0], p(0, hy + 6)[1], round(3 * s), max(2, round(1.6 * s)), pal.ASH_BLACK)
                for sx in (-1, 1):
                    q = p(sx * 3.4, hy)
                    c.rect(q[0] - 1, q[1], 2 + big, 1 + big, eye)
                    if big:
                        for k in range(3):
                            c.set(q[0] + sx * (1 + k), q[1] - 1 - k, eye if k < 1 else ember)
                if pose in ("crouch", "leap"):
                    c.rect(p(-2, 0)[0], p(0, hy + 8)[1], round(4 * s), round(2.4 * s), pal.WINE)
                    c.set(*p(-1.6, hy + 8.4), pal.ASH_WHITE)
                    c.set(*p(1.6, hy + 8.4), pal.ASH_WHITE)
    if pose == "howl":
        for k in range(3):
            q = p(24 if d == "side" else 0, -40 - k * 3)
            c.rect(q[0] - 2 - k * 2, q[1], 1, 1, pal.ASH_LIGHT)
            c.rect(q[0] + 2 + k * 2, q[1], 1, 1, pal.ASH_LIGHT)
    return base.finish(c, size, round(13 * s), flash, dim, foot=f)


def wolf_anims(big):
    f = lambda d, **k: wolf(d, big=big, **k)  # noqa: E731
    out = {}
    for d in DIRS:
        out[("idle", d)] = [f(d, bob=b, phase=i) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, bob=b, step=i, phase=i) for i, b in enumerate((0, 1, 1, 0, 1, 1))]
        out[("windup", d)] = [f(d, pose="crouch"), f(d, pose="crouch", sway=-1, bob=1, phase=1), f(d, pose="crouch", sway=-2, bob=1, phase=2, flash=True)]
        out[("attack", d)] = [f(d, pose="leap", sway=1, flash=True), f(d, pose="leap", sway=2, phase=1), f(d, pose="leap", sway=1, bob=2, phase=2)]
        out[("hurt", d)] = [f(d, bob=2, sway=-2, flash=True), f(d, bob=1, sway=-1, phase=1)]
        out[("stunned", d)] = [f(d, pose="lie", dim=True), f(d, pose="lie", bob=1, dim=True, phase=1)]
        if big:
            out[("howl", d)] = [f(d, pose="howl", phase=0), f(d, pose="howl", bob=-1, phase=1, flash=True), f(d, pose="howl", phase=2, flash=True), f(d, pose="howl", bob=-1, phase=3, flash=True)]
    out[("death", "-")] = base.crumble_death(f("side", pose="lie", flash=True), 77 if big else 45, 34 if big else 20)
    return out


# --------------------------------------------------------------------------------------- roots
BARK, BARK_L, BARK_D = pal.BRICK, pal.WOOD_MID, pal.WARM_SHADOW


def bough(c, x, y, ang, length, w, depth, seed, col, lt):
    x1, y1 = x + math.cos(ang) * length, y + math.sin(ang) * length
    thick(c, round(x), round(y), round(x1), round(y1), w, col, lt)
    if depth:
        for k, turn in enumerate((-0.55, 0.45)):
            bough(c, x1, y1, ang + turn + math.sin(seed + k * 2.3) * 0.18, length * 0.62, max(1, w - 2 if w > 2 else 1), depth - 1, seed + k + 1, col, lt)


def root_foot(c, x, y, x1, w, f, k):
    """A root crawling out along the ground."""
    pts = [(x, y), ((x + x1) // 2, y + (f - y) * 2 // 3), (x1, f - 1)]
    for a, b, ww in ((pts[0], pts[1], w), (pts[1], pts[2], max(2, w - 2))):
        thick(c, *a, *b, ww, BARK if k % 2 else BARK_D, BARK_L)


def stump(d, *, bob=0, sway=0, arms="hang", phase=0, flash=False, dim=False):
    c, f = Canvas(48, 48), 45
    cx, top = 24 + sway, 19 + bob
    for k, x1 in enumerate((4, 11, 37, 44, 19, 29)):
        root_foot(c, 24 + (x1 - 24) // 3, 37, x1 + (phase + k) % 2, 4, f, k)
    c.poly([(cx - 8, top), (cx + 7, top - 1), (cx + 8, top + 12), (33, f - 3), (15, f - 3), (cx - 9, top + 11)], BARK)
    c.poly([(cx + 3, top), (cx + 7, top - 1), (cx + 8, top + 12), (33, f - 3), (28, f - 3)], BARK_D)
    c.line(cx - 8, top, cx - 9, top + 11, BARK_L)
    c.line(cx - 9, top + 11, 15, f - 4, BARK_L)
    for k in range(5):                                         # splintered crown
        x = cx - 8 + k * 4
        c.poly([(x - 1, top + 2), (x + 1, top - 5 - (k * 5) % 7), (x + 3, top + 2)], BARK if k % 2 else BARK_L)
    for k in (-5, 0, 5):
        c.line(cx + k, top + 3, cx + k + 1, top + 9, BARK_D)
    if d != "up":
        o = 2 if d == "side" else 0
        for s_ in (-1, 1):
            if d == "side" and s_ < 0:
                continue
            c.poly([(cx + o + s_ * 2, top + 7), (cx + o + s_ * 7, top + 4), (cx + o + s_ * 6, top + 9)], pal.ASH_BLACK)
            c.rect(cx + o + s_ * 4 - (s_ < 0), top + 6, 2, 2, GLOW)
        open_ = 9 if arms != "hang" else 6
        c.ellipse(cx + o, top + 11 + open_ / 2, 4, open_ / 2 + 1, pal.ASH_BLACK)
        c.ellipse(cx + o, top + 12 + open_ / 2, 2, open_ / 2 - 1, GLOW if arms != "hang" else GLOW_D)
        for k in (-3, 0, 2):
            c.rect(cx + o + k, top + 10, 1, 3, BARK_L)
    else:
        c.ellipse(cx, top + 12, 3, 5, BARK_D)
        c.line(cx - 4, top + 18, cx, top + 24, GLOW_D)
    c.rect(cx - 9, top + 17, 4, 2, pal.CLOTH_MOSS)
    c.rect(cx + 6, top + 8, 3, 2, pal.CLOTH_MOSS)
    for s_ in (-1, 1):
        x, y = cx + s_ * 8, top + 8
        if arms == "hang":
            bough(c, x, y, math.pi / 2 - s_ * 0.75 + phase * 0.03, 8, 3, 2, s_, BARK, BARK_L)
        elif arms == "up":
            bough(c, x, y, -math.pi / 2 + s_ * 0.5, 9, 3, 2, s_ + phase, BARK, BARK_L)
        else:                                                  # both arms driven into the earth
            thick(c, x, y, x + s_ * 7, y + 8, 4, BARK, BARK_L)
            thick(c, x + s_ * 7, y + 8, x + s_ * 9, f - 1, 3, BARK_D, BARK_L)
            c.rect(x + s_ * 9 - 3, f - 2, 7, 2, pal.ASH)
            c.set(x + s_ * 9, f - 5, GLOW)
    return base.finish(c, 48, 18, flash, dim, foot=f)


def stump_anims():
    out = {}
    for d in DIRS:
        out[("idle", d)] = [stump(d, phase=i, bob=b, dim=i == 2) for i, b in enumerate((0, 0, 1, 1))]
        out[("windup", d)] = [stump(d, arms="up", bob=1), stump(d, arms="up", phase=1, bob=-1), stump(d, arms="up", phase=2, bob=-2, flash=True)]
        out[("attack", d)] = [stump(d, arms="down", bob=3, flash=True), stump(d, arms="down", bob=4, phase=1, flash=True), stump(d, arms="down", bob=3, phase=2)]
        out[("hurt", d)] = [stump(d, sway=-2, bob=1, flash=True), stump(d, sway=-1, phase=1)]
        out[("stunned", d)] = [stump(d, bob=4, dim=True), stump(d, bob=5, dim=True, phase=1)]
    out[("death", "-")] = base.crumble_death(stump("down", flash=True), 45, 22)
    return out


def elder(d, *, bob=0, sway=0, arms="hang", phase=0, flash=False, dim=False, step=0):
    c, f = Canvas(80, 80), 77
    cx, top = 40 + sway, 27 + bob
    for k, x1 in enumerate((3, 12, 66, 76, 22, 57, 33, 46)):
        root_foot(c, 40 + (x1 - 40) // 2, 64, x1 + ((phase + k + step) % 2) * 2, 6, f, k)
    # Crown of dead boughs, wide and low: behind the brow.
    for k, (dx, a, ln, w) in enumerate(((-13, -2.55, 13, 5), (-7, -2.0, 14, 5), (0, -1.55, 13, 5), (8, -1.1, 14, 5), (13, -0.6, 13, 5))):
        bough(c, cx + dx, top + 3, a + math.sin(phase * 0.8 + k) * 0.03, ln, w, 2, k * 1.7, BARK_D if k % 2 else BARK, BARK_L)
    # Trunk: broad as three men.
    c.poly([(cx - 17, top + 2), (cx - 8, top - 3), (cx + 9, top - 3), (cx + 17, top + 2), (cx + 16, top + 26), (61, f - 4), (19, f - 4), (cx - 16, top + 26)], BARK)
    c.poly([(cx + 9, top - 3), (cx + 17, top + 2), (cx + 16, top + 26), (61, f - 4), (51, f - 4), (cx + 9, top + 24)], BARK_D)
    c.line(cx - 17, top + 2, cx - 16, top + 26, BARK_L)
    c.line(cx - 16, top + 26, 19, f - 5, BARK_L)
    c.line(cx - 17, top + 2, cx - 8, top - 3, pal.WOOD_LIGHT)
    for k in range(7):
        x = cx - 13 + k * 4
        c.line(x, top + 4 + (k * 7) % 9, x + (k % 3) - 1, top + 15 + (k * 5) % 11, BARK_D if k < 5 else pal.ASH_BLACK)
    for x, y, w in ((cx - 21, top + 22, 9), (cx - 19, top + 29, 7), (cx + 13, top + 15, 9), (cx + 14, top + 34, 8)):
        c.rect(x, y, w, 2, pal.ASH_LIGHT)                       # shelf fungus
        c.rect(x + 1, y + 2, w - 2, 1, pal.ASH)
    if d == "up":
        c.ellipse(cx, top + 24, 6, 9, BARK_D)
        c.ellipse(cx + 1, top + 24, 4, 7, pal.ASH_BLACK)
        for a in ((-12, 8, -6, 18), (-6, 18, -9, 30), (8, 30, 11, 41)):
            c.line(cx + a[0], top + a[1], cx + a[2], top + a[3], GLOW_D)
        c.rect(cx - 13, top + 32, 10, 3, pal.CLOTH_MOSS)
    else:
        o = 5 if d == "side" else 0
        # Brow, two sunken eyes of cold light, a long nose of wood.
        for s_ in (-1, 1):
            if d == "side" and s_ < 0:
                c.poly([(cx + o - 5, top + 10), (cx + o - 9, top + 8), (cx + o - 9, top + 13)], pal.ASH_BLACK)
                continue
            c.ellipse(cx + o + s_ * 7, top + 11, 4.5, 4, pal.ASH_BLACK)
            c.ellipse(cx + o + s_ * 7, top + 12, 2, 2, GLOW)
            c.set(cx + o + s_ * 7, top + 11, pal.HUSH_BRIGHT)
            c.poly([(cx + o + s_ * 2, top + 10), (cx + o + s_ * 13, top + 3), (cx + o + s_ * 13, top + 8), (cx + o + s_ * 3, top + 12)], BARK_L)
        c.poly([(cx + o - 2, top + 9), (cx + o + 2, top + 9), (cx + o + 4, top + 19), (cx + o - 3, top + 19)], BARK_L)
        c.line(cx + o + 2, top + 9, cx + o + 4, top + 19, BARK_D)
        # The caged heart, low in the trunk.
        c.ellipse(cx + o, top + 34, 8, 8, pal.ASH_BLACK)
        beat = phase % 2 or flash
        c.ellipse(cx + o, top + 34, 5 if beat else 4, 5.5 if beat else 4.5, GLOW_D)
        c.ellipse(cx + o - 1, top + 33, 2.6 if beat else 2, 3, GLOW)
        for k in (-5, -1, 3):
            c.line(cx + o + k, top + 26, cx + o + k + 1, top + 42, BARK_L)
        # Mouth and beard of hanging roots, parted over the heart.
        c.rect(cx + o - 6, top + 21, 13, 3 + (3 if arms != "hang" else 0), pal.ASH_BLACK)
        for k in range(-13, 14, 2):
            if d == "side" and k < -9:
                continue
            ln = 20 - abs(abs(k) - 9) + (k * k) % 5
            x0 = cx + o + k
            sw = round(1.4 * math.sin(phase * 0.9 + k))
            c.line(x0, top + 20, x0 + sw + (1 if k > 0 else -1) * 2, top + 20 + (ln if abs(k) > 6 else 6), (BARK_L, BARK, BARK_D)[k % 3])
    c.rect(cx - 15, top + 1, 9, 2, pal.CLOTH_MOSS)
    c.rect(cx + 6, top - 1, 7, 2, pal.CLOTH_MOSS)
    for s_ in (-1, 1):                                         # arms as thick as a man
        x, y = cx + s_ * 15, top + 13
        if arms == "hang":
            thick(c, x, y, x + s_ * 11, y + 13, 7, BARK if s_ < 0 else BARK_D, BARK_L)
            bough(c, x + s_ * 11, y + 13, math.pi / 2 - s_ * 0.1, 11, 4, 1, s_ + 2, BARK, BARK_L)
        elif arms == "up":
            thick(c, x, y, x + s_ * 11, y - 8, 7, BARK if s_ < 0 else BARK_D, BARK_L)
            bough(c, x + s_ * 11, y - 8, -math.pi / 2 + s_ * 0.3, 10, 5, 2, s_ + phase * 0.3, BARK, BARK_L)
        else:
            thick(c, x, y, x + s_ * 13, y + 8, 7, BARK if s_ < 0 else BARK_D, BARK_L)
            thick(c, x + s_ * 13, y + 8, x + s_ * 15, f - 2, 6, BARK_D, BARK_L)
            for k in range(4):
                c.rect(x + s_ * 15 - 7 + k * 4, f - 2 - (k * 3 + phase) % 5, 3, 2, pal.ASH_LIGHT if k % 2 else pal.ASH)
            c.line(x + s_ * 13, y + 10, x + s_ * 15, f - 6, GLOW if flash else GLOW_D)
    return base.finish(c, 80, 32, flash, dim, foot=f)


def elder_anims():
    out = {}
    for d in DIRS:
        out[("idle", d)] = [elder(d, phase=i, bob=b) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [elder(d, phase=i, step=i, bob=b, sway=s) for i, (b, s) in enumerate(WALK)]
        out[("windup", d)] = [elder(d, arms="up", bob=1), elder(d, arms="up", bob=-1, phase=1), elder(d, arms="up", bob=-2, phase=2, flash=True)]
        out[("attack", d)] = [elder(d, arms="down", bob=4, flash=True), elder(d, arms="down", bob=5, phase=1, flash=True), elder(d, arms="down", bob=4, phase=2)]
        out[("hurt", d)] = [elder(d, sway=-3, bob=2, flash=True), elder(d, sway=-1, bob=1, phase=1)]
        out[("stunned", d)] = [elder(d, bob=7, dim=True), elder(d, bob=8, dim=True, phase=1)]
    out[("death", "-")] = base.crumble_death(elder("down", bob=5, flash=True), 77, 42)
    return out


# -------------------------------------------------------------------------------- Mother Wisp
def wing(c, x, y, s, reach, rise, phase, col, vein):
    """One firefly wing: thin, veined, translucent (every other pixel of the inner field left open)."""
    tip = (x + s * reach, y - rise)
    pts = [(x, y), (x + s * reach // 2, y - rise - 5), tip, (x + s * (reach - 2), y - rise + 7), (x + s * reach // 2, y + 5 - rise // 3)]
    c.poly(pts, col)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        c.line(*a, *b, vein)
    c.line(x, y, *tip, vein)
    c.line(x, y, x + s * (reach - 4), y - rise + 6, vein)
    for k in range(3):
        c.set(x + s * (reach // 2 + k * 5), y - rise // 2 - k * 2, pal.HUSH_BRIGHT)


def mother(d, *, bob=0, sway=0, phase=0, pose="float", flash=False, dim=False):
    c, f = Canvas(80, 80), 77
    cx, top = 40 + sway, 16 + bob
    flap = (0, 5, 8, 4)[phase % 4]
    a, b, deep = GLOW, GLOW_D, pal.CLOTH_BLUE
    if d == "side":
        wing(c, cx - 4, top + 20, -1, 31, 14 - flap, phase, deep, b)
        wing(c, cx - 4, top + 25, -1, 23, -6 - flap // 2, phase, deep, b)
    else:
        spread = 35 if pose != "gather" else 26
        for s_ in (-1, 1):
            wing(c, cx + s_ * 5, top + 25, s_, spread - 9, -7 - flap // 2, phase, deep, b)
            wing(c, cx + s_ * 5, top + 19, s_, spread, 14 - flap, phase, deep, b)
    # Gown: a bell of flame that frays before it reaches the ground.
    wv = round(2 * math.sin(phase * 1.6))
    c.poly([(cx - 7, top + 16), (cx + 7, top + 16), (cx + 12, top + 38), (cx + 9 + wv, f - 9), (cx - 9 + wv, f - 9), (cx - 12, top + 38)], b)
    for k in range(-10, 11, 4):
        ln = 5 + (k * k + phase * 3) % 7
        c.poly([(cx + k - 2 + wv, f - 12), (cx + k + 2 + wv, f - 12), (cx + k + wv + ((phase + k) % 3) - 1, f - 9 + ln - 3)], b if k % 8 else deep)
    c.poly([(cx - 5, top + 17), (cx - 1, top + 17), (cx - 5, f - 14), (cx - 9, f - 14)], a)
    if d == "side":
        c.poly([(cx - 7, top + 17), (cx - 3, top + 17), (cx - 8, f - 11), (cx - 13, f - 14)], deep)
    # Belly lantern: her young.
    if d != "up":
        bx = cx + (3 if d == "side" else 0)
        r = 9 if pose != "gather" else 11
        c.ellipse(bx, top + 34, r, r + 1, pal.NIGHT)
        c.ellipse(bx, top + 34, r - 1, r, pal.CLOTH_BLUE)
        for k, (ex, ey) in enumerate(((-4, -3), (3, -4), (0, 1), (-4, 5), (4, 4))):
            q = (phase + k) % 3
            ex, ey = ex + (q == 1), ey - (q == 2)
            c.ellipse(bx + ex, top + 34 + ey, 2.4, 2.8, a)
            c.rect(bx + ex - 1, top + 33 + ey, 1, 2, pal.NIGHT)
            c.rect(bx + ex + 1, top + 33 + ey, 1, 2, pal.NIGHT)
            c.set(bx + ex, top + 31 + ey, pal.HUSH_BRIGHT)
        if pose == "gather":
            c.ellipse(bx, top + 34, 3, 3, pal.FIRE_CORE)
        for s_ in (-1, 1):                                     # hands folded under it, or flung wide
            if d == "side" and s_ < 0:
                continue
            if pose == "fling":
                thick(c, cx + s_ * 7, top + 20, cx + s_ * 21, top + 17, 3, b, a)
                c.rect(cx + s_ * 21 - 1, top + 14, 3, 5, a)
                flame_cold(c, cx + s_ * 23, top + 13, 4, phase)
            else:
                thick(c, cx + s_ * 8, top + 20, cx + s_ * 13, top + 33, 3, b, a)
                thick(c, cx + s_ * 13, top + 33, bx + s_ * 4, top + 45, 3, a, pal.HUSH_BRIGHT)
    # Hair and veil: flames streaming up and back.
    for k, (dx, h) in enumerate(((-9, 9), (-6, 14), (-2, 17), (2, 15), (6, 13), (9, 8))):
        lean = round(math.sin(phase * 1.3 + k) * 2) - (4 if d == "side" else 0)
        c.poly([(cx + dx - 3, top + 7), (cx + dx + lean, top + 4 - h), (cx + dx + 3, top + 7)], b if k % 2 else deep)
    c.ellipse(cx, top + 8, 9, 10, b)
    c.poly([(cx - 9, top + 8), (cx + 9, top + 8), (cx + 12, top + 24), (cx + 7, top + 20), (cx - 7, top + 20), (cx - 12, top + 24)], b)
    if d != "up":
        o = 3 if d == "side" else 0
        c.ellipse(cx + o, top + 9, 6, 8, pal.HUSH_BRIGHT if not dim else pal.HUSH_MAGIC)
        c.poly([(cx + o - 4, top + 13), (cx + o + 4, top + 13), (cx + o, top + 19)], pal.HUSH_MAGIC)
        for s_ in (-1, 1):                                     # closed, weeping eyes; open when she strikes
            ex = cx + o + s_ * 3
            if pose == "float":
                c.rect(ex - 1, top + 9, 3, 1, pal.NIGHT)
                c.set(ex - s_ * 1, top + 8, pal.STONE_COLD)
            else:
                c.ellipse(ex, top + 9, 1.8, 2.4, pal.NIGHT)
            for k in range(3):
                c.set(ex, top + 11 + k * 2, b)
        c.ellipse(cx + o, top + 14.5, 1.4, 1.2 if pose == "float" else 2.6, pal.NIGHT)
        for k in (-4, -1, 2, 5):                               # beads of the veil
            c.set(cx + o + k, top + 2 - (k == -1 or k == 2), pal.FIRE_CORE)
    else:
        for k in (-6, -2, 2, 6):
            c.line(cx + k, top + 4, cx + k * 3 // 2, top + 24, a if k < 0 else deep)
    for k in range(5):                                         # sparks shed below her
        c.set(cx - 11 + (k * 9 + phase * 5) % 24, f - 7 + (k + phase) % 5, a if k % 2 else b)
    return cold_finish(c, 80, 14, flash, dim, f)


def flame_cold(c, x, y, size, phase):
    mini.FIRE, warm = [pal.CLOTH_BLUE, GLOW_D, GLOW, pal.HUSH_BRIGHT], mini.FIRE
    flame(c, x, y, size, phase)
    mini.FIRE = warm


def cold_finish(c, size, shadow, flash, dim, f):
    import figure_v2 as fv
    if dim:
        c.recolor({GLOW: GLOW_D, GLOW_D: pal.CLOTH_BLUE})
    if flash:
        c.recolor({GLOW: pal.HUSH_BRIGHT, GLOW_D: GLOW})
    fv.selective_outline(c, {GLOW: GLOW_D, GLOW_D: pal.CLOTH_BLUE, pal.CLOTH_BLUE: pal.NIGHT, pal.HUSH_BRIGHT: GLOW}, pal.NIGHT)
    c.shadow(size // 2, f + 1, shadow, 1)
    return c


def mother_anims():
    out, m = {}, mother
    for d in DIRS:
        out[("idle", d)] = [m(d, phase=i, bob=b) for i, b in enumerate((0, 1, 2, 1))]
        out[("walk", d)] = [m(d, phase=i, bob=b, sway=s) for i, (b, s) in enumerate(((0, 0), (1, 1), (2, 1), (1, 0)))]
        out[("windup", d)] = [m(d, pose="gather", bob=2), m(d, pose="gather", bob=3, phase=1), m(d, pose="gather", bob=3, phase=2, flash=True)]
        out[("attack", d)] = [m(d, pose="fling", bob=0, flash=True), m(d, pose="fling", bob=-1, phase=1), m(d, pose="fling", phase=2)]
        out[("hurt", d)] = [m(d, bob=3, sway=-3, pose="fling", flash=True), m(d, bob=2, sway=-1, phase=1)]
        out[("stunned", d)] = [m(d, bob=8, dim=True), m(d, bob=9, dim=True, phase=1)]
    out[("death", "-")] = base.crumble_death(m("down", pose="fling", flash=True), 77, 18)
    return out


# --------------------------------------------------------------------------------- Ash Antler
def antler(c, x, y, s, ph, phase, tilt=0.0, small=False, broken=False, life=None, low=1.0):
    """One antler from its root; `s` = which way it opens, `tilt` leans the whole rack."""
    k = 0.56 if small else 0.86
    beam = [(0, 0), (5, -9), (10, -17), (12, -26), (9, -35)]
    tines = [(1, (12, -8)), (2, (20, -21)), (3, (21, -33)), (3, (3, -30))]
    if broken:
        beam, tines = beam[:3], tines[:1]
    ca, sa = math.cos(tilt), math.sin(tilt)
    q = lambda p: (round(x + (s * p[0] * ca - p[1] * sa) * k), round(y + (s * p[0] * sa + p[1] * ca) * k))  # noqa: E731
    col, lt = ((pal.ASH, pal.ASH_WHITE), (pal.WOOD_LIGHT, pal.FIRE_YELLOW), (pal.BRICK, pal.FIRE_ORANGE))[ph - 1]
    for a, b in zip(beam, beam[1:]):
        thick(c, *q(a), *q(b), 4 if a[1] > -17 else 3, col, lt)
    tips = [beam[-1]]
    for i, t in tines:
        thick(c, *q(beam[i]), *q(t), 2, col, lt)
        tips.append(t)
    if broken:
        e = q(beam[-1])
        c.set(e[0], e[1] - 1, pal.FIRE_YELLOW)
        c.rect(e[0] - 1, e[1], 3, 2, pal.WOOD_DARK)
    size = ((1.7, 4.0, 4.8)[ph - 1]) * (0.8 if small else 1.0) * low
    for i, t in enumerate(tips):
        e = q(t)
        if life is None:
            flame(c, e[0], e[1] + 1, size + (i + phase) % 2 * 0.5, phase + i)
            continue
        # A10: every tine burns at its own beat, and embers let go of it.
        beat = math.sin(life * math.pi / 4 + i * 1.9 + s)
        flame(c, e[0], e[1] + 1, size * (1.0 + 0.28 * beat) + 0.3, life + i)
        if (i + (s > 0)) % 2 == 0 or ph > 1:
            h = (life * 2 + i * 5 + (3 if s > 0 else 0)) % 16
            c.set(e[0] + round(2 * math.sin(h * 0.5 + i)), e[1] - 3 - h, pal.FIRE_YELLOW if h < 5 else pal.FIRE_ORANGE if h < 10 else pal.EMBER_RED)


def stag(d, ph=1, *, bob=0, sway=0, step=-1, phase=0, pose="stand", flash=False, dim=False, life=None, bow=0.0):
    """`life` = frame 0..7 of the standing loop (A10): ribs, neck, ears, breath and flames move.
    `bow` (side only, D2.1) = 0..1: he goes down on one foreleg and lays his head at the light."""
    c, f = Canvas(96, 96), 93
    fur, fur_l, fur_d = ((pal.ASH, pal.ASH_LIGHT, pal.SLATE), (pal.ASH, pal.ASH_LIGHT, pal.STONE_COLD), (pal.SLATE, pal.STONE_LIGHT, pal.STONE_COLD))[ph - 1]
    moss, moss_d = (pal.CLOTH_MOSS, pal.MOSS_STONE) if ph == 1 else (pal.WARM_SHADOW, pal.ASH_BLACK)
    lie = pose == "lie"
    drop = 17 if lie else 0
    if d == "side":
        cx, y = 38 + sway - (6 if pose in ("low", "charge", "swing") else 0) - round(5 * bow), 52 + bob + drop                     # y = line of the back
        gait = [0, 0, 0, 0] if step < 0 else [round(6 * math.sin(step * 1.05 + q)) for q in (0, 3.1, 1.6, 4.7)]
        if pose == "charge":
            gait = [13, 8, -12, -6] if phase % 2 == 0 else [-6, -2, 7, 12]
        rear = pose == "rear"
        for k, (x0, far) in enumerate(((16, 0), (10, 1), (-19, 0), (-13, 1))):
            col, lt = (fur, fur_l) if not far else (fur_d, None)
            front = k < 2
            if lie:
                thick(c, cx + x0, y + 14, cx + x0 + (9 if front else 7), f - 2, 5, col, lt)
                continue
            if rear and front:                                  # forelegs in the air
                thick(c, cx + x0 + 1, y + 6, cx + x0 + 13 - far * 3, y + 4 + far * 5, 5, col, lt)
                thick(c, cx + x0 + 13 - far * 3, y + 4 + far * 5, cx + x0 + 12, y + 17 + far * 4, 4, col, lt)
                c.rect(cx + x0 + 10, y + 17 + far * 4, 5, 4, pal.ASH_BLACK)
                continue
            if bow > 0 and k == 0:                              # the near foreleg folds under him
                knee = y + 14 + round((f - 4 - y - 14) * (0.55 + 0.45 * bow))
                thick(c, cx + x0, y + 12, cx + x0 + 7, knee, 6, col, lt)
                thick(c, cx + x0 + 7, knee, cx + x0 - round(7 * bow), f - 3, 4, col, lt)
                c.rect(cx + x0 - 3 - round(7 * bow), f - 4, 6, 4, pal.ASH_BLACK)
                continue
            if bow > 0 and k == 1:                              # the far one goes out in front
                thick(c, cx + x0, y + 10, cx + x0 + 5 + round(9 * bow), y + 26, 5, col, lt)
                thick(c, cx + x0 + 5 + round(9 * bow), y + 26, cx + x0 + 4 + round(16 * bow), f - 3, 4, col, lt)
                c.rect(cx + x0 + 3 + round(16 * bow), f - 4, 6, 4, pal.ASH_BLACK)
                continue
            g = gait[k]
            kx, ky = cx + x0 + (g // 2 if front else g // 2 - 4), y + 27
            thick(c, cx + x0, y + 12, kx, ky, 6 if front else 7, col, lt)
            thick(c, kx, ky, cx + x0 + g, f - 3, 4, col, lt)
            c.rect(cx + x0 + g - 2, f - 4, 6, 4, pal.ASH_BLACK)
            c.rect(cx + x0 + g - 2, f - 7, 5, 2, moss_d if ph < 3 else pal.EMBER_RED)
        ty = -8 if rear else round(9 * bow)
        # Barrel of the body, high at the withers; ribs with the cold behind them.
        c.poly([(cx - 25, y + 4), (cx - 18, y - 2), (cx + 4, y + ty // 2 - 1), (cx + 17, y - 6 + ty), (cx + 24, y + 3 + ty), (cx + 21, y + 17 + ty // 2), (cx + 4, y + 21), (cx - 13, y + 15), (cx - 24, y + 14)], fur)
        c.poly([(cx + 21, y + 17 + ty // 2), (cx + 4, y + 21), (cx - 13, y + 15), (cx - 24, y + 14), (cx - 12, y + 12), (cx + 6, y + 16), (cx + 22, y + 10 + ty // 2)], fur_d)
        c.line(cx - 25, y + 4, cx - 18, y - 2, fur_l)
        c.line(cx - 18, y - 2, cx + 4, y + ty // 2 - 1, fur_l)
        c.poly([(cx - 5, y + 4), (cx + 12, y + 2 + ty // 2), (cx + 14, y + 14 + ty // 2), (cx, y + 15)], pal.NIGHT)
        for k in range(5):
            c.line(cx - 4 + k * 4, y + 3 + ty * k // 10, cx - 1 + k * 3, y + 15 + ty * k // 12, BODY if ph < 3 else pal.ASH_LIGHT)
            c.set(cx - 1 + k * 3, y + 9, GLOW if (k + phase) % 2 else GLOW_D)
        c.poly([(cx - 25, y + 3), (cx - 31, y + 1), (cx - 27, y + 9)], fur_l)
        # Neck and head.
        nx, ny = cx + 19, y + 1 + ty
        hx, hy = {"low": (cx + 34, y + 7), "charge": (cx + 36, y + 9), "swing": (cx + 33, y + 11), "rear": (cx + 25, y - 28), "lie": (cx + 34, y + 3)}.get(pose, (cx + 30, y - 19))
        if bow > 0:
            hx, hy = cx + 30 + round(2 * bow), y - 19 + round(41 * bow)
        c.poly([(nx - 9, ny - 5), (nx + 5, ny + 11), (hx + 1, hy + 6), (hx - 4, hy - 4)], fur)
        c.line(nx - 9, ny - 5, hx - 4, hy - 4, fur_l)
        for k in range(6):                                      # lichen hanging from the throat and back
            t = k / 5
            bx, by = round(nx + 4 + (hx - nx - 5) * t), round(ny + 10 + (hy + 5 - ny - 10) * t)
            ln = (11 - k if ph == 1 else 5 - k // 2) + (phase + k) % 2
            c.line(bx, by, bx - 1, by + ln, moss if k % 2 else moss_d)
            c.line(bx - 1, by, bx - 2, by + ln - 3, moss_d if k % 2 else moss)
        for k in range(7):
            bx = cx - 20 + k * 6
            by = y - 1 + (ty * k // 9 if k > 3 else 0) - (2 if k > 5 else 0)
            if ph == 3:
                flame(c, bx, by + 1, (3 + (k + phase) % 3) * (1.0 - 0.7 * bow), phase + k)
            elif ph == 1:
                c.rect(bx, by, 5, 2, moss)
                c.line(bx + 2, by, bx + 2 - k % 2, by + 5 + k % 3, moss_d)
            else:
                c.rect(bx, by, 4, 2, moss)
                c.set(bx + 2, by, pal.FIRE_ORANGE if (k + phase) % 2 else pal.EMBER_RED)
        down = pose in ("low", "charge", "swing")
        ua = 0.95 if down else -0.1 if pose == "rear" else 0.35
        if bow > 0:
            ua = 0.35 + 0.75 * bow
        bone = ph == 3
        head, head_l, head_d = (pal.ASH_LIGHT, pal.ASH_WHITE, pal.ASH) if bone else (fur, fur_l, fur_d)
        ux, uy = math.cos(ua), math.sin(ua)
        hp = lambda a, b: (round(hx + a * ux - b * uy), round(hy + a * uy + b * ux))  # noqa: E731
        c.poly([hp(-5, -5), hp(3, -5), hp(14, -2), hp(15, 3), hp(4, 6), hp(-4, 5)], head)
        c.poly([hp(-3, 4), hp(5, 3), hp(15, 1), hp(15, 3), hp(4, 6)], head_d)
        c.line(*hp(-5, -5), *hp(3, -5), head_l)
        c.line(*hp(3, -5), *hp(13, -2), head_l)
        c.rect(*hp(13, -1), 3, 3, pal.ASH_BLACK)
        if bone:
            c.ellipse(*hp(3, -1), 2.6, 2.6, pal.ASH_BLACK)
            for k in range(3):
                c.line(*hp(7 + k * 2, 3), *hp(7 + k * 2, 5), pal.ASH_BLACK)
        c.rect(*hp(3, -2), 2, 2, GLOW)
        c.set(*hp(2, -1), GLOW_D)
        c.poly([hp(-4, -3), hp(-11, -6), hp(-5, 0)], fur_d)
        tilt = 0.8 if down else -0.25 if pose == "rear" else 0.7 * bow
        ax, ay = hp(-3, -4)
        fire = 1.0 - 0.75 * bow
        antler(c, ax + 2, ay, 1, ph, phase + 1, tilt - 0.15, True, life=life, low=fire)
        antler(c, ax - 1, ay, -1 if not down else 1, ph, phase, tilt + (0.1 if not down else -0.45), False, broken=ph == 3, life=life, low=fire)
        if pose == "swing":
            for k in range(26):
                a = -1.25 + k * 0.1
                px, py = cx + 14 + math.cos(a) * 42, y + 8 + math.sin(a) * 36
                c.rect(round(px), round(py), 1 + k // 8, 2 + k // 9, pal.FIRE_ORANGE if k < 10 else pal.FIRE_YELLOW if k < 20 else pal.FIRE_CORE)
        if pose == "charge":
            for k, yy in enumerate((4, 14, 24)):
                c.line(0, y + yy, cx - 30 + k * 3, y + yy, pal.FIRE_ORANGE if k == 0 else pal.ASH_LIGHT)
    else:
        up = d == "up"
        cx, y = 48 + sway, 50 + bob + drop
        lift = (0, 0) if step < 0 else ((0, 4), (0, 2), (0, 0), (4, 0), (2, 0), (0, 0))[step % 6]
        if pose == "charge":
            lift = (7, 0) if phase % 2 == 0 else (0, 7)
        for k, s_ in enumerate((-1, 1)):
            if lie:
                c.rect(cx + s_ * 13 - 5, f - 6, 11, 6, fur_d)
                continue
            thick(c, cx + s_ * 12, y + 14, cx + s_ * 14, f - 8, 5, fur_d)
            c.rect(cx + s_ * 14 - 3, f - 8, 6, 3, pal.ASH_BLACK)
            la = lift[k] + (14 if pose == "rear" and not up else 0)
            thick(c, cx + s_ * 8, y + 12, cx + s_ * 8, f - 4 - la, 6, fur, fur_l)
            c.rect(cx + s_ * 8 - 3, f - 4 - la, 7, 4, pal.ASH_BLACK)
            c.rect(cx + s_ * 8 - 3, f - 7 - la, 6, 2, moss_d if ph < 3 else pal.EMBER_RED)
        puff = 0 if life is None else (0, 0.5, 1, 1.5, 1.5, 1, 0.5, 0)[life]
        c.ellipse(cx, y + 11, 18 + puff, 14 + puff * 0.5, fur)
        c.ellipse(cx + 5, y + 13, 13 + puff, 11, fur_d)
        c.ellipse(cx - 2, y + 10, 14, 11, fur)
        if up:
            for k in range(5):
                c.rect(cx - 1, y - 2 + k * 4, 3, 2, BODY if ph < 3 else pal.ASH_LIGHT)
            c.poly([(cx - 3, y + 12), (cx + 3, y + 12), (cx + 1, y + 21), (cx - 1, y + 21)], fur_l)
        else:
            c.poly([(cx - 8, y + 6), (cx + 8, y + 6), (cx + 6, y + 21), (cx - 6, y + 21)], pal.NIGHT)
            for k in range(4):
                c.line(cx - 8, y + 7 + k * 4, cx - 1, y + 9 + k * 4, BODY if ph < 3 else pal.ASH_LIGHT)
                c.line(cx + 8, y + 7 + k * 4, cx + 1, y + 9 + k * 4, BODY_D)
            c.rect(cx - 1, y + 12, 2, 4, GLOW)
        for k in range(9):                                      # shoulders draped in lichen / fire
            bx = cx - 16 + k * 4
            by = y + 2 + abs(k - 4)
            if ph == 3:
                flame(c, bx, by + 1, 3 + (k + phase) % 3, phase + k)
            else:
                ln = (13 if ph == 1 else 5) - abs(k - 4) + (k * 3 + phase) % 3
                if not up and 2 < k < 6:
                    ln //= 2
                c.line(bx, by, bx, by + ln, moss if k % 2 else moss_d)
                c.line(bx + 1, by, bx + 1, by + ln - 2, moss_d if k % 2 else moss)
                if ph == 2:
                    c.set(bx, by + ln, pal.FIRE_ORANGE if (k + phase) % 2 else pal.EMBER_RED)
        low = {"low": 21, "charge": 24, "swing": 26, "rear": -8, "lie": 12}.get(pose, 0)
        hy = y - 13 + (low if not up else low // 3) + (0 if life is None else (0, 0, 1, 1, 2, 2, 1, 0)[life])   # the head nods late
        c.poly([(cx - 9, y + 5), (cx + 9, y + 5), (cx + 5, min(hy + 4, y)), (cx - 5, min(hy + 4, y))], fur)
        tilt = {"low": 0.2, "charge": 0.25, "swing": 0.2}.get(pose, 0.0)
        lean = 5 if pose == "swing" else 0
        ay = hy - 3
        antler(c, cx - 5 + lean, ay, -1, ph, phase, -tilt * 0.6 - lean * 0.05, life=life)
        antler(c, cx + 5 + lean, ay, 1, ph, phase + 1, tilt * 0.6 - lean * 0.05, broken=ph == 3, life=life)
        for s_ in (-1, 1):
            ear = 3 if life is not None and ((life in (5, 6) and s_ < 0) or (life == 2 and s_ > 0)) else 0     # an ear flicks
            c.poly([(cx + lean + s_ * 5, hy), (cx + lean + s_ * (14 - ear // 3), hy - 2 + ear), (cx + lean + s_ * 6, hy + 4)], fur_d)
        hx = cx + lean
        if up:
            c.ellipse(hx, hy + 1, 6, 6, fur)
            c.ellipse(hx + 2, hy + 2, 4, 5, fur_d)
        else:
            bone = ph == 3
            head, head_l, head_d = (pal.ASH_LIGHT, pal.ASH_WHITE, pal.ASH) if bone else (fur, fur_l, fur_d)
            c.poly([(hx - 7, hy - 3), (hx - 3, hy - 6), (hx + 3, hy - 6), (hx + 7, hy - 3), (hx + 5, hy + 6), (hx + 3, hy + 15), (hx - 3, hy + 15), (hx - 5, hy + 6)], head)
            c.poly([(hx + 3, hy - 6), (hx + 7, hy - 3), (hx + 5, hy + 6), (hx + 3, hy + 15), (hx + 1, hy + 15)], head_d)
            c.line(hx - 1, hy - 5, hx - 1, hy + 11, head_l)
            for s_ in (-1, 1):
                c.ellipse(hx + s_ * 4.5, hy + 2, 2.4 if bone else 1.8, 2.4, pal.ASH_BLACK)
                c.rect(hx + s_ * 4 + (0 if s_ > 0 else -1), hy + 1, 2, 2, GLOW)
            c.rect(hx - 3, hy + 13, 7, 3, pal.ASH_BLACK)
            if life is not None and life >= 4:                  # breath out: cold plumes from the nose
                h = life - 4
                for s_ in (-1, 1):
                    c.ellipse(hx + s_ * (4 + h * 2), hy + 15 + h, 1.5 + h * 0.6, 1.2 + h * 0.4, pal.HUSH_BRIGHT if h < 2 else pal.HOLLOW_LIGHT)
            if pose == "rear":
                c.rect(hx - 2, hy + 16, 5, 4, pal.WINE)
        if pose == "swing":
            yy0 = y + (22 if not up else 0)
            for k in range(30):
                a = math.pi * (0.02 + 0.96 * k / 29)
                c.rect(round(cx + math.cos(a) * 42), round(yy0 + math.sin(a) * (17 if not up else -17)), 1 + k // 9, 2 + k // 9, pal.FIRE_ORANGE if k < 10 else pal.FIRE_YELLOW if k < 22 else pal.FIRE_CORE)
    return base.finish(c, 96, 28, flash, dim, foot=f)


def stag_anims():
    out = {}
    for ph in (1, 2, 3):
        g = lambda d, _p=ph, **k: stag(d, _p, **k)  # noqa: E731
        sfx = "" if ph == 1 else f"_p{ph}"
        for d in DIRS:
            out[("idle" + sfx, d)] = [g(d, bob=b, phase=i, life=i) for i, b in enumerate((1, 0, 0, -1, -1, 0, 0, 1))]
            out[("walk" + sfx, d)] = [g(d, bob=b, step=i, phase=i) for i, (b, _s) in enumerate(WALK)]
            out[("windup" + sfx, d)] = [g(d, bob=1, pose="low"), g(d, bob=2, sway=-1, pose="low", phase=1), g(d, bob=2, sway=-3, pose="low", phase=2, flash=True)]
            out[("attack" + sfx, d)] = [g(d, bob=1, sway=2, pose="swing", flash=True), g(d, bob=2, sway=1, pose="swing", phase=1)]
            out[("charge" + sfx, d)] = [g(d, bob=1, pose="charge", flash=True), g(d, bob=3, pose="charge", phase=1, flash=True)]
            out[("roar" + sfx, d)] = [g(d, pose="rear"), g(d, bob=-1, pose="rear", phase=1), g(d, pose="rear", phase=2, flash=True)]
            out[("hurt" + sfx, d)] = [g(d, bob=2, sway=-4, flash=True), g(d, bob=1, sway=-2, phase=1)]
            out[("stunned" + sfx, d)] = [g(d, pose="lie", dim=True), g(d, pose="lie", bob=1, dim=True, phase=1)]
    # D2.1: the ending. `bow_p3` while Maren holds up the lantern, `bow` when the fire has left him.
    for sfx, ph in (("", 1), ("_p3", 3)):
        out[("bow" + sfx, "side")] = [stag("side", ph, bow=t, phase=i % 3) for i, t in enumerate((0.2, 0.4, 0.6, 0.8, 1.0))]
    out[("death", "-")] = base.crumble_death(stag("side", 3, pose="lie", flash=True), 93, 48)
    return out


ACTIONS = ("idle", "walk", "windup", "attack", "charge", "roar", "hurt", "stunned")
base.ORDER = tuple(base.ORDER) + tuple(a for a in ("howl", "charge", "roar") if a not in base.ORDER) + tuple(f"{a}_p{p}" for p in (2, 3) for a in ACTIONS) + ("bow", "bow_p3")

if __name__ == "__main__":
    NOTE = "Phong cách v2 / A9"
    write_all({"ash_wolf": ("ENM-05", lambda: wolf_anims(False), []), "hollow_root": ("ENM-06", stump_anims, [])}, 48, NOTE)
    write_all({"ash_alpha": ("ENM-18", lambda: wolf_anims(True), []), "elder_root": ("ENM-19", elder_anims, []), "mother_wisp": ("ENM-20", mother_anims, [])}, 80, NOTE)
    write_all({"ash_antler": ("BOSS-02", stag_anims, [f"idle{s}=7" for s in ("", "_p2", "_p3")] + [f"walk{s}=8" for s in ("_p2", "_p3")])}, 96, NOTE)
