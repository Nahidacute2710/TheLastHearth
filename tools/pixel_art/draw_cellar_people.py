#!/usr/bin/env python3
"""Lô D4: who is in the Cellar.

- enm_ash_guest_{traveler,miner,hunter,courier}_v2 (48x48): the regulars of the tavern as ash
  remembers them: their own drawing, all colour gone, a cold crack over the heart.
- enm_grey_ember_v2 (48x48): an ash wisp that has eaten its own light.
- chr_ysolde_v2 (48x48): small, white-braided, a grey shawl mended with the red wool of Maren's scarf.
  idle, walk, sit (on her chair by the fire), eat, kneel.
- enm_the_breath_v2 (128x144, PNG written straight from numpy, no .pxl): the grey flame as tall as a
  room. idle, windup (drawn in), attack (flared), hurt (torn open), small (phase 3, only hungry).
--force overwrites hand edits of the .pxl files.
"""
import math
import os
import subprocess
import sys

import numpy as np

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import draw_demo_enemies_v2 as base  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile, write_png  # noqa: E402
from draw_npcs_v2 import DARK, RIM  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel")
ENEMIES = os.path.join(ROOT, "the-last-hearth", "assets", "enemies")

GREY = [pal.ASH_BLACK, pal.STONE_COLD, pal.HOLLOW_MID, pal.HOLLOW_LIGHT, pal.STONE_LIGHT, pal.METAL, pal.ASH_LIGHT]


def luminance(i):
    r, g, b = pal.RGB[i]
    return (0.3 * r + 0.59 * g + 0.11 * b) / 255.0


TO_ASH = {i: GREY[min(int(luminance(i) * 1.12 * len(GREY)), len(GREY) - 1)] for i in range(len(pal.HEX))}


