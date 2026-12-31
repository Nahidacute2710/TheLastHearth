#!/usr/bin/env python3
"""Art S3: the two Mine mini-bosses redrawn so they read apart from the common Hollow at a glance.

- Chain Overseer (MB-01, 64x64, uses the full height): stands UPRIGHT and square (the miners are
  hunched), long foreman's coat with ragged tails, brimmed foreman's hat, rusty chains crossed over
  the whole body with links that glow cold, a fist on the hip, the chain whip coiled in the other.
- Hollow Demolisher (MB-02, 64x64): top-heavy, huge rounded shoulders with the small head sunk
  between them and wrapped in a cloth mask (one glowing eye slit), dynamite strapped across the
  chest, a powder barrel on each hip with a BURNING fuse whose spark flickers frame to frame
  (fire colours glow through Vfx's emissive shader).

Drawn shape by shape per direction and pose (pose-to-pose, no stick limbs); shared finishing
(rim light, selective outline, foot shadow, crumble death) from draw_demo_enemies_v2.py. Writes
source_art/pixel/enemies/enm_<id>_v2.pxl (same files and SpriteFrames as S2). --force overwrites.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402

OUT_DIR = base.OUT_DIR
FOOT = 61

BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
COAT, COAT_D, COAT_L = pal.SLATE, pal.STONE_COLD, pal.ASH
GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP
RUST = [pal.BRICK, pal.WOOD_DARK, pal.BRICK, pal.STONE_LIGHT]

# Rust and dynamite need their own outline tones (selective outline reads DARK).
base.DARK.update({pal.DANGER: pal.WINE, pal.EMBER_RED: pal.WINE, pal.WINE: pal.WARM_SHADOW,
                  pal.FIRE_CORE: pal.FIRE_ORANGE, pal.SKIN_DARK: pal.WARM_SHADOW})


# ------------------------------------------------------------------------------------- chains
def chain(c, pts, phase=0, glow=True, every=5):
    """Rusty chain along a polyline: links alternate rust tones with a glint; every `every`-th link
    glows cold (the Hollow's light caught in the iron)."""
    i = phase
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for k in range(n + 1):
            x = round(x0 + (x1 - x0) * k / n)
            y = round(y0 + (y1 - y0) * k / n)
            link = i // 2
            if glow and link % every == 0:
                col = GLOW if i % 2 == 0 else GLOW_D
            else:
                col = RUST[i % len(RUST)]
            c.set(x, y, col)
            if i % 2 == 0:                      # links are 2 px thick across the line
                c.set(x, y + 1, pal.WOOD_DARK if col in RUST else GLOW_D)
            i += 1
    return i


def coil(c, x, y, glow=True):
    """The whip coiled in a fist: three loops of chain."""
    for r, ph in ((4, 0), (3, 3), (2, 6)):
        pts = [(x + r, y), (x, y + r), (x - r, y), (x, y - r), (x + r, y)]
        chain(c, pts, ph, glow, every=4)


# ------------------------------------------------------------------------------ overseer parts
def ov_leg(c, x, top, lifted, back=False):
    h = FOOT - top - (2 if lifted else 0)
    c.rect(x, top, 5, h, COAT_D)                          # trousers
    c.rect(x, top, 1, h, COAT)
    c.rect(x + 4, top, 1, h, pal.NIGHT)
    c.rect(x - (1 if not back else 0), top + h - 4, 6, 4, pal.ASH_BLACK)   # boot
    c.rect(x, top + h - 4, 5, 1, pal.STONE_COLD)
    # One shin bound with a turn of chain.
    chain(c, [(x, top + h - 8), (x + 4, top + h - 7)], top, glow=False)


def ov_hat(c, cx, y, d):
    # Dome, band, wide brim (the brim reads from every side).
    c.ellipse(cx + 0.5, y + 4, 5.5, 4.5, COAT)
    c.rect(cx - 5, y + 2, 11, 3, COAT)
    c.rect(cx - 3, y + 1, 5, 1, COAT_L)                   # light on the dome
    c.rect(cx - 5, y + 5, 11, 1, pal.WOOD_DARK)            # leather band
    if d == "side":
        c.rect(cx - 6, y + 6, 15, 2, pal.STONE_COLD)       # brim, longer in front
        c.rect(cx - 6, y + 6, 15, 1, COAT_L)
    else:
        c.rect(cx - 8, y + 6, 17, 2, pal.STONE_COLD)
        c.rect(cx - 8, y + 6, 17, 1, COAT_L)
        if d == "down":
            c.rect(cx - 1, y + 3, 3, 2, pal.METAL)          # foreman's badge
            c.set(cx, y + 3, pal.ASH_WHITE)


def ov_head(c, cx, y, d):
    if d == "up":
        c.rect(cx - 4, y, 9, 8, BODY_D)
        c.rect(cx - 4, y, 9, 2, pal.NIGHT)                 # under the brim
        c.set(cx + 2, y + 4, GLOW_D)                       # a crack on the nape
        c.set(cx + 2, y + 5, GLOW_D)
    elif d == "side":
        c.rect(cx - 3, y, 8, 8, BODY_D)
        c.rect(cx - 1, y, 7, 6, pal.ASH_BLACK)             # shadowed face
        c.set(cx + 3, y + 3, GLOW)
        c.set(cx + 5, y + 3, GLOW)
        c.rect(cx - 1, y + 6, 6, 2, BODY)                  # jaw, set hard
    else:
        c.rect(cx - 4, y, 9, 8, BODY_D)
        c.rect(cx - 3, y, 7, 6, pal.ASH_BLACK)
        c.set(cx - 2, y + 3, GLOW)                         # level, cold stare
        c.set(cx + 2, y + 3, GLOW)
        c.rect(cx - 3, y + 6, 7, 2, BODY)
        c.set(cx, y + 7, BODY_D)


def overseer(d, *, bob=0, sway=0, legs=("stand", "stand"), pose="hang", flash=False, dim=False, seed=0):
    c = Canvas(64, 64)
    cx = 32 + sway
    top = 3 + bob                                          # hat top: uses the full 64 height
    head_y, sh_y, waist_y, tail_y = top + 8, top + 17, top + 33, top + 44
    glow = not dim
    if d == "side":
        # Legs in stride, far leg darker.
        ov_leg(c, cx - 3 + (1 if legs[1] == "back" else 0), tail_y - 4, legs[1] == "up", True)
        c.recolor({COAT: COAT_D, COAT_D: pal.NIGHT})
        ov_leg(c, cx + (-1 if legs[0] == "back" else 1), tail_y - 4, legs[0] == "up")
        # Coat: straight back, chest out (upright), tails to the knee.
        c.rect(cx - 6, sh_y, 12, waist_y - sh_y, COAT)
        c.rect(cx - 6, sh_y, 2, waist_y - sh_y, COAT_D)    # back in shade
        c.rect(cx + 4, sh_y + 2, 2, 10, BODY)              # chest showing at the lapel
        c.set(cx + 5, sh_y + 5, GLOW if glow else GLOW_D)
        c.poly([(cx - 7, waist_y), (cx + 6, waist_y), (cx + 7, tail_y + 3), (cx - 8, tail_y + 4)], COAT)
        for x in range(cx - 8, cx + 8, 2):                 # ragged tails
            c.set(x, tail_y + 4, None)
            c.set(x + 1, tail_y + 3 + (x % 3 == 0), COAT_D)
        chain(c, [(cx - 6, sh_y + 1), (cx + 5, waist_y - 3)], seed, glow)
        chain(c, [(cx - 7, waist_y), (cx + 6, waist_y)], seed + 3, glow)
        ov_head(c, cx + 1, head_y, d)
        ov_hat(c, cx + 1, top, d)
        if pose == "up":
            c.rect(cx + 2, sh_y - 9, 3, 11, COAT)          # arm raised, whip above the hat
            c.rect(cx + 2, sh_y - 11, 3, 2, BODY)
            chain(c, [(cx + 3, sh_y - 12), (cx - 4, top - 2 if top > 2 else 0), (cx - 10, top + 2), (cx - 12, top + 8)], seed, glow)
        elif pose == "throw":
            c.rect(cx + 4, sh_y + 4, 9, 3, COAT)           # arm thrust forward
            c.rect(cx + 12, sh_y + 4, 3, 3, BODY)
            chain(c, [(cx + 15, sh_y + 5), (cx + 24, sh_y + 4), (cx + 31, sh_y + 6)], seed, glow)
        elif pose != "bare":
            c.rect(cx - 1, sh_y + 2, 3, 15, COAT_D)        # arm down, coil in the fist
            c.rect(cx - 1, sh_y + 17, 3, 3, BODY)
            coil(c, cx, sh_y + 22, glow)
    else:
        lift = {0: legs[0] == "up", 1: legs[1] == "up"}
        ov_leg(c, cx - 7, tail_y - 4, lift[0])
        ov_leg(c, cx + 3, tail_y - 4, lift[1])
        # Square shoulders, coat buttoned to the waist, chest bound with chains.
        c.rect(cx - 10, sh_y, 21, waist_y - sh_y, COAT)
        c.rect(cx - 11, sh_y + 1, 23, 4, COAT)            # shoulders
        c.rect(cx - 11, sh_y + 1, 23, 1, COAT_L)
        c.poly([(cx - 10, waist_y), (cx + 11, waist_y), (cx + 12, tail_y + 3), (cx - 11, tail_y + 3)], COAT)
        c.rect(cx - 1, waist_y, 3, tail_y - waist_y + 3, COAT_D)   # coat split
        for x in range(cx - 11, cx + 13, 2):               # ragged tails
            c.set(x, tail_y + 3, None)
            c.set(x + 1, tail_y + 2 + (x % 3 == 0), COAT_D)
        if d == "down":
            c.rect(cx - 2, sh_y + 1, 5, 12, BODY)          # cracked chest at the open collar
            c.set(cx, sh_y + 4, GLOW if glow else GLOW_D)
            c.set(cx + 1, sh_y + 5, GLOW if glow else GLOW_D)
            c.set(cx, sh_y + 7, GLOW_D)
            for y in (sh_y + 14, sh_y + 18):               # buttons
                c.set(cx, y, pal.METAL)
        else:
            c.rect(cx - 1, sh_y + 3, 3, 12, COAT_D)        # back seam
        # Chains crossed over the whole body, around the waist and down one leg.
        p = chain(c, [(cx - 10, sh_y + 2), (cx + 10, waist_y - 1)], seed, glow)
        chain(c, [(cx + 10, sh_y + 2), (cx - 10, waist_y - 1)], p, glow)
        chain(c, [(cx - 11, waist_y + 1), (cx + 11, waist_y + 1)], seed + 2, glow)
        chain(c, [(cx + 9, waist_y + 2), (cx + 10, tail_y + 6)], seed + 4, glow, every=3)
        ov_head(c, cx, head_y, d)
        ov_hat(c, cx, top, d)
        # Arm on screen-left hangs with the coiled whip; the other fist rests on the hip.
        left = -1 if d == "down" else 1
        if pose == "bare":                                 # acting.py puts the arms on
            base.lower_dark(c, waist_y + 2)
            return base.finish(c, 64, 11, flash, dim, foot=FOOT)
        ax = cx - 14 if left < 0 else cx + 12
        c.rect(ax, sh_y + 2, 3, 16, COAT_D)
        c.rect(ax, sh_y + 2, 1, 16, COAT)
        c.rect(ax, sh_y + 18, 3, 3, BODY)
        coil(c, ax + 1, sh_y + 24, glow)
        hx = cx + 12 if left < 0 else cx - 14
        if pose == "up":
            c.rect(hx, top - 1 if top > 1 else 0, 3, sh_y - top + 3, COAT_D)
            c.rect(hx, top - 3 if top > 3 else 0, 3, 3, BODY)
            chain(c, [(hx + 1, top - 2 if top > 2 else 0), (hx - 8, 1), (hx - 16, 3), (hx - 20, 8)], seed, glow)
        elif pose == "throw":
            c.rect(hx, sh_y + 3, 3, 8, COAT_D)
            c.rect(hx, sh_y + 11, 3, 3, BODY)
            chain(c, [(hx + 1, sh_y + 14), (hx + (6 if left < 0 else -6), sh_y + 22), (hx + (12 if left < 0 else -12), sh_y + 26)], seed, glow)
        else:
            # Fist on the hip: elbow out, a hard triangle in the silhouette.
            ex = hx + (4 if left < 0 else -2)
            c.line(hx + 1, sh_y + 3, ex, sh_y + 9, COAT_D)
            c.line(hx + 2, sh_y + 3, ex + 1, sh_y + 9, COAT)
            c.line(ex, sh_y + 9, cx + (9 if left < 0 else -9), waist_y - 1, COAT_D)
            c.line(ex + 1, sh_y + 10, cx + (10 if left < 0 else -8), waist_y, COAT)
            c.rect(cx + (9 if left < 0 else -11), waist_y - 2, 3, 3, BODY)
    if d != "side":
        base.lower_dark(c, waist_y + 2)
    return base.finish(c, 64, 11, flash, dim, foot=FOOT)


def overseer_anims():
    out = {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [overseer(d, seed=0), overseer(d, dim=True, seed=1), overseer(d, bob=1, seed=2), overseer(d, bob=1, dim=True, seed=3)]
        if d == "side":
            seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "up"), 0), (("back", "up"), -1),
                   (("back", "fwd"), 0), (("back", "fwd"), 1), (("up", "stand"), 0), (("up", "back"), -1)]
            out[("walk", d)] = [overseer(d, legs=l, bob=max(b, 0), seed=i) for i, (l, b) in enumerate(seq)]
        else:
            # Measured march: little sway, no lurch (the miners stagger, he does not).
            seq = [(("stand", "up"), 0), (("stand", "up"), 1), (("stand", "stand"), 0), (("stand", "stand"), 0),
                   (("up", "stand"), 0), (("up", "stand"), 1), (("stand", "stand"), 0), (("stand", "stand"), 0)]
            out[("walk", d)] = [overseer(d, legs=l, bob=b, seed=i) for i, (l, b) in enumerate(seq)]
        out[("windup", d)] = [overseer(d, pose="up", bob=1), overseer(d, pose="up", flash=True), overseer(d, pose="up", flash=True, seed=2)]
        out[("attack", d)] = [overseer(d, pose="throw", bob=1), overseer(d, pose="throw", bob=1, sway=1, seed=1), overseer(d, bob=1)]
        out[("hurt", d)] = [overseer(d, bob=1, sway=-2, flash=True), overseer(d, bob=1, sway=-1)]
        out[("stunned", d)] = [overseer(d, bob=2, dim=True), overseer(d, bob=2, sway=1, dim=True, seed=2)]
    out[("death", "-")] = base.crumble_death(overseer("side", flash=True), FOOT, 18)
    return out


