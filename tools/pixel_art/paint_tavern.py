#!/usr/bin/env python3
"""D2 (F): paints the main hall of The Last Hearth as one picture, like the rooms of the Mine.

assets/environments/tavern/env_tavern_hall.png (floor, tall north wall, everything built in) and
..._front.png (door lintel, chandeliers, beam ends close to the eye). Five corners: bar, Name Wall,
kitchen, hearth, workshop; the dining floor in the middle; the stairs to the rooms on the west wall.
Pictures only: collision stays in tavern_main_hall.tscn, and nothing painted looks solid where Maren
can walk. ART_BIBLE "Quán (D2)", ASSET-162.

Run from the repo root:  python3 tools/pixel_art/paint_tavern.py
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


def rug(c, x, y, w, h, base=21, line=3, gold=1, seed=3):
    """Woven rug: border, diamonds, fringe, the middle worn by feet."""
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

def north_wall(c):
    """Plaster between posts over a panelled foot."""
    a = c.array()
    face = ramp_pick(fbm((WALL, W), 20, SEED) * 0.7 + 0.1, (7, 6, 6, 5, 5), 0.6)
    a[0:WALL] = face
    c.put(a)
    # Plaster, darker toward the ceiling.
    for k in range(60):
        x = c.rng.randrange(W)
        c.line(x, c.rng.randrange(8, 20), x + c.rng.randrange(-6, 7), c.rng.randrange(20, 27), 6)
    c.plank_wall(0, 27, W, WALL - 28, (8, 7, 6), 8)
    c.rect(0, 26, W, 2, 5)
    c.rect(0, 28, W, 1, 18)
    c.rect(0, WALL - 3, W, 3, 7)
    c.rect(0, WALL - 3, W, 1, 5)
    c.rect(0, 0, W, 4, 8)
    c.rect(0, 4, W, 1, 5)
    c.rect(0, 5, W, 2, 18)
    for x in (92, 206, 356, 446, 566, 756):
        c.beam(x, 0, 8, WALL, (8, 6, 5))
        c.line(x - 9, 5, x, 14, 6, 2)
        c.line(x + 17, 5, x + 8, 14, 6, 2)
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

def bar_corner(c):
    """Kegs in a rack behind the counter, bottles, a slate with today's dish."""
    for k in range(3):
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


def name_corner(c):
    """In front of the Name Wall: a runner, candles that burn for people, small things left for them."""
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


def hearth_corner(c):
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

def light_and_shade(c):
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
    for x, y, r, gain in ((608, 118, 118, 1.5), (520, 112, 52, 0.5), (306, 222, 92, 1.0), (486, 250, 92, 1.0), (592, 402, 60, 0.9), (406, 70, 56, 0.8), (160, 96, 80, 0.6)):
        d = np.sqrt((xx - x) ** 2 + ((yy - y) * 1.35) ** 2) / r
        field += np.clip(1 - d, 0, 1) * gain * (yy >= WALL)
    c.shade_field(field)


# --- front ------------------------------------------------------------------------------------------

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


def front():
    c = Canvas(W, H, CLEAR, "front")
    chandelier(c, 306, 176)
    chandelier(c, 486, 200)
    # The lintel over the door and the beam along the near wall.
    c.beam(412, H - 7, 72, 7, (8, 7, 6))
    return c


def main():
    c = Canvas(W, H, 7, "tavern")
    a = c.array()
    boards(a, (0, WALL, W, H), (7, 7, 6, 6, 5), 11, 88, SEED)
    boards(a, (SIDE, WALL, 212, 150), (8, 7, 7, 6), 10, 60, 5, True, 6)     # behind and before the bar
    flags(a, (450, WALL, 572, 150), (33, 13, 13, 13, 12), 20, 14, 6, 11, 33)  # kitchen
    flags(a, (572, WALL, W - SIDE, 186), (33, 33, 13, 13), 28, 18, 14, 12, 15)  # hearth
    flags(a, (536, 338, W - SIDE, H - SIDE), (16, 15, 15, 33), 26, 17, 23, 13, 18)  # workshop
    c.put(a)
    sill(c, [(SIDE, 150), (212, 150), (212, WALL)])
    sill(c, [(450, WALL), (450, 150), (572, 150)])
    sill(c, [(572, 150), (572, 186), (W - SIDE, 186)])
    sill(c, [(W - SIDE, 338), (536, 338), (536, H - SIDE)])
    flame_inlay(c, 384, 226)
    rug(c, 168, 290, 278, 76)
    north_wall(c)
    kitchen_wall(c)
    side_walls(c)
    front_door(c)
    bar_corner(c)
    name_corner(c)
    kitchen_corner(c)
    hearth_corner(c)
    work_corner(c)
    west_corner(c)
    stairs(c)
    light_and_shade(c)
    chimney(c)
    c.rgba().convert("RGB").save(os.path.join(OUT, "env_tavern_hall.png"))
    front().save(os.path.join(OUT, "env_tavern_hall_front.png"))


if __name__ == "__main__":
    main()
