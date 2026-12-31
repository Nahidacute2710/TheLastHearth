#!/usr/bin/env python3
"""D2 (F): paints the main hall of The Last Hearth as one picture, like the rooms of the Mine.

assets/environments/tavern/env_tavern_hall.png (floor, tall north wall, everything built in) and
..._front.png (door lintel, chandeliers, beam ends close to the eye). Five corners: bar, Name Wall,
kitchen, hearth, workshop; the dining floor in the middle; the stairs to the rooms on the west wall.
Pictures only: collision stays in tavern_main_hall.tscn, and nothing painted looks solid where Maren
can walk. ART_BIBLE "Quán (D2)", ASSET-162.

D7.1: one picture for each level of the Hearth Flame, so that the inn of the first evening and the inn
of the last cannot be mistaken for each other even as thumbnails. Every level has ONE large change
(LOOKS); walls, corners and everything that has a body stay exactly where they are.

Run from the repo root:  python3 tools/pixel_art/paint_tavern.py [level...]
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import mine_things as things  # noqa: E402
from mine_canvas import BLACK, CLEAR, Canvas, bayer, fbm, noise, ramp_pick  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "environments", "tavern")
W, H = 768, 480
WALL = 42        # foot of the north wall
SIDE = 14        # thickness of the other walls
SEED = 77
LEVELS = 8
# Level 5 keeps the file name of the one picture there was before.
NAMES = {level: "env_tavern_hall%s" % ("" if level == 5 else "_%d" % level) for level in range(1, LEVELS + 1)}


class Look:
    """What the hall looks like at one level. The comment at each line of LOOKS is its large change."""

    def __init__(self, **change):
        self.floor = "dirty"            # dirty, swept, warm, honey
        self.rug = "ragged"             # ragged, patched, red, gold
        self.round_rug = "none"         # none, plain, grand
        self.wall = "bare"              # bare, white, gold
        self.inlay = "dull"             # dull, copper, gold
        self.chandeliers = (0, 0)       # west, east: 0 cold stumps, 1 lit, 2 gilded
        self.kegs = 1
        self.stair_lit = False
        self.great_carpet = False
        self.south_rug = False
        self.greenery = False
        self.strings = False
        self.dark = 0.0                 # steps taken from the corners
        self.pools = 1.0                # share of the warm pools round the fires
        self.__dict__.update(change)


LOOKS = {
    1: Look(dark=1.25, pools=0.45),                                                                # dark and cold
    2: Look(floor="swept", rug="patched", chandeliers=(1, 0), kegs=2, stair_lit=True, dark=1.0, pools=0.75),  # the west half has light
    3: Look(floor="warm", rug="red", round_rug="plain", inlay="copper", chandeliers=(1, 1), kegs=3, stair_lit=True, dark=0.4),  # the red rug, a clean floor
    4: Look(floor="warm", rug="red", round_rug="plain", wall="white", south_rug=True, inlay="copper", chandeliers=(1, 1), kegs=3, stair_lit=True, dark=0.15, pools=1.05),  # white walls, a green carpet for the south tables
    5: Look(floor="warm", rug="red", round_rug="plain", wall="white", south_rug=True, inlay="copper", chandeliers=(1, 1), kegs=3, stair_lit=True, greenery=True, pools=1.1),  # green overhead
    6: Look(floor="warm", rug="red", round_rug="grand", wall="white", south_rug=True, inlay="copper", chandeliers=(1, 1), kegs=3, stair_lit=True, greenery=True, great_carpet=True, pools=1.15),  # the great blue carpet
    7: Look(floor="honey", rug="red", round_rug="grand", wall="white", south_rug=True, inlay="copper", chandeliers=(1, 1), kegs=3, stair_lit=True, greenery=True, great_carpet=True, strings=True, pools=1.25),  # lanterns all over the hall
    8: Look(floor="honey", rug="gold", round_rug="grand", wall="gold", south_rug=True, inlay="gold", chandeliers=(2, 2), kegs=3, stair_lit=True, greenery=True, great_carpet=True, strings=True, pools=1.5),  # gold
}
FLOORS = {"dirty": (8, 8, 7, 7, 6), "swept": (8, 7, 7, 6, 6), "warm": (7, 7, 6, 6, 5), "honey": (7, 6, 6, 5, 5)}
# What burned or shone, gone out.
DULL = {0: 10, 30: 12, 31: 10, 1: 12, 2: 6, 3: 7, 4: 6, 9: 12, 11: 13, 24: 13, 21: 8, 25: 7}


def remap(c, box, table):
    x0, y0, x1, y1 = box
    a = c.array()
    part = a[y0:y1, x0:x1]
    out = part.copy()
    for k, v in table.items():
        out[part == k] = v
    a[y0:y1, x0:x1] = out
    c.put(a)


# --- floors -----------------------------------------------------------------------------------------

def boards(a, box, ramp, wide=11, long=88, seed=1, upright=False, light=5):
    """Worn floor boards inside box = (x0, y0, x1, y1)."""
    x0, y0, x1, y1 = box
    shape = (y1 - y0, x1 - x0)
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    if upright:
        yy, xx = xx, yy
    row = yy // wide
    shift = (row * 53) % long
    board = (xx + shift) // long
    tone = ((row * 7 + board * 13 + (row * board) % 5) % 9) / 9.0
    grain = noise(shape, 3, seed + 3) * 0.5 + fbm(shape, 24, seed) * 0.5
    b = ramp_pick(tone * 0.42 + grain * 0.5 + 0.04, ramp, 0.55)
    edge = yy % wide
    b[edge == wide - 1] = 8
    lit = (edge == 0) & (noise(shape, 9, seed + 5) > 0.38)
    b[lit] = light
    end = (xx + shift) % long
    b[(end == 0) & (edge != wide - 1)] = 8
    b[((end == 3) | (end == long - 4)) & ((edge == 3) | (edge == wide - 4))] = 8
    # Long grain lines and a few knots.
    line = (np.abs(noise(shape, 5, seed + 8) - 0.5) < 0.03) & (edge > 2) & (edge < wide - 2)
    b[line & (b != 8)] = ramp[0]
    a[y0:y1, x0:x1] = b


def flags(a, box, ramp, sw, sh, seed, light, joint=18):
    """Stone flags, each with its own tone, worn corners."""
    x0, y0, x1, y1 = box
    shape = (y1 - y0, x1 - x0)
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    row = yy // sh
    shift = (row % 2) * (sw // 2) + (row * 5) % 7
    col = (xx + shift) // sw
    tone = ((row * 5 + col * 11 + (row * col) % 3) % 8) / 8.0
    b = ramp_pick(tone * 0.6 + fbm(shape, 16, seed) * 0.35, ramp, 0.5)
    ix, iy = (xx + shift) % sw, yy % sh
    b[((iy == 1) & (ix > 1) & (ix < sw - 2)) | ((ix == 1) & (iy > 1) & (iy < sh - 3))] = light
    b[(iy == 0) | (ix == 0)] = joint
    corner = ((ix < 2) | (ix > sw - 2)) & ((iy < 2) | (iy > sh - 2))
    b[corner] = joint
    crack = (np.abs(noise(shape, 22, seed + 4) - 0.5) < 0.012) & (tone > 0.6)
    b[crack] = joint
    a[y0:y1, x0:x1] = b


def sill(c, points, ramp=(8, 6, 4)):
    """The timber that edges one floor against another."""
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if y0 == y1:
            c.rect(min(x0, x1) - 2, y0 - 2, abs(x1 - x0) + 5, 5, BLACK)
            c.rect(min(x0, x1) - 1, y0 - 1, abs(x1 - x0) + 3, 3, ramp[1])
            c.rect(min(x0, x1) - 1, y0 - 1, abs(x1 - x0) + 3, 1, ramp[2])
        else:
            c.rect(x0 - 2, min(y0, y1) - 2, 5, abs(y1 - y0) + 5, BLACK)
            c.rect(x0 - 1, min(y0, y1) - 1, 3, abs(y1 - y0) + 3, ramp[1])
            c.rect(x0 - 1, min(y0, y1) - 1, 1, abs(y1 - y0) + 3, ramp[2])
    for x, y in points:
        c.box(x - 2, y - 2, 5, 5, (8, 5, 1))


def rug(c, x, y, w, h, base=21, line=3, gold=1, seed=3, holes=0.0):
    """Woven rug: border, diamonds, fringe, the middle worn by feet. `holes`: share of it gone to moths."""
    under = c.array().copy()
    c.shadow(x - 3, y + 2, w + 6, h + 4, -1.4)
    c.rect(x, y, w, h, base)
    c.d.rectangle([x, y, x + w - 1, y + h - 1], outline=18)
    c.d.rectangle([x + 3, y + 3, x + w - 4, y + h - 4], outline=gold)
    c.d.rectangle([x + 5, y + 5, x + w - 6, y + h - 6], outline=line)
    c.d.rectangle([x + 13, y + 13, x + w - 14, y + h - 14], outline=line)
    for k in range(x + 10, x + w - 8, 8):
        for ky in (y + 9, y + h - 10):
            c.dot(k, ky, gold)
            c.dot(k + 1, ky, 2)
    for k in range(y + 16, y + h - 14, 8):
        for kx in (x + 9, x + w - 10):
            c.dot(kx, k, gold)
            c.dot(kx, k + 1, 2)
    step = 26
    count = max(1, (w - 40) // step)
    for k in range(count):
        cx = int(x + w / 2 + (k - (count - 1) / 2) * step)
        for r, ink in ((9, line), (6, 17), (3, gold)):
            c.poly([(cx, y + h // 2 - r), (cx + r, y + h // 2), (cx, y + h // 2 + r), (cx - r, y + h // 2)], ink)
        c.dot(cx, y + h // 2, 30)
    for k in range(y + 1, y + h - 1, 3):
        c.rect(x - 3, k, 3, 1, 10)
        c.rect(x + w, k, 3, 1, 10)
    a = c.array()
    zone = np.zeros_like(a, dtype=bool)
    zone[y + 1:y + h - 1, x + 1:x + w - 1] = True
    worn = zone & (fbm(a.shape, 9, seed) > 0.55) & (bayer(a.shape) > 0.72)
    c.shade(worn, -1)
    if holes > 0.0:
        a = c.array()
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        edge = np.minimum(np.minimum(xx - x + 4, x + w + 3 - xx), np.minimum(yy - y, y + h - 1 - yy)).clip(0, 14) / 14.0
        rag = fbm(a.shape, 15, seed + 40) + (1 - edge) * 0.17
        area = np.zeros_like(a, dtype=bool)
        area[y:y + h, x - 3:x + w + 3] = True
        limit = float(np.quantile(rag[area], 1.0 - holes))
        gone = area & (rag > limit)
        a[gone] = under[gone]
        rim = area & ~gone & (rag > limit - 0.022)
        a[rim] = 8
        c.put(a)


def patches(c, places, inks=(22, 23, 20)):
    """Mended with whatever cloth there was."""
    for k, (x, y, w, h) in enumerate(places):
        c.rect(x, y, w, h, inks[k % len(inks)])
        for i in range(0, w, 3):
            c.dot(x + i, y, 10)
            c.dot(x + i, y + h - 1, 10)
        for i in range(0, h, 3):
            c.dot(x, y + i, 10)
            c.dot(x + w - 1, y + i, 10)


def great_carpet(c, cx, cy, rx, ry, gold):
    """Level 6: a round-ended carpet in night blue round the flame in the floor, gold stars and rays."""
    c.shadow(cx - rx - 4, cy - ry + 3, 2 * rx + 8, 2 * ry + 6, -1.6)
    edge = 30 if gold else 1
    for k, ink in ((0, 18), (1, edge), (4, 23), (6, 16), (15, edge), (17, 23), (44, 35), (46, 23)):
        c.disc(cx, cy, rx - k, ink, ry - k * ry / rx)
    for k in range(36):
        t = math.tau * k / 36
        x, y = cx + math.cos(t) * (rx - 11), cy + math.sin(t) * (ry - 11 * ry / rx)
        c.poly([(x - 2, y), (x, y - 2), (x + 2, y), (x, y + 2)], edge if k % 2 else 28)
    for k in range(16):
        t = math.tau * (k + 0.5) / 16
        a0, a1 = 62.0 / rx, 1 - 24.0 / rx
        ink = edge if k % 2 else 35
        p = [(cx + math.cos(t + d) * rx * r, cy + math.sin(t + d) * ry * r) for r, d in ((a0, 0), ((a0 + a1) / 2, 0.055), (a1, 0), ((a0 + a1) / 2, -0.055))]
        c.poly(p, ink)
        c.dot(int(cx + math.cos(t) * rx * (a0 + a1) / 2), int(cy + math.sin(t) * ry * (a0 + a1) / 2), 29)
    a = c.array()
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    inside = ((xx - cx) / (rx - 1.0)) ** 2 + ((yy - cy) / (ry - 1.0)) ** 2 < 1
    c.shade(inside & (fbm(a.shape, 11, 61) > 0.6) & (bayer(a.shape) > 0.7), -1)


def round_rug(c, cx, cy, rx, ry):
    c.shadow(cx - rx - 3, cy - ry + 2, 2 * rx + 6, 2 * ry + 4, -1.4)
    for k, ink in ((0, 18), (1, 7), (4, 8), (8, 21), (11, 8), (13, 5), (15, 8), (22, 21), (25, 8), (36, 7), (44, 18)):
        if rx - k > 3 and ry - k * ry / rx > 2:
            c.disc(cx, cy, rx - k, ink, ry - k * ry / rx)
    for k in range(20):
        t = math.tau * k / 20
        c.dot(int(cx + math.cos(t) * (rx - 7)), int(cy + math.sin(t) * (ry - 5)), 1)


def flame_inlay(c, cx, cy):
    """The sign of the house set into the middle of the floor: a ring of stone, a flame of copper."""
    c.disc(cx, cy, 45, 18, 33)
    c.disc(cx, cy, 44, 7, 32)
    for k in range(24):
        t0, t1 = math.tau * k / 24 + 0.02, math.tau * (k + 1) / 24 - 0.03
        ring = [(cx + math.cos(t) * r, cy + math.sin(t) * r * 0.73) for r, t in ((43, t0), (43, t1), (34, t1), (34, t0))]
        c.poly(ring, (13, 33, 13, 32)[k % 4])
        c.line(*ring[0], *ring[1], 11)
    c.disc(cx, cy, 33, 18, 24)
    c.disc(cx, cy, 32, 6, 23)
    for k in range(8):
        t = math.tau * k / 8
        c.line(cx, cy, cx + math.cos(t) * 31, cy + math.sin(t) * 22, 7)
    flame = [(0, -20), (6, -11), (11, -3), (11, 6), (6, 13), (0, 15), (-6, 13), (-11, 6), (-10, -2), (-5, -6), (-3, -13)]
    for scale, ink in ((1.12, 18), (1.0, 3), (0.74, 2), (0.46, 1)):
        c.poly([(cx + x * scale, cy + 2 + (y - 0) * scale * 0.9) for x, y in flame], ink)
    c.disc(cx, cy + 7, 2, 30)


# --- north wall -------------------------------------------------------------------------------------

def north_wall(c, state="bare"):
    """Plaster between posts over a panelled foot. Level 4: whitewashed; level 8: gilded mouldings."""
    a = c.array()
    white = state != "bare"
    ramp = (12, 10, 10, 9, 9) if white else (8, 7, 7, 6, 6) if state == "damp" else (7, 6, 6, 5, 5)
    face = ramp_pick(fbm((WALL, W), 20, SEED) * 0.7 + 0.1, ramp, 0.6)
    a[0:WALL] = face
    c.put(a)
    # Plaster, darker toward the ceiling.
    for k in range(60):
        x = c.rng.randrange(W)
        c.line(x, c.rng.randrange(8, 20), x + c.rng.randrange(-6, 7), c.rng.randrange(20, 27), 10 if white else 6)
    c.plank_wall(0, 27, W, WALL - 28, (8, 7, 6), 8)
    c.rect(0, 26, W, 2, 30 if state == "gold" else 5)
    c.rect(0, 28, W, 1, 18)
    c.rect(0, WALL - 3, W, 3, 7)
    c.rect(0, WALL - 3, W, 1, 5)
    c.rect(0, 0, W, 4, 8)
    c.rect(0, 4, W, 1, 30 if state == "gold" else 5)
    c.rect(0, 5, W, 2, 18)
    for x in (92, 206, 356, 446, 566, 756):
        c.beam(x, 0, 8, WALL, (8, 6, 5))
        c.line(x - 9, 5, x, 14, 6, 2)
        c.line(x + 17, 5, x + 8, 14, 6, 2)
        if state == "gold":
            c.rect(x, 12, 8, 2, 30)
            c.rect(x, 22, 8, 2, 1)
    field = np.zeros((H, W))
    field[5:14, :] = -0.7
    c.shade_field(field)


def bricks(c, x, y, w, h, ramp=(8, 6, 5), seed=0):
    c.rect(x, y, w, h, BLACK)
    for r, by in enumerate(range(y, y + h, 6)):
        for bx in range(x - (r % 2) * 5, x + w, 11):
            left, right = max(bx, x), min(bx + 10, x + w)
            if right - left < 2:
                continue
            tone = (r * 5 + bx * 3 + seed) % 7
            mid = (21 if tone == 0 else ramp[1] if tone < 4 else 7)
            high = min(5, y + h - by)
            c.rect(left, by, right - left, high, mid)
            c.rect(left, by, right - left, 1, ramp[2] if tone > 2 else 6)


def stones(c, x, y, w, h):
    c.rect(x, y, w, h, BLACK)
    r = 0
    by = y
    while by < y + h:
        high = 7 + (r * 3) % 3
        bx = x - (r % 2) * 6
        k = 0
        while bx < x + w:
            wide = 11 + (r * 5 + k * 7) % 7
            left, right = max(bx + 1, x), min(bx + wide, x + w)
            if right - left > 2:
                ramp = [(33, 13, 11), (15, 33, 13), (13, 12, 10)][(r + k * 2) % 3]
                c.box(left, by, right - left, min(high - 1, y + h - by), ramp)
            bx += wide
            k += 1
        by += high
        r += 1


def kitchen_wall(c):
    """Brick behind the stove, a hood over it, pots and a ham on hooks."""
    bricks(c, 454, 7, 112, WALL - 8)
    c.poly([(500, 26), (540, 26), (532, 7), (508, 7)], BLACK)
    c.poly([(502, 25), (538, 25), (531, 7), (509, 7)], 15)
    c.line(502, 25, 509, 7, 13)
    c.rect(499, 25, 42, 4, BLACK)
    c.rect(500, 26, 40, 2, 13)
    a = c.array()
    soot = np.zeros(a.shape, dtype=bool)
    yy, xx = np.mgrid[0:H, 0:W]
    soot[(np.abs(xx - 520) < 26 - np.abs(yy - 34)) & (yy > 28) & (yy < WALL)] = True
    c.shade(soot & (bayer(a.shape) > 0.3), -1)
    c.rect(544, 13, 20, 1, 13)
    for k, x in enumerate((547, 554, 561)):
        c.rect(x, 14, 1, 3, 13)
        c.disc(x, 21, 4, BLACK)
        c.disc(x, 21, 3, (2, 15, 6)[k])
        c.dot(x - 1, 19, (30, 11, 4)[k])


def chimney(c):
    """The breast of the great hearth: it stands out of the wall and runs up through the ceiling."""
    stones(c, 576, 0, 66, 84)
    c.rect(574, 0, 2, 84, BLACK)
    c.rect(642, 0, 2, 84, BLACK)
    c.beam(570, 46, 78, 6, (7, 5, 4))
    for k, x in enumerate((580, 634)):
        things._candle(c, x, 46, 5)
    c.rect(601, 14, 16, 18, BLACK)      # an old shield with the flame of the house
    c.poly([(602, 15), (616, 15), (616, 25), (609, 31), (602, 25)], 21)
    c.poly([(609, 17), (612, 22), (611, 26), (609, 28), (607, 26), (606, 22)], 1)
    field = np.zeros((H, W))
    field[52:84, 582:636] = -0.8
    c.shade_field(field)


def stairs(c):
    """Up to the rooms, along the west wall."""
    x, y, w, h = SIDE, 150, 40, 74
    c.shadow(x - 4, y + h - 14, w + 22, 30, -2)
    c.rect(x, y - 30, w + 2, h + 30, BLACK)
    for k in range(9):
        sy = y + h - 9 - k * 9
        if sy < y - 28:
            break
        c.rect(x, sy, w, 8, (8, 7, 7, 6, 6, 6, 7, 8, 8)[min(k, 8)])
        c.rect(x, sy, w, 2, (4, 4, 5, 5, 6, 6, 7, 7, 8)[min(k, 8)])
        c.rect(x, sy + 7, w, 1, 18)
        c.rect(x + 8, sy + 1, w - 16, 6, (3, 3, 21, 21, 21, 21, 18, 18, 18)[min(k, 8)])
    c.beam(x + w, y - 34, 5, h + 36, (8, 6, 5))
    for k in range(6):
        c.rect(x + w + 1, y - 20 + k * 15, 3, 2, 4)
    c.disc(x + w + 2, y + h + 1, 4, BLACK)
    c.disc(x + w + 2, y + h, 3, 5)
    c.dot(x + w + 1, y + h - 2, 4)
    things._lantern(c, x + 20, y - 22)


def side_walls(c):
    for x0, x1 in ((0, SIDE), (W - SIDE, W)):
        c.rect(x0, 0, x1 - x0, H, 18)
        inner = x1 - 3 if x0 == 0 else x0
        c.rect(inner, WALL, 3, H - WALL, 7)
        c.rect(inner if x0 else x1 - 1, WALL, 1, H - WALL, 5)
        for y in range(WALL + 30, H, 86):
            c.beam(x0 + (4 if x0 == 0 else 1), y, 9, 10, (8, 6, 5))
    c.rect(0, H - SIDE, W, SIDE, 18)
    c.rect(SIDE, H - SIDE, W - 2 * SIDE, 1, 5)
    c.rect(SIDE, H - SIDE + 1, W - 2 * SIDE, 2, 7)


def front_door(c):
    """Seen from inside: threshold stones, night outside, a mat worn by boots."""
    x, y, w = 428, H - SIDE, 40
    flags(a := c.array(), (x - 14, y - 34, x + w + 14, y), (33, 13, 13, 12), 18, 11, 9, 11)
    c.put(a)
    c.rect(x - 16, y - 36, w + 32, 2, 8)
    c.rect(x + 2, y - 26, w - 4, 18, 18)
    c.rect(x + 3, y - 25, w - 6, 16, 14)
    for k in range(x + 5, x + w - 5, 4):
        c.rect(k, y - 24, 2, 14, 22)
    c.rect(x - 3, y, w + 6, SIDE, BLACK)
    c.rect(x, y + 1, w, SIDE, 16)
    c.rect(x, y + 1, w, 3, 23)
    for k in range(5):
        c.dot(x + 4 + k * 8, y + 3 + (k * 5) % 6, 29)
    for bx in (x - 6, x + w):
        c.beam(bx, y - 6, 6, SIDE + 6, (8, 6, 4))


# --- corners ----------------------------------------------------------------------------------------

def bar_corner(c, kegs=3):
    """Kegs in a rack behind the counter, bottles, a slate with today's dish."""
    for k in range(3):
        if k >= kegs:       # an empty cradle
            x = 108 + k * 24
            c.rect(x - 8, 61, 16, 2, BLACK)
            c.rect(x - 8, 60, 3, 6, 8)
            c.rect(x + 5, 60, 3, 6, 8)
            continue
        x = 108 + k * 24
        c.disc(x, 58, 10, BLACK)
        c.disc(x, 58, 9, 6)
        c.ring(x, 58, 9, 13, 2)
        c.ring(x, 58, 5, 8)
        c.rect(x - 1, 60, 3, 4, 1)
        c.rect(x, 64, 1, 3, 13)
    c.beam(94, 67, 76, 5, (8, 6, 5))
    c.rect(186, 46, 20, 24, BLACK)
    c.rect(187, 47, 18, 22, 5)
    c.rect(189, 49, 14, 17, 16)
    for k, wide in enumerate((9, 7, 10, 5)):
        c.rect(191, 51 + k * 4, wide, 1, 9)