def save(folder, name, asset, out, size, fps, anims, order, note):
    path = os.path.join(SRC, folder, name + ".pxl")
    if os.path.exists(path) and "--force" not in sys.argv:
        print(path, "exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("%s %s" % (asset, name), "sheet", out, (size, size))
    pxl.fps = fps
    for action in order:
        for d in ("down", "up", "side", "-"):
            for i, c in enumerate(anims.get((action, d), [])):
                pxl.add("%s %s %d" % (action, d, i), c)
    pxl.save(path, note)
    print("wrote", path)


# -------------------------------------------------------------------------- ash of the regulars
def guests():
    for guest, source, n in (("traveler", "weary_traveler", 1), ("miner", "old_miner", 2), ("hunter", "ash_hunter", 3), ("courier", "ash_courier", 4)):
        cells = PxlFile.load(os.path.join(SRC, "characters", "chr_%s_v2.pxl" % source)).cells
        frames = []
        for i, (_, cell) in enumerate(cells):
            c = cell.copy()
            c.recolor(TO_ASH)
            c.line(23, 24, 25, 29, pal.HOLLOW_GLOW_DEEP)
            c.set(24, 26 + i % 2, pal.HOLLOW_GLOW)
            c.set(24, 27 - i % 2, pal.HOLLOW_GLOW)
            frames.append(c)
        bright = [f.copy() for f in frames[:2]]
        for f in bright:
            f.recolor({pal.HOLLOW_MID: pal.HOLLOW_LIGHT, pal.HOLLOW_LIGHT: pal.STONE_LIGHT, pal.HOLLOW_GLOW_DEEP: pal.HOLLOW_GLOW})
        anims = {("idle", "-"): frames, ("walk", "-"): [frames[0].shifted(0, 0), frames[1].shifted(1, -1), frames[2], frames[1].shifted(-1, -1)],
                 ("windup", "-"): bright, ("attack", "-"): [bright[0].shifted(0, 1), frames[0]], ("hurt", "-"): [bright[0].shifted(-2, 0), frames[0].shifted(-1, 0)],
                 ("stunned", "-"): [frames[0].shifted(0, 1), frames[1].shifted(1, 2)], ("death", "-"): base.crumble_death(frames[0], 45, 10)}
        name = "enm_ash_guest_%s_v2" % guest
        save("enemies", name, "ASSET-18%d" % n, "the-last-hearth/assets/enemies/ash_guest/" + name, 48, ["idle=4", "walk=5", "death=12"], anims, base.ORDER,
             "ASSET-18%d, D4 (48x48): the ash of a regular, made from chr_%s_v2 by draw_cellar_people.py." % (n, source))


def ember():
    cells = PxlFile.load(os.path.join(SRC, "enemies", "enm_ash_wisp_v2.pxl")).cells
    anims = {}
    for name, cell in cells:
        action, d, _ = name.split()
        c = cell.copy()
        lit = action in ("windup", "attack")
        c.recolor({i: (pal.HOLLOW_GLOW if luminance(i) > 0.8 else pal.HOLLOW_GLOW_DEEP if luminance(i) > 0.55 else pal.HOLLOW_LIGHT if luminance(i) > 0.35 else pal.STONE_COLD if luminance(i) > 0.18 else pal.ASH_BLACK)
                   if lit else TO_ASH[i] for i in range(len(pal.HEX))})
        if not lit and action != "death":
            c.set(23, 24, pal.HOLLOW_GLOW)
            c.set(26, 24, pal.HOLLOW_GLOW)
        anims.setdefault((action, d), []).append(c)
    anims[("drink", "-")] = [c.copy() for c in anims[("idle", "-")]]
    for k, c in enumerate(anims[("drink", "-")]):
        for j in range(10):
            a = math.tau * j / 10 + k * 0.5
            r = 17 - (k * 3 + j * 2) % 9
            c.set(round(24 + math.cos(a) * r), round(26 + math.sin(a) * r * 0.8), pal.FIRE_YELLOW if j % 2 else pal.FIRE_ORANGE)
    order = tuple(dict.fromkeys(tuple(base.ORDER) + ("drink",)))
    save("enemies", "enm_grey_ember_v2", "ASSET-185", "the-last-hearth/assets/enemies/grey_ember/enm_grey_ember_v2", 48, ["idle=8", "walk=8", "drink=10", "death=12"], anims, order,
         "ASSET-185 grey_ember, D4 (48x48).")


# ------------------------------------------------------------------------------------- Ysolde
def ysolde(d, *, bob=0, step=0, pose="stand", phase=0, blink=False):
    c = Canvas(48, 48)
    foot, cx = 45, 24
    low = {"stand": 0, "sit": 6, "eat": 6, "kneel": 9}[pose]
    top = 13 + bob + low
    f = 2 if d == "side" else 0
    seated = pose in ("sit", "eat")
    if seated and d != "up":                                      # her chair, worn on one arm
        c.rect(cx - 9, top + 2, 2, foot - top - 2, pal.WOOD_DARK)
        c.rect(cx + 8, top + 2, 2, foot - top - 2, pal.WOOD_DARK)
        c.rect(cx - 9, top + 1, 19, 2, pal.WOOD_MID)
    # skirt
    hem = foot if pose != "kneel" else foot
    c.poly([(cx - 5 + f, top + 14), (cx + 5 + f, top + 14), (cx + 8, hem - 1), (cx - 8, hem - 1)], pal.STONE_COLD)
    c.poly([(cx - 5 + f, top + 14), (cx - 2 + f, top + 14), (cx - 4, hem - 1), (cx - 8, hem - 1)], pal.SHADOW_PURPLE)
    for k in range(-6, 7, 4):
        c.line(cx + k // 2 + f, top + 17, cx + k, hem - 2, pal.NIGHT)
    if pose == "stand":
        c.rect(cx - 5 + step, foot - 1, 4, 2, pal.WOOD_DARK)
        c.rect(cx + 2 - step, foot - 1, 4, 2, pal.WOOD_DARK)
    if seated:                                                    # knees
        c.ellipse(cx, top + 19, 8, 3, pal.STONE_COLD)
        c.ellipse(cx - 1, top + 18, 6, 1, pal.SLATE)
    # apron the colour of the inn's
    if d != "up":
        c.poly([(cx - 3 + f, top + 13), (cx + 3 + f, top + 13), (cx + 5, hem - 5), (cx - 5, hem - 5)], pal.WOOD_LIGHT)
        c.line(cx + 4 + f, top + 14, cx + 5, hem - 6, pal.WOOD_MID)
    # shawl
    c.poly([(cx - 5 + f, top + 7), (cx + 5 + f, top + 7), (cx + 8 + f, top + 16), (cx + f, top + 19 if d != "side" else top + 17), (cx - 8 + f, top + 16)], pal.ASH)
    c.poly([(cx - 5 + f, top + 7), (cx - 2 + f, top + 7), (cx - 5 + f, top + 17), (cx - 8 + f, top + 16)], pal.ASH_LIGHT)
    c.rect(cx + 2 + f, top + 12, 4, 4, pal.DANGER)                # mended with Maren's red wool
    c.set(cx + 3 + f, top + 13, pal.WINE)
    c.set(cx + 5 + f, top + 15, pal.WINE)
    # head: white hair, a braid over the shoulder
    hx, hy = cx + (2 if d == "side" else 0), top + 1
    c.ellipse(hx, hy + 2, 5, 5, pal.ASH_WHITE)
    if d != "up":
        c.ellipse(hx + (1 if d == "side" else 0), hy + 4, 4, 3, pal.SKIN_LIGHT)
        c.rect(hx - 3 + (1 if d == "side" else 0), hy + 6, 7, 1, pal.SKIN_DARK)
        eye = pal.SKIN_DARK if blink or pose == "eat" else pal.ASH_BLACK
        for ex in ((-2, 2) if d == "down" else (2, 4)):
            c.set(hx + ex, hy + 4, eye)
        c.rect(hx - 4, hy, 9, 2, pal.ASH_WHITE)
        c.set(hx - 3, hy + 1, pal.ASH_LIGHT)
        c.set(hx + 2, hy, pal.ASH_LIGHT)
    bx = hx + (-5 if d != "up" else 0)
    for k in range(9):
        c.rect(bx - (k % 2 if d != "up" else 0), hy + 5 + k, 2 if k < 8 else 1, 1, pal.ASH_WHITE if k % 3 else pal.ASH_LIGHT)
    c.rect(bx, hy + 13, 2, 1, pal.DANGER)
    # hands
    if pose == "eat":
        lift = (0, 3, 6, 3)[phase % 4]
        c.ellipse(cx + 1, top + 16, 5, 2, pal.WOOD_MID)
        c.rect(cx - 3, top + 15, 9, 1, pal.FIRE_ORANGE)
        c.line(cx + 5, top + 14 - lift, cx + 3, top + 13 - lift, pal.METAL)
        c.rect(cx + 5, top + 14 - lift, 2, 2, pal.SKIN_LIGHT)
        c.rect(cx - 5, top + 16, 2, 2, pal.SKIN_LIGHT)
    elif pose == "sit":
        c.rect(cx - 2, top + 16, 5, 2, pal.SKIN_LIGHT)
        c.rect(cx, top + 17, 3, 1, pal.SKIN_DARK)
    elif d != "up":
        c.rect(cx - 6 + f, top + 17, 2, 3, pal.SKIN_LIGHT)
        c.rect(cx + 5 + f, top + 17, 2, 3, pal.SKIN_LIGHT)
    return fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=8)


def ysolde_anims():
    f, out = ysolde, {}
    for d in ("down", "up", "side"):
        out[("idle", d)] = [f(d), f(d, bob=1), f(d, bob=1), f(d, blink=True)]
        out[("walk", d)] = [f(d, step=s, bob=b) for s, b in ((2, 0), (1, 1), (0, 0), (-2, 0), (-1, 1), (0, 0))]
    out[("sit", "-")] = [f("down", pose="sit"), f("down", pose="sit", bob=1), f("down", pose="sit", bob=1), f("down", pose="sit", blink=True)]
    out[("eat", "-")] = [f("down", pose="eat", phase=k) for k in range(4)]
    out[("kneel", "-")] = [f("down", pose="kneel"), f("down", pose="kneel", bob=1)]
    return out


# --------------------------------------------------------------------------------- the Breath
BW, BH = 128, 144


def smooth_noise(shape, scale, seed):
    rng = np.random.default_rng(seed)
    gh, gw = shape[0] // scale + 3, shape[1] // scale + 3
    g = rng.random((gh, gw))
    y, x = np.mgrid[0:shape[0], 0:shape[1]] / scale
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = y - y0, x - x0
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[y0, x0] * (1 - fy) + g[y0 + 1, x0] * fy) * (1 - fx) + (g[y0, x0 + 1] * (1 - fy) + g[y0 + 1, x0 + 1] * fy) * fx