# --------------------------------------------------------------------------- demolisher parts
def spark(c, x, y, frame):
    """A burning fuse tip: a hot core and sparks that jump around frame to frame."""
    c.set(x, y, pal.FIRE_CORE)
    c.set(x + (frame % 2), y - 1, pal.FIRE_YELLOW)
    jumps = [(-1, -2), (2, -1), (1, -3), (-2, 0)]
    jx, jy = jumps[frame % 4]
    c.set(x + jx, y + jy, pal.FIRE_ORANGE)
    c.set(x - jx, y + jy // 2, pal.FIRE_YELLOW if frame % 3 == 0 else pal.FIRE_ORANGE)
    c.set(x, y + 1, pal.FIRE_ORANGE)


def barrel(c, x, y, frame, fuse_up=True, flip=False):
    """Powder barrel 9x11 strapped to the hip, its fuse curling up to a spark."""
    c.rect(x, y + 1, 9, 10, pal.WOOD_MID)
    c.rect(x + 1, y, 7, 1, pal.WOOD_MID)
    c.rect(x + 1, y + 11, 7, 1, pal.WOOD_DARK)
    c.rect(x, y + 1, 2, 10, pal.WOOD_LIGHT) if not flip else c.rect(x + 7, y + 1, 2, 10, pal.WOOD_LIGHT)
    for yy in (y + 2, y + 8):
        c.rect(x, yy, 9, 1, pal.STONE_COLD)
    c.rect(x + 3, y + 4, 3, 3, pal.ASH_WHITE)           # warning mark
    c.set(x + 4, y + 5, pal.DANGER)
    if fuse_up:
        fx = x + (6 if not flip else 2)
        burn = frame % 4                                  # the fuse shortens and grows back as it fizzes
        pts = [(fx, y), (fx + (1 if not flip else -1), y - 2), (fx, y - 4 + burn // 2)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            c.line(x0, y0, x1, y1, pal.ASH_LIGHT)
        spark(c, pts[-1][0], pts[-1][1] - 1, frame)


def dynamite_band(c, x0, y0, x1, y1, n):
    c.line(x0, y0, x1, y1, pal.WOOD_DARK)               # strap
    c.line(x0, y0 + 1, x1, y1 + 1, pal.WARM_SHADOW)
    for k in range(n):
        x = round(x0 + (x1 - x0) * (k + 0.5) / n)
        y = round(y0 + (y1 - y0) * (k + 0.5) / n)
        c.rect(x, y - 2, 2, 5, pal.DANGER)
        c.set(x + 1, y - 2, pal.EMBER_RED)
        c.set(x, y - 3, pal.ASH_LIGHT)                   # fuse tip of each stick
        c.rect(x, y + 1, 2, 1, pal.EMBER_RED)


def masked_head(c, cx, y, d, glow):
    if d == "up":
        c.ellipse(cx + 0.5, y + 4, 4.5, 4, BODY_D)
        c.rect(cx - 3, y + 2, 8, 3, pal.SLATE)           # mask cloth knot at the back
        c.rect(cx + 3, y + 4, 2, 5, pal.SLATE)           # cloth tails
        return
    c.ellipse(cx + 0.5, y + 4, 4.5, 4, BODY_D)
    c.rect(cx - 4, y + 3, 10, 6, pal.SLATE)              # cloth mask wrapped over the face
    c.rect(cx - 4, y + 3, 10, 1, pal.ASH)
    c.rect(cx - 3, y + 2, 8, 1, pal.NIGHT)               # eye slit
    if d == "side":
        c.set(cx + 3, y + 2, GLOW if glow else GLOW_D)
        c.rect(cx - 5, y + 5, 2, 5, pal.SLATE)           # cloth tail behind
    else:
        c.set(cx - 1, y + 2, GLOW if glow else GLOW_D)
        c.set(cx + 2, y + 2, GLOW if glow else GLOW_D)
        c.set(cx + 5, y + 9, pal.SLATE)


def demolisher(d, *, bob=0, sway=0, legs=("stand", "stand"), pose="hang", flash=False, dim=False, lit=False, frame=0):
    c = Canvas(64, 64)
    cx = 32 + sway
    sh = 15 + bob                                          # shoulder top: a high, heavy mass
    waist = sh + 24
    glow = not dim
    leg_top = waist + 4
    if d == "side":
        for k, (x, dark) in enumerate(((cx - 5, True), (cx + 1, False))):
            up = legs[1 - k] == "up"
            h = FOOT - leg_top - (2 if up else 0)
            c.rect(x, leg_top, 7, h, pal.STONE_COLD if dark else COAT_D)
            c.rect(x - 1, leg_top + h - 4, 9, 4, pal.ASH_BLACK)
        # Torso leaning forward under a huge rounded shoulder.
        c.poly([(cx - 9, waist + 4), (cx - 11, sh + 8), (cx - 4, sh), (cx + 8, sh + 2), (cx + 12, sh + 10), (cx + 9, waist + 4)], BODY)
        c.ellipse(cx + 1, sh + 6, 10, 7, BODY)            # the hump of the shoulder
        c.rect(cx - 9, waist - 2, 18, 6, COAT_D)           # belt and trousers top
        for gx, gy in ((cx - 3, sh + 9), (cx + 2, sh + 13), (cx - 6, sh + 16)):
            c.set(gx, gy, GLOW if glow else GLOW_D)        # cracks
        dynamite_band(c, cx - 8, sh + 6, cx + 9, waist - 3, 5)
        masked_head(c, cx + 9, sh + 3, d, glow)            # head low and forward
        barrel(c, cx - 3, waist - 4, frame)
        if pose == "up":
            c.rect(cx + 1, sh - 10, 5, 12, BODY)
            dynamite_band(c, cx - 2, sh - 12, cx + 8, sh - 12, 4)
            spark(c, cx + 3, sh - 16, frame)
        elif pose == "throw":
            c.rect(cx + 8, sh + 6, 12, 5, BODY)
            c.rect(cx + 19, sh + 5, 4, 7, BODY_D)
        elif pose != "bare":
            c.rect(cx + 2, sh + 8, 6, 16, BODY_D)          # thick arm, huge fist
            c.rect(cx + 1, sh + 23, 8, 6, BODY)
    else:
        for k, x in enumerate((cx - 10, cx + 3)):
            up = legs[k] == "up"
            h = FOOT - leg_top - (2 if up else 0)
            c.rect(x, leg_top, 8, h, COAT_D)
            c.rect(x, leg_top, 1, h, COAT)
            c.rect(x - 1, leg_top + h - 4, 10, 4, pal.ASH_BLACK)
        # Barrel chest under two great shoulders (the widest thing on screen).
        c.poly([(cx - 12, waist + 4), (cx - 13, sh + 8), (cx + 13, sh + 8), (cx + 12, waist + 4)], BODY)
        c.ellipse(cx - 12, sh + 6, 11, 7, BODY)
        c.ellipse(cx + 12, sh + 6, 11, 7, BODY)
        c.ellipse(cx - 13, sh + 3, 6, 2, pal.ASH)       # light on the shoulder humps
        c.ellipse(cx + 11, sh + 3, 6, 2, pal.ASH)
        c.rect(cx - 12, waist, 25, 5, COAT_D)              # belt
        c.rect(cx - 12, waist, 25, 1, pal.WOOD_DARK)
        c.set(cx, waist + 2, pal.METAL)
        if d == "down":
            for gx, gy in ((cx - 6, sh + 12), (cx + 7, sh + 14), (cx + 1, sh + 18), (cx - 9, sh + 5)):
                c.set(gx, gy, GLOW if glow else GLOW_D)
                c.set(gx + 1, gy + 1, GLOW_D)
            dynamite_band(c, cx - 11, sh + 7, cx + 11, waist - 3, 7)
            dynamite_band(c, cx + 11, sh + 7, cx - 11, waist - 3, 0)   # the second strap, no sticks
        else:
            c.line(cx - 10, sh + 7, cx + 10, waist - 2, pal.WOOD_DARK)  # straps crossing the back
            c.line(cx + 10, sh + 7, cx - 10, waist - 2, pal.WOOD_DARK)
            for gx, gy in ((cx - 4, sh + 10), (cx + 6, sh + 16)):
                c.set(gx, gy, GLOW if glow else GLOW_D)
        masked_head(c, cx, sh - 5, d, glow)                 # sunk between the shoulders
        # Arms: thick, hanging wide of the body; fists like stones.
        for k, ax in enumerate((cx - 26, cx + 21) if pose != "bare" else ()):
            raised = pose == "up" and k == 1
            if raised:
                c.rect(ax - 2, sh - 8, 6, 16, BODY)
                dynamite_band(c, ax - 6, sh - 10, ax + 6, sh - 10, 5)
                spark(c, ax - 1, sh - 14, frame)
            elif pose == "throw" and k == 1:
                c.rect(ax, sh + 4, 6, 9, BODY_D)
                c.rect(ax - 1, sh + 12, 8, 7, BODY)
            else:
                c.rect(ax, sh + 4, 6, 18, BODY_D)
                c.rect(ax + (0 if k == 0 else 4), sh + 4, 2, 18, BODY)
                c.rect(ax - 1, sh + 21, 8, 6, BODY)
        # Powder barrels on both hips, in front of the arms, fuses burning.
        barrel(c, cx - 20, waist - 4, frame, True, False)
        barrel(c, cx + 12, waist - 4, frame + 2, True, True)
    if d != "side":
        base.lower_dark(c, waist + 5)
    return base.finish(c, 64, 15, flash, dim, foot=FOOT)


def demolisher_anims():
    out = {}
    for d in ("down", "up", "side"):
        # Idle: four frames so the fuse sparks never sit still.
        out[("idle", d)] = [demolisher(d, frame=0), demolisher(d, dim=True, frame=1), demolisher(d, bob=1, frame=2), demolisher(d, bob=1, dim=True, frame=3)]
        if d == "side":
            seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "up"), 0), (("back", "up"), 1),
                   (("back", "fwd"), 0), (("back", "fwd"), 1), (("up", "stand"), 0), (("up", "back"), 1)]
            out[("walk", d)] = [demolisher(d, legs=l, bob=b, frame=i) for i, (l, b) in enumerate(seq)]
        else:
            # Heavy rolling gait: the whole mass rocks side to side.
            seq = [(("stand", "up"), 0, 1), (("stand", "up"), 1, 1), (("stand", "stand"), 1, 0), (("stand", "stand"), 0, -1),
                   (("up", "stand"), 0, -1), (("up", "stand"), 1, -1), (("stand", "stand"), 1, 0), (("stand", "stand"), 0, 1)]
            out[("walk", d)] = [demolisher(d, legs=l, bob=b, sway=w, frame=i) for i, (l, b, w) in enumerate(seq)]
        out[("windup", d)] = [demolisher(d, pose="up", frame=0), demolisher(d, pose="up", bob=-1, flash=True, frame=1), demolisher(d, pose="up", bob=-1, flash=True, frame=2)]
        out[("attack", d)] = [demolisher(d, pose="throw", bob=1, frame=3), demolisher(d, pose="throw", bob=1, sway=1, frame=0), demolisher(d, bob=1, frame=1)]
        out[("hurt", d)] = [demolisher(d, bob=1, sway=-2, flash=True, frame=2), demolisher(d, sway=-1, frame=3)]
        out[("stunned", d)] = [demolisher(d, bob=2, dim=True, frame=0), demolisher(d, bob=2, sway=1, dim=True, frame=2)]
    out[("death", "-")] = base.crumble_death(demolisher("side", flash=True), FOOT, 20)
    return out


ENEMIES = {
    "chain_overseer": ("MB-01", overseer_anims, ["idle=4", "walk=8", "death=14"]),
    "hollow_demolisher": ("MB-02", demolisher_anims, ["idle=8", "walk=7", "death=14"]),
}


def main():
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    for enemy_id, (asset, make, fps) in ENEMIES.items():
        if only and enemy_id not in only:
            continue
        out = os.path.join(OUT_DIR, f"enm_{enemy_id}_v2.pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists (hand edits?); use --force to overwrite")
            continue
        pxl = PxlFile(f"{asset} enm_{enemy_id}_v2", "sheet", f"the-last-hearth/assets/enemies/{enemy_id}/enm_{enemy_id}_v2", (64, 64))
        pxl.fps = fps
        anims = make()
        for action in base.ORDER:
            for d in ("down", "up", "side", "-"):
                for i, c in enumerate(anims.get((action, d), [])):
                    pxl.add(f"{action} {d} {i}", c)
        pxl.save(out, f"{asset} {enemy_id}, Phong cách v2 / art S3 (64x64).")
        print(f"wrote {out}")


if __name__ == "__main__":
    main()
