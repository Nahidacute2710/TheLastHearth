"""D2 (E): landmarks, streams, decor and standing things of the painted Ash Forest rooms.

Every function draws with palette indices on a Canvas; footprints are tiles * 16 px. A landmark stands
on y + h and may rise above its footprint."""
import math
import random

import numpy as np

from forest_canvas import WOODS, bush, leaf_clump, tree
from mine_canvas import BLACK, CLEAR, Canvas, bayer, fbm, ramp_pick

T = 16
OVERHANG = 44
STONE = (17, 15, 33)
PALE = (15, 33, 13)
WOOD = (8, 7, 6)
CHAR = (18, 8, 7)
AMBER = (3, 2, 1)


# --- small parts -------------------------------------------------------------------------------------

def _rng(c, salt=""):
    return random.Random("%s%s" % (c.rng.random(), salt))


def _flame(c, x, y, s=1.0):
    for r, i, dy in ((5, 3, 0), (4, 2, 0), (2.6, 1, 1), (1.4, 0, 2)):
        c.poly([(x - r * s, y - 1), (x - r * s * 0.7, y - r * s), (x, y - r * 2.3 * s + dy), (x + r * s * 0.7, y - r * s), (x + r * s, y - 1)], i)
        c.disc(x, y - r * s * 0.5, r * s, i, r * s * 0.6)


def _post(c, x, foot, lit=True, tall=34):
    """A road lamp: square post, iron arm, glass."""
    c.disc(x, foot, 6, BLACK, 2)
    c.beam(x - 2, foot - tall, 4, tall, WOOD, False)
    c.rect(x - 1, foot - tall - 3, 10, 2, 16)
    c.rect(x + 8, foot - tall - 1, 1, 4, 16)
    c.rect(x + 4, foot - tall + 2, 9, 11, BLACK)
    c.rect(x + 5, foot - tall + 3, 7, 9, 1 if lit else 16)
    if lit:
        c.rect(x + 7, foot - tall + 5, 3, 5, 31)
    c.rect(x + 4, foot - tall + 2, 9, 1, 13)
    c.rect(x + 8, foot - tall + 2, 1, 11, 6 if lit else 17)


def _stone(c, x, foot, w, tall, ramp=STONE, rng=None, cap=0.6):
    """Standing stone, a little crooked, lit on the left."""
    rng = rng or c.rng
    lean = rng.randint(-2, 2)
    pts = [(x, foot), (x + 1, foot - tall * 0.7), (x + w * 0.3 + lean, foot - tall), (x + w * cap + lean, foot - tall * 0.96), (x + w - 1, foot - tall * 0.62), (x + w, foot)]
    c.poly([(px + (1 if px > x + w / 2 else -1), py - 1 if py < foot else py + 1) for px, py in pts], BLACK)
    c.poly(pts, ramp[1])
    c.poly([pts[0], pts[1], pts[2], (x + w * 0.35 + lean, foot - tall * 0.9), (x + w * 0.3, foot)], ramp[2])
    c.poly([(x + w * 0.72, foot), (x + w * 0.7 + lean, foot - tall * 0.9), pts[4], pts[5]], ramp[0])
    for _ in range(int(w * tall / 120)):
        c.rect(int(x + 2 + rng.random() * (w - 5)), int(foot - rng.random() * tall * 0.8), rng.randint(2, 4), 1, ramp[0])