TALL = [smooth_noise((BH * 3, BW), s, 40 + s) for s in (34, 17, 8)]


# (offset from the middle, height, half width, sway, phase) of every tongue; the tall ones last.
TONGUES = [(-34, 0.42, 13, 5, 0.1), (35, 0.38, 13, 5, 0.55), (-23, 0.66, 14, 7, 0.4), (24, 0.6, 14, 7, 0.85), (-11, 0.84, 15, 8, 0.7), (13, 0.8, 14, 8, 0.2), (0, 1.0, 19, 9, 0.0)]


def flame(phase, tall=1.0, wide=1.0, heat=0.0, gape=1.0, lean=0.0):
    """One frame. phase 0..1 loops. heat: how much of the edge glows. gape: size of the dark inside."""
    yy, xx = np.mgrid[0:BH, 0:BW].astype(float)
    floor = BH - 7
    roll = lambda layer, k: np.roll(layer, -int(phase * k * BH), axis=0)[:BH]  # noqa: E731
    n = sum(roll(np.concatenate([t[:BH], t[:BH]]), k) * w for t, k, w in zip(TALL, (1, 1, 2), (0.5, 0.3, 0.2)))
    xw = xx + (n - 0.5) * 22 * wide * np.clip((floor - yy) / 60, 0.15, 1)      # the edge licks
    deep = np.zeros((BH, BW))
    for off, high, half, sway, start in TONGUES:
        lick = 1 + 0.1 * math.sin((phase + start) * math.tau) + (0.05 * math.sin((phase * 2 + start) * math.tau))
        h = (BH - 16) * tall * high * lick
        up = (floor - yy) / max(h, 1.0)
        mid = BW / 2 + off * wide * (1 + 0.12 * np.clip(up, 0, 1)) + np.sin(up * 5.0 - (phase + start) * math.tau) * sway * wide * np.clip(up, 0, 1) + lean * np.clip(up, 0, 1) * 16
        w = half * wide * 1.05 * np.clip(1 - up, 0, 1) ** 0.8 * (1 + 0.35 * np.sin(np.clip(up, 0, 1) * math.pi))
        inside = np.where((up >= 0) & (up < 1) & (w > 0.6), 1 - np.abs(xw - mid) / np.maximum(w, 0.6), 0)
        deep = np.maximum(deep, np.clip(inside, 0, 1) * (0.55 + 0.45 * high) * np.clip(w / 9.0, 0.25, 1))
    # The hollow in the middle where those it ate can be seen.
    hole = np.clip(1 - np.hypot((xx - BW / 2) / (27 * wide * gape), (yy - (floor - 34 * tall)) / (36 * tall * gape)), 0, 1)
    body = deep > 0.05
    deep = np.where(body, np.maximum(deep * 0.82, hole * 1.8 * (deep > 0.15)), 0)
    img = np.full((BH, BW), -1, int)
    ramp = np.array([pal.ASH_LIGHT, pal.METAL, pal.STONE_LIGHT, pal.HOLLOW_LIGHT, pal.HOLLOW_MID, pal.STONE_COLD, pal.SHADOW_PURPLE, pal.ASH_BLACK])
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    dither = np.tile(bayer, (BH // 4 + 1, BW // 4 + 1))[:BH, :BW]
    level = np.clip((np.clip(deep, 0, 0.999) * len(ramp) + (dither - 0.5) * 0.8).astype(int), 0, len(ramp) - 1)
    img[body] = ramp[level[body]]
    rim = body & (deep < 0.13 + heat * 0.10) & (n > 0.52 - heat * 0.22)
    img[rim] = pal.HOLLOW_GLOW_DEEP
    img[body & (deep < 0.07 + heat * 0.06) & (n > 0.55 - heat * 0.2)] = pal.HOLLOW_GLOW
    vein = body & (np.abs(n - 0.5) < 0.008 + heat * 0.014) & (deep > 0.3)
    img[vein] = pal.HOLLOW_GLOW_DEEP if heat < 0.5 else pal.HOLLOW_GLOW
    near = np.zeros_like(body)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        near |= np.roll(body, s, ax)
    img[near & ~body & (yy < floor + 1)] = pal.ASH_BLACK
    rng = np.random.default_rng(7)
    for _ in range(26):                                           # flakes torn off the top
        x, y, s = rng.uniform(20, BW - 20), rng.uniform(0, 1), rng.integers(1, 3)
        yy0 = int(floor - ((y + phase) % 1.0) * (BH - 14) * min(tall * 1.15, 1))
        if 1 < yy0 < BH - 12 and img[yy0, int(x)] == -1:
            img[yy0:yy0 + s, int(x):int(x) + s] = pal.ASH_LIGHT
    foot = (np.hypot((xx - BW / 2) / (50 * wide), (yy - (BH - 6)) / 5) < 1) & (img == -1)
    img[foot] = pal.SHADOW
    return img


# D7: how the whole flame gathers itself for each kind of blow, and how it lets go:
# (tall, wide, gape, lean) at the end of the wind-up and at the end of the blow.
GATHER = {
    "rear": ((1.12, 0.7, 0.8, 0.0), (0.62, 1.22, 0.7, 0.0)),      # tall and thin, then comes down
    "lean": ((0.84, 0.92, 0.85, -2.1), (0.8, 1.02, 0.8, 1.9)),    # draws back, then shoots forward
    "spread": ((0.58, 1.24, 0.9, -0.4), (0.9, 1.1, 0.7, 0.9)),    # low and broad, then sweeps
    "gather": ((0.66, 0.62, 0.45, 0.0), (1.02, 1.12, 1.25, 0.0)),  # closes on itself, then opens
    "gape": ((1.0, 1.2, 1.85, 0.0), (1.05, 1.2, 2.1, 0.0)),      # the dark inside opens wide
    "swell": ((1.12, 1.3, 0.6, 0.0), (0.7, 0.85, 1.4, 0.0)),      # full to bursting, then empties
}
BREATH_MOVES = {
    "staff": "rear", "shovel": "spread", "coal_fan": "gather", "antlers": "spread", "stomp": "rear", "charge": "lean", "names_ring": "gather",
    "letters": "gather", "rows": "swell", "smash": "rear", "chain_ring": "spread", "lash": "lean", "thrust": "lean", "thrust_again": "lean",
    "whirl": "spread", "inhale": "gape", "exhale": "swell",
}


def gathering():
    rest = (1.0, 1.0, 1.0, 0.0)
    mix = lambda a, b, t: [p + (q - p) * t for p, q in zip(a, b)]  # noqa: E731
    out = {}
    for name, (up, down) in GATHER.items():
        cells = [(k / 8, mix(rest, up, t), 0.2 + 0.7 * t) for k, t in enumerate((0.45, 0.85, 1.05, 1.0))]
        out["windup_" + name] = [flame(p, tall=v[0], wide=v[1], gape=v[2], lean=v[3], heat=h) for p, v, h in cells]
        cells = [(0.5 + k / 8, mix(up, down, t), 0.95 - 0.2 * k) for k, t in enumerate((0.8, 1.08, 1.0))]
        out["attack_" + name] = [flame(p, tall=v[0], wide=v[1], gape=v[2], lean=v[3], heat=h) for p, v, h in cells]
    return out


def breath():
    out = os.path.join(ENEMIES, "the_breath")
    os.makedirs(out, exist_ok=True)
    sheets = {
        "idle": [flame(k / 8) for k in range(8)],
        "windup": [flame(k / 8, tall=0.86 - k * 0.03, wide=1.08, heat=0.3 + k * 0.2, gape=0.9) for k in range(4)],
        "attack": [flame(0.5 + k / 8, tall=1.0, wide=1.16 - k * 0.05, heat=0.9 - k * 0.25, gape=0.8) for k in range(3)],
        "hurt": [flame(k / 6, tall=0.9, wide=0.86, heat=0.6, gape=1.6, lean=-1 + k) for k in range(3)],
        "small": [flame(k / 8, tall=0.52, wide=0.5, heat=0.1, gape=0.7) for k in range(8)],
        "death": [flame(k / 6, tall=max(0.5 - k * 0.07, 0.06), wide=max(0.48 - k * 0.07, 0.08), heat=0.0, gape=0.5) for k in range(6)],
    }
    sheets.update(gathering())
    for action, frames in sheets.items():
        c = Canvas(BW * len(frames), BH)
        for i, img in enumerate(frames):
            for y in range(BH):
                row = img[y].tolist()
                for x in range(BW):
                    if row[x] != -1:
                        c.px[y][i * BW + x] = row[x]
        write_png(os.path.join(out, "enm_the_breath_v2_%s.png" % action), c)
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build_sprite_frames.py"), out, "--prefix", "enm_the_breath_v2", "--frame", "%dx%d" % (BW, BH),
                    "--fps", "idle=9", "--fps", "small=8", "--fps", "windup=6", "--fps", "attack=9", "--fps", "death=6", "--fps", "hurt=7"]
                   + [x for name in GATHER for x in ("--fps", "windup_%s=6" % name, "--fps", "attack_%s=9" % name)], check=True, stdout=subprocess.DEVNULL)
    table = os.path.join(out, "enm_the_breath_v2_frames.tres")
    with open(table, "a", encoding="utf-8", newline="\n") as f:
        f.write("metadata/moves = {%s}\n" % ", ".join('&"%s": &"%s"' % pair for pair in BREATH_MOVES.items()))
    print("wrote", out)


if __name__ == "__main__" and sys.argv[1:] == ["breath"]:
    breath()
elif __name__ == "__main__":
    guests()
    ember()
    save("characters", "chr_ysolde_v2", "ASSET-186", "the-last-hearth/assets/characters/ysolde/chr_ysolde_v2", 48, ["idle=4", "walk=7", "sit=3", "eat=4", "kneel=2"], ysolde_anims(),
         ("idle", "walk", "sit", "eat", "kneel"), "ASSET-186 Ysolde, D4 (48x48).")
    breath()
