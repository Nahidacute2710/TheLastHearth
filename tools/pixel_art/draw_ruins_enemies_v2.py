#!/usr/bin/env python3
"""C6.2: the five common enemies of the Vael Ruins, 48x48, Phong cách v2.

The Ruins' people are not miners: long pale ceremonial cloth over a cold Hollow body, wine-red sashes
gone dull, eyes and cracks glowing cold. One clear idea per silhouette:
- Hollow Townsfolk: a bowed, hooded bell shape in a long robe, a dead candle held in both hands.
- Shield Guard: tall, crested helmet, a tower shield as big as the body, a long spear.
- Drifting Lantern: an ornate iron lantern floating off the ground, torn ribbons trailing.
- Lesser Scribe: small, a very tall pointed hood, a huge open book, a quill.
- Watching Statue: white carved stone on a block, hands over its face; arms spread to strike.

Writes source_art/pixel/enemies/enm_<id>_v2.pxl (--force overwrites hand edits).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402

OUT_DIR = base.OUT_DIR
FOOT = 45
GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
CLOTH, CLOTH_M, CLOTH_D = pal.ASH_LIGHT, pal.ASH, pal.SLATE
STONE, STONE_M, STONE_D = pal.ASH_WHITE, pal.METAL, pal.STONE_LIGHT

base.DARK.update({
    pal.ASH_WHITE: pal.ASH, pal.WINE: pal.WARM_SHADOW, pal.DANGER: pal.WINE, pal.EMBER_RED: pal.WINE,
    pal.FIRE_CORE: pal.FIRE_ORANGE, pal.SHADOW_PURPLE: pal.ASH_BLACK, pal.CLOTH_BLUE: pal.SHADOW_PURPLE,
    pal.GOLD: pal.WOOD_MID, pal.WOOD_LIGHT: pal.WOOD_DARK,
})


def hem(c, x0, x1, y, step=0):
    """Ragged hem: every other column a pixel shorter, a few torn deeper."""
    for x in range(x0, x1):
        if (x + step) % 3 == 0:
            c.set(x, y, None)
        if (x + step) % 7 == 0:
            c.set(x, y - 1, None)


# --------------------------------------------------------------------------------- townsfolk
def candle(c, x, y):
    c.rect(x, y, 2, 6, pal.ASH_WHITE)
    c.set(x, y - 1, pal.ASH_BLACK)          # dead wick
    c.set(x + 1, y - 2, pal.ASH)            # a thread of smoke
    c.set(x + 1, y + 2, pal.ASH_LIGHT)


def townsfolk(d, *, bob=0, sway=0, step=0, pose="hold", flash=False, dim=False):
    c = Canvas(48, 48)
    cx = 24
    hx = cx + sway                            # the bowed head leads the sway
    top = 17 + bob
    # Robe: a bell that never shows the feet (they glide).
    if d == "side":
        c.poly([(hx - 4, top + 7), (hx + 3, top + 7), (cx + 6, FOOT), (cx - 9, FOOT)], CLOTH_M)
        c.poly([(hx - 4, top + 8), (hx - 1, top + 8), (cx - 3, FOOT), (cx - 9, FOOT)], CLOTH_D)
        c.line(hx + 1, top + 12, cx + 2, FOOT - 2, CLOTH)
    else:
        c.poly([(hx - 6, top + 8), (hx + 6, top + 8), (cx + 8, FOOT), (cx - 8, FOOT)], CLOTH_M)
        c.line(cx - 5, top + 16, cx - 6, FOOT - 1, CLOTH_D)
        c.line(cx + 1, top + 18, cx + 1, FOOT - 1, CLOTH_D)
        c.line(cx + 5, top + 16, cx + 6, FOOT - 1, CLOTH_D)
        c.line(cx - 2, top + 14, cx - 3, FOOT - 1, CLOTH)
    hem(c, cx - 10, cx + 9, FOOT, step)
    # Wine sash, long end hanging.
    y = top + 15
    c.line(hx - 6 if d != "side" else hx - 4, y, hx + 6 if d != "side" else hx + 4, y + 1, pal.WINE)
    c.line(hx - 6 if d != "side" else hx - 4, y + 1, hx + 6 if d != "side" else hx + 4, y + 2, pal.WINE)
    if d != "up":
        c.rect(hx + 2, y + 2, 2, 8 + step % 2, pal.WINE)
    # Hood, bowed forward: a round lump lower than the shoulders would suggest.
    fx = {"down": 0, "up": 0, "side": 4}[d]
    c.ellipse(hx + fx, top + 4, 6, 5.5, CLOTH)
    c.ellipse(hx + fx - 1, top + 6, 6, 4, CLOTH_M)
    if d == "down":
        c.ellipse(hx, top + 7, 4, 3.5, pal.ASH_BLACK)
        c.set(hx - 2, top + 8, GLOW)
        c.set(hx + 1, top + 8, GLOW)
    elif d == "side":
        c.ellipse(hx + fx + 3, top + 7, 2.5, 3, pal.ASH_BLACK)
        c.set(hx + fx + 4, top + 8, GLOW)
    else:
        c.line(hx, top, hx, top + 8, CLOTH_D)
    # Arms.
    if pose == "hold":
        if d == "down":
            c.rect(hx - 5, top + 11, 4, 3, CLOTH)
            c.rect(hx + 2, top + 11, 4, 3, CLOTH)
            c.rect(hx - 1, top + 12, 3, 2, BODY)
            candle(c, hx, top + 14)
        elif d == "side":
            c.rect(hx + 1, top + 12, 9, 3, CLOTH)
            c.rect(hx + 10, top + 12, 3, 2, BODY)
            candle(c, hx + 11, top + 6)
    elif pose == "up":
        # Both arms thrown up, sleeves falling back.
        for s in ((-1, 1) if d != "side" else (0, 1)):
            ax = hx + s * 6 + (3 if d == "side" else 0)
            lean = 5 * (s if d != "side" else 1)
            for w in range(4):                      # wide sleeves, leaning out like a plea
                c.line(ax - 1 + w, top + 9, ax - 1 + w + lean, top - 1, CLOTH if w < 2 else CLOTH_M)
            c.rect(ax + lean, top - 5, 3, 4, BODY)
            for k in (-1, 1, 3):
                c.set(ax + lean + k, top - 6, BODY)
    elif pose != "bare":                       # swing down
        if d == "side":
            c.poly([(hx + 2, top + 9), (hx + 13, top + 13), (hx + 12, top + 17), (hx + 1, top + 14)], CLOTH)
            c.rect(hx + 12, top + 14, 4, 3, BODY)
            c.line(hx + 10, top + 4, hx + 17, top + 12, GLOW)          # smear
        elif d == "down":
            for s in (-1, 1):
                c.rect(hx + s * 5 - 1, top + 11, 3, 11, CLOTH)
                c.rect(hx + s * 4 - 1, top + 21, 3, 3, BODY)
            c.line(hx - 8, top + 18, hx - 5, top + 25, GLOW)
            c.line(hx + 8, top + 18, hx + 5, top + 25, GLOW)
        else:
            for s in (-1, 1):
                c.rect(hx + s * 7 - 1, top + 4, 3, 8, CLOTH)
                c.rect(hx + s * 7 - 1, top + 1, 3, 3, BODY)
    # A glowing crack through the cloth where the chest is.
    if d != "up":
        c.set(hx - 3, top + 18, GLOW_D)
        c.set(hx - 3, top + 19, GLOW)
        c.set(hx - 4, top + 20, GLOW_D)
    base.lower_dark(c, FOOT - 5)
    return base.finish(c, 48, 9, flash, dim, foot=FOOT)


def townsfolk_anims():
    f, out = townsfolk, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, dim=True), f(d, bob=1), f(d, bob=1, dim=True)]
        out[("walk", d)] = [f(d, step=0), f(d, bob=1, sway=1, step=1), f(d, sway=1, step=2), f(d, step=3), f(d, bob=1, sway=-1, step=4), f(d, sway=-1, step=5)]
        out[("windup", d)] = [f(d, bob=3), f(d, bob=1, pose="up"), f(d, pose="up", flash=True), f(d, bob=-1, pose="up", flash=True)]
        out[("attack", d)] = [f(d, bob=2, pose="swing", flash=True), f(d, bob=3, pose="swing"), f(d, bob=2)]
        out[("hurt", d)] = [f(d, bob=1, sway=-3, flash=True), f(d, bob=1, sway=-1)]
    out[("death", "-")] = base.crumble_death(f("side", flash=True), FOOT, 14)
    return out


# ----------------------------------------------------------------------------------- guard
def emblem(c, x, y):
    """The Order's flame, dull gold, on the shield."""
    c.set(x, y - 3, pal.WOOD_LIGHT)
    c.rect(x - 1, y - 2, 3, 2, pal.WOOD_LIGHT)
    c.rect(x - 2, y, 5, 2, pal.WOOD_LIGHT)
    c.set(x, y, pal.WOOD_DARK)
    c.rect(x - 1, y + 2, 3, 1, pal.WOOD_MID)