def name_corner(c, worn=False):
    """In front of the Name Wall: a runner, candles that burn for people, small things left for them."""
    if worn:
        rug(c, 372, 46, 68, 56, 15, 33, 13, 11, 0.1)
    else:
        rug(c, 372, 46, 68, 56, 17, 23, 34, 11)
    for x, tall in ((368, 7), (375, 4), (438, 6), (445, 8), (381, 3), (432, 3)):
        things._candle(c, x, 53 + (x * 7) % 4, tall)
    for x, ink in ((386, 29), (391, 30), (421, 25), (426, 29)):
        c.rect(x, 48, 1, 4, 26)
        c.dot(x, 47, ink)
        c.dot(x - 1, 48, ink)
        c.dot(x + 1, 48, ink)
    c.rect(400, 49, 7, 4, BLACK)
    c.rect(401, 50, 5, 2, 13)


def kitchen_corner(c):
    things._barrel(c, 456, 50, 13, 17)
    c.disc(478, 60, 8, BLACK)
    c.disc(478, 60, 7, 19)
    c.disc(478, 57, 5, 9, 3)
    c.disc(479, 56, 2, 26)
    for k in range(4):
        c.disc(556 + k * 4, 56 + (k * 5) % 6, 3, BLACK)
        c.disc(556 + k * 4, 55 + (k * 5) % 6, 2, (3, 26, 4, 3)[k])
    # Flour on the flags, a dropped onion.
    a = c.array()
    dust = np.zeros(a.shape, dtype=bool)
    yy, xx = np.mgrid[0:H, 0:W]
    dust[((xx - 488) / 24.0) ** 2 + ((yy - 82) / 9.0) ** 2 < 1] = True
    c.shade(dust & (fbm(a.shape, 6, 5) > 0.5) & (bayer(a.shape) > 0.5), 1)


