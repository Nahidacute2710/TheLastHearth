#!/usr/bin/env python3
"""C6.3: the three mini-bosses of the Vael Ruins, 80x80, Phong cách v2.

Each has one shape nothing else in the Ruins has:
- Hollow Guard-Captain: a wall of a man behind a gate-sized shield, a huge ragged fan crest, a torn
  wine cape, a long bannered spear.
- Name-Scribe: a thin column that never touches the floor, SIX long arms each with a quill, a
  towering split hat, name-ribbons (paper scrolls) circling the body.
- Torchbearer: hunched giant in processional white, candles melted over the shoulders, a blank wax
  mask, a torch as long as he is tall, burning warm: the only warm light among the Hollow.

Extra animations for moves the states cannot tell apart (SpriteAnimator.art_action):
brace/charge/stuck, read, plant/spin. Writes source_art/pixel/enemies/enm_<id>_v2.pxl.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as pal  # noqa: E402
from canvas import Canvas  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402
from draw_ruins_enemies_v2 import hem, spear, write_all  # noqa: E402

FOOT = 77
GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
FIRE = [pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW, pal.FIRE_CORE]


def thick(c, x0, y0, x1, y1, w, col, light=None):
    """Tapered limb / shaft: `w` px wide, lit along the upper-left edge."""
    dx, dy = x1 - x0, y1 - y0
    n = max(abs(dx), abs(dy), 1)
    for k in range(int(n) + 1):
        x, y = x0 + dx * k / n, y0 + dy * k / n
        for q in range(w):
            if abs(dx) > abs(dy):
                c.set(round(x), round(y) - w // 2 + q, light if light is not None and q == 0 else col)
            else:
                c.set(round(x) - w // 2 + q, round(y), light if light is not None and q == 0 else col)


# ------------------------------------------------------------------------------ Guard-Captain
def big_emblem(c, x, y, lit=False):
    a, b = (pal.FIRE_YELLOW, pal.WOOD_LIGHT) if lit else (pal.WOOD_LIGHT, pal.WOOD_MID)
    c.poly([(x, y - 9), (x + 5, y), (x + 3, y + 6), (x - 3, y + 6), (x - 5, y)], a)
    c.poly([(x + 1, y - 5), (x + 5, y), (x + 3, y + 6), (x, y + 6)], b)
    c.poly([(x, y - 2), (x + 2, y + 2), (x, y + 5), (x - 2, y + 2)], pal.WOOD_DARK)
    c.rect(x - 5, y + 8, 11, 2, b)


def gate_shield(c, x, y, w, h, lit=False):
    """The gate of the Hall of Fire torn off its hinges: iron-bound, studded, cracked."""
    c.rect(x, y + 3, w, h - 6, pal.STONE_LIGHT)
    c.poly([(x + 2, y), (x + w - 3, y), (x + w - 1, y + 4), (x, y + 4)], pal.STONE_LIGHT)
    c.poly([(x, y + h - 4), (x + w - 1, y + h - 4), (x + w // 2, y + h + 3)], pal.ASH)
    c.rect(x, y + 3, 2, h - 7, pal.ASH_WHITE)
    c.rect(x + 2, y, w - 5, 1, pal.ASH_WHITE)
    c.rect(x + w - 4, y + 3, 4, h - 7, pal.SLATE)
    for yy in (y + 5, y + h - 9):
        c.rect(x, yy, w, 3, pal.SLATE)
        for xx in range(x + 1, x + w - 1, 4):
            c.set(xx, yy + 1, pal.METAL)
    if w > 12:
        big_emblem(c, x + w // 2, y + h // 2 - 1, lit)
        c.line(x + 4, y + h - 12, x + 9, y + h - 6, GLOW_D)
        c.line(x + 6, y + h - 10, x + 6, y + h - 7, GLOW)
        c.line(x + w - 7, y + 9, x + w - 4, y + 14, GLOW_D)
    else:
        c.rect(x + 3, y + h // 2 - 5, 3, 11, pal.WOOD_LIGHT)
        c.line(x + 3, y + h - 14, x + 6, y + h - 8, GLOW_D)


def crest(c, cx, y, d, sway=0):
    """A fan of tattered plumes, wide from the front, a long tail from the side."""
    if d == "side":
        for k, (dx, dy) in enumerate(((-20, 9), (-19, 2), (-16, -5), (-10, -10), (-3, -12))):
            c.poly([(cx + 2, y + 2), (cx - 4, y + 5), (cx + dx + sway, y + dy)], pal.WINE if k % 2 else pal.DANGER)
    else:
        for k, dx in enumerate((-15, -10, -5, 0, 5, 10, 15)):
            tip = y - 13 + abs(dx) * 3 // 5
            c.poly([(cx + dx // 3 - 2, y + 3), (cx + dx // 3 + 2, y + 3), (cx + dx + sway, tip)], pal.WINE if k % 2 else pal.DANGER)


def swing_arc(c, cx, y, front):
    """The whole spear going round him: a cold crescent under (or over) the shaft."""
    for k in range(30):
        a = math.pi * (0.04 + 0.92 * k / 29.0)
        x, yy = cx + math.cos(a) * 37, y + math.sin(a) * 13 * front
        c.set(round(x), round(yy), GLOW)
        if k % 2:
            c.set(round(x), round(yy) - front, GLOW_D)


def captain(d, *, bob=0, sway=0, legs=(0, 0), pose="march", flash=False, dim=False, shield=True, wave=0):
    c = Canvas(80, 80)
    cx, top = 40 + sway, 19 + bob
    kneel = pose in ("kneel",)
    if kneel:
        top += 11
    lean = {"charge": 6, "brace": -2, "stuck": 4}.get(pose, 0) if d == "side" else 0
    hx = cx + lean
    # Cape behind.
    if d == "side":
        c.poly([(hx - 7, top + 13), (hx - 2, top + 13), (cx - 10, FOOT - 3), (cx - 24 - wave, FOOT - 5 - (6 if pose == "charge" else 0))], pal.WINE)
        c.poly([(hx - 5, top + 14), (hx - 2, top + 14), (cx - 9, FOOT - 3), (cx - 15, FOOT - 4)], pal.WARM_SHADOW)
    else:
        c.poly([(cx - 15, top + 13), (cx + 15, top + 13), (cx + 18 + wave, FOOT - 3), (cx - 18 + wave, FOOT - 3)], pal.WINE if d == "up" else pal.WARM_SHADOW)
        if d == "up":
            for k in (-10, -3, 5, 11):
                c.line(cx + k, top + 18, cx + k + wave + (1 if k > 0 else -1), FOOT - 5, pal.WARM_SHADOW)
            big_emblem(c, cx, top + 30)
        hem(c, cx - 20, cx + 21, FOOT - 3, wave)
        hem(c, cx - 20, cx + 21, FOOT - 4, wave + 1)
    # Legs: thick greaves.
    if not kneel:
        for k, lx in enumerate(((cx - 10, cx + 3) if d != "side" else (cx - 9 - (3 if pose in ("charge", "brace", "stuck") else 0), cx))):
            lift = legs[k]
            c.rect(lx, top + 38, 7, FOOT - top - 38 - lift, pal.STONE_COLD)
            c.rect(lx, top + 40, 2, FOOT - top - 43 - lift, pal.STONE_LIGHT)
            c.rect(lx - 1, FOOT - 5 - lift, 10 if d == "side" else 9, 5, pal.SLATE)
            c.rect(lx - 1, FOOT - 5 - lift, 9, 1, pal.STONE_LIGHT)
    else:
        c.rect(cx - 11, FOOT - 8, 22, 8, pal.STONE_COLD)
        c.rect(cx - 12, FOOT - 5, 11, 5, pal.SLATE)
        c.rect(cx + 4, FOOT - 5, 9, 5, pal.SLATE)
    # Body: a barrel of plate, tabard in dull gold on wine.
    c.poly([(hx - 12, top + 14), (hx + 12, top + 14), (cx + 11, top + 42), (cx - 11, top + 42)], pal.SLATE)
    c.poly([(hx - 12, top + 14), (hx - 6, top + 14), (cx - 7, top + 42), (cx - 11, top + 42)], pal.STONE_LIGHT)
    if d != "up":
        c.poly([(hx - 5, top + 16), (hx + 5, top + 16), (cx + 6, top + 47), (cx - 6, top + 47)], pal.WINE)
        c.line(hx - 5, top + 16, cx - 6, top + 47, pal.WOOD_LIGHT)
        c.line(hx + 5, top + 16, cx + 6, top + 47, pal.WOOD_MID)
        for a, b in (((0, 21), (3, 26)), ((3, 26), (0, 31)), ((3, 26), (6, 28))):
            c.line(hx + a[0], top + a[1], hx + b[0], top + b[1], GLOW)
        c.rect(cx - 11, top + 34, 23, 3, pal.WOOD_DARK)
        c.rect(cx - 2, top + 34, 5, 3, pal.WOOD_LIGHT)
    # Pauldrons: stacked, wide.
    for s in (-1, 1):
        px = hx + s * (13 if d != "side" else 6)
        c.ellipse(px, top + 17, 7, 6, pal.STONE_LIGHT)
        c.ellipse(px + 1, top + 19, 6, 4, pal.SLATE)
        c.rect(px - 5, top + 13, 7, 1, pal.ASH_WHITE)
        c.rect(px - 6, top + 22, 12, 2, pal.WOOD_MID)
    # Helmet.
    crest(c, hx, top - 1, d, -wave)
    c.ellipse(hx, top + 6, 7, 8, pal.STONE_LIGHT)
    c.rect(hx - 7, top + 6, 15, 8, pal.STONE_LIGHT)
    c.rect(hx - 7, top + 3, 2, 10, pal.ASH_WHITE)
    c.rect(hx + 5, top + 5, 3, 9, pal.SLATE)
    if d == "side":
        c.rect(hx + 1, top + 5, 7, 3, pal.ASH_BLACK)
        c.rect(hx + 4, top + 5, 3, 2, GLOW)
        c.line(hx + 3, top + 9, hx + 7, top + 13, pal.SLATE)
    elif d == "down":
        c.rect(hx - 5, top + 5, 11, 3, pal.ASH_BLACK)
        c.rect(hx - 1, top + 7, 3, 7, pal.ASH_BLACK)
        c.rect(hx - 4, top + 5, 3, 2, GLOW)
        c.rect(hx + 2, top + 5, 3, 2, GLOW)
        c.rect(hx - 7, top + 3, 15, 1, pal.WOOD_LIGHT)
    else:
        c.rect(hx - 1, top, 2, 12, pal.WOOD_MID)
    arm = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 5, pal.STONE_COLD, pal.STONE_LIGHT), c.rect(x1 - 3, y1 - 3, 6, 6, BODY))  # noqa: E731
    # Spear and shield.
    if d == "side":
        if pose == "back":
            spear(c, 2, top + 25, cx + 10, top + 25)
            arm(hx - 6, top + 19, hx - 10, top + 25)
        elif pose == "thrust":
            spear(c, cx - 12, top + 25, 73, top + 25)
            arm(hx - 2, top + 19, hx + 12, top + 25)
            c.line(cx - 6, top + 22, 70, top + 22, GLOW)
            c.line(cx + 4, top + 28, 74, top + 28, GLOW_D)
        elif pose == "swing":
            swing_arc(c, cx, top + 30, 1)
            spear(c, cx - 6, top + 31, 76, top + 33)
        elif not kneel and pose != "bare":
            spear(c, cx - 13, FOOT - 2, cx - 13, 6)
            c.poly([(cx - 14, 14), (cx - 25 - wave, 17), (cx - 21, 21), (cx - 25 - wave, 25), (cx - 14, 25)], pal.WINE)
            arm(hx - 7, top + 19, cx - 12, top + 29)
        if shield:
            sx = {"charge": hx + 11, "brace": hx + 7, "stuck": hx + 14, "thrust": cx + 6}.get(pose, hx + 8)
            gate_shield(c, sx, top + 11 + (3 if pose in ("charge", "stuck") else 0), 11, 44 if pose != "stuck" else 41)
            if pose == "stuck":              # both arms hauling on it; rubble at the foot
                thick(c, hx + 2, top + 20, sx, top + 24, 5, pal.STONE_COLD, pal.STONE_LIGHT)
                for k in range(6):
                    c.rect(sx - 4 + k * 4, FOOT - 2 - (k * 5 % 4), 3, 3, pal.ASH_LIGHT if k % 2 else pal.ASH)
            if pose == "charge":             # speed smears
                for k, yy in enumerate((22, 32, 42)):
                    c.line(2 + k * 4, top + yy, hx - 14, top + yy, GLOW if k == 1 else pal.ASH_LIGHT)
        if not shield and not kneel and pose != "bare":         # D3: both hands on the spear
            tx, ty = {"back": (cx + 2, top + 25), "thrust": (hx + 22, top + 26), "swing": (hx + 14, top + 31)}.get(pose, (cx - 11, top + 36))
            arm(hx + 6, top + 20, tx, ty)
        if kneel:
            thick(c, hx + 6, top + 19, cx + 15, FOOT - 3, 5, pal.STONE_COLD, pal.STONE_LIGHT)
            c.rect(cx + 13, FOOT - 5, 6, 5, BODY)
    elif d == "down":
        if pose == "back":
            spear(c, cx + 19, top - 8, cx + 19, top + 26)
            arm(hx + 14, top + 19, cx + 19, top + 14)
        elif pose == "thrust":
            spear(c, cx + 16, top + 18, cx + 16, FOOT - 5)
            arm(hx + 14, top + 19, cx + 16, top + 32)
            c.line(cx + 20, top + 16, cx + 20, FOOT - 3, GLOW)
        elif pose == "swing":
            swing_arc(c, cx, top + 32, 1)
            spear(c, cx + 14, top + 32, 3, top + 38)
            arm(hx + 14, top + 19, cx + 8, top + 33)
        elif not kneel and pose != "bare":
            spear(c, cx + 20, FOOT - 2, cx + 20, 8)
            c.poly([(cx + 21, 14), (cx + 32 + wave, 17), (cx + 28, 21), (cx + 32 + wave, 25), (cx + 21, 25)], pal.WINE)
            arm(hx + 14, top + 19, cx + 20, top + 29)
        if shield:
            off = {"charge": 6, "brace": 3, "stuck": 9}.get(pose, 0)
            wide = pose in ("charge", "brace", "stuck")
            gate_shield(c, cx - (12 if wide else 22), top + 15 + off, 24, 42 - off, lit=pose == "stuck")
        if not shield and not kneel and pose != "bare":
            tx, ty = {"back": (cx + 15, top + 22), "thrust": (cx + 13, top + 26), "swing": (cx - 7, top + 35)}.get(pose, (cx - 14, top + 33))
            arm(hx - 14, top + 19, tx, ty)
        if kneel:
            thick(c, hx - 14, top + 19, cx - 16, FOOT - 3, 5, pal.STONE_COLD, pal.STONE_LIGHT)
            thick(c, hx + 14, top + 19, cx + 16, FOOT - 3, 5, pal.STONE_COLD, pal.SLATE)
    else:
        if pose == "thrust":
            spear(c, cx + 16, top + 20, cx + 16, 3)
        elif pose == "swing":
            swing_arc(c, cx, top + 20, -1)
            spear(c, cx - 14, top + 24, 77, top + 18)
        elif not kneel and pose != "bare":
            spear(c, cx + 20, FOOT - 2, cx + 20, 8 + (8 if pose == "back" else 0))
        if pose != "bare":
            arm(hx + 14, top + 19, cx + 19, top + 27)
        if shield:
            c.rect(cx - 25, top + 18, 7, 34, pal.SLATE)
            c.rect(cx - 25, top + 18, 2, 34, pal.STONE_LIGHT)
    return base.finish(c, 80, 20, flash, dim, foot=FOOT)


def captain_anims():
    f, out = captain, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, dim=True, wave=1), f(d, bob=1, wave=1), f(d, bob=1, dim=True)]
        out[("walk", d)] = [f(d, legs=(0, 3), wave=1), f(d, bob=1, legs=(0, 1)), f(d, wave=-1), f(d, legs=(3, 0), wave=-1), f(d, bob=1, legs=(1, 0)), f(d, wave=1)]
        out[("windup", d)] = [f(d, bob=1, pose="back"), f(d, bob=2, sway=-1, pose="back"), f(d, bob=2, sway=-2, pose="back", flash=True)]
        out[("attack", d)] = [f(d, bob=1, sway=2, pose="thrust", flash=True), f(d, bob=1, sway=3, pose="thrust"), f(d, bob=1, pose="thrust")]
        out[("brace", d)] = [f(d, bob=2, pose="brace"), f(d, bob=3, sway=-1, pose="brace"), f(d, bob=4, sway=-2, pose="brace", flash=True), f(d, bob=4, sway=-3, pose="brace", flash=True)]
        out[("charge", d)] = [f(d, bob=3, sway=1, pose="charge", legs=(0, 4), wave=3, flash=True), f(d, bob=2, sway=1, pose="charge", legs=(4, 0), wave=5, flash=True)]
        out[("stuck", d)] = [f(d, bob=3, pose="stuck"), f(d, bob=4, sway=-1, pose="stuck", dim=True), f(d, bob=3, sway=-2, pose="stuck"), f(d, bob=4, sway=-1, pose="stuck", dim=True)]
        out[("hurt", d)] = [f(d, sway=-3, bob=2, flash=True), f(d, sway=-1, bob=1)]
        out[("stunned", d)] = [f(d, pose="kneel", shield=False, dim=True), f(d, bob=1, pose="kneel", shield=False, dim=True, wave=1)]
        # D3: phase 2, the gate thrown away, the spear in both hands.
        b = lambda **kw: f(d, shield=False, **kw)  # noqa: E731
        out[("idle_p2", d)] = [b(sway=1), b(sway=1, wave=2), b(bob=1, wave=2), b(bob=1)]
        out[("walk_p2", d)] = [b(legs=(0, 4), wave=2), b(bob=1, legs=(0, 1), wave=3), b(wave=1), b(legs=(4, 0), wave=2), b(bob=1, legs=(1, 0), wave=3), b(wave=1)]
        out[("windup_p2", d)] = [b(bob=1, pose="back"), b(bob=2, sway=-2, pose="back"), b(bob=3, sway=-3, pose="back", flash=True)]
        out[("attack_p2", d)] = [b(bob=1, sway=3, pose="thrust", flash=True), b(bob=1, sway=4, pose="thrust"), b(bob=1, sway=1, pose="thrust")]
        out[("hurt_p2", d)] = [b(sway=-3, bob=2, flash=True), b(sway=-1, bob=1)]
        out[("swing", d)] = [b(bob=2, sway=2, pose="swing", flash=True), b(bob=2, sway=3, pose="swing"), b(bob=1, pose="swing", dim=True)]
        out[("leap", d)] = [b(bob=-3, pose="charge", legs=(6, 3), wave=5, flash=True), b(bob=-4, pose="charge", legs=(3, 6), wave=6, flash=True)]
    out[("kneel", "-")] = [f("down", pose="kneel", shield=False)]
    out[("death", "-")] = base.crumble_death(f("side", pose="kneel", shield=False, flash=True), FOOT, 30)
    return out


# -------------------------------------------------------------------------------- Name-Scribe
def scroll(c, cx, y, rx, ry, a0, a1, phase=0):
    """A ribbon of paper covered in names, circling the body."""
    last = None
    n = 40
    for k in range(n + 1):
        a = a0 + (a1 - a0) * k / n
        x, yy = round(cx + rx * math.cos(a)), round(y + ry * math.sin(a))
        for q in range(5):
            c.set(x, yy + q, pal.ASH_WHITE if q < 4 else pal.WOOD_LIGHT)
        if (k + phase) % 3 != 0 and last != x:
            c.set(x, yy + 1, pal.SLATE)
            c.set(x, yy + 3 if k % 2 else yy + 2, pal.SLATE)
        last = x


def quill(c, x, y, s, wet=0):
    c.line(x, y, x + s * 4, y - 7, pal.ASH_WHITE)
    c.line(x + s, y, x + s * 5, y - 6, pal.ASH_LIGHT)
    c.set(x, y + 1, pal.ASH_BLACK)
    if wet:
        c.set(x - s, y + 2, GLOW)
        c.set(x, y + 3, pal.FIRE_YELLOW)


def big_book(c, cx, y, d, lit):
    page, page_d = (pal.FIRE_CORE, pal.FIRE_YELLOW) if lit else (pal.ASH_WHITE, pal.ASH_LIGHT)
    if d == "side":
        c.poly([(cx + 8, y + 2), (cx + 28, y - 4), (cx + 30, y + 6), (cx + 10, y + 13)], pal.WOOD_DARK)
        c.poly([(cx + 9, y + 1), (cx + 27, y - 4), (cx + 28, y + 3), (cx + 11, y + 10)], page)
        for k in range(3):
            c.line(cx + 12, y + 3 + k * 2, cx + 24, y - 1 + k * 2, pal.SLATE if not lit else pal.EMBER_RED)
    else:
        c.poly([(cx - 17, y), (cx, y + 4), (cx + 17, y), (cx + 17, y + 13), (cx, y + 17), (cx - 17, y + 13)], pal.WOOD_DARK)
        c.poly([(cx - 16, y - 1), (cx - 1, y + 3), (cx - 1, y + 14), (cx - 16, y + 10)], page)
        c.poly([(cx + 1, y + 3), (cx + 16, y - 1), (cx + 16, y + 10), (cx + 1, y + 14)], page_d)
        ink = pal.SLATE if not lit else pal.EMBER_RED
        for k in range(3):
            c.line(cx - 13, y + 2 + k * 3, cx - 4, y + 4 + k * 3, ink)
            c.line(cx + 4, y + 4 + k * 3, cx + 13, y + 2 + k * 3, ink)


def name_scribe(d, *, bob=0, sway=0, phase=0, pose="calm", flash=False, dim=False):
    c = Canvas(80, 80)
    cx, top = 40 + sway, 20 + bob
    robe, robe_l, robe_d = pal.SHADOW_PURPLE, pal.CLOTH_BLUE, pal.ASH_BLACK
    gold = pal.WOOD_LIGHT
    # Back half of the ribbon.
    scroll(c, cx, top + 30, 21, 6, math.pi * 1.05, math.pi * 1.95, phase)
    # Body: a thin column ending in rags well above the floor.
    w = 7 if d == "side" else 9
    c.poly([(cx - w, top + 13), (cx + w, top + 13), (cx + w - 2, top + 32), (cx + 5, FOOT - 11), (cx - 1, FOOT - 5), (cx - 7, FOOT - 12), (cx - w + 1, top + 32)], robe)
    c.poly([(cx - w, top + 13), (cx - w + 4, top + 13), (cx - 3, FOOT - 14), (cx - 6, FOOT - 13), (cx - w + 1, top + 32)], robe_l)
    for k, dx in enumerate((-5, -1, 3)):
        n = (phase + k) % 3
        c.poly([(cx + dx - 2, FOOT - 15), (cx + dx + 2, FOOT - 15), (cx + dx + n - 1, FOOT - 6 + n)], robe_d if k % 2 else robe)
    c.rect(cx - 1 if d != "side" else cx + 2, top + 15, 2, 30, gold)
    c.rect(cx - w, top + 13, w * 2, 2, gold)
    if d != "up":
        c.line(cx - 4, top + 24, cx - 6, top + 29, GLOW_D)
        c.line(cx - 6, top + 29, cx - 3, top + 33, GLOW)
    # Tall split hat, two horns of cloth with tassels.
    ph = phase % 2
    c.poly([(cx - 8, top + 4), (cx - 3, top - 2), (cx - 12, top - 17 + ph), (cx - 15, top - 15 + ph)], robe_l)
    c.poly([(cx + 8, top + 4), (cx + 2, top - 2), (cx + 11, top - 18 + ph), (cx + 14, top - 15 + ph)], robe)
    c.poly([(cx - 8, top + 5), (cx - 4, top - 8), (cx + 4, top - 8), (cx + 8, top + 5)], robe)
    c.line(cx - 7, top + 3, cx - 4, top - 7, robe_l)
    c.rect(cx - 9, top + 3, 19, 3, gold)
    c.rect(cx - 9, top + 5, 19, 1, pal.WOOD_MID)
    for sx, ty in ((cx - 15, top - 15), (cx + 13, top - 16)):
        c.rect(sx, ty + ph, 2, 5, gold)
    # Face: a long pale mask, three eyes, no mouth (he reads without one).
    if d == "down":
        c.poly([(cx - 5, top + 6), (cx + 5, top + 6), (cx + 4, top + 13), (cx, top + 18), (cx - 4, top + 13)], pal.ASH_LIGHT)
        c.rect(cx - 4, top + 9, 3, 2, pal.ASH_BLACK)
        c.rect(cx + 2, top + 9, 3, 2, pal.ASH_BLACK)
        c.set(cx - 3, top + 9, GLOW)
        c.set(cx + 3, top + 9, GLOW)
        c.set(cx, top + 7, GLOW)
        c.line(cx - 3, top + 11, cx - 3, top + 15, pal.ASH_BLACK)      # ink tears
        c.line(cx + 3, top + 11, cx + 3, top + 14, pal.ASH_BLACK)
    elif d == "side":
        c.poly([(cx, top + 6), (cx + 7, top + 6), (cx + 8, top + 12), (cx + 6, top + 18), (cx + 1, top + 13)], pal.ASH_LIGHT)
        c.rect(cx + 4, top + 9, 3, 2, pal.ASH_BLACK)
        c.set(cx + 5, top + 9, GLOW)
        c.line(cx + 5, top + 11, cx + 5, top + 15, pal.ASH_BLACK)
    else:
        c.rect(cx - 5, top + 6, 11, 8, robe_l)
        c.line(cx, top + 6, cx, top + 13, robe_d)
    # Front half of the ribbon.
    if pose != "blind":
        scroll(c, cx, top + 30, 21, 6, math.pi * 0.05, math.pi * 0.95, phase + 1)
    # Six arms: thin sleeves, long grey hands. Joints chosen per pose.
    sides = (-1, 1)
    spread = {"calm": ((17, 14, 21, 22), (19, 25, 24, 33), (14, 33, 19, 44)),
              "raise": ((16, 6, 24, -8), (22, 14, 31, 5), (22, 27, 31, 21)),
              "slash": ((20, 22, 29, 34), (18, 30, 25, 42), (13, 36, 17, 48)),
              "read": ((18, 10, 27, 2), (22, 21, 31, 14), (13, 30, 12, 34)),
              "bare": (),
              "blind": ((14, 26, 23, 40), (13, 33, 27, 47), (10, 40, 17, 53))}[pose]
    wig = [0, 1, 0, -1][phase % 4]
    for i, (ex, ey, hx, hy) in enumerate(spread):
        for s in sides:
            k = 0.62 if d == "side" and s < 0 else 1.0
            yy = wig if (i + (s > 0)) % 2 else -wig
            sh = top + 16 + i * 4
            col = robe if s > 0 else robe_l
            thick(c, cx + s * 6, sh, cx + s * ex * k, top + ey + yy, 4, col, pal.HOLLOW_MID)
            thick(c, cx + s * ex * k, top + ey + yy, cx + s * hx * k, top + hy + yy, 3, col, pal.HOLLOW_MID)
            gx, gy = round(cx + s * hx * k), round(top + hy + yy)
            c.rect(gx - 1, gy - 1, 4, 4, BODY)
            if pose in ("calm", "raise", "slash") or (pose == "read" and i < 2):
                quill(c, gx + s, gy, s, wet=pose == "raise")
    if pose == "raise":                      # names lifting off the quills
        for k in range(9):
            x = 10 + (k * 17 + phase * 5) % 60
            y = 6 + (k * 11 + phase * 7) % 20
            c.rect(x, y, 2, 1, GLOW if k % 3 else pal.FIRE_YELLOW)
            c.set(x + 1, y + 2, GLOW_D)
    if pose == "slash":
        for s in sides:
            c.line(cx + s * 22, top + 12, cx + s * 33, top + 36, GLOW)
    if pose == "read" and d != "up":
        big_book(c, cx, top + 26, d, True)
    elif pose == "calm" and d == "down":     # closed book chained at the waist
        c.rect(cx - 5, top + 38, 10, 8, pal.WOOD_DARK)
        c.rect(cx - 4, top + 38, 8, 2, pal.ASH_LIGHT)
        c.rect(cx - 1, top + 41, 3, 3, gold)
    elif pose == "blind":                    # the book lies open on the floor
        c.poly([(cx + 6, FOOT - 3), (cx + 13, FOOT - 5), (cx + 21, FOOT - 3), (cx + 13, FOOT - 1)], pal.WOOD_DARK)
        c.poly([(cx + 7, FOOT - 4), (cx + 13, FOOT - 5), (cx + 13, FOOT - 2)], pal.ASH_WHITE)
        c.poly([(cx + 14, FOOT - 5), (cx + 20, FOOT - 4), (cx + 14, FOOT - 2)], pal.ASH_LIGHT)
    return base.finish(c, 80, 10, flash, dim, foot=FOOT)


def name_scribe_anims():
    f, out = name_scribe, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i) for i, b in enumerate((0, 1, 2, 1))]
        out[("walk", d)] = [f(d, bob=b, sway=s, phase=i) for i, (b, s) in enumerate(((0, 0), (1, 1), (2, 1), (2, 0), (1, -1), (0, -1)))]
        out[("windup", d)] = [f(d, pose="calm", bob=2), f(d, pose="raise", phase=1), f(d, pose="raise", bob=-1, phase=2, flash=True), f(d, pose="raise", bob=-1, phase=3, flash=True)]
        out[("attack", d)] = [f(d, pose="slash", bob=2, flash=True), f(d, pose="slash", bob=3, phase=1)]
        out[("read", d)] = [f(d, pose="read", bob=b, phase=i, flash=i % 2 == 0) for i, b in enumerate((0, 1, 1, 0))]
        out[("hurt", d)] = [f(d, sway=-4, bob=2, flash=True), f(d, sway=-2, bob=1, phase=1)]
        out[("stunned", d)] = [f(d, pose="blind", bob=3, phase=i, sway=s, dim=True) for i, s in enumerate((-1, 0, 1, 0))]
    out[("kneel", "-")] = [f("down", pose="blind", bob=6, phase=i) for i in (0, 1)]
    out[("death", "-")] = base.crumble_death(f("side", pose="blind", flash=True), FOOT, 22)
    return out


# -------------------------------------------------------------------------------- Torchbearer
def flame(c, x, y, size, phase, ang=0.0):
    """Layered flame rising from (x, y); `ang` leans it (swung torch)."""
    for k, col in enumerate(FIRE):
        r = size * (1.0 - k * 0.24)
        lean = math.sin(phase * 1.7 + k) * size * 0.18 + ang * size
        c.ellipse(x + lean * 0.3, y - r * 0.5, r * 0.62, r * 0.7, col)
        tip = y - r * (1.9 + 0.2 * ((phase + k) % 2))
        c.poly([(round(px), round(py)) for px, py in ((x - r * 0.55, y - r * 0.6), (x + lean, tip), (x + r * 0.55, y - r * 0.6))], col)
    for k in range(3):
        c.set(round(x + (k - 1) * size * 0.6 + phase % 3), round(y - size * (2 + 0.35 * ((k + phase) % 3))), FIRE[1 + k % 2])


def torch(c, x0, y0, x1, y1, phase, both=False, ang=0.0):
    thick(c, x0, y0, x1, y1, 4, pal.BRICK, pal.WOOD_LIGHT)
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for t in (0.25, 0.5):
        x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
        c.rect(x - 2, y - 2, 5, 3, pal.WOOD_LIGHT)
    for (ex, ey), on in (((x1, y1), True), ((x0, y0), both)):
        if on:
            c.rect(ex - 5, ey - 2, 11, 5, pal.SLATE)        # iron basket
            c.rect(ex - 5, ey - 2, 11, 1, pal.METAL)
            flame(c, ex, ey - 2, 8, phase, ang)


def torchbearer(d, *, bob=0, sway=0, legs=(0, 0), pose="hold", phase=0, flash=False, dim=False):
    c = Canvas(80, 80)
    kneel = pose == "kneel"
    cx, top = 40 + sway, 24 + bob + (9 if kneel else 0)
    rb, rb_m, rb_d = pal.ASH_WHITE, pal.METAL, pal.STONE_LIGHT
    fwd = {"side": 5}.get(d, 0)
    hx = cx + fwd + (5 if pose == "lean" and d == "side" else 0)
    if d == "up" and pose == "hold":
        torch(c, cx + 22, FOOT - 6, cx + 22, 17, phase)
    # Legs: bare grey feet under the robe.
    if not kneel:
        for k, lx in enumerate(((cx - 11, cx + 3) if d != "side" else (cx - 9, cx + 1))):
            c.rect(lx, FOOT - 9 - legs[k], 8, 9, BODY_D)
            c.rect(lx - 1, FOOT - 3 - legs[k], 11 if d == "side" else 9, 3, BODY)
    # Robe: a heavy tent, wider at the shoulders than anything else here; burnt hem.
    sw = 13 if d == "side" else 18
    c.poly([(cx - sw + fwd, top + 14), (cx + sw + fwd, top + 14), (cx + sw - 1, FOOT - 6), (cx - sw + 1, FOOT - 6)], rb_m)
    c.poly([(cx - sw + fwd, top + 14), (cx - sw + 6 + fwd, top + 14), (cx - sw + 7, FOOT - 6), (cx - sw + 1, FOOT - 6)], rb)
    c.poly([(cx + sw - 6 + fwd, top + 16), (cx + sw + fwd, top + 16), (cx + sw - 1, FOOT - 6), (cx + sw - 7, FOOT - 6)], pal.ASH)
    for k in range(-sw + 8, sw - 6, 6):
        c.line(cx + k + fwd, top + 28, cx + k, FOOT - 8, rb_d)
    c.rect(cx - sw + 1, FOOT - 8, sw * 2 - 1, 3, pal.STONE_COLD)
    for x in range(cx - sw + 1, cx + sw, 3):
        c.set(x, FOOT - 9, pal.EMBER_RED if x % 2 else pal.FIRE_ORANGE)
    hem(c, cx - sw, cx + sw + 1, FOOT - 6, phase)
    # Wine stole with the Order's flame, both ends hanging.
    if d != "up":
        for s in ((-1, 1) if d == "down" else (1,)):
            c.rect(cx + s * 6 - 2 + fwd, top + 17, 5, 32, pal.WINE)
            c.rect(cx + s * 6 - 2 + fwd, top + 17, 1, 32, pal.WOOD_LIGHT)
            c.rect(cx + s * 6 - 1 + fwd, top + 43, 3, 4, pal.WOOD_LIGHT)
        c.line(cx - 1 + fwd, top + 24, cx + 1 + fwd, top + 30, GLOW)
        c.line(cx + 1 + fwd, top + 30, cx - 2 + fwd, top + 36, GLOW_D)
    # Shoulders: a hump covered in melted candles.
    c.ellipse(cx + fwd - (3 if d == "side" else 0), top + 15, sw + 2, 9, rb)
    c.ellipse(cx + fwd - (3 if d == "side" else 0) + 1, top + 18, sw, 7, rb_m)
    for k, (dx, h) in enumerate(((-15, 6), (-11, 9), (-7, 5), (8, 6), (12, 10), (16, 6)) if d != "side" else ((-14, 5), (-11, 9), (-7, 7), (-3, 4))):
        x, y = cx + dx + fwd, top + 10 + abs(dx) // 6 - h
        c.rect(x, y, 3, h + 3, pal.ASH_WHITE)
        c.rect(x + 2, y, 1, h + 3, pal.ASH_LIGHT)
        c.rect(x, y + h + 3, 1, 3 + k % 3, pal.ASH_WHITE)       # drips
        c.set(x + 1, y - 1, FIRE[2] if k % 2 else pal.ASH_BLACK)
        if k % 2:
            c.set(x + 1, y - 2, FIRE[1])
    # Head: low between the shoulders, a blank wax mask that has run.
    hy = top + 7
    if d == "up":
        c.ellipse(hx, hy + 3, 7, 8, rb_d)
        c.ellipse(hx - 1, hy + 2, 5, 6, rb_m)
    else:
        mx = hx + (6 if d == "side" else 0)
        c.ellipse(hx + (3 if d == "side" else 0), hy + 4, 8, 9, rb_d)
        c.ellipse(mx, hy + 6, 6, 8, pal.ASH_WHITE)
        c.rect(mx - 4, hy + 5, 3, 4, pal.ASH_BLACK)
        c.rect(mx + 2, hy + 5, 3, 4, pal.ASH_BLACK)
        c.set(mx - 3, hy + 7, GLOW)
        c.set(mx + 3, hy + 7, GLOW)
        c.line(mx - 3, hy + 9, mx - 3, hy + 14, pal.ASH_LIGHT)
        c.line(mx + 4, hy + 9, mx + 4, hy + 16, pal.ASH_LIGHT)
        c.rect(mx, hy + 11, 1, 2, pal.ASH)
        c.rect(mx - 5, hy - 2, 11, 2, pal.WOOD_LIGHT)            # iron-gold band
    sleeve = lambda x0, y0, x1, y1: (thick(c, x0, y0, x1, y1, 7, rb_m, rb), c.rect(x1 - 3, y1 - 3, 7, 6, BODY))  # noqa: E731
    if pose == "hold" and d != "up":
        tx = cx + (22 if d == "down" else 17)
        torch(c, tx, FOOT - 4, tx, 18, phase)
        sleeve(cx + (13 if d == "down" else 6) + fwd, top + 19, tx, top + 27)
        if d == "down":
            sleeve(cx - 14, top + 19, cx - 13, top + 32)
        else:
            sleeve(cx + 4, top + 24, tx, top + 38)
    elif pose == "hold":
        sleeve(cx + 14, top + 19, cx + 21, top + 28)
    elif pose == "raise":                                         # cocked over one shoulder
        if d == "side":
            torch(c, cx + 14, top + 26, 13, 20, phase, both=False, ang=0.3)
            sleeve(cx + 6, top + 19, cx + 6, top + 15)
            sleeve(cx + 8, top + 22, cx + 13, top + 25)
        else:
            torch(c, cx + 16, top + 26, 14, 20, phase, both=False, ang=0.3)
            sleeve(cx - 14, top + 18, cx - 12, top + 9)
            sleeve(cx + 14, top + 19, cx + 11, top + 22)
    elif pose == "sweep":                                         # arc of fire across the front
        y = top + (36 if d != "up" else 22)
        for k in range(16):
            a = math.pi * (0.08 + 0.84 * k / 15.0)
            x = cx + math.cos(a) * 34
            yy = y - 6 + math.sin(a) * (14 if d != "up" else -12)
            c.ellipse(x, yy, 2.2 + k * 0.16, 2.0 + k * 0.14, FIRE[1] if k < 6 else FIRE[2] if k < 12 else FIRE[3])
        torch(c, cx + 10, y - 2, 10, y - 2, phase, ang=0.7)
        sleeve(cx + 11 + fwd, top + 19, cx + 5, y - 2)
        sleeve(cx - 13 + fwd, top + 19, cx - 7, y - 2)
    elif pose == "lean":                                          # hands on the pole, out of breath
        px = cx + (19 if d == "side" else 0)
        py = top + (24 if d != "up" else 18)
        sleeve(cx + 12 + (0 if d == "side" else 2), top + 19, px + 1, py)
        if d != "side":
            sleeve(cx - 14, top + 19, px - 2, py + 5)
        for k in range(3):
            c.set(hx + (13 if d == "side" else -3 + k * 3), hy + 13 + k * 2 + phase % 3, pal.ASH_LIGHT)   # breath
    elif kneel:
        sleeve(cx - 13 + fwd, top + 19, cx - 15, FOOT - 6)
        sleeve(cx + 13 + fwd, top + 19, cx + 16, FOOT - 6)
        thick(c, cx - 30, FOOT - 1, cx + 28, FOOT - 3, 4, pal.BRICK, pal.WOOD_LIGHT)
        c.rect(cx + 27, FOOT - 6, 5, 7, pal.SLATE)
        c.set(cx + 30, FOOT - 8, FIRE[0])
    return base.finish(c, 80, 21, flash, dim, foot=FOOT)


def torchbearer_anims():
    f, out = torchbearer, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d, bob=b, phase=i) for i, b in enumerate((0, 0, 1, 1))]
        out[("walk", d)] = [f(d, legs=(0, 3), phase=0, sway=1), f(d, bob=1, legs=(0, 1), phase=1), f(d, phase=2), f(d, legs=(3, 0), phase=3, sway=-1), f(d, bob=1, legs=(1, 0), phase=4), f(d, phase=5)]
        out[("windup", d)] = [f(d, bob=1, pose="raise", phase=0), f(d, bob=2, sway=-1, pose="raise", phase=1), f(d, bob=2, sway=-2, pose="raise", phase=2, flash=True), f(d, bob=2, sway=-2, pose="raise", phase=3, flash=True)]
        out[("attack", d)] = [f(d, bob=2, sway=1, pose="sweep", phase=0, flash=True), f(d, bob=2, sway=2, pose="sweep", phase=1, flash=True), f(d, bob=1, sway=1, pose="sweep", phase=2)]
        out[("plant", d)] = [f(d, bob=b, pose="lean", phase=i, dim=i % 2 == 1) for i, b in enumerate((2, 3, 4, 3))]
        out[("hurt", d)] = [f(d, sway=-4, bob=2, flash=True), f(d, sway=-2, bob=1, phase=1)]
        out[("stunned", d)] = [f(d, pose="kneel", dim=True), f(d, pose="kneel", bob=1, dim=True, phase=1)]
    out[("kneel", "-")] = [f("down", pose="kneel"), f("down", pose="kneel", bob=1, phase=1)]
    out[("death", "-")] = base.crumble_death(f("side", pose="kneel", flash=True), FOOT, 34)
    return out


base.DARK.update({pal.HOLLOW_LIGHT: pal.STONE_COLD, pal.BRICK: pal.WOOD_DARK, pal.FIRE_YELLOW: pal.EMBER_RED, pal.FIRE_ORANGE: pal.WINE})

MINIBOSSES = {
    "guard_captain": ("MB-07", captain_anims, ["brace=5", "charge=10", "leap=10", "swing=12"]),
    "name_scribe": ("MB-08", name_scribe_anims, []),
    "torchbearer": ("MB-09", torchbearer_anims, []),
}
base.ORDER = tuple(base.ORDER) + ("brace", "charge", "stuck", "read", "plant", "rite", "slash", "spin", "idle_p2", "walk_p2", "windup_p2", "attack_p2", "hurt_p2", "swing", "leap", "kneel")

if __name__ == "__main__":
    write_all(MINIBOSSES, 80, "Phong cách v2 / C6.3")