def _rock(c, x, y, w, h, ramp=STONE, seed=0):
    """Heap of big boulders filling a box, top uneven."""
    rng = random.Random("%s%s%s" % (x, y, seed))
    blocks = []
    for k in range(max(6, w * h // 420)):
        r = min(w, h * 1.4) * (0.16 + rng.random() * 0.14)
        bx = x + r + rng.random() * max(w - 2 * r, 1)
        arch = 1 - abs(bx - x - w / 2) / (w / 2)
        by = y + h - r * 0.6 - rng.random() * max((h - r) * (0.35 + 0.65 * arch), 1)
        blocks.append((by, bx, r))
    for by, bx, r in sorted(blocks):
        pts = [(bx + math.cos(a) * r * (0.9 + rng.random() * 0.25), by + math.sin(a) * r * 0.8 * (0.9 + rng.random() * 0.25)) for a in [math.tau * i / 7 for i in range(7)]]
        c.d.polygon(pts, fill=ramp[1], outline=BLACK)
        c.d.polygon([(bx + (px - bx) * 0.75 - r * 0.12, by + (py - by) * 0.66 - r * 0.2) for px, py in pts], fill=ramp[2])
        c.d.polygon([(bx + (px - bx) * 0.8 + r * 0.1, by + abs(py - by) * 0.75 + r * 0.05) for px, py in pts], fill=ramp[0])
        c.line(bx - r * 0.3, by - r * 0.35, bx + r * 0.1, by + r * 0.1, ramp[0], 1)


def _root(c, points, w0, w1, ramp=(18, 8, 7, 6)):
    """A thick root along points, tapering."""
    n = 26
    path = []
    for i in range(n + 1):
        t = i / n * (len(points) - 1)
        k = min(int(t), len(points) - 2)
        u = t - k
        u = u * u * (3 - 2 * u)
        path.append((points[k][0] + (points[k + 1][0] - points[k][0]) * u, points[k][1] + (points[k + 1][1] - points[k][1]) * u, w0 + (w1 - w0) * i / n))
    for grow, i, dx, dy in ((1.5, BLACK, 0, 0), (0, ramp[1], 0, 0), (-0.35, ramp[2], -0.18, -0.18), (-0.78, ramp[3], -0.3, -0.36)):
        for px, py, pw in path:
            r = pw * (1 + min(grow, 0)) + max(grow, 0)
            c.disc(px + dx * pw, py + dy * pw, max(r, 0.6), i)


def _amber(c, x, y, w, h, shape="block"):
    """Lump of amber with a glowing middle."""
    pts = [(x, y + h), (x + w * 0.06, y + h * 0.4), (x + w * 0.3, y + 2), (x + w * 0.68, y), (x + w * 0.95, y + h * 0.35), (x + w, y + h)]
    c.d.polygon([(px, py) for px, py in pts], fill=6, outline=BLACK)
    a = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    d = np.hypot((xx - x - w * 0.45) / (w * 0.5), (yy - y - h * 0.62) / (h * 0.62))
    inside = a == 6
    inside &= (xx >= x) & (xx <= x + w) & (yy >= y) & (yy <= y + h)
    a[inside] = ramp_pick(1.05 - d + (bayer(a.shape) - 0.5) * 0.2, (21, 3, 2, 2, 1, 1), 0.7)[inside]
    c.put(a)
    c.line(x + w * 0.3, y + 2, x + w * 0.24, y + h * 0.5, 0, 1)
    c.line(x + w * 0.3, y + 2, x + w * 0.66, y + 1, 30, 1)
    c.line(x + w * 0.68, y + 1, x + w * 0.62, y + h * 0.7, 3, 1)


def _banner(c, x, y, tall=26):
    """House Vael: a flame inside a circle on wine cloth."""
    c.beam(x, y - tall - 6, 3, tall + 20, CHAR, False)
    c.poly([(x + 3, y - tall - 4), (x + 21, y - tall - 2), (x + 20, y - 5), (x + 12, y - 9), (x + 4, y - 3)], BLACK)
    c.poly([(x + 4, y - tall - 3), (x + 20, y - tall - 1), (x + 19, y - 7), (x + 12, y - 11), (x + 5, y - 5)], 21)
    c.ring(x + 12, y - tall + 9, 6, 1, 1)
    c.poly([(x + 9, y - tall + 12), (x + 12, y - tall + 4), (x + 15, y - tall + 12)], 2)


def _barrel(c, x, y, w=12, h=16):
    c.rect(x - 1, y - 1, w + 2, h + 2, BLACK)
    c.rect(x, y, w, h, 7)
    c.rect(x + 1, y, 3, h, 6)
    c.rect(x + w - 3, y, 3, h, 8)
    for by in (y + 3, y + h - 5):
        c.rect(x, by, w, 2, 15)
        c.rect(x + 1, by, 3, 1, 13)
    c.d.ellipse([x, y - 3, x + w - 1, y + 3], fill=18, outline=6)
    c.poly([(x + w / 2 - 2, y + 10), (x + w / 2, y + 5), (x + w / 2 + 2, y + 10)], 2)


def _roof(c, x, y, w, h, ramp=(18, 8, 7), snow=None):
    """Sloping shingle roof seen from the front."""
    c.poly([(x - 7, y + h), (x + 6, y), (x + w - 6, y), (x + w + 7, y + h)], BLACK)
    c.poly([(x - 5, y + h - 1), (x + 7, y + 1), (x + w - 7, y + 1), (x + w + 5, y + h - 1)], ramp[1])
    for k, yy in enumerate(range(y + 2, y + h - 1, 5)):
        t = (yy - y) / h
        x0, x1 = x + 6 - 13 * t, x + w - 6 + 13 * t
        c.line(x0, yy + 3, x1, yy + 3, ramp[0], 1)
        c.line(x0, yy, x1, yy, ramp[2], 1)
        for q in range(int(x0) + (k % 2) * 5, int(x1), 10):
            c.rect(q, yy, 1, 4, ramp[0])
    if snow is not None:
        for q in range(x, x + w, 7):
            c.rect(q, y + 1 + (q * 7) % 3, 6, 2, snow)


def _ladder(c, x, y, tall):
    c.rect(x, y, 2, tall, 6)
    c.rect(x + 9, y, 2, tall, 7)
    for k in range(y + 3, y + tall - 2, 5):
        c.rect(x, k, 11, 2, 5)


def _glowcap(c, x, y, r=4):
    c.rect(int(x) - 1, int(y - r), 2, int(r) + 1, 4)
    c.d.pieslice([x - r, y - r * 2, x + r, y], 180, 360, fill=27, outline=22)
    c.rect(int(x - r * 0.4), int(y - r * 1.7), 2, 1, 31)


def _fern(c, x, foot, r, ramp=(16, 22, 26)):
    for k in range(9):
        a = -math.pi + math.pi * (k + 0.5) / 9
        px, py = x, foot
        for i in range(int(r)):
            t = i / r
            nx, ny = x + math.cos(a) * i * 1.1, foot + math.sin(a) * i * (1.1 - 0.75 * t)
            c.line(px, py, nx, ny, ramp[1], 1)
            if i % 2 == 0:
                leaf = (1 - t) * 4 + 1
                c.line(nx, ny, nx + leaf * 0.5, ny + leaf, ramp[0], 1)
                c.line(nx, ny, nx - leaf * 0.6, ny - leaf * 0.5, ramp[2], 1)
            px, py = nx, ny


def _antler(c, x, y, size, side=1, ramp=(15, 13, 9)):
    pts = [(x, y), (x + side * size * 0.25, y - size * 0.4), (x + side * size * 0.2, y - size * 0.9)]
    for a, b in zip(pts, pts[1:]):
        c.line(*a, *b, BLACK, 4)
        c.line(*a, *b, ramp[1], 2)
        c.line(a[0] - 1, a[1], b[0] - 1, b[1], ramp[2], 1)
    for t, reach in ((0.3, 0.35), (0.55, 0.42), (0.8, 0.3)):
        bx, by = x + side * size * 0.24, y - size * t
        c.line(bx, by, bx + side * size * reach, by - size * 0.28, BLACK, 3)
        c.line(bx, by, bx + side * size * reach, by - size * 0.28, ramp[1], 1)


def _deer(c, x, foot, s=1.0, ramp=(15, 33, 12)):
    """A deer that died standing: only ash now."""
    def b(px, py, r, ry=None):
        c.disc(x + px * s, foot - py * s, r * s, ramp[1], (ry or r) * s)
    for lx in (-9, -5, 6, 10):
        c.line(x + lx * s, foot, x + (lx * 0.9) * s, foot - 14 * s, BLACK, 4)
        c.line(x + lx * s, foot, x + (lx * 0.9) * s, foot - 14 * s, ramp[0], 2)
    c.disc(x, foot - 18 * s, 14 * s, BLACK, 8 * s)
    b(0, 18, 13, 7)
    c.disc(x - 2, foot - 21 * s, 9 * s, ramp[2], 3 * s)
    c.line(x + 10 * s, foot - 20 * s, x + 16 * s, foot - 33 * s, BLACK, int(8 * s))
    c.line(x + 10 * s, foot - 20 * s, x + 16 * s, foot - 33 * s, ramp[1], int(6 * s))
    c.disc(x + 19 * s, foot - 35 * s, 6 * s, BLACK, 4 * s)
    c.disc(x + 19 * s, foot - 35 * s, 5 * s, ramp[2], 3 * s)
    for side in (-1, 1):
        _antler(c, x + 15 * s, foot - 38 * s, 16 * s, side, ramp)


def _figure(c, x, foot, ramp=STONE, tall=30, lantern=False):
    """Cut in stone: somebody in a long coat."""
    c.poly([(x - 7, foot), (x - 5, foot - tall * 0.7), (x + 5, foot - tall * 0.7), (x + 7, foot)], ramp[2])
    c.poly([(x + 1, foot), (x + 1, foot - tall * 0.7), (x + 5, foot - tall * 0.7), (x + 7, foot)], ramp[1])
    c.disc(x, foot - tall * 0.8, 4, ramp[2])
    if lantern:
        c.line(x + 4, foot - tall * 0.6, x + 12, foot - tall * 0.66, ramp[2], 2)
        c.rect(int(x + 11), int(foot - tall * 0.64), 5, 7, 1)
        c.rect(int(x + 12), int(foot - tall * 0.6), 3, 4, 31)


def _wheel(c, x, y, r, broken=False):
    c.ring(x, y, r + 1, BLACK, 4)
    c.ring(x, y, r, 6, 2)
    for k in range(4 if broken else 6):
        a = math.tau * k / 6 + 0.3
        c.line(x, y, x + math.cos(a) * r, y + math.sin(a) * r, 7, 2)
    c.disc(x, y, 2, 13)


# --- floor, streams, decor -----------------------------------------------------------------------------

def pits(c, room, number, rects):
    """Streams of sap, the ravine, the ponds: soft-edged, with banks; then the bridges over them."""
    kind = room["land"][0]
    if not rects:
        return
    ramp = {"ravine": (18, 18, 18, 17), "sap_stream": (18, 21, 3, 3, 2), "sap_pond": (18, 21, 3, 3, 2), "moon_pool": (17, 16, 23, 23, 35), "silver_brook": (17, 16, 23, 35, 28)}[kind]
    a = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    wobble = (fbm((c.h, c.w), 16, 77 + number) - 0.5) * 12
    for (x, y, w, h) in rects:
        x0, y0, x1, y1 = x * T, y * T, (x + w) * T, (y + h) * T
        d = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy)).astype(np.float32)
        if kind in ("sap_pond", "moon_pool"):
            d = (1 - np.hypot((xx - (x0 + x1) / 2) / (w * 8.0), (yy - (y0 + y1) / 2) / (h * 8.0)) ** 2.4) * 22 + 1
        d = d + np.minimum(wobble, 3)
        inside = d > 0
        a[(d > -5) & ~inside] = {"ravine": 15, "sap_stream": 8, "sap_pond": 8}.get(kind, 16)
        a[(d > -2) & ~inside] = {"ravine": 13, "sap_stream": 6, "sap_pond": 6}.get(kind, 33)
        flow = fbm((c.h, c.w), 26, 5 + number)
        if kind == "ravine":
            value = np.clip(1 - d / 26.0, 0, 1) * 0.9
            a[inside] = ramp_pick(value, (18, 18, 17, 16, 15), 0.7)[inside]
        else:
            wave = 0.5 + 0.5 * np.sin((yy if w < h else xx) * 0.16 + flow * 14 + xx * 0.05)
            value = 0.12 + np.clip(d / 34.0, 0, 0.45) + wave * 0.32 * flow * 1.6
            a[inside] = ramp_pick(value, ramp, 0.6)[inside]
            shine = inside & (wave > 0.93) & (flow > 0.5) & (d > 5)
            a[shine] = 1 if kind.startswith("sap") else 29
            a[inside & (d < 2.4)] = 18
    c.put(a)
    if kind == "moon_pool":
        x, y, w, h = [v * T for v in rects[0]]
        cx, cy = x + w * 0.5, y + h * 0.52
        c.disc(cx, cy, 13, 28, 8)
        c.disc(cx, cy, 11, 29, 6.6)
        for k in range(5):
            c.rect(int(cx - 15 + k * 3), int(cy - 5 + k * 3), 22 - k * 3, 1, 35)
    for (x, y, w, h) in room.get("bridges", []):
        _bridge(c, x * T, y * T, w * T, h * T, number)
    if kind == "ravine":
        for k in range(8):
            rx = rects[0][0] * T + 6 + (k * 37) % (rects[0][2] * T - 12)
            c.line(rx, rects[0][1] * T + 4, rx + (k % 3 - 1) * 5, rects[0][1] * T + 16 + (k * 13) % 26, 8, 2)