def tower_shield(c, x, y, w=13, h=24, down=False):
    c.rect(x, y + 2, w, h - 4, pal.STONE_LIGHT)
    c.rect(x + 1, y, w - 2, h, pal.STONE_LIGHT)
    c.rect(x + 1, y + 1, 2, h - 3, pal.METAL)            # lit edge
    c.rect(x + w - 3, y + 2, 3, h - 4, pal.SLATE)
    c.rect(x + 1, y + h - 2, w - 2, 2, pal.SLATE)
    emblem(c, x + w // 2, y + h // 2 - 1)
    c.line(x + 3, y + h - 7, x + 5, y + h - 3, GLOW_D)   # a crack


def spear(c, x0, y0, x1, y1):
    c.line(x0, y0, x1, y1, pal.WOOD_MID)
    dx, dy = (x1 - x0), (y1 - y0)
    n = max(abs(dx), abs(dy), 1)
    ux, uy = dx / n, dy / n
    for k in range(6):
        px, py = round(x1 + ux * k), round(y1 + uy * k)
        c.set(px, py, pal.METAL)
        if k in (1, 2):
            c.set(px + (1 if uy else 0), py + (1 if ux else 0), pal.ASH_WHITE)
            c.set(px - (1 if uy else 0), py - (1 if ux else 0), pal.STONE_LIGHT)


def guard(d, *, bob=0, sway=0, legs=(0, 0), pose="march", flash=False, dim=False):
    c = Canvas(48, 48)
    cx = 24 + sway
    top = 9 + bob
    low = pose == "low"                        # shield lowered (recovering)
    # Legs in greaves.
    for k, lx in enumerate(((cx - 5, cx + 1) if d != "side" else (cx - 4, cx))):
        lift = legs[k]
        c.rect(lx, top + 26, 4, FOOT - top - 26 - lift, pal.STONE_COLD)
        c.rect(lx, FOOT - 4 - lift, 5 if d == "side" else 4, 4, pal.SLATE)
        c.set(lx, FOOT - 4 - lift, pal.STONE_LIGHT)
    if d == "up":
        if not low:
            tower_shield(c, cx - 14, top + 13, 9, 20)
    # Mail coat with a wine tabard.
    c.poly([(cx - 7, top + 12), (cx + 6, top + 12), (cx + 7, top + 29), (cx - 8, top + 29)], pal.SLATE)
    c.rect(cx - 8, top + 11, 16, 3, pal.STONE_LIGHT)            # pauldrons
    c.rect(cx - 3, top + 14, 6, 16, pal.WINE)
    c.rect(cx - 3, top + 14, 1, 16, pal.EMBER_RED)
    if d != "up":
        c.set(cx, top + 19, GLOW)
        c.set(cx + 1, top + 20, GLOW_D)
    # Helmet: tall, a face slit, a ragged crest.
    c.ellipse(cx, top + 6, 5, 6, pal.STONE_LIGHT)
    c.rect(cx - 5, top + 6, 11, 5, pal.STONE_LIGHT)
    c.rect(cx - 5, top + 4, 1, 6, pal.METAL)
    for k in range(6):
        c.rect(cx - (1 if d != "side" else 5 - k), top - 3 + (k // 3), 2, 4, pal.WINE)
    if d == "side":
        c.poly([(cx + 1, top - 3), (cx - 6, top - 2), (cx - 10, top + 6), (cx - 6, top + 3)], pal.WINE)
        c.rect(cx + 1, top + 6, 5, 2, pal.ASH_BLACK)
        c.set(cx + 4, top + 6, GLOW)
    elif d == "down":
        c.rect(cx - 3, top + 6, 7, 2, pal.ASH_BLACK)
        c.rect(cx, top + 8, 1, 3, pal.ASH_BLACK)
        c.set(cx - 2, top + 6, GLOW)
        c.set(cx + 2, top + 6, GLOW)
    # Spear arm and shield.
    if d == "side":
        if pose == "back":
            spear(c, cx - 18, top + 17, cx + 4, top + 17)
            c.rect(cx - 9, top + 15, 5, 4, BODY)
        elif pose == "thrust":
            spear(c, cx - 2, top + 17, cx + 17, top + 17)
            c.rect(cx + 2, top + 15, 5, 4, BODY)
            c.line(cx - 8, top + 15, cx + 14, top + 15, GLOW)
        elif pose != "bare":
            spear(c, cx - 7, FOOT - 3, cx - 7, top - 2)
            c.rect(cx - 9, top + 18, 4, 4, BODY)
        if low:
            tower_shield(c, cx + 5, top + 24, 9, 12)
        else:
            tower_shield(c, cx + 5, top + 10, 8, 25)
    elif d == "down":
        if pose == "back":
            spear(c, cx + 10, top + 2, cx + 10, top + 20)
            c.rect(cx + 8, top + 10, 4, 4, BODY)
        elif pose == "thrust":
            spear(c, cx + 9, top + 14, cx + 9, top + 32)
            c.rect(cx + 7, top + 17, 4, 4, BODY)
            c.line(cx + 12, top + 12, cx + 12, top + 32, GLOW)
        elif pose != "bare":
            spear(c, cx + 11, FOOT - 2, cx + 11, top - 1)
            c.rect(cx + 9, top + 18, 4, 4, BODY)
        if low:
            tower_shield(c, cx - 15, top + 22, 11, 14)
        else:
            tower_shield(c, cx - 11, top + 13, 13, 23)
    else:
        if pose == "thrust":
            spear(c, cx + 9, top + 14, cx + 9, top - 4)
        elif pose != "bare":
            spear(c, cx + 11, FOOT - 2, cx + 11, top - 1 + (6 if pose == "back" else 0))
        if pose != "bare":
            c.rect(cx + 8, top + 15, 4, 5, BODY)
    return base.finish(c, 48, 11, flash, dim, foot=FOOT)


def guard_anims():
    f, out = guard, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, dim=True), f(d, bob=1), f(d, bob=1, dim=True)]
        out[("walk", d)] = [f(d, legs=(0, 2)), f(d, bob=1, legs=(0, 1)), f(d), f(d, legs=(2, 0)), f(d, bob=1, legs=(1, 0)), f(d)]
        out[("windup", d)] = [f(d, bob=1, pose="back"), f(d, bob=1, sway=-1, pose="back", flash=True), f(d, bob=1, sway=-1, pose="back", flash=True)]
        out[("attack", d)] = [f(d, bob=1, sway=1, pose="thrust", flash=True), f(d, bob=1, sway=2, pose="thrust"), f(d, bob=1, pose="low")]
        out[("hurt", d)] = [f(d, sway=-3, bob=1, pose="low", flash=True), f(d, sway=-1, bob=1, pose="low")]
        out[("stunned", d)] = [f(d, bob=2, pose="low", dim=True), f(d, bob=3, sway=1, pose="low", dim=True)]
    out[("death", "-")] = base.crumble_death(f("side", flash=True), FOOT, 16)
    return out


# ------------------------------------------------------------------------------- drift lantern
def ribbon(c, x, y, n, phase, col):
    for k in range(n):
        off = [0, 1, 1, 0, -1, -1][(k // 2 + phase) % 6]
        c.set(x + off, y + k, col)
        if k < n - 3:
            c.set(x + off + 1, y + k, col)


def lantern(*, bob=0, tilt=0, phase=0, hot=False, flash=False, dead=False):
    c = Canvas(48, 48)
    cx, y = 24 + tilt, 6 + bob
    # Torn ribbons trail below.
    for k, (dx, n) in enumerate(((-6, 13), (-2, 17), (2, 11), (5, 15))):
        ribbon(c, cx + dx, y + 22, n, phase + k * 2, pal.WINE if k % 2 == 0 else pal.ASH)
    # Ring and roof.
    c.frame(cx - 2, y - 3, 5, 4, pal.STONE_LIGHT)
    c.poly([(cx, y), (cx + 9, y + 6), (cx - 9, y + 6)], pal.SLATE)
    c.line(cx, y, cx - 9, y + 6, pal.STONE_LIGHT)
    c.rect(cx - 9, y + 6, 19, 2, pal.STONE_COLD)
    c.set(cx - 9, y + 8, pal.STONE_LIGHT)
    c.set(cx + 9, y + 8, pal.STONE_LIGHT)
    # Glass and flame inside iron bars.
    c.rect(cx - 7, y + 8, 15, 12, pal.WARM_SHADOW)
    glow = [pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW, pal.FIRE_CORE]
    lean = [0, 1, 0, -1][phase % 4]
    size = 1 if hot else 0
    if not dead:
        c.ellipse(cx, y + 14, 5 + size, 5, glow[0])
        c.ellipse(cx, y + 15, 4 + size, 4, glow[1])
        c.ellipse(cx + lean, y + 15, 2.5 + size, 3.5, glow[2])
        c.rect(cx + lean, y + 14, 1 + size, 4, glow[3])
        c.set(cx + lean, y + 10 - size, glow[2])
        # A face the flame remembers: two dark eyes.
        c.set(cx - 2 + lean, y + 14, pal.WARM_SHADOW)
        c.set(cx + 2 + lean, y + 14, pal.WARM_SHADOW)
    for dx in (-7, -3, 3, 7):
        c.rect(cx + dx, y + 8, 1, 12, pal.STONE_COLD)
    c.rect(cx - 8, y + 20, 17, 2, pal.SLATE)
    c.rect(cx - 8, y + 20, 17, 1, pal.STONE_LIGHT)
    c.poly([(cx - 5, y + 22), (cx + 5, y + 22), (cx, y + 26)], pal.STONE_COLD)
    if hot:
        c.rect(cx - 1, y + 26, 2, 3, pal.FIRE_YELLOW)       # the drop swells under it
        c.set(cx, y + 29, pal.FIRE_ORANGE)
    return base.finish(c, 48, 7, flash, False, foot=FOOT)


def lantern_anims():
    out = {("idle", "-"): [lantern(bob=b, phase=i) for i, b in enumerate((0, 1, 2, 1))]}
    out[("walk", "-")] = [lantern(bob=b, tilt=t, phase=i) for i, (b, t) in enumerate(((0, -1), (1, 0), (2, 1), (1, 0)))]
    out[("windup", "-")] = [lantern(tilt=t, phase=i, hot=True, flash=True) for i, t in enumerate((-2, 2, -1, 1))]
    out[("attack", "-")] = [lantern(bob=2, phase=1)]
    out[("hurt", "-")] = [lantern(bob=1, tilt=-3, phase=2), lantern(tilt=2, phase=3)]
    out[("death", "-")] = base.crumble_death(lantern(dead=True), FOOT, 12)
    return out


# ----------------------------------------------------------------------------------- scribe
def scribe(d, *, bob=0, sway=0, step=0, pose="read", flash=False, dim=False, spark=0):
    c = Canvas(48, 48)
    cx, top = 24 + sway, 10 + bob
    robe, robe_l, robe_d = pal.CLOTH_BLUE, pal.HOLLOW_MID, pal.SHADOW_PURPLE
    # Small body under a robe too big for it; it drags on the floor behind.
    if d == "side":
        c.poly([(cx - 4, top + 17), (cx + 4, top + 17), (cx + 6, FOOT), (cx - 12, FOOT)], robe)
        c.poly([(cx - 4, top + 18), (cx - 1, top + 18), (cx - 5, FOOT), (cx - 12, FOOT)], robe_d)
    else:
        c.poly([(cx - 5, top + 17), (cx + 5, top + 17), (cx + 8, FOOT), (cx - 8, FOOT)], robe)
        c.line(cx - 4, top + 22, cx - 5, FOOT - 1, robe_d)
        c.line(cx + 3, top + 22, cx + 5, FOOT - 1, robe_d)
    c.rect(cx - 8 if d != "side" else cx - 11, FOOT - 1, 16, 1, pal.WOOD_LIGHT)   # worn gold trim
    hem(c, cx - 12, cx + 9, FOOT, step)
    # The very tall pointed hood, its tip flopping back.
    tip = {"side": -8, "down": 3, "up": -3}[d] + (step % 2)
    c.poly([(cx - 7, top + 17), (cx - 5, top + 8), (cx + tip, top - 5), (cx + 5, top + 8), (cx + 7, top + 17)], robe)
    c.line(cx - 6, top + 14, cx + tip, top - 5, robe_l)
    c.rect(cx + tip - 1, top - 5, 2, 2, pal.WOOD_LIGHT)                         # tassel
    if d == "down":
        c.ellipse(cx, top + 13, 4, 4, pal.ASH_BLACK)
        c.set(cx - 2, top + 13, GLOW)
        c.set(cx + 2, top + 13, GLOW)
        c.rect(cx - 7, top + 17, 15, 1, pal.WOOD_LIGHT)
    elif d == "side":
        c.ellipse(cx + 4, top + 13, 3, 4, pal.ASH_BLACK)
        c.set(cx + 5, top + 13, GLOW)
        c.rect(cx - 6, top + 17, 13, 1, pal.WOOD_LIGHT)
    else:
        c.line(cx, top + 4, cx, top + 16, robe_d)
    # Book: open pages bright, letters on them; quill writes in the air while it winds up.
    by = top + 21 - (3 if pose == "write" else 0)
    if d == "down":
        c.poly([(cx - 9, by), (cx, by + 2), (cx + 9, by), (cx + 9, by + 7), (cx, by + 9), (cx - 9, by + 7)], pal.WOOD_DARK)
        c.poly([(cx - 8, by), (cx - 1, by + 2), (cx - 1, by + 7), (cx - 8, by + 5)], pal.ASH_WHITE)
        c.poly([(cx + 1, by + 2), (cx + 8, by), (cx + 8, by + 5), (cx + 1, by + 7)], pal.ASH_LIGHT)
        for k in range(3):
            c.set(cx - 6 + k * 2, by + 2 + k // 2, pal.SLATE)
            c.set(cx + 3 + k * 2, by + 4 - k // 2, pal.SLATE)
        c.rect(cx - 9, by + 7, 3, 2, BODY)
    elif d == "side":
        c.poly([(cx + 4, by), (cx + 13, by - 2), (cx + 14, by + 5), (cx + 5, by + 8)], pal.WOOD_DARK)
        c.poly([(cx + 5, by), (cx + 12, by - 1), (cx + 13, by + 4), (cx + 6, by + 6)], pal.ASH_WHITE)
        c.line(cx + 7, by + 2, cx + 11, by + 1, pal.SLATE)
        c.line(cx + 7, by + 4, cx + 11, by + 3, pal.SLATE)
        c.rect(cx + 4, by + 6, 3, 2, BODY)
    if d != "up" and pose != "bare":
        qx = cx + 9
        qy = by - 2
        if pose == "write":
            qx, qy = cx + 10, top + 8 + (spark % 2) * 2
            for k in range(4):                                  # letters of ash in the air
                c.set(qx + 1 + (k * 3 + spark) % 7, qy - 5 + (k * 5 + spark * 2) % 9, GLOW if k % 2 else pal.FIRE_YELLOW)
        c.line(qx, qy + 5, qx + 3, qy, pal.ASH_WHITE)
        c.line(qx + 1, qy + 5, qx + 4, qy + 1, pal.ASH_LIGHT)
        c.rect(qx - 2, qy + 5, 3, 3, BODY)
        c.set(qx - 1, qy + 8, pal.ASH_BLACK)                    # ink drips
        c.set(qx - 1, qy + 10 + step % 2, pal.ASH_BLACK)
    base.lower_dark(c, FOOT - 5)
    return base.finish(c, 48, 9, flash, dim, foot=FOOT)


def scribe_anims():
    f, out = scribe, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, dim=True), f(d, bob=1), f(d, bob=1, dim=True, step=1)]
        out[("walk", d)] = [f(d, step=0), f(d, bob=1, step=1), f(d, step=2), f(d, step=3), f(d, bob=1, step=4), f(d, step=5)]
        out[("windup", d)] = [f(d, pose="write", spark=i, flash=i % 2 == 0) for i in range(4)]
        out[("attack", d)] = [f(d, pose="write", bob=1, spark=5)]
        out[("hurt", d)] = [f(d, bob=1, sway=-3, flash=True), f(d, bob=1, sway=-1)]
    out[("death", "-")] = base.crumble_death(f("side", flash=True), FOOT, 14)
    return out


# ----------------------------------------------------------------------------------- statue
def statue(d, *, pose="cover", lean=0, flash=False, live=False):
    c = Canvas(48, 48)
    cx, top = 24, 7
    hx = cx + lean
    # Plinth: a square block it drags along.
    c.rect(cx - 9, FOOT - 6, 19, 7, STONE_D)
    c.rect(cx - 9, FOOT - 6, 19, 2, STONE)
    c.rect(cx + 6, FOOT - 4, 4, 5, pal.ASH)
    c.set(cx - 5, FOOT - 2, pal.SLATE)
    c.line(cx - 2, FOOT - 3, cx + 1, FOOT, pal.SLATE)
    # Carved robe with straight flutes.
    c.poly([(hx - 6, top + 11), (hx + 6, top + 11), (cx + 7, FOOT - 6), (cx - 7, FOOT - 6)], STONE)
    for k in (-4, -1, 2, 5):
        c.line(hx + k, top + 16, cx + k, FOOT - 7, STONE_D)
    c.rect(cx + 5, top + 18, 2, FOOT - top - 25, STONE_D)
    # Head: carved curls and a ring of rays (a saint of the flame), broken on one side.
    c.ellipse(hx, top + 5, 4.5, 5.5, STONE)
    for rx, ry in ((-7, 0), (-5, -4), (0, -6), (5, -4)):
        c.line(hx + rx // 2, top + 4 + ry // 2, hx + rx, top + 4 + ry, STONE_D)
        c.set(hx + rx, top + 4 + ry, STONE)
    if d == "up":
        c.ellipse(hx, top + 4, 4.5, 4.5, STONE_D)
        c.line(hx - 2, top + 2, hx - 2, top + 8, STONE)
        c.line(hx + 2, top + 2, hx + 2, top + 8, STONE)
    face = 3 if d == "side" else 0
    if pose == "cover":
        if d != "up":
            # Both hands over the face: elbows out make a diamond.
            c.poly([(hx + face - 1, top + 3), (hx + face + 3, top + 4), (hx + face + 2, top + 9), (hx + face - 3, top + 9)], STONE_M)
            c.line(hx + face, top + 3, hx + face, top + 8, pal.SLATE)
            if d == "down":
                c.line(hx - 3, top + 8, hx - 9, top + 14, STONE_M)
                c.line(hx - 9, top + 14, hx - 6, top + 17, STONE_M)
                c.line(hx - 3, top + 9, hx - 8, top + 14, STONE)
                c.line(hx + 3, top + 8, hx + 9, top + 14, STONE_D)
                c.line(hx + 9, top + 14, hx + 6, top + 17, STONE_D)
                c.line(hx + 3, top + 9, hx + 8, top + 14, STONE_M)
            else:
                c.line(hx + 4, top + 9, hx + 8, top + 14, STONE_M)
                c.line(hx + 8, top + 14, hx + 1, top + 16, STONE_M)
                c.line(hx + 8, top + 15, hx + 1, top + 17, STONE_D)
        else:
            c.line(hx - 6, top + 12, hx - 9, top + 15, STONE_D)
            c.line(hx + 6, top + 12, hx + 9, top + 15, STONE_D)
    else:
        if d != "up":
            # Face bare: empty eyes that burn cold, a cracked mouth.
            c.set(hx + face - 2, top + 5, pal.ASH_BLACK)
            c.set(hx + face + 1, top + 5, pal.ASH_BLACK)
            c.set(hx + face - 2, top + 4, GLOW)
            c.set(hx + face + 1, top + 4, GLOW)
            c.rect(hx + face - 1, top + 7, 2, 3, pal.ASH_BLACK)
        if pose == "raise":
            for s in (-1, 1):
                c.line(hx + s * 5, top + 13, hx + s * 11, top + 5, STONE_M)
                c.line(hx + s * 5, top + 14, hx + s * 12, top + 5, STONE)
                c.line(hx + s * 11, top + 5, hx + s * 10, top - 4, STONE_M)
                c.line(hx + s * 12, top + 5, hx + s * 11, top - 4, STONE_D)
                for k in range(3):
                    c.set(hx + s * (9 + k), top - 6 - (k == 1), STONE)
        elif pose != "bare":                        # slam
            for s in ((-1, 1) if d != "side" else (0, 1)):
                ax = hx + s * 7 + (8 if d == "side" else 0)
                c.line(hx + s * 4, top + 13, ax, top + 20, STONE_M)
                c.line(hx + s * 4, top + 14, ax, top + 21, STONE)
                c.rect(ax - 1, top + 20, 4, 4, STONE)
                c.line(ax + 1, top + 8, ax + 3, top + 18, GLOW)
    # Cracks: dull while stone, lit while it moves.
    for gx, gy in ((-3, 20), (-2, 21), (-3, 22), (3, 26), (4, 27), (-1, 13)):
        c.set(cx + gx, top + gy, GLOW if live else pal.SLATE)
    return base.finish(c, 48, 11, flash, False, foot=FOOT)


def statue_anims():
    f, out = statue, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d)]
        out[("walk", d)] = [f(d, lean=1, live=True), f(d, lean=2, live=True), f(d, lean=1, live=True), f(d, live=True)]
        out[("windup", d)] = [f(d, pose="raise", live=True), f(d, pose="raise", lean=-1, live=True, flash=True)]
        out[("attack", d)] = [f(d, pose="slam", lean=2, live=True), f(d, pose="slam", lean=2, live=True)]
        out[("hurt", d)] = [f(d, pose="bare", lean=-2, live=True, flash=True), f(d, lean=-1, live=True)]
    out[("death", "-")] = base.crumble_death(f("side", live=True), FOOT, 18)
    return out


ENEMIES = {
    "hollow_townsfolk": ("ASSET-060", townsfolk_anims, ["idle=4", "walk=6", "death=14"]),
    "shield_guard": ("ASSET-061", guard_anims, ["idle=4", "walk=7", "death=14"]),
    "drift_lantern": ("ASSET-062", lantern_anims, ["idle=5", "walk=6", "windup=10", "death=14"]),
    "lesser_scribe": ("ASSET-063", scribe_anims, ["idle=4", "walk=7", "death=14"]),
    "watching_statue": ("ASSET-064", statue_anims, ["idle=2", "walk=8", "death=14"]),
}


def write_all(enemies, size, note):
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    for enemy_id, (asset, make, fps) in enemies.items():
        if only and enemy_id not in only:
            continue
        out = os.path.join(OUT_DIR, f"enm_{enemy_id}_v2.pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists (hand edits?); use --force to overwrite")
            continue
        pxl = PxlFile(f"{asset} enm_{enemy_id}_v2", "sheet", f"the-last-hearth/assets/enemies/{enemy_id}/enm_{enemy_id}_v2", (size, size))
        pxl.fps = fps
        anims = make()
        for action in base.ORDER:
            for d in ("down", "up", "side", "-"):
                for i, c in enumerate(anims.get((action, d), [])):
                    pxl.add(f"{action} {d} {i}", c)
        pxl.save(out, f"{asset} {enemy_id}, {note} ({size}x{size}).")
        print(f"wrote {out}")


if __name__ == "__main__":
    write_all(ENEMIES, 48, "Phong cách v2 / C6.2")
