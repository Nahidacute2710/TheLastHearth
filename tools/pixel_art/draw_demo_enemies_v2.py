#!/usr/bin/env python3
"""Phong cách v2 S2: the rest of the demo's enemies, hand-drawn parts in key poses.

- Hollow Thrower (ASSET-012, 48x48): big, hunched, a sack of rocks on its back, long arms.
- Ash Wisp (ASSET-016, 48x48): a floating cold-blue flame with a faint human face inside.
- Chain Overseer (mini-boss, 64x64): a tall Hollow miner wrapped in chains, a chain whip in hand.
- Hollow Demolisher (mini-boss, 64x64): a huge hunched Hollow with powder barrels on its hips.

Cold Hollow palette (#33–#36), glowing cold eyes and cracks, cold rim light, selective outline
(ART_BIBLE 10.11). Writes source_art/pixel/enemies/enm_<id>_v2.pxl; edit those by hand afterwards
(--force overwrites hand edits).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "source_art", "pixel", "enemies")

M = {
    "G": pal.HOLLOW_LIGHT, "g": pal.HOLLOW_MID, "n": pal.STONE_COLD, "N": pal.ASH_BLACK,
    "o": pal.HOLLOW_GLOW, "O": pal.HOLLOW_GLOW_DEEP,
    "S": pal.ASH, "s": pal.SLATE,                                   # rags
    "K": pal.SLATE, "k": pal.STONE_COLD, "r": pal.STONE_LIGHT, "R": pal.ASH,  # sack, rocks
    "M": pal.STONE_LIGHT, "m": pal.SLATE,                           # held rock
    "c": pal.METAL, "C": pal.STONE_LIGHT, "x": pal.SLATE,           # chain links
    "W": pal.WOOD_MID, "w": pal.WOOD_DARK, "b": pal.BRICK,          # barrels (wood, iron bands)
    "u": pal.ASH_LIGHT, "f": pal.FIRE_ORANGE, "F": pal.FIRE_YELLOW,  # fuse, spark
    "h": pal.STONE_COLD, "H": pal.SLATE, "q": pal.STONE_LIGHT,      # helmet
    "a": pal.ASH_LIGHT, "A": pal.ASH,
}
DARK = {
    pal.HOLLOW_LIGHT: pal.STONE_COLD, pal.HOLLOW_MID: pal.NIGHT, pal.STONE_COLD: pal.NIGHT,
    pal.ASH_BLACK: pal.NIGHT, pal.SLATE: pal.NIGHT, pal.ASH: pal.STONE_COLD, pal.STONE_LIGHT: pal.STONE_COLD,
    pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP, pal.HOLLOW_GLOW_DEEP: pal.STONE_COLD, pal.METAL: pal.STONE_COLD,
    pal.WOOD_MID: pal.WARM_SHADOW, pal.WOOD_DARK: pal.WARM_SHADOW, pal.BRICK: pal.WARM_SHADOW,
    pal.ASH_LIGHT: pal.SLATE, pal.FIRE_ORANGE: pal.EMBER_RED, pal.FIRE_YELLOW: pal.FIRE_ORANGE,
}
RIM = {pal.HOLLOW_MID: pal.HOLLOW_LIGHT, pal.SLATE: pal.ASH, pal.STONE_COLD: pal.SLATE}
CRACK_DIM = {pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP}
CRACK_HOT = {pal.HOLLOW_GLOW_DEEP: pal.HOLLOW_GLOW}


def P(rows):
    return fv.part(rows, M)


def finish(c, size, shadow_rx, flash=False, dim=False, foot=None):
    if dim:
        c.recolor(CRACK_DIM)
    if flash:
        c.recolor(CRACK_HOT)
    fv.rim_light(c, RIM, -1)
    fv.selective_outline(c, DARK, pal.NIGHT)
    foot = foot if foot is not None else size - 3
    c.shadow(size // 2, foot + 1, shadow_rx, 1)
    return c


def lower_dark(c, from_y):
    """The lower body sinks into shadow (rags and legs one tone darker than the chest)."""
    dark = {pal.ASH: pal.SLATE, pal.HOLLOW_LIGHT: pal.HOLLOW_MID, pal.HOLLOW_MID: pal.STONE_COLD}
    for y in range(max(0, from_y), c.h):
        for x in range(c.w):
            if c.px[y][x] in dark:
                c.px[y][x] = dark[c.px[y][x]]


def crumble_death(base, ground, mound_w):
    """Death: cracks flare, then the body turns to ash from the top down and falls into a mound."""
    frames = [base]
    ash = {pal.HOLLOW_LIGHT: pal.ASH_LIGHT, pal.HOLLOW_MID: pal.ASH, pal.STONE_COLD: pal.SLATE,
           pal.ASH_BLACK: pal.SLATE, pal.HOLLOW_GLOW_DEEP: pal.ASH_LIGHT}
    top = min(y for y in range(base.h) for x in range(base.w) if base.px[y][x] not in (None, pal.SHADOW))
    step = max(1, (ground - top) // 5)
    for k in range(1, 6):
        c = base.copy()
        cut = top + k * step
        for y in range(c.h):
            for x in range(c.w):
                v = c.px[y][x]
                if v is None or v == pal.SHADOW:
                    continue
                if y < cut:
                    c.px[y][x] = None
                    if (x * 7 + y * 3 + k) % 5 == 0:
                        ny, nx = min(ground, y + k * 3), x + ((x + y) % 3 - 1) * k
                        if 0 <= nx < c.w:
                            c.px[ny][nx] = pal.ASH_LIGHT if (x + y) % 2 else pal.ASH
                elif v in ash:
                    c.px[y][x] = ash[v]
        if k == 5:
            cx = c.w // 2
            c.rect(cx - mound_w // 2, ground - 1, mound_w, 2, pal.ASH)
            c.rect(cx - mound_w // 2 + 2, ground - 2, mound_w - 4, 1, pal.ASH_LIGHT)
            c.set(cx, ground - 1, pal.HOLLOW_GLOW)
        frames.append(c)
    return frames


# =================================================================================== thrower
THROWER = {
    "torso_side": P([
        "....gGGGGg....",
        "..gGGGGGGGGg..",
        ".gGGnGGGGoGGg.",
        "gGGnGGGGGoOGGg",
        "gGnGGGGnGGoGGg",
        "gGGGGnGGGGGGg.",
        "gGnGGGGGGnGg..",
        ".gGGGnGGGGgg..",
        ".gGGGGGGGgg...",
        ".SSSSSSSSs....",
        ".sSsSSsSSs....",
        "SsS.sSs.Ss....",
        ".s...s...s....",
    ]),
    "torso_down": P([
        "...gGGGGGGGGg...",
        ".ggGGGGGGGGGGgg.",
        "gGGGnGGGGGGoGGGg",
        "gGGnGGGGGGGoOGGg",
        "gGGnGGnGGGGGoGGg",
        "gGGGGGGGnGGGGGg.",
        ".gGGnGGGGGGnGGg.",
        ".gGGGGnGGGGGGg..",
        "..gGGGGGGGGGg...",
        "..SSSSSSSSSSs...",
        "..sSsSSsSSsSs...",
        ".SsS.sSs.SsS.s..",
        "..s...s...s.....",
    ]),
    "torso_up": P([
        "...gGGGGGGGGg...",
        ".ggGGGGGGGGGGgg.",
        "gGGGGGGGGGGGGGGg",
        "gGGnGGGGGGGGGGGg",
        "gGGGGGGGGGGnGGGg",
        "gGGGGGGGGGGGGGg.",
        ".gGGGGGGGGGGGGg.",
        ".gGGGGGGGGGGGg..",
        "..gGGGGGGGGGg...",
        "..SSSSSSSSSSs...",
        "..sSsSSsSSsSs...",
        ".SsS.sSs.SsS.s..",
        "..s...s...s.....",
    ]),
    "head_side": P([".gggggg.", "gGNNNNNg", "gNNNoNoN", "gNNNNNNg", ".gNNNNg.", "..gggg.."]),
    "head_down": P([".gggggg.", "gGNNNNGg", "gNoNNoNg", "gNNNNNNg", ".gNNNNg.", "..gggg.."]),
    "head_up": P([".gggggg.", "gGGGGGGg", "gGGnGGGg", "gGGGGOGg", ".gGGGGg.", "..gggg.."]),
    "sack_side": P([
        "..kKKKKk..",
        ".kKrKKRKk.",
        "kKKKKrKKKk",
        "kKRKKKKKrk",
        "kKKKrKKKKk",
        "kKKKKKKRKk",
        "kKrKKKKKKk",
        ".kKKKRKKk.",
        "..kKKKKk..",
    ]),
    "sack_back": P([
        "...kKKKKKk..",
        "..kKrKKRKKk.",
        ".kKKKKrKKKKk",
        "kKRKKKKKKrKk",
        "kKKKrKKKRKKk",
        "kKKKKKKKKKKk",
        "kKrKKKKrKKKk",
        ".kKKKRKKKKk.",
        "..kKKKKKKk..",
        "...kkkkkk...",
    ]),
    "sack_top": P(["..kKKKKKKKKk..", ".kKrKKKKRKKKk.", "kKKKKrKKKKKrKk"]),
    "arm_hang": P(["gGg", "gGg", "gGg", "nGg", ".gGg", ".gGg", ".gGg", ".nGg", ".GGn", "GGGn", "nnn."]),
    "arm_up": P(["..nGg", "..gGg", ".gGg.", ".gGg.", "gGg..", "gGg..", "gGg.."]),
    "arm_throw": P(["gGg.....", ".gGGg...", "...gGGg.", ".....gGG", "......Gn"]),
    "leg_stand": P(["SSSS", "SsSS", "gGGg", "gGGg", "gGGg", "gGGg", "gGGgg", "nnnnn"]),
    "leg_lift": P(["SSSS", "SsSS", "gGGg", "gGGg", "gGGgg", "nnnnn"]),
    "leg_fwd": P(["SSSS.", "SsSS.", ".gGGg", ".gGGg", ".gGGg", ".gGGg", ".gGGgg", ".nnnnn"]),
    "leg_back": P([".SSSS", ".SsSS", "gGGg.", "gGGg.", "gGGg.", "gGGg.", "gGGgg.", "nnnnn."]),
    "rock": P([".MM.", "MMMm", "MMmm", ".mm."]),
}


def thrower(d, *, bob=0, sway=0, legs=("stand", "stand"), pose="hang", flash=False, dim=False):
    t = THROWER
    layers = []
    ty = 25 + bob
    if d == "side":
        tx = 15 + sway
        layers.append((t["leg_" + legs[1]], 20, 45 - t["leg_" + legs[1]].h + 1))
        if pose == "up":
            layers.append((t["arm_up"], tx + 3, ty - 6))
            layers.append((t["rock"], tx + 2, ty - 10))
        layers.append((t["sack_side"], tx - 6, ty - 4))
        layers.append((t["leg_" + legs[0]], 23, 45 - t["leg_" + legs[0]].h + 1))
        layers.append((t["torso_side"], tx, ty))
        layers.append((t["head_side"], tx + 10, ty + 1))   # head thrust forward, low
        if pose == "throw":
            layers.append((t["arm_throw"], tx + 10, ty + 3))
        elif pose == "hang":
            layers.append((t["arm_hang"], tx + 9, ty + 3))
    else:
        tx = 16 + sway
        lh = t["leg_" + ("lift" if legs[0] == "up" else "stand")]
        rh = t["leg_" + ("lift" if legs[1] == "up" else "stand")]
        if d == "down":
            layers.append((t["sack_top"], tx + 1, ty - 3))
        layers.append((lh, 18, 45 - lh.h + 1))
        layers.append((rh, 26, 45 - rh.h + 1, True))
        layers.append((t["torso_" + d], tx, ty))
        if d == "up":
            layers.append((t["sack_back"], tx + 2, ty - 2))
        layers.append((t["head_" + d], tx + 4, ty - 3 + (1 if d == "down" else 0)))
        left = t["arm_hang"]
        if pose != "bare":
            layers.append((left, tx - 2, ty + 3 + max(0, sway)))
        if pose == "up":
            layers.append((P(["gGg", "gGg", "gGg", "gGg", "gGg", "gGg"]), tx + 14, ty - 5))
            layers.append((t["rock"], tx + 13, ty - 9))
        elif pose == "throw":
            layers.append((P(["gGg", "gGg", "gGg", "nGg", "GGn"]), tx + 13, ty + 5))
        elif pose != "bare":
            layers.append((left, tx + 14, ty + 3 + max(0, -sway), True))
    c = fv.compose(layers)
    if d != "side":
        lower_dark(c, ty + 9)
    return finish(c, 48, 9, flash, dim)


def thrower_anims():
    out = {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [thrower(d), thrower(d, dim=True), thrower(d, bob=1), thrower(d, bob=1, dim=True)]
        if d == "side":
            seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "lift"), 0), (("back", "lift"), -1),
                   (("back", "fwd"), 0), (("back", "fwd"), 1), (("lift", "stand"), 0), (("lift", "back"), -1)]
            out[("walk", d)] = [thrower(d, legs=l, bob=b) for l, b in seq]
        else:
            seq = [(("stand", "up"), 0, 1), (("stand", "up"), 1, 1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, -1),
                   (("up", "stand"), 0, -1), (("up", "stand"), 1, -1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, 1)]
            out[("walk", d)] = [thrower(d, legs=l, bob=b, sway=w) for l, b, w in seq]
        out[("windup", d)] = [thrower(d, pose="up"), thrower(d, pose="up", bob=-1, flash=True), thrower(d, pose="up", bob=-1, sway=-1, flash=True)]
        out[("attack", d)] = [thrower(d, pose="throw", sway=1), thrower(d, pose="throw", bob=1, sway=2), thrower(d, pose="hang", bob=1, sway=1)]
        out[("hurt", d)] = [thrower(d, bob=-1, sway=-2, flash=True), thrower(d, sway=-1)]
        out[("stunned", d)] = [thrower(d, bob=2, dim=True), thrower(d, bob=2, sway=1)]
    out[("death", "-")] = crumble_death(thrower("side", flash=True), 45, 12)
    return out


# ===================================================================================== wisp
WISP_FLAME = [  # a cold flame, four hand-drawn flicker frames (tip wanders, base breathes)
    P([
        ".....O.....",
        "....OoO....",
        "...OooO....",
        "...OoooO...",
        "..OoooooO..",
        "..OooaooO..",
        ".OoooooooO.",
        ".OoNoooNoO.",
        ".OoooooooO.",
        ".OooNNNooO.",
        "..OoooooO..",
        "..OOoooOO..",
        "...OOOOO...",
    ]),
    P([
        "......O....",
        ".....OoO...",
        "....OooO...",
        "...OoooO...",
        "..OoooooO..",
        "..OoaoooO..",
        ".OoooooooO.",
        ".OoNoooNoO.",
        ".OoooooooO.",
        ".OooNNNooO.",
        "..OoooooO..",
        "..OOoooOO..",
        "...OOOOO...",
    ]),
    P([
        "....O......",
        "....OO.....",
        "...OooO....",
        "...OoooO...",
        "..OoooooO..",
        "..OoooaoO..",
        ".OoooooooO.",
        ".OoNoooNoO.",
        ".OoooooooO.",
        ".OooNNNooO.",
        "..OoooooO..",
        "..OOoooOO..",
        "...OOOOO...",
    ]),
    P([
        ".....O.....",
        ".....OO....",
        "....OooO...",
        "...OoooO...",
        "..OoooooO..",
        "..OooooaO..",
        ".OoooooooO.",
        ".OoNoooNoO.",
        ".OoooooooO.",
        ".OooNNNooO.",
        "..OoooooO..",
        "..OOoooOO..",
        "...OOOOO...",
    ]),
]
# The face is faint: its "N" pixels are drawn in the deep cold tone, not black.
WISP_FACE = {pal.ASH_BLACK: pal.SLATE, pal.ASH_LIGHT: pal.ASH_WHITE}


def wisp_flame(flick):
    """Art S3: a torn cold flame around a face in pain (no cute smile). Ragged notches bite the
    edges, tongues tear off and drift above, and the face is two sunken sockets over a mouth
    stretched open in a silent scream, warped a little differently each frame."""
    c = Canvas(24, 30)
    cx, cy = 12, 18
    c.ellipse(cx, cy, 7.5, 8.5, pal.HOLLOW_GLOW_DEEP)
    c.ellipse(cx, cy + 1, 5.5, 6.5, pal.HOLLOW_GLOW)
    # Tongues rising from the crown, lengths cycling so the flame writhes.
    tongues = [(-5, 6), (-2, 10), (1, 8), (4, 11), (6, 5)]
    for i, (dx, h) in enumerate(tongues):
        h = h - ((i + flick) % 3) * 2
        x = cx + dx
        for k in range(h):
            y = cy - 7 - k
            w = 2 if k < h // 2 else 1
            col = pal.HOLLOW_GLOW if k < h // 3 and w == 2 else pal.HOLLOW_GLOW_DEEP
            sway = ((k + i + flick) // 3) % 2 * (1 if i % 2 else -1)
            c.rect(x + sway, y, w, 1, col)
        # A torn-off scrap drifting above the tongue.
        if (i + flick) % 2 == 0:
            c.set(x + (flick % 2), cy - 9 - h, pal.HOLLOW_GLOW_DEEP)
    # Ragged edges: notches bitten out of both flanks and the base.
    for y in range(cy - 6, cy + 9):
        if (y * 3 + flick) % 4 == 0:
            for x in range(c.w):
                if c.px[y][x] is not None:
                    c.px[y][x] = None
                    break
        if (y * 5 + flick * 2) % 5 == 0:
            for x in range(c.w - 1, -1, -1):
                if c.px[y][x] is not None:
                    c.px[y][x] = None
                    break
    for x in range(cx - 6, cx + 7, 3):
        c.set(x + flick % 2, cy + 8, None)
        c.set(x + flick % 2, cy + 9, pal.HOLLOW_GLOW_DEEP if (x + flick) % 2 else None)
    # Face. Brows pulled up in the middle (anguish), deep sockets, a pinprick far inside.
    ex = (cx - 4, cx + 2)
    for k, x in enumerate(ex):
        c.rect(x, cy - 2, 3, 3, pal.STONE_COLD)
        c.rect(x + (1 if k == 0 else 0), cy - 1, 2, 2, pal.NIGHT)
        c.set(x + (2 if k == 0 else 0), cy - 3, pal.STONE_COLD)       # brow rises toward the middle
        c.set(x + (1 if k == 0 else 1), cy, pal.HOLLOW_GLOW if flick % 2 else pal.ASH_WHITE)
    # The mouth: a long open hole, its jaw dragged a pixel left or right by the writhing.
    mx = cx - 1 + (flick % 3) - 1
    c.rect(mx, cy + 2, 3, 5, pal.STONE_COLD)
    c.rect(mx + 1, cy + 2, 1, 5, pal.NIGHT)
    c.rect(mx, cy + 3, 3, 3, pal.NIGHT)
    c.set(mx - 1, cy + 4, pal.STONE_COLD)
    return c


def wisp(flick=0, *, dy=0, swell=0, flash=False, fade=0):
    flame = wisp_flame(flick % 4)
    if swell:
        big = Canvas(flame.w + 2 * swell, flame.h + 2 * swell)
        for y in range(big.h):
            for x in range(big.w):
                sx = int(x * flame.w / big.w)
                sy = int(y * flame.h / big.h)
                big.px[y][x] = flame.px[sy][sx]
        flame = big
    if flash:
        flame.recolor({pal.HOLLOW_GLOW_DEEP: pal.HOLLOW_GLOW})
    c = fv.compose([(flame, 24 - flame.w // 2, 26 - flame.h // 2 + dy)])
    # Cold embers shed under the flame.
    for i, (ex, ey) in enumerate(((21, 38), (26, 40), (24, 42))):
        if (i + flick) % 2 == 0 and fade < 4:
            c.set(ex, ey + dy, pal.HOLLOW_GLOW_DEEP)
    if fade:
        for y in range(c.h):
            for x in range(c.w):
                if c.px[y][x] is not None and (x * 5 + y * 3) % 6 < fade:
                    c.px[y][x] = None
    fv.selective_outline(c, {pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP, pal.HOLLOW_GLOW_DEEP: pal.STONE_COLD,
                             pal.ASH_WHITE: pal.HOLLOW_GLOW}, pal.STONE_COLD)
    c.shadow(24, 45, 5, 1)
    return c


def wisp_anims():
    bob = [0, -1, -1, 0]
    return {
        ("idle", "-"): [wisp(i, dy=bob[i]) for i in range(4)],
        ("walk", "-"): [wisp(i, dy=bob[i]) for i in range(4)],
        ("windup", "-"): [wisp(0, swell=1), wisp(1, swell=2, flash=True), wisp(2, swell=3, flash=True)],
        ("attack", "-"): [wisp(3, swell=4, flash=True), wisp(0, swell=5, fade=2), wisp(1, swell=6, fade=4)],
        ("hurt", "-"): [wisp(0, flash=True, dy=-1), wisp(2)],
        ("death", "-"): [wisp(0, flash=True), wisp(1, fade=1), wisp(2, fade=2, dy=1), wisp(3, fade=3, dy=2), wisp(0, fade=4, dy=3), wisp(1, fade=6, dy=4)],
    }


# =========================================================================== chain overseer
OVERSEER = {  # 64x64: a tall Hollow miner bound in chains, a chain whip coiled in its fist
    "head_down": P([
        "...hhhhhhh...",
        "..hHHqqHHHh..",
        ".hHHHHHHHHHh.",
        "hhhhhhhhhhhhh",
        ".gNNNNNNNNNg.",
        ".gNNoNNNoNNg.",
        ".gNNNNNNNNNg.",
        "..gNNNNNNNg..",
        "...gggnggg...",
    ]),
    "head_up": P([
        "...hhhhhhh...",
        "..hHHHHHHHh..",
        ".hHHHHHHHHHh.",
        "hhhhhhhhhhhhh",
        ".gGGGGGGGGGg.",
        ".gGGgGGGgGGg.",
        ".gGGGGOGGGGg.",
        "..gGGGGGGGg..",
        "...ggggggg...",
    ]),
    "head_side": P([
        "...hhhhhh...",
        "..hHHqHHHh..",
        ".hHHHHHHHHh.",
        ".hhhhhhhhhhh",
        "..gNNNNNNNn.",
        "..gNNNNoNoN.",
        "..gNNNNNNNn.",
        "...gNNNNNg..",
        "....gggng...",
    ]),
    "torso_down": P([
        "....gGGGGGGg....",
        "..ggGGGGGGGGgg..",
        ".gGGcCGGGGGoGGg.",
        "gGGGGcCGGGoOGGGg",
        "gGnGGGcCGGGoGGGg",
        "gGGnGGGcCGGGnGGg",
        ".gGGnGGGcCGnGGg.",
        ".gGGGnGGGcCGGgg.",
        ".cCcCcCcCcCcCcC.",
        ".gGGGGGGGGGcCg..",
        "..gGGGGGGGGGgg..",
        ".sSSsSSSSsSSs...",
        ".ssSsSssSssSs...",
        "sSs.sSs.ss.sSs..",
        "s.s..s..s..s.s..",
        "..s.....s.......",
    ]),
    "torso_up": P([
        "....gGGGGGGg....",
        "..ggGGGGGGGGgg..",
        ".gGGGGGGGGcCGGg.",
        "gGGGnGGGGcCGGGGg",
        "gGGGGnGGcCGGGnGg",
        "gGGGGGGcCGGGGGGg",
        ".gGGGGcCGGGGGGg.",
        ".gGGGcCGGGGGGgg.",
        ".cCcCcCcCcCcCcC.",
        ".gGGGGGGGGGGGg..",
        "..gGGGGGGGGGgg..",
        ".sSSsSSSSsSSs...",
        ".ssSsSssSssSs...",
        "sSs.sSs.ss.sSs..",
        "s.s..s..s..s.s..",
        "..s.....s.......",
    ]),
    "torso_side": P([
        "......gGGGGg...",
        "....gGGGGGGGg..",
        "...gGGcCGoGGGg.",
        "..gGGGGcCoOGGgg",
        ".gGGnGGGcCoGGg.",
        "gGGnGGGGGcCGGg.",
        "gGnGGnGGGGcCgg.",
        "ggGGnGGGGGGcC..",
        ".cCcCcCcCcCcC..",
        ".gGGGGGGGGgg...",
        ".SSSSSSSSSs....",
        ".sSsSSsSSSs....",
        "SsS.sSs.SsS....",
        ".s...s...s.....",
    ]),
    "arm": P(["gG", "gG", "gG", "gG", "gG", "nGg", ".gG", ".gG", ".gG", ".gG", ".nG", ".GGn", ".GGn", "..n."]),
    "arm_up": P(["...GGn", "...gG.", "..gG..", "..gG..", ".gGn..", ".gG...", "gG....", "gG....", "gG....", "gG...."]),
    "arm_fwd": P(["gG......", ".gGg....", "...gGg..", ".....gGg", "......Gn"]),
    "leg": P([".ss", ".sS", ".sS", ".gG", ".gG", "gG.", "gG.", "gg.", "gn.", "gg.", "gn.", ".gn", ".gn", ".gn", ".gn", ".gn", ".gng", ".nnn"]),
    "leg_lift": P([".ss", ".sS", ".sS", ".gG", "gG.", "gG.", "gg.", "gn.", ".gn", ".gn", ".gn", ".gn", ".gng", ".nnn"]),
    "coil": P([".cCc.", "cx.xC", "C...c", "cx.xC", ".cCc."]),   # the coiled whip
    "whip_up": P(["..cC", ".c..", "C...", "c...", ".C..", "..c.", "..C."]),
}


def overseer(d, *, bob=0, sway=0, legs=("stand", "stand"), pose="hang", flash=False, dim=False, seed=0):
    o = OVERSEER
    layers = []
    ty = 28 + bob
    hy = 18 + bob
    if d == "side":
        tx = 22 + sway
        ty += 2
        fl = o["leg_lift"] if legs[1] == "up" else o["leg"]
        nl = o["leg_lift"] if legs[0] == "up" else o["leg"]
        layers.append((fl, 26 + (1 if legs[1] == "back" else 0), 61 - fl.h + 1))
        layers.append((nl, 29 - (1 if legs[0] == "back" else 0), 61 - nl.h + 1))
        layers.append((o["torso_side"], tx, ty))
        layers.append((o["head_side"], tx + 7, hy + 3))
        if pose == "up":
            layers.append((o["arm_up"], tx + 6, ty - 8))
            layers.append((o["whip_up"], tx + 6, ty - 15))
        elif pose == "throw":
            layers.append((o["arm_fwd"], tx + 10, ty + 3))
            layers.append((P(["cCcCcCcCcC"]), tx + 18, ty + 6))
        else:
            layers.append((o["arm"], tx + 10, ty + 3))
            layers.append((o["coil"], tx + 10, ty + 16))
    else:
        tx = 24 + sway
        ll = o["leg_lift"] if legs[0] == "up" else o["leg"]
        rl = o["leg_lift"] if legs[1] == "up" else o["leg"]
        layers.append((ll, 25, 61 - ll.h + 1))
        layers.append((rl, 32, 61 - rl.h + 1, True))
        layers.append((o["torso_" + d], tx, ty))
        layers.append((o["head_" + d], tx + 1 + (1 if d == "down" else 0), hy))
        layers.append((o["arm"], tx - 2 + (1 if sway < 0 else 0), ty + 3 + abs(sway)))
        if pose == "up":
            layers.append((P(["gG", "gG", "gG", "gG", "gG", "gG", "gG"]), tx + 15, ty - 6))
            layers.append((o["whip_up"], tx + 14, ty - 13))
        elif pose == "throw":
            layers.append((P(["gG", "gG", "gG", "nG", "GG"]), tx + 15, ty + 4))
            layers.append((P(["c", "C", "c", "C", "c", "C", "c"]), tx + 16, ty + 9))
        else:
            layers.append((o["arm"], tx + 15, ty + 2, True))
            if d == "down":
                layers.append((o["coil"], tx + 14, ty + 15))
    c = fv.compose(layers, 64)
    if d != "side":
        lower_dark(c, ty + 10)
    return finish(c, 64, 10, flash, dim, foot=61)


def overseer_anims():
    out = {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [overseer(d), overseer(d, dim=True), overseer(d, bob=1), overseer(d, bob=1, dim=True)]
        if d == "side":
            seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "up"), 0), (("back", "up"), -1),
                   (("back", "fwd"), 0), (("back", "fwd"), 1), (("up", "stand"), 0), (("up", "back"), -1)]
            out[("walk", d)] = [overseer(d, legs=l, bob=b) for l, b in seq]
        else:
            seq = [(("stand", "up"), 0, 1), (("stand", "up"), 1, 1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, -1),
                   (("up", "stand"), 0, -1), (("up", "stand"), 1, -1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, 1)]
            out[("walk", d)] = [overseer(d, legs=l, bob=b, sway=w) for l, b, w in seq]
        out[("windup", d)] = [overseer(d, pose="up"), overseer(d, pose="up", bob=-1, flash=True), overseer(d, pose="up", bob=-1, sway=-1, flash=True)]
        out[("attack", d)] = [overseer(d, pose="throw", sway=1), overseer(d, pose="throw", bob=1, sway=2), overseer(d, bob=1, sway=1)]
        out[("hurt", d)] = [overseer(d, bob=-1, sway=-2, flash=True), overseer(d, sway=-1)]
        out[("stunned", d)] = [overseer(d, bob=2, dim=True), overseer(d, bob=2, sway=1)]
    out[("death", "-")] = crumble_death(overseer("side", flash=True), 61, 16)
    return out


# ======================================================================== hollow demolisher
DEMOLISHER = {  # 64x64: the thrower's build, bigger, powder barrels strapped to both hips
    "torso_down": P([
        ".....gGGGGGGGGg.....",
        "...ggGGGGGGGGGGgg...",
        ".ggGGGGnGGGGGGoGGgg.",
        "gGGGGnGGGGGGGGoOGGGg",
        "gGGGnGGGGnGGGGGoGGGg",
        "gGGnGGGGGGGGGnGGGGGg",
        "gGGGGGnGGGGGGGGGGGg.",
        ".gGGnGGGGGGGnGGGGGg.",
        ".gGGGGGGnGGGGGGGGg..",
        "..gGGGGGGGGGGGGGg...",
        "..wwwwwwwwwwwwwwww..",
        "..SSSSSSSSSSSSSSSs..",
        "..sSsSSsSSsSSsSSSs..",
        ".SsS.sSs.SsS.sSs.s..",
        "..s...s...s...s.....",
    ]),
    "torso_up": P([
        ".....gGGGGGGGGg.....",
        "...ggGGGGGGGGGGgg...",
        ".ggGGGGGGGGGGGGGGgg.",
        "gGGGGGGGGGGGGGGGGGGg",
        "gGGGnGGGGGGGGGGnGGGg",
        "gGGGGGGGGGGGGGGGGGGg",
        "gGGGGGGGGnGGGGGGGGg.",
        ".gGGGGGGGGGGGGGGGGg.",
        ".gGGGGGGGGGGGGGGGg..",
        "..gGGGGGGGGGGGGGg...",
        "..wwwwwwwwwwwwwwww..",
        "..SSSSSSSSSSSSSSSs..",
        "..sSsSSsSSsSSsSSSs..",
        ".SsS.sSs.SsS.sSs.s..",
        "..s...s...s...s.....",
    ]),
    "torso_side": P([
        ".....gGGGGGg.....",
        "...gGGGGGGGGGg...",
        "..gGGnGGGGGoGGg..",
        ".gGGnGGGGGGoOGGg.",
        "gGGnGGGGnGGGoGGGg",
        "gGGGGGnGGGGGGGGg.",
        "gGnGGGGGGGGnGGg..",
        "gGGGGnGGGGGGGgg..",
        ".gGGGGGGGGGGgg...",
        ".wwwwwwwwwwwww...",
        ".SSSSSSSSSSSs....",
        ".sSsSSsSSsSSs....",
        "SsS.sSs.SsS.S....",
        ".s...s...s.......",
    ]),
    "head_down": P(["..gggggggg..", ".gGNNNNNNGg.", "gGNNoNNoNNGg", "gNNNNNNNNNNg", ".gNNNNNNNNg.", "..gggggggg.."]),
    "head_up": P(["..gggggggg..", ".gGGGGGGGGg.", "gGGGnGGGGGGg", "gGGGGGGOGGGg", ".gGGGGGGGGg.", "..gggggggg.."]),
    "head_side": P(["..gggggg..", ".gGNNNNNg.", "gNNNNoNoN.", "gNNNNNNNg.", ".gNNNNNg..", "..ggggg..."]),
    "barrel": P(["..u...", ".wWWw.", "bbbbbb", "wWWWWw", "wWWWWw", "bbbbbb", "wWWWWw", ".wwww."]),
    "barrel_lit": P(["..F...", ".fWWw.", "bbbbbb", "wWWWWw", "wWWWWw", "bbbbbb", "wWWWWw", ".wwww."]),
    "arm": P(["gGGg", "gGGg", "gGGg", "nGGg", ".gGGg", ".gGGg", ".gGGg", ".gGGg", ".nGGg", ".GGGn", "GGGGn", "nnnn."]),
    "arm_up": P(["...nGGg", "...gGGg", "..gGGg.", "..gGGg.", ".gGGg..", ".gGGg..", "gGGg...", "gGGg..."]),
    "arm_throw": P(["gGGg......", ".gGGGg....", "...gGGGg..", ".....gGGGg", ".......GGn"]),
    "leg": P(["SSSS", "SsSS", "sSsS", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGgg", "nnnnn"]),
    "leg_lift": P(["SSSS", "SsSS", "sSsS", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGgg", "nnnnn"]),
    "rock": P(["..MMM.", ".MMMMm", "MMMMmm", "MMmmmm", ".mmmm."]),
    "sack_top": P(["...kKKKKKKKKk...", "..kKrKKKKKRKKk..", ".kKKKKrKKKKKrKk."]),
}


def demolisher(d, *, bob=0, sway=0, legs=("stand", "stand"), pose="hang", flash=False, dim=False, lit=False):
    t = DEMOLISHER
    barrel = t["barrel_lit"] if lit else t["barrel"]
    layers = []
    ty = 32 + bob
    if d == "side":
        tx = 20 + sway
        fl = t["leg_lift"] if legs[1] == "up" else t["leg"]
        nl = t["leg_lift"] if legs[0] == "up" else t["leg"]
        layers.append((fl, 26, 61 - fl.h + 1))
        if pose == "up":
            layers.append((t["arm_up"], tx + 4, ty - 7))
            layers.append((t["rock"], tx + 3, ty - 11))
        layers.append((THROWER["sack_side"], tx - 7, ty - 5))
        layers.append((nl, 30, 61 - nl.h + 1))
        layers.append((t["torso_side"], tx, ty))
        layers.append((barrel, tx + 4, ty + 10))           # the near-hip barrel
        layers.append((t["head_side"], tx + 12, ty + 1))
        if pose == "throw":
            layers.append((t["arm_throw"], tx + 12, ty + 3))
        elif pose == "hang":
            layers.append((t["arm"], tx + 11, ty + 3))
    else:
        tx = 22 + sway
        ll = t["leg_lift"] if legs[0] == "up" else t["leg"]
        rl = t["leg_lift"] if legs[1] == "up" else t["leg"]
        if d == "down":
            layers.append((t["sack_top"], tx + 2, ty - 4))
        layers.append((ll, 25, 61 - ll.h + 1))
        layers.append((rl, 35, 61 - rl.h + 1, True))
        layers.append((t["torso_" + d], tx, ty))
        if d == "up":
            layers.append((THROWER["sack_back"], tx + 4, ty - 2))
        layers.append((t["head_" + d], tx + 4, ty - 3 + (1 if d == "down" else 0)))
        layers.append((barrel, tx - 3, ty + 10))           # barrels on both hips
        layers.append((barrel, tx + 17, ty + 10, True))
        layers.append((t["arm"], tx - 4, ty + 2 + max(0, sway)))
        if pose == "up":
            layers.append((P(["gGGg", "gGGg", "gGGg", "gGGg", "gGGg", "gGGg"]), tx + 18, ty - 6))
            layers.append((t["rock"], tx + 17, ty - 11))
        elif pose == "throw":
            layers.append((P(["gGGg", "gGGg", "gGGg", "nGGg", "GGGn"]), tx + 18, ty + 5))
        else:
            layers.append((t["arm"], tx + 18, ty + 2 + max(0, -sway), True))
    c = fv.compose(layers, 64)
    if d != "side":
        lower_dark(c, ty + 11)
    return finish(c, 64, 13, flash, dim, foot=61)


def demolisher_anims():
    out = {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [demolisher(d), demolisher(d, dim=True, lit=True), demolisher(d, bob=1), demolisher(d, bob=1, dim=True, lit=True)]
        if d == "side":
            seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "up"), 0), (("back", "up"), -1),
                   (("back", "fwd"), 0), (("back", "fwd"), 1), (("up", "stand"), 0), (("up", "back"), -1)]
            out[("walk", d)] = [demolisher(d, legs=l, bob=b) for l, b in seq]
        else:
            seq = [(("stand", "up"), 0, 1), (("stand", "up"), 1, 1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, -1),
                   (("up", "stand"), 0, -1), (("up", "stand"), 1, -1), (("stand", "stand"), 0, 0), (("stand", "stand"), -1, 1)]
            out[("walk", d)] = [demolisher(d, legs=l, bob=b, sway=w) for l, b, w in seq]
        out[("windup", d)] = [demolisher(d, pose="up"), demolisher(d, pose="up", bob=-1, flash=True), demolisher(d, pose="up", bob=-1, sway=-1, flash=True)]
        out[("attack", d)] = [demolisher(d, pose="throw", sway=1), demolisher(d, pose="throw", bob=1, sway=2), demolisher(d, bob=1, sway=1)]
        out[("hurt", d)] = [demolisher(d, bob=-1, sway=-2, flash=True), demolisher(d, sway=-1)]
        out[("stunned", d)] = [demolisher(d, bob=2, dim=True), demolisher(d, bob=2, sway=1)]
    out[("death", "-")] = crumble_death(demolisher("side", flash=True, lit=True), 61, 18)
    return out


ENEMIES = {
    "hollow_thrower": ("ASSET-012", 48, thrower_anims, ["walk=8", "death=14"]),
    "ash_wisp": ("ASSET-016", 48, wisp_anims, ["idle=8", "walk=8", "death=12"]),
}
# The mini-bosses were redrawn in art S3 by draw_minibosses_v2.py (the S2 versions below are kept
# only as a reference and are no longer written).
ORDER = ("idle", "walk", "windup", "attack", "hurt", "stunned", "death")


def main():
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    for enemy_id, (asset, size, make, fps) in ENEMIES.items():
        if only and enemy_id not in only:
            continue
        out = os.path.join(OUT_DIR, f"enm_{enemy_id}_v2.pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists (hand edits?); use --force to overwrite")
            continue
        pxl = PxlFile(f"{asset} enm_{enemy_id}_v2", "sheet", f"the-last-hearth/assets/enemies/{enemy_id}/enm_{enemy_id}_v2", (size, size))
        pxl.fps = fps
        anims = make()
        for action in ORDER:
            for d in ("down", "up", "side", "-"):
                for i, c in enumerate(anims.get((action, d), [])):
                    pxl.add(f"{action} {d} {i}", c)
        pxl.save(out, f"{asset} {enemy_id}, Phong cách v2 ({size}x{size}).")
        print(f"wrote {out}")


if __name__ == "__main__":
    main()