def _bridge(c, x, y, w, h, number):
    ramp = {2: (8, 7, 6, 5), 3: (8, 7, 6, 4), 4: (17, 8, 7, 5)}.get(number, (8, 7, 6, 5))
    x0, x1 = x - 9, x + w + 9
    c.rect(x0, y + 3, x1 - x0, h - 2, BLACK)
    for k, px in enumerate(range(x0, x1, 7)):
        dy = (k * 5) % 3 - 1
        c.rect(px, y + 6 + dy, 6, h - 12, ramp[1 + (k * 7) % 2])
        c.rect(px, y + 6 + dy, 1, h - 12, ramp[3])
        c.rect(px + 5, y + 6 + dy, 1, h - 12, ramp[0])
        c.rect(px + 2, y + 9 + dy, 1, 1, BLACK)
        c.rect(px + 2, y + h - 10 + dy, 1, 1, BLACK)
    for ry in (y + 1, y + h - 6):
        c.rect(x0 - 2, ry - 1, x1 - x0 + 4, 6, BLACK)
        c.rect(x0 - 2, ry, x1 - x0 + 4, 4, ramp[2])
        c.rect(x0 - 2, ry, x1 - x0 + 4, 1, ramp[3])
        for px in (x0, x1 - 5):
            c.beam(px, ry - 15, 5, 20, ramp[:3], False)
        c.line(x0 + 3, ry - 11, (x0 + x1) // 2, ry - 5, ramp[3], 1)
        c.line((x0 + x1) // 2, ry - 5, x1 - 3, ry - 11, ramp[3], 1)


def floor_decor(c, room, number):
    rng = random.Random("floor" + room["name"])
    for item in room["decor"]:
        kind, x, y = item[0], item[1] * T + 8, item[2] * T + 12
        if kind == "embers":
            for _ in range(26):
                a, d = rng.random() * math.tau, rng.random() ** 0.7
                px, py = int(x + math.cos(a) * 22 * d), int(y + math.sin(a) * 11 * d)
                c.rect(px, py, rng.randint(1, 3), 1, 18)
                if rng.random() < 0.55:
                    c.dot(px, py, rng.choice((3, 2, 2, 1)))
        elif kind == "bones":
            for k in range(5):
                a = rng.random() * math.tau
                px, py = x + rng.randint(-14, 14), y + rng.randint(-7, 7)
                c.line(px, py, px + math.cos(a) * 9, py + math.sin(a) * 5, BLACK, 3)
                c.line(px, py, px + math.cos(a) * 9, py + math.sin(a) * 5, 10, 1)
            c.disc(x, y, 4, 9, 3)
            c.rect(x + 1, y - 1, 2, 2, BLACK)
        elif kind == "letters":
            for _ in range(9):
                px, py = x + rng.randint(-22, 22), y + rng.randint(-9, 9)
                c.rect(px, py, 6, 4, 18)
                c.rect(px, py - 1, 6, 4, rng.choice((9, 10, 19)))
                c.dot(px + 3, py, 25)
        elif kind == "oil":
            for r, i in ((1.0, 18), (0.86, 17)):
                c.disc(x, y, 19 * r, i, 7 * r)
            c.line(x - 10, y - 2, x + 2, y - 3, 23, 1)
            c.line(x - 4, y + 2, x + 8, y + 1, 21, 1)
        elif kind == "glass":
            for _ in range(14):
                c.dot(x + rng.randint(-20, 20), y + rng.randint(-8, 8), rng.choice((28, 29, 1)))
        elif kind == "shoes":
            for dx in (0, 6):
                c.rect(x + dx, y, 4, 6, BLACK)
                c.rect(x + dx, y, 3, 5, 21)
                c.rect(x + dx, y, 3, 1, 25)
        elif kind == "motes":
            for _ in range(16):
                a, d = rng.random() * math.tau, rng.random()
                c.dot(int(x + math.cos(a) * 40 * d), int(y + math.sin(a) * 24 * d), rng.choice((28, 29, 35)))
        elif kind == "candles":
            for dx, tall in ((-4, 5), (0, 8), (4, 4)):
                c.rect(x + dx, y - tall, 2, tall, 9)
                c.rect(x + dx, y - tall - 2, 2, 2, 1)
                c.dot(x + dx, y - tall - 3, 31)


def wall_decor(c, room, number):
    rng = random.Random("decor" + room["name"])
    for item in room["decor"]:
        kind, x, y = item[0], item[1] * T + 8, item[2] * T + 12
        if kind == "post":
            _post(c, x, y, lit=(item[1] + item[2]) % 3 != 0)
        elif kind == "sign":
            c.beam(x - 2, y - 26, 4, 26, CHAR, False)
            c.poly([(x - 16, y - 26), (x + 10, y - 27), (x + 17, y - 21), (x + 10, y - 15), (x - 16, y - 16)], BLACK)
            c.poly([(x - 15, y - 25), (x + 10, y - 26), (x + 15, y - 21), (x + 10, y - 16), (x - 15, y - 17)], 6)
            c.line(x - 11, y - 22, x + 2, y - 22, 8, 1)
            c.line(x - 11, y - 19, x - 2, y - 19, 8, 1)
            c.poly([(x + 6, y - 27), (x + 17, y - 21), (x + 10, y - 14), (x + 4, y - 19)], 18)
            c.dot(x + 6, y - 20, 2)
        elif kind == "axe":
            c.line(x - 8, y, x + 5, y - 15, 8, 3)
            c.line(x - 8, y, x + 5, y - 15, 5, 1)
            c.poly([(x + 2, y - 18), (x + 10, y - 14), (x + 5, y - 7)], 13)
        elif kind == "shovel":
            c.line(x, y, x + 6, y - 24, 6, 2)
            c.poly([(x - 4, y - 1), (x + 3, y), (x + 1, y + 7), (x - 3, y + 5)], 13)
        elif kind == "banner":
            _banner(c, x, y)
        elif kind == "ladder":
            _ladder(c, x, y - 40, 40)
        elif kind == "reeds":
            for k in range(11):
                px = x + rng.randint(-13, 13)
                tall = rng.randint(10, 24)
                lean = rng.randint(-4, 4)
                c.line(px, y, px + lean, y - tall, 22 if k % 2 else 16, 1)
                if k % 3 == 0:
                    c.rect(px + lean - 1, y - tall - 4, 2, 6, 7)
        elif kind == "glow_caps":
            for k in range(6):
                _glowcap(c, x + rng.randint(-16, 16), y + rng.randint(-5, 5), rng.randint(2, 5))
        elif kind == "drip":
            for k in range(4):
                px, tall = x + k * 7 - 10, rng.randint(10, 30)
                c.rect(px, y - 34, 2, tall, 2)
                c.rect(px, y - 34, 1, tall, 1)
                c.disc(px + 1, y - 34 + tall, 2, 1)
        elif kind == "moon_ferns":
            _fern(c, x, y, 15, (16, 14, 35))
            _fern(c, x + 13, y + 3, 10, (16, 23, 28))


def doors(c, number, found):
    """A trail out of the clearing: two leaning trees, a lamp on one of them, the dark behind."""
    rng = random.Random("doors%d%d" % (number, len(found)))
    for side, at, _kind in found:
        mid = at * T
        if side in ("W", "E"):
            x = 9 if side == "W" else c.w - 9
            tree(c, x, mid - 35, 54, 11, number, rng)
            bush(c, x, mid + 46, 9, number, rng)
            lx = x + (9 if side == "W" else -19)
            c.rect(lx + 4, mid - 66, 1, 8, 8)
            _hang(c, lx, mid - 60)
        elif side == "N":
            for s in (-1, 1):
                tree(c, mid + s * 44, 50 + s * 3, 58, 11, number, rng)
                _hang(c, mid + s * 36 - 5, 16)
        else:
            for s in (-1, 1):
                bush(c, mid + s * 43, c.h - 6, 11, number, rng)
        field = np.zeros((c.h, c.w), dtype=np.float32)
        for k in range(26):
            fade = -2.3 * (1 - k / 26)
            if side in ("W", "E"):
                field[mid - 32:mid + 32, k if side == "W" else c.w - 1 - k] = fade
            else:
                field[k if side == "N" else c.h - 1 - k, mid - 32:mid + 32] = fade
        c.shade_field(field)


def _hang(c, x, y):
    c.rect(x, y, 9, 11, BLACK)
    c.rect(x + 1, y + 1, 7, 9, 2)
    c.rect(x + 2, y + 2, 5, 7, 1)
    c.rect(x + 3, y + 4, 3, 4, 31)
    c.rect(x, y, 9, 1, 6)


def foreground(room, number, w, h, keep, wall):
    """Leaves and branches close to the eye: over the thicket at the rim, never over the clearing."""
    c = Canvas(w, h, CLEAR, room["name"])
    rng = random.Random("front" + room["name"])
    ramp = {1: (18, 18, 8), 2: (18, 18, 16), 3: (18, 16, 22), 4: (18, 17, 16)}[number]
    gaps = [(at, side) for at, side in keep]
    for side in ("N", "S"):
        y = 0 if side == "N" else h
        x = -10
        while x < w + 20:
            r = rng.randint(16, 30)
            if not any(s == side and abs(x - at) < 62 for at, s in gaps):
                yy = y + (-r * 0.45 if side == "N" else r * 0.45)
                probe = min(max(int(y + (r * 0.4 if side == "N" else -r * 0.6)), 0), h - 1)
                if wall[probe, min(max(int(x), 0), w - 1)]:
                    if number >= 3:
                        leaf_clump(c, x, yy, r, ramp, rng)
                    else:
                        for k in range(9):
                            a = (math.pi * (0.1 + 0.8 * rng.random())) * (1 if side == "N" else -1)
                            c.line(x, y, x + math.cos(a) * r * 1.2, y + math.sin(a) * r, 18, 2)
            x += rng.randint(20, 36)
    # The big dark trunk of the nearest tree in one corner.
    x = 0 if rng.random() < 0.5 else w
    if not any(s == ("W" if x == 0 else "E") for _at, s in gaps):
        c.poly([(x - 16, h), (x - 12, 0), (x + 12, 0), (x + 17, h)], 18)
        edge = x + 12 if x == 0 else x - 13
        if number < 3:
            c.line(edge, 0, edge + (4 if x == 0 else -4), h, ramp[2], 1)
    return c


# --- landmarks -------------------------------------------------------------------------------------------

def landmark(c, desc, number):
    kind, x, y, w, h = desc
    x, y, w, h = x * T, y * T, w * T, h * T
    c.shadow(x - 8, y + h - 10, w + 16, 22, -2)
    globals()[kind](c, x, y, w, h, number)


def _dead_giant(c, x, foot, tall, wide, n, split=True):
    rng = random.Random("giant%d%d" % (x, tall))
    tree(c, x, foot, tall, wide, n, rng, crown=n > 2)
    if split:
        c.poly([(x - 3, foot - 4), (x - 5, foot - tall * 0.3), (x + 1, foot - tall * 0.55), (x + 6, foot - tall * 0.25), (x + 5, foot - 3)], BLACK)


def forest_gate(c, x, y, w, h, n):
    f = y + h
    for px, burnt in ((x + 8, False), (x + w - 18, True)):
        c.beam(px, f - 74, 11, 74, CHAR if burnt else WOOD)
        for k in range(5):
            c.rect(px + 2 + k % 3 * 2, f - 60 + k * 11, 2, 5, 3 if burnt else 8)
    c.beam(x - 4, f - 80, w + 4, 11, WOOD)
    c.poly([(x + w * 0.62, f - 82), (x + w + 4, f - 82), (x + w + 2, f - 68), (x + w * 0.72, f - 67), (x + w * 0.66, f - 72)], 18)
    for k in range(4):
        c.rect(int(x + w * 0.68 + k * 9), f - 76 + k % 2 * 3, 3, 1, 2)
    for s in (-1, 1):
        _antler(c, x + w * 0.36 + s * 5, f - 79, 26, s)
    c.disc(x + w * 0.36, f - 78, 6, 9, 5)
    c.rect(int(x + w * 0.36) - 4, f - 79, 2, 2, BLACK)
    c.rect(int(x + w * 0.36) + 2, f - 79, 2, 2, BLACK)
    for k in range(4):
        c.beam(x + 24 + k * 19, f - 26 + k % 2 * 3, 5, 26 - k % 2 * 3, WOOD, False)
    c.beam(x + 20, f - 19, w - 44, 4, WOOD, False)


def burnt_oak(c, x, y, w, h, n):
    _dead_giant(c, x + w // 2, y + h, 108, 34, 1)
    f = y + h
    c.glow(x + w // 2 + 1, f - 24, 11, 1, 2, 3)
    for k in range(9):
        c.rect(x + w // 2 - 14 + (k * 11) % 30, f - 40 - k * 6, 2, 4, 2 if k % 2 else 3)


def mail_wagon(c, x, y, w, h, n):
    f = y + h
    c.poly([(x + 6, f - 12), (x + 16, f - 50), (x + w - 14, f - 42), (x + w - 6, f - 8)], BLACK)
    c.poly([(x + 8, f - 13), (x + 17, f - 48), (x + w - 15, f - 41), (x + w - 8, f - 9)], 6)
    for k in range(5):
        c.line(x + 14 + k * 17, f - 46 + k * 2, x + 9 + k * 19, f - 12, 8, 1)
    c.poly([(x + 14, f - 52), (x + 40, f - 66), (x + w - 24, f - 58), (x + w - 12, f - 44)], BLACK)
    c.poly([(x + 17, f - 52), (x + 41, f - 64), (x + w - 26, f - 56), (x + w - 16, f - 45)], 10)
    c.line(x + 41, f - 64, x + 38, f - 49, 12, 1)
    _wheel(c, x + 22, f - 9, 12)
    _wheel(c, x + w - 16, f - 34, 12, True)
    c.rect(x + 50, f - 36, 18, 13, BLACK)
    c.rect(x + 51, f - 35, 16, 11, 9)
    c.line(x + 51, f - 35, x + 59, f - 29, 12, 1)
    c.line(x + 67, f - 35, x + 59, f - 29, 12, 1)
    c.disc(x + 59, f - 29, 2, 25)


def star_stone(c, x, y, w, h, n):
    f = y + h
    _stone(c, x + 24, f, 46, 58, PALE)
    cx, cy = x + 45, f - 34
    for k in range(4):
        a = k * math.pi / 4
        c.line(cx - math.cos(a) * 11, cy - math.sin(a) * 11, cx + math.cos(a) * 11, cy + math.sin(a) * 11, 1, 1)
    c.disc(cx, cy, 2, 31)
    for k in range(4):
        c.rect(x + 36 + k * 6, f - 16, 2, 3 + k * 2, 17)


def log_pile(c, x, y, w, h, n):
    f = y + h
    for row, count in enumerate((7, 6, 5, 3)):
        for k in range(count):
            px, py = x + 10 + row * 9 + k * 17, f - 8 - row * 13
            c.disc(px, py, 9, BLACK)
            c.disc(px, py, 8, 8)
            c.disc(px, py, 6, 5)
            c.disc(px, py, 4, 4)
            c.ring(px, py, 3, 6)
            c.dot(px, py, 8)
    for px in (x + 2, x + w - 8):
        c.beam(px, f - 46, 5, 46, CHAR, False)


def wolf_rock(c, x, y, w, h, n):
    f = y + h
    _rock(c, x, y - 18, w, h + 18, STONE)
    c.d.pieslice([x + w * 0.3, f - 44, x + w * 0.72, f + 30], 180, 360, fill=BLACK, outline=17)
    for dx in (-6, 6):
        c.rect(int(x + w * 0.5 + dx), f - 20, 3, 2, 34)


def ranger_cairn(c, x, y, w, h, n):
    f = y + h
    for k, (ww, tall) in enumerate(((60, 13), (50, 12), (40, 12), (29, 11), (20, 10))):
        yy = f - sum((13, 12, 12, 11, 10)[:k + 1])
        cx = x + w // 2 + (k * 5) % 7 - 3
        c.disc(cx, yy + tall / 2, ww / 2, BLACK, tall / 2 + 1)
        c.disc(cx, yy + tall / 2, ww / 2 - 1, 15, tall / 2)
        c.disc(cx - ww * 0.1, yy + tall / 2 - 2, ww / 2 * 0.72, 33, tall / 2 * 0.5)
    _hang(c, x + w // 2 - 5, f - 70)


def oil_cart(c, x, y, w, h, n):
    f = y + h
    for k in range(5):
        _barrel(c, x + 16 + k * 20, f - 48 - (k % 2) * 2, 16, 24)
    c.beam(x + 6, f - 24, w - 12, 10, WOOD)
    _wheel(c, x + 26, f - 8, 13)
    _wheel(c, x + w - 26, f - 8, 13)
    c.beam(x - 10, f - 19, 20, 4, WOOD, False)
    _banner(c, x + w - 14, f - 20, 34)


def stag_bones(c, x, y, w, h, n):
    f = y + h
    c.heap(x + 4, f - 22, w - 8, 22, (15, 33, 12), 6)
    _deer(c, x + w * 0.42, f - 10, 1.9)


def howl_rock(c, x, y, w, h, n):
    """A tongue of rock leaning out over the clearing, claw marks down its face."""
    f = y + h
    _rock(c, x, f - 40, w, 40, STONE, 2)
    pts = [(x + 34, f - 8), (x + 26, f - 46), (x + 62, f - 78), (x + w - 24, f - 96), (x + w + 4, f - 88), (x + w - 34, f - 62), (x + w - 48, f - 10)]
    c.d.polygon(pts, fill=15, outline=BLACK)
    c.poly([(x + 28, f - 46), (x + 63, f - 76), (x + w - 24, f - 94), (x + w + 2, f - 88), (x + 74, f - 60)], 33)
    c.line(x + 28, f - 47, x + 63, f - 77, 13, 2)
    c.line(x + 63, f - 77, x + w - 24, f - 95, 13, 2)
    c.poly([(x + 74, f - 58), (x + w - 34, f - 62), (x + w - 48, f - 10), (x + 82, f - 10)], 17)
    for k in range(3):
        c.line(x + 44 + k * 8, f - 48, x + 40 + k * 8, f - 24, 18, 2)


def watch_tower(c, x, y, w, h, n):
    f = y + h
    for px in (x + 8, x + w - 16):
        c.beam(px, f - 66, 8, 66, CHAR if px > x + 20 else WOOD)
    c.slanted(x + 12, f - 8, x + w - 12, f - 52, 4, WOOD)
    c.slanted(x + w - 12, f - 8, x + 12, f - 52, 4, CHAR)
    c.beam(x, f - 74, w, 9, WOOD)
    c.plank_wall(x + 5, f - 98, w - 30, 23, WOOD)
    c.rect(x + 14, f - 92, 12, 10, 1)
    c.rect(x + 19, f - 92, 1, 10, 8)
    _roof(c, x + 4, f - 116, w - 26, 18)
    c.poly([(x + w - 28, f - 100), (x + w - 18, f - 86), (x + w - 24, f - 74), (x + w - 28, f - 76)], 18)
    for k in range(5):
        c.dot(x + w - 25 + k % 3, f - 92 + k * 4, 2)
    _ladder(c, x + 24, f - 66, 66)


def root_steps(c, x, y, w, h, n):
    """The way down: roots as steps into a lit hollow. The stairs prop stands in front."""
    f = y + h
    light = {1: (3, 2, 1), 2: (3, 2, 1), 3: (23, 35, 28)}[n]
    c.disc(x + w / 2, y + h * 0.42, w * 0.46, BLACK, h * 0.5)
    c.disc(x + w / 2, y + h * 0.46, w * 0.4, light[0], h * 0.4)
    c.disc(x + w / 2, y + h * 0.5, w * 0.28, light[1], h * 0.28)
    ramp = (18, 8, 7, 6) if n != 3 else (18, 17, 16, 33)
    for k in range(4):
        yy = y + h * (0.3 + k * 0.17)
        _root(c, [(x + w * (0.24 - k * 0.04), yy + 3), (x + w * 0.5, yy - 3), (x + w * (0.76 + k * 0.04), yy + 3)], 4 + k, 4 + k, ramp)
    _root(c, [(x + w * 0.04, f - 2), (x + w * 0.02, y + h * 0.3), (x + w * 0.35, y - 18), (x + w * 0.6, y - 22)], 10, 6, ramp)
    _root(c, [(x + w * 0.96, f - 2), (x + w * 0.98, y + h * 0.3), (x + w * 0.65, y - 14), (x + w * 0.36, y - 16)], 10, 5, ramp)


def burnt_house(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x + 10, f - 54, w - 20, 54, CHAR, 8)
    for px, tall in ((x + 6, 78), (x + 62, 66), (x + 126, 88), (x + w - 16, 58)):
        c.beam(px, f - tall, 8, tall, CHAR)
    c.slanted(x + 8, f - 76, x + 130, f - 94, 6, CHAR)
    c.slanted(x + 130, f - 88, x + w - 10, f - 56, 6, CHAR)
    c.rect(x + 86, f - 38, 24, 38, BLACK)
    c.rect(x + 88, f - 36, 20, 36, 21)
    c.rect(x + 90, f - 30, 16, 30, 3)
    for px in (x + 26, x + 146):
        c.rect(px, f - 42, 26, 20, BLACK)
        c.rect(px + 2, f - 40, 22, 16, 21)
        c.rect(px + 4, f - 32, 18, 8, 3)
        c.rect(px + 12, f - 42, 2, 20, 18)
    c.rect(x + 84, f - 3, 28, 5, 13)
    for k in range(12):
        c.rect(x + 14 + (k * 47) % (w - 30), f - 12 - (k * 17) % 40, 2, 2, 2 if k % 3 else 1)


def vael_tent(c, x, y, w, h, n):
    f = y + h
    c.poly([(x + 2, f), (x + w * 0.42, f - 74), (x + w * 0.6, f - 74), (x + w - 2, f)], BLACK)
    c.poly([(x + 5, f - 1), (x + w * 0.43, f - 71), (x + w * 0.5, f - 71), (x + w * 0.44, f - 1)], 21)
    c.poly([(x + w * 0.5, f - 71), (x + w * 0.59, f - 71), (x + w - 5, f - 1), (x + w * 0.62, f - 1)], 17)
    for k in range(3):
        c.line(x + w * 0.45, f - 68, x + 18 + k * 18, f - 2, 18, 1)
    c.poly([(x + w * 0.44, f), (x + w * 0.5, f - 56), (x + w * 0.62, f)], BLACK)
    c.poly([(x + w * 0.48, f), (x + w * 0.51, f - 36), (x + w * 0.58, f)], 2)
    c.ring(x + w * 0.27, f - 24, 10, 1, 2)
    c.poly([(x + w * 0.27 - 5, f - 18), (x + w * 0.27, f - 32), (x + w * 0.27 + 5, f - 18)], 2)


def fallen_giant(c, x, y, w, h, n):
    f = y + h
    _root(c, [(x + 4, f - 10), (x + w * 0.5, f - 18), (x + w - 6, f - 12)], 15, 10)
    for k in range(7):
        a = math.pi * (0.6 + 0.13 * k)
        c.line(x + 8, f - 12, x + 8 + math.cos(a) * 26, f - 12 - math.sin(a) * 26, 8, 3)
    c.disc(x + w - 4, f - 12, 10, BLACK)
    c.disc(x + w - 4, f - 12, 8, 5)
    c.ring(x + w - 4, f - 12, 5, 7)


def road_gate(c, x, y, w, h, n):
    f = y + h
    for px in (x + 4, x + w - 32):
        c.metal(px, f - 74, 26, 74, STONE, False)
        for k in range(5):
            c.rect(px, f - 62 + k * 13, 26, 1, 17)
            c.rect(px + (6 if k % 2 else 15), f - 62 + k * 13, 1, 13, 17)
        c.metal(px - 4, f - 82, 34, 8, PALE, False)
        c.rect(px - 3, f - 84, 32, 2, 10)
        _hang(c, px + 8, f - 96)
        _flame(c, px + 13, f - 87, 0.6)
    c.line(x + 30, f - 70, x + w - 32, f - 70, 16, 2)
    for k in range(4):
        _hang(c, x + 36 + k * 13, f - 68 + (6 if k in (1, 2) else 2))


def milestone(c, x, y, w, h, n):
    f = y + h
    _stone(c, x + 12, f, 34, 56, PALE, cap=0.7)
    c.rect(x + 27, f - 40, 3, 20, 17)
    c.rect(x + 24, f - 38, 3, 3, 17)
    c.rect(x + 14, f - 56, 26, 3, 10)


def ravine(c, x, y, w, h, n):
    pass


sap_stream = sap_pond = moon_pool = silver_brook = ravine


def lamp_tree(c, x, y, w, h, n):
    f = y + h
    x0 = x + 24
    _dead_giant(c, x0, f, 92, 22, 2, False)
    for k, (dx, dy) in enumerate(((-26, 60), (-14, 74), (22, 68), (32, 54), (6, 84), (-36, 48), (14, 46))):
        c.line(x0 + dx + 4, f - dy - 12, x0 + dx + 4, f - dy, 8, 1)
        _hang(c, x0 + dx, f - dy)


def road_works(c, x, y, w, h, n):
    f = y + h
    for row in range(4):
        for k in range(6 - row):
            c.metal(x + 4 + k * 17 + row * 8, f - 10 - row * 10, 15, 9, (15, 33, 13), False)
    c.beam(x + w - 26, f - 40, 4, 40, WOOD, False)
    c.beam(x + w - 40, f - 42, 34, 4, WOOD, False)
    _hang(c, x + w - 17, f - 37)
    c.poly([(x + 104, f - 4), (x + 98, f - 18), (x + 122, f - 18), (x + 118, f - 4)], 7)
    c.rect(x + 98, f - 19, 25, 3, 5)


def bell_post(c, x, y, w, h, n):
    f = y + h
    for px in (x + 8, x + w - 16):
        c.beam(px, f - 92, 9, 92, WOOD)
    c.beam(x + 2, f - 94, w - 6, 9, WOOD)
    _roof(c, x + 4, f - 112, w - 10, 17, (17, 16, 15), 12)
    cx = x + w // 2 - 1
    c.rect(cx - 1, f - 86, 2, 8, 16)
    c.poly([(cx - 9, f - 62), (cx - 7, f - 78), (cx + 7, f - 78), (cx + 10, f - 62)], BLACK)
    c.poly([(cx - 8, f - 63), (cx - 6, f - 77), (cx + 6, f - 77), (cx + 8, f - 63)], 6)
    c.rect(cx - 5, f - 76, 3, 12, 1)
    c.rect(cx - 9, f - 63, 19, 2, 4)
    c.rect(cx - 1, f - 61, 3, 4, 16)
    c.line(cx, f - 57, cx + 3, f - 22, 5, 1)


def toll_house(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 6, f - 56, 92, 56, STONE, False)
    for k in range(4):
        c.rect(x + 6, f - 44 + k * 13, 92, 1, 17)
        for q in range(4):
            c.rect(x + 16 + q * 24 + (k % 2) * 11, f - 44 + k * 13, 1, 13, 17)
    c.rect(x + 22, f - 38, 20, 38, BLACK)
    c.rect(x + 24, f - 36, 16, 36, 7)
    c.rect(x + 35, f - 18, 2, 3, 13)
    c.rect(x + 56, f - 40, 28, 18, BLACK)
    c.rect(x + 58, f - 38, 24, 14, 2)
    c.rect(x + 69, f - 38, 2, 14, 18)
    _roof(c, x + 4, f - 80, 96, 25, (17, 16, 15), 12)
    c.beam(x + 106, f - 34, 7, 34, WOOD)
    c.slanted(x + 109, f - 30, x + w + 6, f - 54, 5, (21, 25, 9))


def orchard(c, x, y, w, h, n):
    rng = random.Random("orchard")
    for k in range(4):
        px = x + 18 + k * 36
        tree(c, px, y + h - (k % 2) * 5, 46, 7, 2, rng)
        for _ in range(9):
            bx, by = px + rng.randint(-20, 20), y + h - 30 - rng.randint(0, 28)
            c.disc(bx, by, 2, 21)
            c.dot(bx, by - 1, 28)


def shelter(c, x, y, w, h, n):
    f = y + h
    for px in (x + 6, x + w // 2, x + w - 13):
        c.beam(px, f - 52, 7, 52, WOOD)
    _roof(c, x, f - 78, w, 28, (17, 16, 15), 12)
    c.beam(x + 16, f - 14, 54, 6, WOOD)
    c.beam(x + 20, f - 9, 4, 9, WOOD, False)
    c.beam(x + 62, f - 9, 4, 9, WOOD, False)
    c.disc(x + 98, f - 9, 8, 15, 6)
    c.rect(x + 104, f - 12, 6, 2, 15)
    _hang(c, x + 86, f - 50)


def lamp_column(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    if 18 * T <= cx <= 22 * T:
        cx = x + 18
    c.metal(cx - 18, f - 9, 36, 9, STONE, False)
    c.metal(cx - 12, f - 18, 24, 9, STONE, False)
    c.metal(cx - 5, f - 82, 10, 64, STONE, False)
    for s in (-1, 1):
        c.rect(cx - 22 if s < 0 else cx + 5, f - 76, 17, 3, 16)
        c.rect(cx + s * 20 - 5, f - 73, 11, 14, BLACK)
        c.rect(cx + s * 20 - 4, f - 72, 9, 12, 16)
    c.rect(cx - 7, f - 98, 14, 16, BLACK)
    c.rect(cx - 6, f - 97, 12, 14, 17)
    c.line(cx - 6, f - 97, cx + 5, f - 84, 33, 1)


def sunk_wagon(c, x, y, w, h, n):
    f = y + h
    c.disc(x + w / 2, f - 8, w * 0.52, 18, 14)
    c.poly([(x + 8, f - 6), (x + 18, f - 44), (x + w - 6, f - 26), (x + w - 14, f - 2)], BLACK)
    c.poly([(x + 10, f - 7), (x + 19, f - 42), (x + w - 8, f - 25), (x + w - 16, f - 3)], 7)
    c.line(x + 19, f - 42, x + w - 8, f - 25, 5, 2)
    for k in range(5):
        c.line(x + 26 + k * 15, f - 39 + k * 3, x + 20 + k * 15, f - 6, 8, 1)
    for k in range(4):
        _hang(c, x + 24 + k * 17, f - 58 + k * 4)
    _wheel(c, x + 14, f - 14, 13, True)


def lamp_shed(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x + 6, f - 58, w - 12, 58, WOOD, 8)
    c.rect(x + 18, f - 42, 26, 42, BLACK)
    c.rect(x + 20, f - 40, 22, 40, 2)
    c.rect(x + 24, f - 36, 14, 36, 1)
    for k in range(5):
        _hang(c, x + 56 + k * 17, f - 50)
    c.beam(x + 52, f - 52, 94, 4, CHAR, False)
    for k in range(4):
        _barrel(c, x + 58 + k * 20, f - 18, 12, 17)
    _roof(c, x + 2, f - 84, w - 4, 28, (17, 16, 15), 12)


def lamp_grave(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    c.disc(cx, f - 2, 36, 15, 9)
    c.disc(cx, f - 3, 30, 13, 6)
    _post(c, cx, f - 3, True, 62)
    c.rect(cx - 14, f - 10, 8, 9, BLACK)
    c.rect(cx - 13, f - 9, 6, 7, 1)
    c.rect(cx - 12, f - 12, 4, 2, 13)
    c.lighten(cx + 8, f - 52, 60, 1.5)


def boat_landing(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 4, f - 20, w + 8, 22, 21)
    a = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    pool = (xx > x - 14) & (xx < x + w + 10) & (yy > y) & (np.hypot((xx - x - w / 2) / (w * 0.6), (yy - y - h * 0.62) / (h * 0.5)) < 1)
    a[pool] = ramp_pick(fbm(a.shape, 22, 8), (21, 3, 2, 2, 1), 0.6)[pool]
    c.put(a)
    c.poly([(x + 14, f - 24), (x + 26, f - 6), (x + w - 28, f - 6), (x + w - 10, f - 30), (x + w - 30, f - 22), (x + 36, f - 20)], BLACK)
    c.poly([(x + 17, f - 23), (x + 28, f - 8), (x + w - 30, f - 8), (x + w - 14, f - 27), (x + w - 30, f - 20), (x + 36, f - 18)], 6)
    c.line(x + 17, f - 23, x + 36, f - 18, 4, 1)
    c.line(x + 36, f - 18, x + w - 30, f - 20, 4, 1)
    c.slanted(x + 60, f - 52, x + 82, f - 8, 3, WOOD)


def root_arch(c, x, y, w, h, n):
    f = y + h
    _root(c, [(x + 4, f), (x + 6, f - 50), (x + w * 0.45, f - 92), (x + w * 0.9, f - 58), (x + w - 6, f)], 15, 13)
    _root(c, [(x + 18, f), (x + 24, f - 36), (x + w * 0.5, f - 66), (x + w * 0.82, f - 40), (x + w - 24, f)], 7, 6)
    _root(c, [(x + w * 0.4, f - 90), (x + w * 0.52, f - 60), (x + w * 0.48, f - 26)], 5, 1)
    for k in range(9):
        c.disc(x + 14 + k * 17, f - 70 - math.sin(k * 0.4) * 22 + (k * 7) % 9, 3, 22 if k % 2 else 26, 2)


def sap_tree(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    _dead_giant(c, cx, f, 96, 44, 3, False)
    for dx, top, tall in ((-9, 66, 54), (2, 50, 44), (10, 74, 38)):
        c.rect(cx + dx, f - top, 5, tall, 3)
        c.rect(cx + dx + 1, f - top, 3, tall, 2)
        c.rect(cx + dx + 1, f - top, 1, tall, 1)
        c.disc(cx + dx + 2, f - top + tall, 4, 1)
        c.dot(cx + dx + 1, f - top + tall - 1, 31)
    c.disc(cx, f + 1, 26, 3, 5)
    c.disc(cx, f + 1, 21, 2, 3)


def amber_shrine(c, x, y, w, h, n):
    f = y + h
    _amber(c, x + 18, f - 60, 56, 58)
    _flame(c, x + 44, f - 18, 1.5)
    for px, tall in ((x + 2, 22), (x + 76, 28)):
        _amber(c, px, f - tall, 17, tall)


def amber_block(c, x, y, w, h, n):
    f = y + h
    _amber(c, x + 4, f - 78, w - 10, 78)
    ink = 21
    if w == 112 and x // T in (22,):  # the wolf that still runs
        bx, by = x + 52, f - 32
        c.disc(bx, by, 22, ink, 9)
        c.poly([(bx + 16, by - 4), (bx + 34, by - 17), (bx + 40, by - 9), (bx + 24, by + 5)], ink)
        c.poly([(bx + 30, by - 16), (bx + 32, by - 24), (bx + 37, by - 14)], ink)
        for dx, reach in ((-18, -12), (-12, -2), (12, 14), (18, 22)):
            c.line(bx + dx, by + 4, bx + dx + reach * 0.6, by + 22, ink, 4)
        c.line(bx - 20, by - 4, bx - 36, by - 13, ink, 4)
    else:  # a flower
        bx, by = x + w // 2 - 2, f - 40
        c.line(bx, by, bx - 3, by + 30, 22, 2)
        for k in range(6):
            a = math.tau * k / 6
            c.disc(bx + math.cos(a) * 8, by + math.sin(a) * 7, 5, 9)
            c.disc(bx + math.cos(a) * 8, by + math.sin(a) * 7, 3, 31)
        c.disc(bx, by, 4, 25)


def sap_works(c, x, y, w, h, n):
    f = y + h
    for k in range(4):
        px = x + 14 + k * 40
        c.beam(px, f - 62, 8, 62, WOOD)
        if k < 3:
            c.rect(px + 15, f - 44, 4, 18, 2)
            c.rect(px + 15, f - 44, 1, 18, 0)
            c.poly([(px + 10, f - 24), (px + 28, f - 24), (px + 25, f - 6), (px + 13, f - 6)], BLACK)
            c.poly([(px + 11, f - 23), (px + 27, f - 23), (px + 24, f - 7), (px + 14, f - 7)], 6)
            c.rect(px + 11, f - 25, 17, 3, 1)
    c.beam(x + 6, f - 66, w - 14, 7, WOOD)
    c.beam(x + 10, f - 47, w - 24, 4, WOOD, False)


def mushrooms(c, x, y, w, h, n):
    f = y + h
    for sx, tall, r in ((x + 22, 48, 22), (x + 78, 62, 30), (x + 50, 30, 15), (x + 112, 40, 20), (x + 134, 20, 10), (x + 4, 18, 9)):
        c.poly([(sx - r * 0.18, f - tall), (sx + r * 0.18, f - tall), (sx + r * 0.26, f), (sx - r * 0.26, f)], BLACK)
        c.poly([(sx - r * 0.13, f - tall), (sx + r * 0.13, f - tall), (sx + r * 0.2, f - 1), (sx - r * 0.2, f - 1)], 4)
        c.d.pieslice([sx - r - 1, f - tall - r * 0.95, sx + r + 1, f - tall + r * 0.7], 180, 360, fill=BLACK)
        c.d.pieslice([sx - r, f - tall - r * 0.9, sx + r, f - tall + r * 0.65], 180, 360, fill=26)
        c.d.pieslice([sx - r * 0.9, f - tall - r * 0.86, sx + r * 0.3, f - tall + r * 0.3], 180, 330, fill=27)
        c.disc(sx, f - tall - r * 0.08, r * 0.95, 22, r * 0.18)
        for k in range(4):
            c.disc(sx + (k - 1.5) * r * 0.42, f - tall - r * (0.5 if k % 3 else 0.3), max(1, r * 0.09), 31)


def root_throne(c, x, y, w, h, n):
    f = y + h
    for s in (-1, 1):
        cx = x + w / 2
        _root(c, [(cx + s * 86, f), (cx + s * 74, f - 40), (cx + s * 44, f - 66), (cx + s * 24, f - 96)], 14, 5)
        _root(c, [(cx + s * 58, f), (cx + s * 48, f - 34), (cx + s * 26, f - 56), (cx + s * 8, f - 84)], 11, 4)
    c.disc(x + w / 2, f - 26, 27, BLACK, 30)
    c.disc(x + w / 2, f - 24, 21, 21, 24)
    c.disc(x + w / 2, f - 22, 14, 3, 17)
    for k in range(5):
        _root(c, [(x + w / 2 - 34 + k * 17, f + 2), (x + w / 2 - 28 + k * 14, f - 10), (x + w / 2 - 22 + k * 11, f - 22)], 5, 2)


def drowned_tree(c, x, y, w, h, n):
    f = y + h
    a = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    pool = np.hypot((xx - x - w / 2) / (w * 0.58), (yy - f + 12) / 18.0) < 1
    a[pool] = ramp_pick(fbm(a.shape, 22, 4), (21, 3, 2, 2), 0.6)[pool]
    c.put(a)
    _root(c, [(x + 14, f - 10), (x + 40, f - 46), (x + 84, f - 74)], 14, 7)
    for k, (px, py, a0) in enumerate(((52, 54, -2.3), (66, 64, -0.6), (82, 74, -1.4), (84, 74, -0.2))):
        c.line(x + px, f - py, x + px + math.cos(a0) * 28, f - py + math.sin(a0) * 28, BLACK, 5)
        c.line(x + px, f - py, x + px + math.cos(a0) * 28, f - py + math.sin(a0) * 28, 7, 3)
    for k in range(6):
        c.rect(x + 40 + k * 9, f - 44 - k * 5, 2, 8 + k % 3 * 4, 22)


def stilt_house(c, x, y, w, h, n):
    f = y + h
    for px in (x + 14, x + 62, x + 110, x + w - 24):
        c.beam(px, f - 34, 7, 34, WOOD, False)
    c.beam(x + 4, f - 38, w - 10, 7, WOOD)
    c.plank_wall(x + 18, f - 82, w - 60, 43, WOOD, 8)
    c.rect(x + 32, f - 72, 20, 33, BLACK)
    c.rect(x + 34, f - 70, 16, 31, 7)
    c.rect(x + 74, f - 72, 26, 18, BLACK)
    c.rect(x + 76, f - 70, 22, 14, 1)
    c.rect(x + 86, f - 70, 2, 14, 8)
    _roof(c, x + 12, f - 108, w - 48, 28, (18, 16, 22))
    _ladder(c, x + 36, f - 34, 34)
    c.rect(x + w - 40, f - 60, 1, 22, 5)
    for k in range(4):
        c.disc(x + w - 36 + k * 6, f - 56, 2, 26)
        c.rect(x + w - 37 + k * 6, f - 60, 1, 4, 22)


def moon_gate(c, x, y, w, h, n):
    f = y + h
    a = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    door = (np.hypot((xx - x - w / 2) / 32.0, (yy - f + 24) / 50.0) < 1) & (yy < f)
    a[door] = ramp_pick(np.clip(1 - (f - yy) / 90.0, 0, 1) * 0.9, (17, 23, 23, 35, 28), 0.7)[door]
    c.put(a)
    ramp = (18, 17, 16, 33)
    _root(c, [(x + 8, f), (x + 14, f - 50), (x + 44, f - 92), (x + w - 34, f - 104)], 17, 7, ramp)
    _root(c, [(x + w - 8, f), (x + w - 14, f - 50), (x + w - 44, f - 88), (x + 36, f - 108)], 17, 7, ramp)
    rng = random.Random("gate")
    for px, py, r in ((x + 20, 104, 20), (x + 56, 116, 24), (x + 94, 112, 22), (x + 118, 96, 16)):
        leaf_clump(c, px, f - py, r, WOODS[4]["leaves"], rng, 35)


def stag_relief(c, x, y, w, h, n):
    f = y + h
    _rock(c, x, y - 12, w, h + 12, STONE, 5)
    c.poly([(x + 16, f - 4), (x + 22, f - 68), (x + w - 20, f - 72), (x + w - 14, f - 4)], BLACK)
    c.poly([(x + 18, f - 5), (x + 24, f - 66), (x + w - 22, f - 70), (x + w - 16, f - 5)], 15)
    _deer(c, x + 70, f - 10, 1.35, (16, 33, 11))
    _figure(c, x + 134, f - 10, (16, 33, 11), 40, True)
    c.disc(x + 134, f - 42, 4, 15)
    c.line(x + 20, f - 8, x + w - 20, f - 8, 11, 1)


def standing_stones(c, x, y, w, h, n):
    f = y + h
    for k, tall in enumerate((34, 48, 60, 46, 30)):
        px = x + 4 + k * 28
        _stone(c, px, f - (k % 2) * 3, 19, tall, (16, 33, 11))
        c.ring(px + 9, f - tall * 0.55, 4, 35, 1)
        c.dot(px + 9, int(f - tall * 0.55), 28)


def hollow_tree(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    tree(c, cx, f, 100, 92, 4, random.Random("hollow"))
    c.d.pieslice([cx - 24, f - 52, cx + 24, f + 44], 180, 360, fill=BLACK)
    c.d.pieslice([cx - 19, f - 44, cx + 19, f + 36], 180, 360, fill=21)
    c.d.pieslice([cx - 13, f - 32, cx + 13, f + 26], 180, 360, fill=3)
    _flame(c, cx, f - 4, 0.9)
    c.beam(cx - 40, f - 7, 16, 6, WOOD, False)


def light_nest(c, x, y, w, h, n):
    f = y + h
    for k in range(9):
        a = math.pi * k / 8
        _root(c, [(x + w / 2 + math.cos(a) * w * 0.48, f - 4 - math.sin(a) * 10), (x + w / 2 + math.cos(a) * w * 0.4, f - 30 - math.sin(a) * 14),
                  (x + w / 2 + math.cos(a + 0.5) * w * 0.2, f - 52 - math.sin(a) * 18)], 6, 2, (18, 17, 16, 33))
    c.disc(x + w / 2, f - 28, 34, 23, 22)
    c.disc(x + w / 2, f - 28, 25, 35, 16)
    c.disc(x + w / 2, f - 28, 15, 29, 10)
    rng = random.Random("nest")
    for _ in range(40):
        a, d = rng.random() * math.tau, 18 + rng.random() * 62
        c.rect(int(x + w / 2 + math.cos(a) * d), int(f - 34 + math.sin(a) * d * 0.6), 1 + (rng.random() < 0.3), 1, rng.choice((28, 29, 34, 31)))


def great_ferns(c, x, y, w, h, n):
    f = y + h
    for k, r in enumerate((30, 42, 36, 46, 32)):
        _fern(c, x + 16 + k * 36, f - (k % 2) * 4, r, (16, 14, 26) if k % 2 else (16, 22, 14))


def walking_trees(c, x, y, w, h, n):
    f = y + h
    rng = random.Random("walk")
    for px, tall in ((x + 20, 88), (x + 58, 104), (x + 94, 80)):
        for s in (-1, 1):
            _root(c, [(px, f - 26), (px + s * 12, f - 18), (px + s * 17, f)], 5, 2, (18, 17, 16, 33))
        tree(c, px, f - 16, tall - 16, 17, 4, rng)
        for s in (-1, 1):
            c.rect(px + s * 4 - 1, f - 48, 3, 2, 28 if px == x + 58 else BLACK)


def snare_line(c, x, y, w, h, n):
    f = y + h
    for px in (x + 8, x + 66, x + w - 16):
        c.beam(px, f - 44, 6, 44, CHAR, False)
    c.line(x + 10, f - 38, x + w - 12, f - 40, 5, 1)
    for k in range(5):
        px = x + 26 + k * 24
        c.line(px, f - 39, px, f - 24, 5, 1)
        c.ring(px, f - 17, 7, 13, 1)
        c.ring(px, f - 17, 8, BLACK, 1)
    _barrel(c, x + 82, f - 18, 14, 18)
    _barrel(c, x + 100, f - 16, 13, 16)


def antler_arch(c, x, y, w, h, n):
    f = y + h
    for s in (-1, 1):
        cx = x + w / 2 + s * 34
        c.line(cx, f, cx - s * 6, f - 62, BLACK, 6)
        c.line(cx, f, cx - s * 6, f - 62, 13, 4)
        c.line(cx - 1, f, cx - s * 6 - 1, f - 62, 9, 1)
        for k in range(5):
            _antler(c, cx - s * k, f - 8 - k * 13, 20, s if k % 2 else -s)
        _antler(c, cx - s * 6, f - 60, 32, -s)


def heart_tree(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    for s in (-1, 1):
        for k in range(3):
            _root(c, [(cx + s * 24, f - 26), (cx + s * (50 + k * 14), f - 12 + k * 3), (cx + s * (84 + k * 16), f + 2 + k * 4)], 13 - k * 3, 2, (18, 17, 16, 33))
    tree(c, cx, f, 62, 100, 4, random.Random("heart"))
    c.poly([(cx - 10, f - 4), (cx - 14, f - 28), (cx, f - 48), (cx + 14, f - 26), (cx + 9, f - 4)], BLACK)
    c.poly([(cx - 7, f - 6), (cx - 10, f - 27), (cx, f - 43), (cx + 10, f - 25), (cx + 6, f - 6)], 23)
    c.poly([(cx - 4, f - 9), (cx - 6, f - 26), (cx, f - 37), (cx + 6, f - 24), (cx + 3, f - 9)], 28)


def name_tree(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    tree(c, cx, f, 96, 60, 4, random.Random("names"))
    rng = random.Random("carved")
    for row in range(5):
        for col in range(2):
            px, py = cx - 20 + col * 20, f - 52 + row * 9
            for k in range(rng.randint(3, 5)):
                c.rect(px + k * 3, py + rng.randint(0, 1), 2, rng.choice((3, 4)), 10 if row != 2 else 31)
    c.rect(cx + 4, f - 34, 12, 5, 18)


def oath_stone(c, x, y, w, h, n):
    f = y + h
    _stone(c, x + 16, f, 78, 70, PALE, cap=0.75)
    for row in range(5):
        wide = (40, 46, 34, 44, 26)[row]
        for k in range(wide // 5):
            if (k * 3 + row) % 7:
                c.rect(x + 32 + k * 5, f - 52 + row * 8, 3, 3, 16)
    c.ring(x + 56, f - 62, 4, 1, 1)


def old_camp(c, x, y, w, h, n):
    f = y + h
    c.poly([(x + 4, f), (x + 32, f - 44), (x + 40, f - 44), (x + w - 4, f)], BLACK)
    c.poly([(x + 7, f - 1), (x + 33, f - 42), (x + 36, f - 42), (x + 30, f - 1)], 14)
    c.poly([(x + 36, f - 42), (x + 39, f - 42), (x + w - 7, f - 1), (x + 44, f - 1)], 16)
    c.poly([(x + 30, f), (x + 36, f - 34), (x + 44, f)], BLACK)


# --- things standing in a room ----------------------------------------------------------------------------

def solid(kind, w, h, number):
    """Its footprint is the lower h tiles; OVERHANG px rise above (trees: more)."""
    pw, ph = w * T, h * T
    over = 78 if kind == "tree" else OVERHANG
    side = 34 if kind == "tree" else 0
    c = Canvas(pw + 4 + side * 2, ph + over + 4, CLEAR, "%s%d%d%d" % (kind, w, h, number))
    x, y, f = 2 + side, over, over + ph
    rng = random.Random("%s%d%d" % (kind, w, number))
    if kind == "tree":
        tree(c, x + pw // 2, f - 2, 66, 15, number, rng)
    elif kind == "stump":
        c.poly([(x + 1, f - 1), (x + 5, y - 2), (x + pw - 6, y - 2), (x + pw - 1, f - 1)], BLACK)
        c.poly([(x + 3, f - 2), (x + 6, y - 1), (x + pw - 7, y - 1), (x + pw - 3, f - 2)], 7)
        c.poly([(x + pw * 0.6, f - 2), (x + pw * 0.6, y), (x + pw - 7, y - 1), (x + pw - 3, f - 2)], 8)
        for k in range(4):
            c.rect(x + 7 + k * 5, y + 6 + k % 2 * 5, 1, 11, 18)
        c.d.ellipse([x + 4, y - 8, x + pw - 6, y + 6], fill=5, outline=BLACK)
        c.d.ellipse([x + 9, y - 5, x + pw - 11, y + 3], outline=6)
        c.d.ellipse([x + 13, y - 3, x + pw - 15, y + 1], outline=6)
        if number == 1:
            c.rect(x + 8, y + 12, 2, 5, 2)
    elif kind == "boulder":
        _rock(c, x, y - 12, pw, ph + 11, STONE if number != 4 else (16, 15, 33), number)
    elif kind == "log":
        _root(c, [(x + 9, f - 9), (x + pw - 9, f - 9)], 8, 7)
        c.disc(x + pw - 6, f - 9, 7, 5)
        c.ring(x + pw - 6, f - 9, 4, 7)
        if number > 2:
            for k in range(6):
                c.disc(x + 12 + k * 8, f - 16, 3, 22 if number == 3 else 14, 2)
    elif kind == "fence":
        for k in range(w * 2 + 1):
            c.beam(x + k * 7 + (1 if k % 2 else 0), f - 25 + (k * 5) % 7, 4, 23 - (k * 5) % 7, WOOD if number != 1 or k % 3 else CHAR, False)
        c.beam(x, f - 18, pw - 2, 3, WOOD, False)
        c.beam(x, f - 9, pw - 2, 3, WOOD, False)
    elif kind == "crates":
        for bx, by, s in ((x + 1, f - 23, 22), (x + 25, f - 19, 19), (x + 8, f - 40, 18)):
            c.box(bx, by, s, s - 1, WOOD)
            c.d.rectangle([bx - 1, by - 1, bx + s, by + s - 1], outline=BLACK)
            c.line(bx + 2, by + 2, bx + s - 3, by + s - 4, 8, 1)
        c.rect(x + 11, f - 34, 9, 6, 9)
    elif kind == "barrels":
        _barrel(c, x + 14, f - 38, 14, 20)
        _barrel(c, x + 3, f - 24, 14, 20)
        _barrel(c, x + 27, f - 23, 14, 20)
    elif kind == "ash_deer":
        _deer(c, x + pw // 2 - 4, f - 2, 0.86)
    elif kind == "well":
        c.d.ellipse([x, y - 3, x + pw - 1, y + 14], fill=BLACK)
        c.metal(x + 1, y + 5, pw - 2, ph - 8, STONE, False)
        c.d.ellipse([x + 1, y - 2, x + pw - 2, y + 12], fill=13, outline=BLACK)
        c.d.ellipse([x + 5, y + 1, x + pw - 6, y + 9], fill=18)
        c.beam(x + 1, y - 34, 4, 38, CHAR, False)
        c.beam(x + pw - 5, y - 34, 4, 38, CHAR, False)
        c.beam(x - 1, y - 38, pw + 2, 5, CHAR, False)
        c.rect(x + pw // 2, y - 33, 1, 30, 5)
    elif kind == "stones":
        for row in range(3):
            for k in range(3 - row // 2):
                c.metal(x + 2 + k * 15 + row * 4, f - 12 - row * 11, 14, 10, (15, 33, 13), False)
    elif kind == "ferns":
        for k in range(w):
            _fern(c, x + 9 + k * 15, f - 2 - k % 2 * 3, 17, (16, 22, 26) if number == 3 else (16, 14, 35))
    elif kind == "roots":
        for k in range(3):
            _root(c, [(x + 4, f - 3 - k * 7), (x + pw * 0.45, y - 14 + k * 11), (x + pw - 4, f - 5 - k * 5)], 6 - k, 3)
    elif kind == "stone":
        _stone(c, x + 1, f - 1, pw - 2, 46, (16, 33, 11), rng)
    else:
        raise ValueError(kind)
    c.outline()
    return c


def dead_tree():
    """The dry tree that comes down when struck twice (trap)."""
    c = Canvas(76, 84, CLEAR, "dead")
    tree(c, 38, 81, 62, 11, 1, random.Random("dead tree"))
    c.outline()
    return c


def root_shutter(side=False):
    """Roots that close a trail while a fight goes on (DoorShutter)."""
    if side:
        c = Canvas(26, 96, CLEAR, "rs")
        for k in range(6):
            y = 90 - k * 14
            _root(c, [(13 + (k % 2) * 5 - 3, y + 4), (5 + (k % 3) * 7, y - 12), (15 - (k % 2) * 6, y - 26)], 5, 2)
    else:
        c = Canvas(76, 44, CLEAR, "rs")
        for k in range(9):
            x = 5 + k * 8
            _root(c, [(x, 41), (x + (6 if k % 2 else -5), 26), (x + (-3 if k % 2 else 4), 6 + (k * 5) % 9)], 5, 2)
        _root(c, [(2, 32), (26, 20), (50, 28), (73, 16)], 4, 3)
    c.outline()
    return c