def grand_round_rug(c, cx, cy, rx, ry):
    """Level 6: the rug before the fire, twice as rich."""
    c.shadow(cx - rx - 3, cy - ry + 2, 2 * rx + 6, 2 * ry + 4, -1.4)
    for k, ink in ((0, 18), (1, 1), (3, 21), (9, 7), (11, 21), (19, 1), (21, 17), (33, 21), (42, 1), (46, 21)):
        if rx - k > 3 and ry - k * ry / rx > 2:
            c.disc(cx, cy, rx - k, ink, ry - k * ry / rx)
    for k in range(28):
        t = math.tau * k / 28
        c.dot(int(cx + math.cos(t) * (rx - 6)), int(cy + math.sin(t) * (ry - 3.4)), 30)
        c.dot(int(cx + math.cos(t) * (rx - 15)), int(cy + math.sin(t) * (ry - 7.5)), 2)


def hearth_corner(c, state="plain"):
    if state == "grand":
        grand_round_rug(c, 632, 146, 74, 32)
    elif state == "plain":
        round_rug(c, 632, 146, 58, 25)
    c.heap(560, 92, 26, 16, (8, 6, 4), 5)            # split logs
    for k in range(5):
        lx, ly = 562 + (k * 9) % 20, 98 + (k * 5) % 9
        c.disc(lx, ly, 4, BLACK)
        c.disc(lx, ly, 3, 4)
        c.disc(lx, ly, 1, 6)
    c.rect(646, 56, 1, 28, 13)                        # poker and brush
    c.rect(650, 58, 1, 26, 13)
    c.rect(649, 80, 3, 6, 4)
    # Books beside the lectern.
    for k, ink in enumerate((3, 23, 22, 21, 5)):
        c.rect(722, 60 - 0 + k * 5, 18, 4, BLACK)
        c.rect(723 + k % 2, 60 + k * 5, 15, 3, ink)
        c.rect(723 + k % 2, 60 + k * 5, 2, 3, 1)
    # Ash and embers in front of the fire.
    a = c.array()
    yy, xx = np.mgrid[0:H, 0:W]
    near = ((xx - 608) / 40.0) ** 2 + ((yy - 112) / 14.0) ** 2 < 1
    c.shade(near & (fbm(a.shape, 5, 21) > 0.52), -1)
    for k in range(9):
        c.dot(586 + (k * 17) % 46, 106 + (k * 7) % 13, 2 if k % 2 else 1)


