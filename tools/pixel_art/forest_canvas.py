"""D2 (E): ground, trees and brush of the painted Ash Forest rooms (paint_forest_rooms.py)."""
import math

import numpy as np

from mine_canvas import BLACK, CLEAR, Canvas, fbm, noise, ramp_pick

T = 16
# Per floor: trunk (dark, mid, light, rim), leaves (dark, mid, light) or None, undergrowth ramp, brush.
WOODS = {
    1: dict(trunk=(18, 8, 7, 6), leaves=None, deep=(18, 18, 18, 8), brush=(18, 8, 7), crack=(3, 2)),
    2: dict(trunk=(18, 17, 15, 33), leaves=None, deep=(18, 18, 17, 16), brush=(17, 16, 15), snow=(12, 10)),
    3: dict(trunk=(18, 8, 7, 6), leaves=(16, 22, 26), deep=(18, 18, 16, 16), brush=(18, 16, 22), moss=(22, 26)),
    4: dict(trunk=(18, 8, 7, 12), leaves=(16, 14, 22), deep=(18, 17, 16, 16), brush=(16, 14, 22), rim=28),
}


# --- ground ------------------------------------------------------------------------------------------

def _speckle(a, rng, count, colours, size=(1, 2), where=None):
    h, w = a.shape
    for _ in range(count * w * h // (640 * 352)):
        x, y = int(rng.integers(3, w - 5)), int(rng.integers(3, h - 4))
        if where is not None and not where[y, x]:
            continue
        s = int(rng.integers(size[0], size[1] + 1))
        a[y:y + max(s - 1, 1), x:x + s] = colours[int(rng.integers(0, len(colours)))]


def _tufts(a, rng, count, ramp, tall=(3, 6), where=None):
    """Little fans of grass."""
    h, w = a.shape
    for _ in range(count * w * h // (640 * 352)):
        x, y = int(rng.integers(6, w - 6)), int(rng.integers(10, h - 3))
        if where is not None and not where[y, x]:
            continue
        for k, lean in enumerate((-2, -1, 0, 1, 2)):
            n = int(rng.integers(tall[0], tall[1] + 1)) - abs(lean)
            for i in range(n):
                px = x + k - 2 + int(round(lean * i / max(n, 1) * 0.8))
                if 0 <= px < w:
                    a[y - i, px] = ramp[min(len(ramp) - 1, i * len(ramp) // n)]


def ground(kind, shape, seed, number):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    big, fine = fbm(shape, 46, seed), fbm(shape, 9, seed + 9)
    rng = np.random.default_rng(seed)
    if kind == "ash":
        a = ramp_pick(0.2 + big * 0.5 + fine * 0.22, (16, 15, 14, 33, 13), 0.9)
        streak = (fbm((h, w // 3 + 1), 12, seed + 2).repeat(3, axis=1)[:, :w] > 0.63) & (fine > 0.4)
        a[streak] = 13
        _speckle(a, rng, 260, (18, 17, 13), (1, 2))
        _speckle(a, rng, 26, (3, 2), (1, 1))
        _tufts(a, rng, 26, (18, 8, 7), (3, 5))
        return a
    if kind == "char":
        a = ramp_pick(0.2 + big * 0.55 + fine * 0.25, (8, 7, 7, 6, 6), 0.9)
        cold = (big > 0.56) & (fine > 0.42)
        a[cold] = ramp_pick(fine, (16, 15, 15, 33), 0.8)[cold]
        _speckle(a, rng, 320, (18, 8, 5), (1, 3))
        _speckle(a, rng, 60, (3, 2, 3), (1, 2))
        _tufts(a, rng, 40, (18, 18, 8), (3, 6))
        return a
    if kind == "drift":
        a = ramp_pick(0.25 + big * 0.35 + fine * 0.35, (15, 33, 13, 12, 10), 0.9)
        return a
    if kind == "ashsnow":
        a = ramp_pick(0.18 + big * 0.55 + fine * 0.2, (16, 15, 15, 33, 13, 12), 0.9)
        ridge = np.sin(yy * 0.33 + big * 16 + xx * 0.03) > 0.93
        a[ridge & (fine > 0.42)] = 12
        a[np.roll(ridge, 1, axis=0) & ~ridge & (fine > 0.42)] = 15
        _speckle(a, rng, 190, (16, 12, 10), (1, 2))
        _tufts(a, rng, 34, (16, 17, 15), (3, 6))
        return a
    if kind in ("cobble", "path"):
        if kind == "path":
            a = ramp_pick(0.25 + big * 0.35 + fine * 0.35, (8, 7, 7, 6, 6), 0.9)
            ruts = (np.abs((yy + big * 10) % 34 - 12) < 2) | (np.abs((yy + big * 10) % 34 - 26) < 2)
            a[ruts & (fine > 0.35)] = 8
            _speckle(a, rng, 260, (18, 5, 13), (1, 3))
            return a
        sw, sh = 17, 11
        row = ((yy + big * 6) // sh).astype(int)
        shift = (row % 2) * 8 + (row * 5) % 4
        col = (xx + shift) // sw
        tone = ((row * 7 + col * 13 + (row * col) % 5) % 9) / 9.0
        a = ramp_pick(tone * 0.6 + fine * 0.35, (16, 15, 15, 33, 13), 0.5)
        ix, iy = (xx + shift) % sw, ((yy + big * 6) % sh).astype(int)
        a[(iy == 1) & (ix > 2) & (ix < sw - 2)] = 12
        a[(iy == 0) | (ix == 0) | ((ix <= 1) & (iy <= 1)) | ((ix >= sw - 1) & (iy >= sh - 2))] = 17
        lost = fbm(shape, 20, seed + 5) > 0.6
        a[lost] = ground("ashsnow", shape, seed + 1, number)[lost]
        return a
    if kind == "moss":
        a = ramp_pick(0.16 + big * 0.5 + fine * 0.35, (16, 14, 22, 22, 22, 26), 0.9)
        wet = noise(shape, 60, seed + 3) > 0.76
        a[wet] = ramp_pick(fine, (16, 16, 14, 14), 0.7)[wet]
        _speckle(a, rng, 110, (26, 27, 8), (1, 2))
        _tufts(a, rng, 130, (16, 22, 26), (3, 7), ~wet)
        return a
    if kind == "mud":
        a = ramp_pick(0.16 + big * 0.5 + fine * 0.3, (8, 7, 7, 6, 6, 5), 0.9)
        moss = fbm(shape, 24, seed + 4) > 0.62
        a[moss] = ramp_pick(fine, (16, 22, 22, 26), 0.8)[moss]
        for _ in range(16):
            x, y = int(rng.integers(20, w - 40)), int(rng.integers(20, h - 12))
            n = int(rng.integers(8, 22))
            a[y:y + 3, x:x + n] = 18
            a[y + 1, x + 2:x + n - 3] = 2
        _tufts(a, rng, 60, (16, 22, 26), (3, 6))
        return a
    if kind == "moonmoss":
        # D2.1: real earth and moss; the moon only touches it (the lights and a few pale specks).
        a = ramp_pick(0.15 + big * 0.5 + fine * 0.3, (16, 16, 14, 14, 22, 14, 33), 1.3)
        bare = (fbm(shape, 34, seed + 4) - 0.5) * 6 + (fine - 0.5) * 3 > 0.9
        a[bare] = ramp_pick(fine, (8, 7, 6, 16), 0.9)[bare]
        _speckle(a, rng, 70, (28, 12, 26), (1, 1))
        _tufts(a, rng, 150, (16, 22, 26), (3, 7))
        return a
    if kind == "grass":
        ramp = {1: (16, 15, 14, 14, 22), 4: (16, 14, 22, 14, 33)}.get(number, (16, 22, 26, 14))
        a = ramp_pick(0.2 + big * 0.35 + fine * 0.4, ramp, 0.9)
        _tufts(a, rng, 420, (ramp[0], ramp[1], ramp[2]), (3, 7))
        return a
    if kind == "boards":
        row = yy // 10
        board = (xx + (row * 41) % 67) // 70
        tone = ((row * 7 + board * 13) % 5) / 5.0
        a = ramp_pick(tone * 0.5 + fine * 0.35 + big * 0.15, (8, 7, 7, 6, 6), 0.4)
        a[(yy % 10) == 9] = 18
        a[(yy % 10) == 0] = 5
        a[((xx + (row * 41) % 67) % 70 == 0) & (yy % 10 != 9)] = 18
        green = fbm(shape, 14, seed + 5) > 0.68
        a[green] = 22
        return a
    raise ValueError(kind)


# --- trees -------------------------------------------------------------------------------------------

def _limb(c, x, y, angle, length, width, ramp, rng, depth, leaves):
    x1, y1 = x + math.cos(angle) * length, y + math.sin(angle) * length
    c.line(x, y, x1, y1, BLACK, max(int(width) + 2, 2))
    c.line(x, y, x1, y1, ramp[1], max(int(width), 1))
    if width >= 2:
        c.line(x - 1, y, x1 - 1, y1, ramp[2], 1)
    if depth > 0:
        for lean in (-0.55, 0.5):
            if rng.random() < 0.85:
                _limb(c, x1, y1, angle + lean * (0.7 + rng.random() * 0.7), length * (0.55 + rng.random() * 0.25), width * 0.6, ramp, rng, depth - 1, leaves)
    leaves.append((x1, y1))


def leaf_clump(c, x, y, r, ramp, rng, rim=None):
    """Round mass of leaves lit from the top left, with a broken edge."""
    c.disc(x, y, r, BLACK, r * 0.78)
    c.disc(x, y, r - 1, ramp[0], r * 0.78 - 1)
    for _ in range(int(r * 1.6)):
        a, d = rng.random() * math.tau, r * math.sqrt(rng.random())
        px, py = x + math.cos(a) * d, y + math.sin(a) * d * 0.78
        s = 2 + rng.random() * r * 0.16
        lit = (-(px - x) * 0.5 - (py - y)) / r
        i = 0 if lit < -0.15 else (1 if lit < 0.62 else 2)
        c.disc(px, py, s, ramp[i], s * 0.8)
    for _ in range(int(r * 1.5)):
        a = rng.random() * math.tau
        px, py = x + math.cos(a) * r * (0.92 + rng.random() * 0.16), y + math.sin(a) * r * 0.78 * (0.92 + rng.random() * 0.16)
        c.rect(int(px), int(py), 2, 2, ramp[0] if math.sin(a) > -0.2 else ramp[1])
    if rim is not None:
        for _ in range(int(r * 0.7)):
            a = math.pi * (1.0 + rng.random())
            c.rect(int(x + math.cos(a) * r * 0.86), int(y + math.sin(a) * r * 0.66), 2, 1, rim)


def tree(c, x, foot, tall, wide, number, rng, crown=True, dim=0):
    """One standing tree: roots, trunk, limbs, leaves where the floor still has any."""
    wood = WOODS[number]
    d, m, l, rim = wood["trunk"]
    if dim:
        d, m, l, rim = BLACK, d, m, m
    lean = (rng.random() - 0.5) * wide * 0.8
    top = foot - tall
    # Roots spread over the ground.
    for k in range(4):
        side = -1 if k % 2 else 1
        reach = min(wide * (0.7 + rng.random() * 0.8), wide * 0.5 + 16)
        c.poly([(x + side * wide * 0.2, foot - min(wide * 0.9, 22)), (x + side * reach, foot + 2 + k % 2), (x + side * wide * 0.1, foot + 1)], BLACK)
        c.poly([(x + side * wide * 0.2, foot - min(wide * 0.7, 18)), (x + side * (reach - 2), foot + 1 + k % 2), (x + side * wide * 0.1, foot)], m if side < 0 else d)
    w0, w1 = wide * 0.5, max(wide * 0.3, 1.5)
    tips = []
    limbs = 3 if tall > 44 else 2
    for k in range(limbs):
        at = 0.45 + 0.5 * k / limbs + rng.random() * 0.1
        side = -1 if (k + int(x)) % 2 else 1
        _limb(c, x + lean * at, foot - tall * at, -math.pi / 2 + side * (0.6 + rng.random() * 0.5), tall * (0.2 + rng.random() * 0.12), max(wide * 0.26, 1.5), (d, m, l), rng, 2 if number < 3 else 1, tips)
    c.poly([(x - w0 - 1, foot), (x + lean - w1 - 1, top), (x + lean + w1 + 1, top), (x + w0 + 1, foot)], BLACK)
    c.poly([(x - w0, foot), (x + lean - w1, top), (x + lean + w1, top), (x + w0, foot)], m)
    c.poly([(x + w0 * 0.25, foot), (x + lean + w1 * 0.25, top), (x + lean + w1, top), (x + w0, foot)], d)
    c.poly([(x - w0, foot), (x + lean - w1, top), (x + lean - w1 * 0.45, top), (x - w0 * 0.45, foot)], l)
    c.line(x - w0, foot, x + lean - w1, top, rim, 1)
    # Bark.
    for _ in range(int(tall * wide / 70)):
        t = rng.random() * 0.9
        bx = x + lean * t + (rng.random() - 0.5) * wide * 0.7 * (1 - t * 0.4)
        by = foot - tall * t
        c.rect(int(bx), int(by - 4), 1, int(3 + rng.random() * 6), d if rng.random() < 0.7 else l)
    _limb(c, x + lean, top + 2, -math.pi / 2 + (rng.random() - 0.5) * 0.6, tall * 0.22, w1, (d, m, l), rng, 2, tips)
    if not dim and number == 1 and rng.random() < 0.6:
        # The fire is still in the heart of the wood.
        cx, cy = x + lean * 0.3, foot - tall * (0.15 + rng.random() * 0.3)
        for k in range(int(4 + tall / 9)):
            cx += rng.choice((-1, 0, 1))
            c.rect(int(cx), int(cy), 1 + (k % 3 == 0), 2, wood["crack"][k % 2])
            cy -= 2
    if not dim and number == 2:
        for tx, ty in tips:
            c.rect(int(tx) - 2, int(ty) - 1, 4, 1, wood["snow"][1])
        c.rect(int(x - w0 - 2), foot, int(wide + 5), 2, wood["snow"][0])
    if not dim and number == 3:
        for _ in range(int(tall / 5)):
            t = rng.random() * 0.7
            bx = x + lean * t - w0 * (1 - 0.4 * t)
            c.disc(bx + rng.random() * wide * 0.5, foot - tall * t, 1 + rng.random() * 2, wood["moss"][int(rng.random() * 2)], 1.5)
        if rng.random() < 0.4:
            sy = foot - tall * 0.5
            c.rect(int(x - 1), int(sy), 2, int(tall * 0.3), 2)
            c.rect(int(x - 1), int(sy), 1, int(tall * 0.3), 1)
            c.disc(x, sy + tall * 0.3, 2, 1)
    if crown and wood["leaves"] is not None:
        ramp = (BLACK, wood["leaves"][0], wood["leaves"][0]) if dim else wood["leaves"]
        r = max(tall * 0.24, 8)
        for tx, ty in tips[::2] + [(x + lean, top - r * 0.3), (x + lean - r, top + r * 0.4), (x + lean + r, top + r * 0.4)]:
            leaf_clump(c, int(tx), int(ty), int(r * (0.7 + rng.random() * 0.4)), ramp, rng, None if dim else wood.get("rim"))


def bush(c, x, foot, r, number, rng, dim=0):
    wood = WOODS[number]
    ramp = wood["brush"]
    if dim:
        ramp = (BLACK, ramp[0], ramp[1])
    if wood["leaves"] is not None and not dim:
        leaf_clump(c, x, foot - r * 0.6, r, wood["leaves"], rng, wood.get("rim") if rng.random() < 0.4 else None)
        return
    # Bare twigs in a fan.
    for k in range(int(5 + r * 0.8)):
        a = -math.pi / 2 + (k / (5 + r * 0.8) - 0.5) * 2.5 + (rng.random() - 0.5) * 0.3
        n = r * (0.8 + rng.random() * 0.7)
        c.line(x, foot, x + math.cos(a) * n, foot + math.sin(a) * n, ramp[1 + k % 2], 1)
        c.line(x + math.cos(a) * n * 0.6, foot + math.sin(a) * n * 0.6, x + math.cos(a + 0.6) * n * 0.95, foot + math.sin(a + 0.6) * n * 0.9, ramp[1], 1)
    c.disc(x, foot, r * 0.7, ramp[0], 2)
    if number == 2 and not dim:
        c.rect(int(x - r * 0.5), int(foot - r * 0.5), int(r), 1, 10)


def clear(w, h, seed):
    return Canvas(w, h, CLEAR, seed)
