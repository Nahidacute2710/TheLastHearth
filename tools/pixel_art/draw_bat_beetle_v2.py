#!/usr/bin/env python3
"""Bootstraps the Ash Bat (ASSET-011) and the Coal Beetle (ASSET-013) in Phong cách v2 (48x48).

Writes source_art/pixel/enemies/enm_ash_bat_v2.pxl and enm_coal_beetle_v2.pxl. Hand-drawn parts,
key poses; edit the .pxl files by hand afterwards (--force overwrites hand edits).

- Ash Bat: a Hollow thing (cold body, cold eyes), wings torn with burnt holes edged in ember red.
  Drawn facing the viewer (one direction: it is symmetric).
- Coal Beetle: shell of coal plates, smouldering cracks between them (warm: it is coal, not a
  Hollow body). Down and side drawn by hand; up is the half turn of down (seen from above).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BAT_OUT = os.path.join(ROOT, "source_art", "pixel", "enemies", "enm_ash_bat_v2.pxl")
BEETLE_OUT = os.path.join(ROOT, "source_art", "pixel", "enemies", "enm_coal_beetle_v2.pxl")

M = {
    "G": pal.HOLLOW_LIGHT, "g": pal.HOLLOW_MID, "n": pal.STONE_COLD, "N": pal.ASH_BLACK,
    "o": pal.HOLLOW_GLOW, "O": pal.HOLLOW_GLOW_DEEP,
    "W": pal.SLATE, "w": pal.STONE_COLD, "r": pal.EMBER_RED, "f": pal.FIRE_ORANGE,  # wings, burnt edges
    "K": pal.ASH_BLACK, "k": pal.NIGHT, "c": pal.STONE_COLD, "C": pal.SHADOW_PURPLE, "h": pal.SLATE,  # coal
    "e": pal.FIRE_ORANGE, "E": pal.FIRE_YELLOW, "F": pal.FIRE_CORE, "R": pal.EMBER_RED,   # smoulder
    "a": pal.ASH_LIGHT, "b": pal.ASH, "x": pal.ASH_WHITE,
}
DARK = {
    pal.HOLLOW_LIGHT: pal.STONE_COLD, pal.HOLLOW_MID: pal.NIGHT, pal.STONE_COLD: pal.NIGHT, pal.SLATE: pal.NIGHT,
    pal.EMBER_RED: pal.WARM_SHADOW, pal.FIRE_ORANGE: pal.EMBER_RED, pal.ASH_BLACK: pal.NIGHT,
    pal.SHADOW_PURPLE: pal.NIGHT, pal.STONE_LIGHT: pal.STONE_COLD, pal.HOLLOW_GLOW: pal.HOLLOW_GLOW_DEEP,
}
RIM_COLD = {pal.HOLLOW_MID: pal.HOLLOW_LIGHT, pal.SLATE: pal.HOLLOW_LIGHT, pal.ASH_BLACK: pal.STONE_COLD,
            pal.SHADOW_PURPLE: pal.SLATE}


def P(rows):
    return fv.part(rows, M)


# ---------------------------------------------------------------------------------- the bat
BAT_BODY = P([
    ".gg....gg.",
    ".gGg..gGg.",
    "gGGggggGGg",
    "gNNNNNNNNg",
    "NNoNNNNoNN",
    "gNNNNNNNNg",
    ".gNnNNnNg.",
    ".gGGGGGGg.",
    "..gGGGGg..",
    "..gGggGg..",
    "...g..g...",
])
WING = {  # left wing (mirror for the right): bony fingers, membrane torn, holes burnt red
    "up": P([
        "n..............",
        "Wn.............",
        "WWn.........n..",
        "wWWn.......nW..",
        ".wWWrf...nWWW..",
        ".wWr..rWWWWWWn.",
        "..wWfrWWWWWWWWn",
        "...wWWWWrfWWwww",
        "....wwWWr.rWw..",
        "......wwwfww...",
    ]),
    "mid": P([
        "...............",
        "...............",
        "...............",
        "nn.............",
        "WWWnn..........",
        "wWWWWrfnn......",
        ".wWWr..rWWnnn..",
        "..wWWfrWWWWWWnn",
        "..rwWWWWrfWWwww",
        "....wwWWr.rWw..",
        "......wwwwww...",
    ]),
    "down": P([
        "...............",
        "...............",
        "...............",
        "...............",
        "..........nnWWn",
        "......rfWWWWWww",
        "...nWWr..rWWww.",
        "..nWWWfrWWww...",
        ".nWWwWWWw......",
        "nWWw.www.......",
        "Ww.............",
        "w..............",
    ]),
}
def bat(wing, *, dy=0, flash=False, eyes_hot=False, tilt=0):
    left = WING[wing]
    body = BAT_BODY.copy()
    if eyes_hot:
        body.recolor({pal.HOLLOW_GLOW_DEEP: pal.HOLLOW_GLOW})
    cy = 16 + dy
    layers = [(left, 24 - 4 - left.w + tilt, cy - 3), (left, 24 + 4 + tilt, cy - 3, True), (body, 19 + tilt, cy)]
    c = fv.compose(layers)
    if flash:
        c.recolor({pal.SLATE: pal.HOLLOW_LIGHT})
    fv.rim_light(c, RIM_COLD, -1)
    fv.selective_outline(c, DARK, pal.NIGHT)
    c.shadow(24, 44, 5, 1)  # it flies: a small shadow on the floor far below
    return c


def bat_frames():
    anims = {
        "walk": [bat("up"), bat("mid", dy=1), bat("down", dy=2), bat("mid", dy=1)],
        "idle": [bat("up"), bat("mid", dy=1), bat("down", dy=2), bat("mid", dy=1)],
        "windup": [bat("up", dy=-2, eyes_hot=True), bat("up", dy=-3, eyes_hot=True, flash=True), bat("up", dy=-3, eyes_hot=True)],
        "attack": [bat("down", dy=3), bat("mid", dy=4), bat("down", dy=4)],
        "hurt": [bat("mid", dy=-1, flash=True, tilt=-1), bat("down", tilt=1)],
    }
    # Death: the wings burn away from their tips, the body falls and breaks into ash.
    death = []
    base = bat("mid")
    for k in range(6):
        c = base.copy()
        reach = 22 - k * 4
        for y in range(c.h):
            for x in range(c.w):
                v = c.px[y][x]
                if v is None or v == pal.SHADOW:
                    continue
                dist = abs(x - 24)
                if dist > reach:
                    c.px[y][x] = None
                elif dist > reach - 2 and k < 5:
                    c.px[y][x] = pal.FIRE_ORANGE if (x + y) % 2 else pal.EMBER_RED
        death.append(c.shifted(0, min(k * 5, 22)))
    for y in range(death[5].h):
        for x in range(death[5].w):
            if death[5].px[y][x] not in (None, pal.SHADOW):
                death[5].px[y][x] = pal.ASH if (x + y) % 2 else pal.ASH_LIGHT
    anims["death"] = death
    return anims


# ------------------------------------------------------------------------------- the beetle
_HALF = [  # left half of the shell seen from above; the last column is the glowing centre seam
    ".......kKKK",
    ".....kKcChK",
    "....kKcChhe",
    "...kKcChhCe",
    "...KcCCCCRE",
    "..kKcCCRRCe",
    "..KcCCCCCCe",
    "..KcCCRCCCE",
    "..KcCCReCCe",
    "..kKcCCCCCe",
    "...KKcCCCCe",
    "...kKKcCCCR",
    "....kkKKKKK",
    ".....nNNNNN",
    "....nNNeNNN",
    ".....nNNNNN",
    "......nn...",
]
BEETLE = P([row + row[-2::-1] for row in _HALF])  # mirrored: 21 px wide, head toward the viewer
BEETLE_LEGS = {  # one leg (left side), two gait poses
    0: P(["KK..", "..KK", "...K"]),
    1: P(["...K", "..KK", "KK.."]),
}
SMOULDER_HOT = {pal.FIRE_ORANGE: pal.FIRE_YELLOW, pal.FIRE_YELLOW: pal.FIRE_CORE}
SMOULDER_OUT = {pal.FIRE_ORANGE: pal.EMBER_RED, pal.FIRE_YELLOW: pal.FIRE_ORANGE}


def beetle(gait=0, *, heat=0, dy=0, flash=False, squash=0, shake=0, turns=0):
    body = BEETLE.copy()
    if heat > 0:
        body.recolor(SMOULDER_HOT)
    elif heat < 0:
        body.recolor(SMOULDER_OUT)
    x0, y0 = 14 + shake, 15 + dy
    layers = []
    for i, row in enumerate((3, 7, 11)):
        g = BEETLE_LEGS[(gait + i) % 2]
        layers.append((g, x0 - 2, y0 + row))
        layers.append((BEETLE_LEGS[(gait + i + 1) % 2], x0 + body.w - 2, y0 + row, True))
    layers.append((body, x0, y0 + squash))
    c = fv.rot90(fv.compose(layers), turns)
    if flash:
        c.recolor({pal.SLATE: pal.STONE_LIGHT, pal.STONE_COLD: pal.SLATE})
    fv.rim_light(c, {pal.SHADOW_PURPLE: pal.STONE_COLD, pal.NIGHT: pal.STONE_COLD}, -1)
    fv.selective_outline(c, DARK, pal.NIGHT)
    bottom = max(y for y in range(c.h) for x in range(c.w) if c.px[y][x] is not None)
    c.shadow(24, min(46, bottom + 1), 10, 1)
    return c


# Side view, drawn by hand (fix after S1 review: no quarter turn). Facing right, the domed shell
# seen from the side, lit from the top-left: highlight plates on the upper left, the far side and
# underside in shadow; cracks glow across the plates; the head with an ember eye in front.
BEETLE_SIDE = P([
    "........kkKKKKKKkk........",
    "......kKhhhcCCCCCKk.......",
    ".....kKhhcCCCeCCCCKk......",
    "....kKhcCCCCReCCCCCKk.....",
    "...kKhcCCCCCeCCCCCCCKk....",
    "...KhcCCCRRCECCCCRCCCKnn..",
    "..kKcCCCCCCeCCCCCReCCKNNn.",
    "..KcCCCCCCCeCCCCCCCCCKNEN.",
    "..KcCCReCCCECCCCCCCCKKNNNn",
    "..kKcCCCCCCeCCCCCCCKKnNNn.",
    "...kKKcCCCCCeCCCCKKKk.nn..",
    "....kkKKKKKKKKKKKKkk......",
])
SIDE_LEG = {0: P(["K..", ".K.", ".KK"]), 1: P(["..K", ".K.", "KK."])}


def beetle_side(gait=0, *, heat=0, dy=0, flash=False, squash=0, shake=0):
    body = BEETLE_SIDE.copy()
    if heat > 0:
        body.recolor(SMOULDER_HOT)
    elif heat < 0:
        body.recolor(SMOULDER_OUT)
    x0, y0 = 11 + shake, 30 + dy
    layers = []
    for i, lx in enumerate((6, 11, 16)):  # far legs, darker, behind the body
        far_leg = SIDE_LEG[(gait + i + 1) % 2].copy()
        far_leg.recolor({pal.ASH_BLACK: pal.NIGHT})
        layers.append((far_leg, x0 + lx + 2, y0 + 10))
    layers.append((body, x0, y0 + squash))
    for i, lx in enumerate((5, 10, 15)):
        layers.append((SIDE_LEG[(gait + i) % 2], x0 + lx, y0 + 11))
    c = fv.compose(layers)
    if flash:
        c.recolor({pal.SLATE: pal.STONE_LIGHT, pal.STONE_COLD: pal.SLATE})
    fv.rim_light(c, {pal.SHADOW_PURPLE: pal.STONE_COLD, pal.NIGHT: pal.STONE_COLD}, -1)
    fv.selective_outline(c, DARK, pal.NIGHT)
    c.shadow(24, 45, 11, 1)
    return c


def beetle_side_anims():
    return {
        "idle": [beetle_side(0), beetle_side(0, heat=1), beetle_side(0), beetle_side(0, heat=-1)],
        "walk": [beetle_side(0), beetle_side(1, dy=-1), beetle_side(0), beetle_side(1, dy=-1)],
        "windup": [beetle_side(0, heat=1, squash=1), beetle_side(1, heat=1, squash=1, shake=-1), beetle_side(0, heat=1, squash=1, shake=-2)],
        "attack": [beetle_side(0, heat=1, shake=2), beetle_side(1, heat=1, shake=3), beetle_side(0, heat=1, shake=2)],
        "hurt": [beetle_side(0, flash=True, shake=-1), beetle_side(1)],
        "stunned": [beetle_side(0, heat=-1, shake=1), beetle_side(0, heat=-1, shake=-1)],
    }


def beetle_down(t=0):
    anims = {
        "idle": [beetle(0, turns=t), beetle(0, heat=1, turns=t), beetle(0, turns=t), beetle(0, heat=-1, turns=t)],
        "walk": [beetle(0, turns=t), beetle(1, dy=-1, turns=t), beetle(0, turns=t), beetle(1, dy=-1, turns=t)],
        "windup": [beetle(0, heat=1, squash=1, turns=t), beetle(1, heat=1, squash=1, shake=1, turns=t), beetle(0, heat=1, squash=1, shake=-1, turns=t)],
        "attack": [beetle(0, heat=1, dy=1, turns=t), beetle(1, heat=1, dy=1, turns=t), beetle(0, heat=1, dy=1, turns=t)],
        "hurt": [beetle(0, flash=True, turns=t), beetle(1, turns=t)],
        "stunned": [beetle(0, heat=-1, shake=1, turns=t), beetle(0, heat=-1, shake=-1, turns=t)],
    }
    return anims


def beetle_death():
    base = beetle(0, heat=-1)
    frames = [beetle(0, flash=True)]
    for k in range(1, 6):
        c = base.copy()
        for y in range(c.h):
            for x in range(c.w):
                v = c.px[y][x]
                if v is None or v == pal.SHADOW:
                    continue
                if (x * 5 + y * 11) % 7 < k:
                    c.px[y][x] = pal.ASH if (x + y) % 3 else (pal.EMBER_RED if k < 4 else pal.ASH_LIGHT)
                if k >= 4 and (x * 3 + y * 7) % 5 < k - 2:
                    c.px[y][x] = None
        frames.append(c)
    return frames


def turn(anims, turns, flip=False):
    out = {}
    for action, frames in anims.items():
        out[action] = []
        for c in frames:
            t = fv.rot90(c, turns)
            out[action].append(t.flipped() if flip else t)
    return out


def main():
    force = "--force" in sys.argv
    for path in (BAT_OUT, BEETLE_OUT):
        if os.path.exists(path) and not force:
            print(f"{path} exists (hand edits?); use --force to overwrite")
            return
    pxl = PxlFile("ASSET-011 enm_ash_bat_v2", "sheet", "the-last-hearth/assets/enemies/ash_bat/enm_ash_bat_v2", (48, 48))
    pxl.fps = ["walk=12", "idle=10", "death=12"]
    for action, frames in bat_frames().items():
        for i, c in enumerate(frames):
            pxl.add(f"{action} - {i}", c)
    pxl.save(BAT_OUT, "ASSET-011 Ash Bat, Phong cách v2 (48x48), one direction (symmetric).")
    print(f"wrote {BAT_OUT}")

    pxl = PxlFile("ASSET-013 enm_coal_beetle_v2", "sheet", "the-last-hearth/assets/enemies/coal_beetle/enm_coal_beetle_v2", (48, 48))
    pxl.fps = ["walk=10", "death=12"]
    down = beetle_down()
    dirs = {"down": down, "up": beetle_down(2), "side": beetle_side_anims()}
    for action in down:
        for d in ("down", "up", "side"):
            for i, c in enumerate(dirs[d][action]):
                pxl.add(f"{action} {d} {i}", c)
    for i, c in enumerate(beetle_death()):
        pxl.add(f"death - {i}", c)
    pxl.save(BEETLE_OUT, "ASSET-013 Coal Beetle, Phong cách v2 (48x48). down and side by hand; up = half turn of down (top-down, symmetric).")
    print(f"wrote {BEETLE_OUT}")


if __name__ == "__main__":
    main()