def work_corner(c):
    """Forge and rack: black flags, coal, an anvil's worth of scrap, tools along the wall."""
    a = c.array()
    yy, xx = np.mgrid[0:H, 0:W]
    near = ((xx - 592) / 56.0) ** 2 + ((yy - 388) / 34.0) ** 2 < 1
    c.shade(near & (fbm(a.shape, 10, 31) > 0.42), -1)
    c.heap(546, 440, 44, 24, (18, 17, 15), 5)
    c.dot(560, 446, 2)
    c.dot(571, 452, 2)
    c.dot(566, 443, 1)
    for k in range(3):
        c.metal(606 + k * 17, 450 - k % 2 * 4, 14, 8, (16, 15, 13), False)
    for y, head in ((330, "pick"), (352, "axe")):
        things._tool(c, 744, y + 14, 22, head)
    for k in range(14):
        c.dot(562 + (k * 23) % 66, 402 + (k * 11) % 28, (2, 1, 30, 3)[k % 4])
    c.shadow(664, 402, 48, 16, -1.5)


def west_corner(c):
    """Under the stairs and along the west wall: travellers' bags, a bench, boots drying."""
    c.beam(18, 268, 10, 44, (8, 6, 5))
    for k, (y, ink) in enumerate(((344, 22), (360, 3), (376, 23))):
        c.disc(24, y, 8, BLACK, 7)
        c.disc(24, y, 7, ink, 6)
        c.rect(19, y - 1, 10, 1, 18)
        c.dot(24, y + 1, 1)
    for k in range(3):
        c.rect(17 + k * 7, 404, 5, 7, BLACK)
        c.rect(18 + k * 7, 405, 3, 5, 7)
        c.rect(18 + k * 7, 409, 5, 2, 8)


