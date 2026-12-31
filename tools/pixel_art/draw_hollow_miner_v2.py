#!/usr/bin/env python3
"""Bootstraps the Hollow Miner (ASSET-010) in Phong cách v2: 48x48 frames, 3 directions.

Writes source_art/pixel/enemies/enm_hollow_miner_v2.pxl (kind sheet). Parts are hand-drawn grids,
frames are key poses. Edit the .pxl by hand afterwards; --force overwrites hand edits.

Silhouette: thin, hunched, the face a dark hollow with two cold blue eyes, torn work clothes, an
old helmet with a dead lamp, glowing cold cracks on the body, still gripping his pickaxe.
Cold palette (#33–#36); outlines in cold dark tones; cold rim light.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "enemies", "enm_hollow_miner_v2.pxl")

M = {
    "G": pal.HOLLOW_LIGHT, "g": pal.HOLLOW_MID, "n": pal.STONE_COLD, "N": pal.ASH_BLACK,
    "o": pal.HOLLOW_GLOW, "O": pal.HOLLOW_GLOW_DEEP,          # eyes and cracks
    "H": pal.SLATE, "h": pal.STONE_COLD, "q": pal.STONE_LIGHT,  # helmet
    "S": pal.ASH, "s": pal.SLATE,                              # torn clothes
    "w": pal.WOOD_DARK, "v": pal.WARM_SHADOW,                  # pickaxe handle
    "M": pal.STONE_LIGHT, "m": pal.SLATE, "l": pal.ASH_LIGHT,  # rusty pick head
    "x": pal.HOLLOW_GLOW, "y": pal.HOLLOW_GLOW_DEEP, "z": pal.STONE_LIGHT,  # smear (cold)
    "a": pal.ASH_LIGHT, "b": pal.ASH,                          # ash (death)
}
DARK = {
    pal.HOLLOW_LIGHT: pal.STONE_COLD, pal.HOLLOW_MID: pal.NIGHT, pal.STONE_COLD: pal.NIGHT,
    pal.ASH_BLACK: pal.NIGHT, pal.SLATE: pal.NIGHT, pal.ASH: pal.STONE_COLD, pal.STONE_LIGHT: pal.STONE_COLD,
    pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP, pal.HOLLOW_GLOW_DEEP: pal.STONE_COLD,
    pal.WOOD_DARK: pal.WARM_SHADOW, pal.ASH_LIGHT: pal.SLATE,
}
RIM = {pal.HOLLOW_MID: pal.HOLLOW_LIGHT, pal.SLATE: pal.ASH, pal.STONE_COLD: pal.SLATE}


def P(rows):
    return fv.part(rows, M)


HEAD = {
    "side": P([
        "..hhhhh...",
        ".hHHqHHh..",
        "hHHHHHHHh.",
        "hhhhhhhhhh",
        ".gNNNNNNn.",
        ".gNNNoNoN.",
        ".gNNNNNNn.",
        "..gNNNNg..",
        "...ggng...",
    ]),
    "down": P([
        "..hhhhhh..",
        ".hHHqqHHh.",
        "hHHHHHHHHh",
        "hhhhhhhhhh",
        ".gNNNNNNg.",
        ".gNoNNoNg.",
        ".gNNNNNNg.",
        "..gNNNNg..",
        "...gnng...",
    ]),
    "up": P([
        "..hhhhhh..",
        ".hHHHHHHh.",
        "hHHHHHHHHh",
        "hhhhhhhhhh",
        ".gGGGGGGg.",
        ".gGgGGgGg.",
        ".gGGOGGGg.",
        "..gGGGGg..",
        "...gggg...",
    ]),
}
TORSO = {
    "side": P([  # hunched forward (facing right), spine curved, ribs showing through rags
        ".....gGGGg..",
        "...gGGGGGGg.",
        "..gGGnGoGGgg",
        ".gGGnGGoOGgg",
        "gGGnGGGGoGg.",
        "gGnGGnGGGGg.",
        "ggGGnGGGGgg.",
        ".gGGGGGGgg..",
        ".SSSSSSSs...",
        ".sSsSSsSs...",
        "SsS.sSs.S...",
        ".s...s......",
    ]),
    "down": P([
        "...gGGGGg...",
        "..gGGGGGGg..",
        ".gGGoGGGGGg.",
        "gGGGoOGnGGgg",
        "gGnGGoGGnGg.",
        ".gGnGGGnGgg.",
        ".gGGnGnGGg..",
        "..gGGGGGgg..",
        ".SSSSSSSSs..",
        ".sSsSSsSSs..",
        "SsS.sSs.Ss.s",
        ".s...s..s...",
    ]),
    "up": P([
        "...gGGGGg...",
        "..gGGGGGGg..",
        ".gGGnGGGoGg.",
        "gGGGnGGoOGgg",
        "gGGGnGGGoGg.",
        ".gGGnGGGGgg.",
        ".gGGnGGGGg..",
        "..gGGGGGgg..",
        ".SSSSSSSSs..",
        ".sSsSSsSSs..",
        "SsS.sSs.Ss.s",
        ".s...s..s...",
    ]),
}
ARM = {  # long thin arms (2 px) with a bony elbow, hands are hooks
    "hang": P(["gG", "gG", "gG", "gG", "nGg", ".gG", ".gG", ".gG", ".nG", ".Gn", "..n"]),
    "fwd": P(["gG...", ".gG..", ".gG..", ".nGg.", "..gG.", "..gG.", "...gG", "...Gn", "....n"]),
    "up": P(["...Gn", "...gG", "..gG.", "..gG.", ".gGn.", ".gG..", "gG...", "gG...", "gG..."]),
    "back": P(["...gG", "..gG.", "..gG.", ".gGn.", ".gG..", "gG...", "gG...", "Gn...", "n...."]),
}
LEG = {  # thin bent legs with ragged trouser ends (13 rows from hip to foot)
    "stand": P(["SS", "Ss", "Ss", "gG", "gG", "gG", "Gg", "gG", "gG", "gG", "gG", "gGg", "nnn"]),
    "fwd": P(["SS..", "Ss..", ".Ss.", ".gG.", ".gG.", "..Gg", "..gG", "..gG", "..gG", "..gG", "..gG", "..gGg", "..nnn"]),
    "back": P(["..SS", "..Ss", ".Ss.", ".gG.", ".gG.", "gG..", "gG..", "gG..", "gG..", "gG..", "gG..", "gGg.", "nnn."]),
    "up": P(["SS...", "SsS..", ".Ss..", ".gGG.", "..gGG", "...gG", "...gG", "...gG", "..gGg", "..nnn"]),
}
PICK = {  # rusty pick, hand-drawn in the orientations the poses use
    "low": P([  # held low in front, head forward-down (side)
        "w.......",
        ".w......",
        "..v.....",
        "...w..l.",
        "....wMm.",
        "...lMMv.",
        "..l...m.",
    ]),
    "high": P([  # raised up behind the head (side windup)
        ".lMMm...",
        "l..wMm..",
        "...v..m.",
        "..w.....",
        ".w......",
        "w.......",
    ]),
    "strike": P([  # swung down in front (side)
        "w........",
        ".ww......",
        "...vw....",
        ".....ww..",
        "......wMl",
        ".....MMm.",
        "....m..l.",
    ]),
    "v": P(["lMMMm", "l.w.m", "..w..", "..v..", "..w..", "..w..", "..v.."]),
}
SMEAR = P([
    "..xxxx....",
    ".x....xx..",
    "x.......x.",
    "y........x",
    "z........y",
])

# Front/back (fix after S1 review): no mirror symmetry. One shoulder hangs low, the head tilts,
# the arms hang unevenly, the legs bow outward, the coat tails are torn to different lengths, the
# lower body is darker and ash crumbles off its edges.
TORSO_FB = {
    "down": P([
        "....gGGGg...",
        "..ggGGGGGGg.",
        ".gGGoGGGGGGg",
        "gGGGoOGnGGgg",
        "gGnGGoGGnGg.",
        ".gGnGGGnGgg.",
        ".gGGnGnGgg..",
        "..ggGGggg...",
        ".sSSsSSsSs..",
        ".ssSsSssss..",
        "sSs.sSs.ss.s",
        "s.s..s..s..s",
        "..s.....s...",
        "........s...",
    ]),
    "up": P([
        "...gGGGg....",
        ".gGGGGGGgg..",
        "gGGnGGGGoGg.",
        "ggGGnGGoOGGg",
        ".gGGnGGGoGGg",
        ".ggGGnGGGGg.",
        "..ggGnGGGGg.",
        "...gggGGgg..",
        "..sSsSSsSSs.",
        "..ssssSsSss.",
        "s.ss.sSs.sSs",
        "s..s..s..s.s",
        "...s.....s..",
        "...s........",
    ]),
}
LEG_FB = {  # bowed outward at the knee (left leg; the right one is mirrored), darker below the knee
    "stand": P([".ss", ".sS", ".gG", "gG.", "gG.", "gg.", "gn.", "gg.", ".gn", ".gn", ".gn", ".gng", ".nnn"]),
    "lift": P([".ss", ".sS", "gG.", "gG.", "gg.", ".gn", ".gn", ".gn", ".gng", ".nnn"]),
    "splay": P([".ss", "sS.", "gG.", "gG.", "gg.", "gn.", "gn.", "gg.", "gn.", ".gn", ".gn", ".gng", ".nnn"]),
}
ARM_FB = {
    "dangle": P(["gG", "gG", "gG", "gG", "gG", "nGg", ".gG", ".gG", ".gG", ".nG", ".Gn", ".Gn", "..n"]),
    "grip": P(["Gg.", "Gg.", "gG.", "gG.", "nGg", ".gG", ".gG", ".Gn", ".n."]),
    "up": ARM["up"],
    "back": ARM["back"],
}


def tilt(c, toward_right=True, dy=1):
    """Hand-drawn head tilted: the half away from the tilt drops by dy pixels."""
    out = c.copy()
    out = out.__class__(c.w, c.h + dy)
    half = c.w // 2
    for y in range(c.h):
        for x in range(c.w):
            drop = dy if (x < half) == toward_right else 0
            out.px[y + drop][x] = c.px[y][x]
    return out


def crumble(c, top, seed):
    """Ash flakes off the outer edge of the lower body: some edge pixels turn to ash, a few
    specks hang just outside."""
    hits = []
    for y in range(top, min(c.h, 44)):
        for x in range(c.w):
            v = c.px[y][x]
            if v is None or v == pal.SHADOW:
                continue
            if c.get(x - 1, y) is None or c.get(x + 1, y) is None:
                h = (x * 13 + y * 7 + seed * 5) % 11
                if h == 0:
                    hits.append((x, y, pal.SLATE))
                elif h == 1:
                    side = -1 if c.get(x - 1, y) is None else 1
                    hits.append((x + side * 2, y + 1 + seed % 2, pal.ASH))
    for x, y, v in hits:
        if c.inside(x, y):
            c.px[y][x] = v
    return c

CRACK_FLICKER = {pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP}


def body(d, *, bob=0, lean=0, sway=0, legs=("stand", "stand"), arms=("fwd", "fwd"), pick="low", pick_at=None,
         smear_at=None, dim=False, flash=False, seed=0):
    layers = []
    ty = 21 + bob
    hy = 13 + bob
    if d == "side":
        tx = 18 + lean
        hx = tx + 8
        far_leg = LEG[legs[1]].copy()
        far_leg.recolor({pal.HOLLOW_LIGHT: pal.HOLLOW_MID, pal.ASH: pal.SLATE})
        layers.append((far_leg, 21, 45 - far_leg.h + 1))
        if arms is not None:                    # None: acting.py puts the arms on
            far_arm = ARM[arms[1]].copy()
            far_arm.recolor({pal.HOLLOW_LIGHT: pal.HOLLOW_MID})
            layers.append((far_arm, tx + 7, ty + (-5 if arms[1] == "up" else 2)))
        layers.append((LEG[legs[0]], 23, 45 - LEG[legs[0]].h + 1))
        layers.append((TORSO["side"], tx, ty))
        layers.append((HEAD["side"], hx, hy))
        if pick is not None:
            px, py = pick_at or {"low": (tx + 11, ty + 6), "high": (tx + 2, ty - 10), "strike": (tx + 11, ty + 6)}[pick]
            layers.append((PICK[pick], px, py))
        if arms is not None:
            layers.append((ARM[arms[0]], tx + 9, ty + (-5 if arms[0] == "up" else 2)))
    else:
        tx = 18 + lean + sway
        hx = tx + 1 + (1 if d == "down" else 0)
        if d == "up" and pick is not None:
            layers.append((PICK["v"], tx + 9, ty - 3))
        ll, rl = (LEG_FB.get(legs[0], LEG_FB["stand"]) if legs[0] != "up" else LEG_FB["lift"],
                  LEG_FB.get(legs[1], LEG_FB["stand"]) if legs[1] != "up" else LEG_FB["lift"])
        layers.append((ll, 20, 45 - ll.h + 1))
        layers.append((rl, 25, 45 - rl.h + 1, True))
        layers.append((TORSO_FB[d], tx, ty))
        head = tilt(HEAD[d], toward_right=(d == "down") != (sway < 0))
        layers.append((head, hx, hy))
        # the low shoulder side: its arm dangles longer and further out
        low = ARM_FB["dangle"] if arms is None or arms[0] in ("fwd", "hang") else ARM_FB[arms[0]]
        if arms is not None:
            layers.append((low, tx - 2 + (1 if sway < 0 else 0), ty + 3 + abs(sway)))
        if d == "down" and pick is not None:
            px, py = pick_at or (tx + 12, ty + 8)
            layers.append((PICK["v"] if pick != "strike" else fv.vflip(PICK["v"]), px, py))
        if arms is not None:
            grip = ARM_FB["grip"] if arms[1] in ("fwd", "hang") else ARM_FB[arms[1]]
            layers.append((grip, tx + 11, ty + 1, True))
    if smear_at is not None:
        layers.append((SMEAR, smear_at[0], smear_at[1]))
    c = fv.compose(layers)
    if d != "side":
        # the lower body sinks into shadow: rags and legs one tone darker than the chest
        dark = {pal.ASH: pal.SLATE, pal.HOLLOW_LIGHT: pal.HOLLOW_MID, pal.HOLLOW_MID: pal.STONE_COLD}
        for y in range(21 + bob + 8, c.h):
            for x in range(c.w):
                if c.px[y][x] in dark:
                    c.px[y][x] = dark[c.px[y][x]]
        crumble(c, 21 + bob + 6, seed)
    if dim:
        c.recolor(CRACK_FLICKER)
    if flash:
        c.recolor({pal.HOLLOW_GLOW_DEEP: pal.HOLLOW_GLOW})
    return fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=7)


def idle(d):
    return [body(d, seed=0), body(d, dim=True, seed=1), body(d, bob=1, seed=2), body(d, bob=1, dim=True, seed=3)]


def walk(d):
    if d == "side":
        seq = [(("fwd", "back"), 0), (("fwd", "back"), 1), (("stand", "up"), 0), (("back", "up"), -1),
               (("back", "fwd"), 0), (("back", "fwd"), 1), (("up", "stand"), 0), (("up", "back"), -1)]
        return [body(d, legs=l, bob=b, lean=(1 if i % 4 == 1 else 0)) for i, (l, b) in enumerate(seq)]
    # a lurching shuffle: the body sways over the planted leg, the head lolls with it
    seq = [(("stand", "up"), 0, 1), (("stand", "up"), 1, 1), (("stand", "splay"), 0, 0), (("splay", "stand"), -1, -1),
           (("up", "stand"), 0, -1), (("up", "stand"), 1, -1), (("splay", "stand"), 0, 0), (("stand", "splay"), -1, 1)]
    return [body(d, legs=l, bob=b, sway=w, seed=i) for i, (l, b, w) in enumerate(seq)]


def windup(d):
    if d == "side":
        return [body(d, lean=-1, arms=("up", "up"), pick="high", pick_at=(23, 10)),
                body(d, lean=-2, bob=-1, arms=("up", "up"), pick="high", pick_at=(21, 8), flash=True),
                body(d, lean=-2, bob=-1, arms=("up", "up"), pick="high", pick_at=(21, 7), flash=True)]
    return [body(d, arms=("up", "up"), pick="low", pick_at=(30, 14)), body(d, bob=-1, arms=("up", "up"), pick_at=(30, 12), flash=True),
            body(d, bob=-1, arms=("up", "up"), pick_at=(30, 11), flash=True)]


def attack(d):
    if d == "side":
        return [body(d, lean=1, arms=("fwd", "fwd"), pick="high", pick_at=(28, 9), smear_at=(27, 11)),
                body(d, lean=2, bob=1, arms=("fwd", "fwd"), pick="strike", pick_at=(30, 28)),
                body(d, lean=1, bob=1, arms=("fwd", "fwd"), pick="strike", pick_at=(29, 29))]
    return [body(d, arms=("hang", "hang"), pick_at=(30, 16), smear_at=(19, 28)),
            body(d, bob=1, pick="strike", pick_at=(21, 32)), body(d, bob=1, pick="strike", pick_at=(21, 32))]


def hurt(d):
    return [body(d, lean=-2, bob=-1, arms=("back", "back"), flash=True), body(d, lean=-1, arms=("hang", "hang"))]


def stunned(d):
    return [body(d, bob=2, arms=("hang", "hang"), dim=True), body(d, bob=2, lean=1, arms=("hang", "hang"))]


# Death: the body cracks open with cold light, then crumbles to ash from the top down.
def death():
    base = body("side", arms=("hang", "hang"), flash=True)
    frames = [base]
    ash = {pal.HOLLOW_LIGHT: pal.ASH_LIGHT, pal.HOLLOW_MID: pal.ASH, pal.STONE_COLD: pal.SLATE, pal.ASH_BLACK: pal.SLATE,
           pal.HOLLOW_GLOW_DEEP: pal.ASH_LIGHT}
    for k in range(1, 6):
        c = base.copy()
        cut = 14 + k * 6  # everything above this row has turned to ash and falls
        for y in range(c.h):
            for x in range(c.w):
                v = c.px[y][x]
                if v is None or v == pal.SHADOW:
                    continue
                if y < cut:
                    c.px[y][x] = None
                    # drifting ash specks, falling and spreading out
                    if (x * 7 + y * 3 + k) % 5 == 0:
                        ny, nx = min(44, y + k * 3), x + ((x + y) % 3 - 1) * k
                        if 0 <= nx < c.w:
                            c.px[ny][nx] = pal.ASH_LIGHT if (x + y) % 2 else pal.ASH
                elif v in ash:
                    c.px[y][x] = ash[v]
        if k == 5:  # a small mound of ash with a last cold ember
            c.rect(19, 43, 10, 2, pal.ASH)
            c.rect(21, 42, 6, 1, pal.ASH_LIGHT)
            c.set(24, 43, pal.HOLLOW_GLOW)
        frames.append(c)
    return frames


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(f"{OUT} exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-010 enm_hollow_miner_v2", "sheet",
                  "the-last-hearth/assets/enemies/hollow_miner/enm_hollow_miner_v2", (48, 48))
    pxl.fps = ["death=14", "walk=10"]
    for action, make in (("idle", idle), ("walk", walk), ("windup", windup), ("attack", attack), ("hurt", hurt), ("stunned", stunned)):
        for d in ("down", "up", "side"):
            for i, c in enumerate(make(d)):
                pxl.add(f"{action} {d} {i}", c)
    for i, c in enumerate(death()):
        pxl.add(f"death - {i}", c)
    pxl.save(OUT, "ASSET-010 Hollow Miner, Phong cách v2 (48x48). Grid characters: tools/pixel_art/palette.py.")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