# --- light ------------------------------------------------------------------------------------------

def light_and_shade(c, look):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    field = np.zeros((H, W), dtype=np.float32)
    # Under the wall, along the sides, in the corners.
    field -= np.clip(1 - (yy - WALL) / 16, 0, 1) * (yy >= WALL) * 1.5
    field -= np.clip(1 - (xx - SIDE) / 26, 0, 1) * 1.1 * (yy > WALL)
    field -= np.clip(1 - (W - SIDE - xx) / 26, 0, 1) * 1.1 * (yy > WALL)
    field -= np.clip(1 - (H - SIDE - yy) / 20, 0, 1) * 0.9
    # The ceiling beams lie across the hall as soft bands.
    for y0 in (196, 268, 396):
        field -= np.clip(1 - np.abs(yy - y0) / 7, 0, 1) * 0.75
    # Warm pools: hearth, stove, the two chandeliers, the forge, the door lamp.
    west, east = (min(lit, 1) * (1.4 if lit > 1 else 1.0) for lit in look.chandeliers)
    big = look.pools
    for x, y, r, gain in ((608, 118, 118 * min(big, 1.25), 1.5 * min(big, 1.0)), (520, 112, 52, 0.5), (306, 222, 92 * max(big, 1), west), (486, 250, 92 * max(big, 1), east), (592, 402, 60, 0.9 * min(big, 1)), (406, 70, 56, 0.8 * min(big, 1)), (160, 96, 80, 0.6 * min(big, 1))):
        d = np.sqrt((xx - x) ** 2 + ((yy - y) * 1.35) ** 2) / r
        field += np.clip(1 - d, 0, 1) * gain * (yy >= WALL)
    if look.dark > 0:       # the corners the fire does not reach
        far = np.sqrt(((xx - 430) / 400.0) ** 2 + ((yy - 230) / 250.0) ** 2)
        field -= np.clip(far - 0.45, 0, 1) * 2.2 * look.dark
        field[:WALL] -= 0.5 * look.dark
    if look.great_carpet:   # cloth keeps its colour under the lamps
        woven = (((xx - 384) / 170.0) ** 2 + ((yy - 226) / 64.0) ** 2 < 1) & (((xx - 384) / 46.0) ** 2 + ((yy - 226) / 34.0) ** 2 > 1)
        woven |= ((xx - 632) / 76.0) ** 2 + ((yy - 146) / 34.0) ** 2 < 1
        woven |= (np.abs(xx - 307) < 142) & (np.abs(yy - 328) < 39)
        woven |= (np.abs(xx - 186) < 117) & (np.abs(yy - 419) < 36)
        field = np.where(woven & (field > 0), field * 0.12, field)
    if look.strings:        # a hundred small lights: an even shine
        field += 0.35 * (yy >= WALL) * ~woven
    c.shade_field(field)


# --- front ------------------------------------------------------------------------------------------

def garland(c, x0, x1, y, sag, seed):
    """Level 5: ivy and small flowers along a rope under a ceiling beam."""
    rng = np.random.default_rng(seed)
    n = x1 - x0
    for k in range(n):
        t = (k / (n / max(1, round(n / 96)))) % 1.0
        cy = int(y + sag * 4 * t * (1 - t))
        c.dot(x0 + k, cy, 8)
        if k % 3 == 0:
            for _ in range(8):
                dx, dy = int(rng.integers(-4, 5)), int(rng.integers(-4, 9))
                c.dot(x0 + k + dx, cy + dy, (22, 26, 26, 27)[int(rng.integers(0, 4))])
                c.dot(x0 + k + dx + 1, cy + dy, 22)
                c.dot(x0 + k + dx + 1, cy + dy + 1, 22)
        if k % 24 == 0:         # a longer shoot hangs down
            for d in range(int(rng.integers(8, 15))):
                c.dot(x0 + k + (d // 3) % 2, cy + d, 22)
                if d % 2:
                    c.dot(x0 + k + (1 if d % 4 == 1 else -1), cy + d, 26)
        if k % 17 == 8:
            ink = (25, 30, 9)[(k // 17) % 3]
            c.rect(x0 + k - 1, cy + 1, 3, 3, ink)
            c.dot(x0 + k, cy + 2, 2)


def lamp_string(c, x0, y0, x1, y1, sag, step=20):
    """Level 7: paper lanterns on a rope from beam to beam."""
    n = max(abs(x1 - x0), 1)
    for k in range(n + 1):
        t = k / n
        cx, cy = int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t + sag * 4 * t * (1 - t))
        c.dot(cx, cy, 8)
        if k % step == step // 2:
            ink = (30, 1, 2)[(k // step) % 3]
            c.rect(cx - 1, cy + 1, 3, 1, 8)
            c.rect(cx - 2, cy + 2, 5, 5, ink)
            c.rect(cx - 1, cy + 3, 3, 3, 31 if ink == 30 else 0)
            c.dot(cx, cy + 7, 3)


def cold_chandelier(c, x, y):
    """Nobody has climbed up there for years: stumps, wax and a thread."""
    c.chain(x, 0 if y < 60 else y - 34, y - 6)
    c.ring(x, y, 19, BLACK, 5, 8)
    c.ring(x, y, 18, 7, 3, 7)
    c.ring(x, y, 18, 6, 1, 7)
    c.line(x - 15, y, x + 15, y, 8, 2)
    c.disc(x, y, 3, BLACK, 2)
    for t in (0, 2, 3, 5):
        a = math.tau * t / 6 + 0.3
        cx, cy = int(x + math.cos(a) * 17), int(y + math.sin(a) * 7)
        c.rect(cx - 1, cy - 2 - t % 2, 3, 2 + t % 2, 12)
        c.dot(cx, cy - 3 - t % 2, 18)
    c.line(x + 6, y + 6, x + 4, y + 15, 13)
    c.line(x - 18, y - 1, x - 3, y - 14, 13)


def gilded_chandelier(c, x, y):
    """Level 8: two rings of brass, eighteen candles."""
    c.chain(x, y - 40, y - 22)
    for ry_, r, n in ((y, 26, 11), (y - 12, 15, 7)):
        c.ring(x, ry_, r + 1, BLACK, 5, r // 3 + 2)
        c.ring(x, ry_, r, 5, 3, r // 3 + 1)
        c.ring(x, ry_, r, 30, 1, r // 3 + 1)
        for t in range(n):
            a = math.tau * t / n + 0.2
            cx, cy = int(x + math.cos(a) * (r - 1)), int(ry_ + math.sin(a) * (r // 3))
            c.rect(cx - 1, cy - 5, 3, 5, 9)
            c.rect(cx, cy - 9, 1, 4, 30)
            c.dot(cx, cy - 7, 31)
            c.dot(cx, cy - 8, 0)
    for dx in (-12, 0, 12):
        c.line(x + dx, y - 9, x + dx * 2, y - 1, 1)
        c.poly([(x + dx - 2, y + 8), (x + dx + 2, y + 8), (x + dx, y + 13)], 30)
    c.disc(x, y + 1, 3, BLACK, 2)
    c.disc(x, y + 1, 2, 30, 1)


def chandelier(c, x, y):
    """A cartwheel with candles, seen a little from below."""
    c.chain(x, 0 if y < 60 else y - 34, y - 6)
    c.ring(x, y, 19, BLACK, 5, 8)
    c.ring(x, y, 18, 6, 3, 7)
    c.ring(x, y, 18, 4, 1, 7)
    c.line(x - 15, y, x + 15, y, 7, 2)
    c.disc(x, y, 3, BLACK, 2)
    c.disc(x, y, 2, 13, 1)
    for t in range(6):
        a = math.tau * t / 6 + 0.3
        cx, cy = int(x + math.cos(a) * 17), int(y + math.sin(a) * 7)
        c.rect(cx - 1, cy - 5, 3, 5, 9)
        c.rect(cx, cy - 8, 1, 3, 30)
        c.dot(cx, cy - 7, 31)


def front(look):
    c = Canvas(W, H, CLEAR, "front")
    if look.greenery:
        for x0, x1, y, seed in ((62, 372, 152, 1), (396, 572, 158, 2), (572, 752, 190, 4), (16, 536, 372, 3)):
            garland(c, x0, x1, y, 9, seed)
    for (x, y), lit in zip(((306, 176), (486, 200)), look.chandeliers):
        (cold_chandelier, chandelier, gilded_chandelier)[lit](c, x, y)
    # The lintel over the door and the beam along the near wall.
    c.beam(412, H - 7, 72, 7, (8, 7, 6))
    return c


def strings():
    """The lantern strings of levels 7 and 8, a picture of their own: the game shows it unshaded."""
    c = Canvas(W, H, CLEAR, "strings")
    for x0, y0, x1, y1, sag in ((16, 262, 306, 170, 16), (306, 170, 486, 194, 12), (486, 194, 754, 216, 16), (16, 330, 384, 262, 16),
            (384, 262, 754, 330, 16), (190, 100, 306, 170, 8), (486, 194, 574, 160, 7), (60, 440, 412, 424, 12)):
        lamp_string(c, x0, y0, x1, y1, sag)
    return c


def ivy(c):
    """Level 5: it has found its way in and nobody minds: up the posts, along the side walls."""
    rng = np.random.default_rng(12)
    for x, y0, y1 in ((92, 8, 42), (206, 8, 42), (356, 8, 42), (756, 8, 60), (9, 236, 330), (9, 60, 116), (W - 8, 196, 306), (W - 8, 60, 100)):
        for y in range(y0, y1):
            for _ in range(2):
                dx = int(rng.integers(-2, 9))
                c.dot(x + dx, y, (22, 22, 26, 26, 27)[int(rng.integers(0, 5))])
                c.dot(x + dx + 1, y, 22)
            if y % 13 == 4:
                c.rect(x + int(rng.integers(0, 6)), y, 2, 2, (9, 30)[y % 2])


def broken_boards(c):
    """Level 1: gaps in the floor somebody laid a plank over, and years of ash trodden in."""
    a = c.array()
    yy, xx = np.mgrid[0:H, 0:W]
    ash = (fbm(a.shape, 34, 91) > 0.55) & (bayer(a.shape) > 0.72) & (yy > WALL)
    a[ash & np.isin(a, (6, 7))] = 33
    a[ash & (a == 8)] = 15
    c.put(a)
    for x, y, w in ((128, 262, 40), (470, 330, 46), (330, 430, 34), (610, 296, 38), (246, 196, 30)):
        c.rect(x, y, w, 9, BLACK)
        c.rect(x, y, w, 1, 17)
        c.rect(x + 4, y + 2, w - 8, 5, 18)
        for k in range(2):          # splinters
            c.poly([(x + (0 if k == 0 else w), y + 2), (x + (6 if k == 0 else w - 6), y + 4), (x + (0 if k == 0 else w), y + 6)], 7)
        c.box(x + w // 3, y - 5, 8, 19, (8, 7, 6))
        c.dot(x + w // 3 + 3, y - 3, 13)
        c.dot(x + w // 3 + 3, y + 11, 13)


def hall(level):
    look = LOOKS[level]
    c = Canvas(W, H, 7, "tavern")
    a = c.array()
    boards(a, (0, WALL, W, H), FLOORS[look.floor], 11, 88, SEED, light=6 if look.floor in ("dirty", "swept") else 4 if look.floor == "honey" else 5)
    boards(a, (SIDE, WALL, 212, 150), (8, 7, 7, 6), 10, 60, 5, True, 6)     # behind and before the bar
    flags(a, (450, WALL, 572, 150), (33, 13, 13, 13, 12), 20, 14, 6, 11, 33)  # kitchen
    flags(a, (572, WALL, W - SIDE, 186), (33, 33, 13, 13), 28, 18, 14, 12, 15)  # hearth
    flags(a, (536, 338, W - SIDE, H - SIDE), (16, 15, 15, 33), 26, 17, 23, 13, 18)  # workshop
    c.put(a)
    if look.floor == "dirty":
        broken_boards(c)
    sill(c, [(SIDE, 150), (212, 150), (212, WALL)])
    sill(c, [(450, WALL), (450, 150), (572, 150)])
    sill(c, [(572, 150), (572, 186), (W - SIDE, 186)])
    sill(c, [(W - SIDE, 338), (536, 338), (536, H - SIDE)])
    if look.great_carpet:
        great_carpet(c, 384, 226, 168, 62, look.inlay == "gold")
    flame_inlay(c, 384, 226)
    if look.inlay == "dull":
        remap(c, (336, 190, 432, 262), {1: 5, 2: 6, 3: 7, 30: 6, 32: 33, 33: 15, 13: 33, 11: 13})
    elif look.inlay == "gold":
        remap(c, (336, 190, 432, 262), {3: 2, 2: 1, 1: 30, 30: 0, 6: 16, 7: 17, 13: 1, 33: 30, 32: 5, 11: 0})
    if look.rug == "ragged":
        rug(c, 168, 290, 278, 76, 7, 20, 12, holes=0.3)
    elif look.rug == "patched":
        rug(c, 168, 290, 278, 76, 7, 20, 12, holes=0.07)
        patches(c, ((196, 340, 22, 14), (300, 298, 16, 12), (398, 344, 20, 13)))
    elif look.rug == "red":
        rug(c, 168, 290, 278, 76)
    else:
        rug(c, 168, 290, 278, 76, 21, 1, 30)
        c.d.rectangle([169, 291, 444, 364], outline=30)
    if look.south_rug:
        rug(c, 72, 384, 228, 70, 22, 9, 30, 9)
    north_wall(c, {1: "damp"}.get(level, look.wall))
    kitchen_wall(c)
    side_walls(c)
    front_door(c)
    bar_corner(c, look.kegs)
    name_corner(c, level <= 1)
    kitchen_corner(c)
    hearth_corner(c, look.round_rug)
    work_corner(c)
    west_corner(c)
    stairs(c)
    if not look.stair_lit:
        remap(c, (SIDE, 112, 62, 226), DULL)
    light_and_shade(c, look)
    chimney(c)
    if look.greenery:
        ivy(c)
    if level == 1:
        remap(c, (572, 0, 646, 50), DULL)
    return c, front(look)


def main(levels):
    for level in levels:
        picture, over = hall(level)
        picture.rgba().convert("RGB").save(os.path.join(OUT, NAMES[level] + ".png"))
        over.save(os.path.join(OUT, NAMES[level].replace("hall", "hall_front") + ".png"))
        print("painted level", level)
    strings().save(os.path.join(OUT, "env_tavern_strings.png"))


if __name__ == "__main__":
    main([int(arg) for arg in sys.argv[1:]] or list(range(1, LEVELS + 1)))
