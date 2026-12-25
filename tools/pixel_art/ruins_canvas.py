"""D3: ground and walls of the Vael Ruins (paint_ruins_rooms.py). Every floor is built of its own
stuff: 1 night avenue, blue stone and red cloth; 2 ochre plaster and timber; 3 dark panels, wine
paper and gold; 4 walls of drawers; 5 black stone with fire inside it."""
import math

import numpy as np

from mine_canvas import BLACK, bayer, fbm, noise, ramp_pick

T = 16
# Height of a wall front (px): the same reading as in the Mine.
HIGH = {1: 48, 2: 46, 3: 50, 4: 52, 5: 48}


def ground(kind, shape, seed, number):
    """Index picture of one floor material over the whole room."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    big = fbm(shape, 44, seed)
    fine = fbm(shape, 8, seed + 9)
    rng = np.random.default_rng(seed)
    if kind == "cobble":
        # Fans of small stones, as street makers lay them.
        fx, fy = xx % 48 - 24, yy % 24
        r = np.hypot(fx, (fy + 10) * 1.0)
        ring = (r // 7).astype(int)
        ang = (np.arctan2(fy + 10, fx) * (ring + 2) * 2.1).astype(int)
        tone = ((ring * 5 + ang * 3 + (xx // 48) * 7 + (yy // 24) * 11) % 7) / 7.0
        a = ramp_pick(tone * 0.42 + big * 0.42 + fine * 0.12, (16, 16, 15, 15, 33), 0.4)
        a[(r % 7) < 1.0] = 17
        edge = np.abs(np.arctan2(fy + 10, fx) * (ring + 2) * 2.1 % 1.0) < 0.10
        a[edge & (fine > 0.35)] = 17
        return a
    if kind == "flag":
        sw, sh = 40, 28
        row = yy // sh
        shift = (row % 2) * 20
        col = (xx + shift) // sw
        tone = ((row * 5 + col * 11 + (row * col) % 3) % 7) / 7.0
        a = ramp_pick(tone * 0.4 + big * 0.42 + fine * 0.14, (16, 15, 15, 33), 0.35)
        ix, iy = (xx + shift) % sw, yy % sh
        a[(iy == 1) & (ix > 1)] = 13
        a[(iy == 0) | (ix == 0)] = 17
        a[(np.abs(noise(shape, 30, seed + 4) - 0.5) < 0.011) & (big > 0.5)] = 17
        return a
    if kind == "setts":
        # Warm bricks, herringbone.
        u, v = (xx + yy) // 1, (xx - yy)
        bx, by = (xx // 6), (yy // 6)
        along = ((bx + by) // 2) % 2
        tone = ((bx * 3 + by * 7 + along * 5) % 9) / 9.0
        a = ramp_pick(tone * 0.38 + big * 0.42 + fine * 0.18, (8, 7, 7, 6, 6), 0.45)
        joint = np.where((bx + by) % 4 < 2, (yy % 6 == 0), (xx % 6 == 0))
        a[joint] = 8
        dust = fbm(shape, 26, seed + 7) > 0.72
        a[dust & (fine > 0.55)] = 13
        return a
    if kind == "earth":
        a = ramp_pick(0.2 + big * 0.42 + fine * 0.3, (8, 8, 7, 7, 6), 1.0)
        a[(yy % 11 < 2) & (fine > 0.4)] = 8
        return a
    if kind == "planks":
        row = yy // 10
        shift = (row * 37) % 71
        board = (xx + shift) // 80
        tone = ((row * 7 + board * 13) % 5) / 5.0
        a = ramp_pick(tone * 0.5 + fine * 0.25 + big * 0.2, (8, 7, 7, 6), 0.35)
        a[(yy % 10) == 9] = 18
        a[(yy % 10) == 0] = 6
        a[((xx + shift) % 80 == 0) & (yy % 10 != 9)] = 18
        return a
    if kind == "tiles":
        row, col = yy // 12, xx // 12
        tone = ((row * 3 + col * 5) % 4) / 4.0
        a = ramp_pick(tone * 0.35 + big * 0.4 + fine * 0.15, (7, 6, 6, 20), 0.35)
        a[(yy % 12 == 0) | (xx % 12 == 0)] = 8
        return a
    if kind == "checker":
        row, col = yy // 24, xx // 24
        dark = (row + col) % 2 == 0
        a = np.where(dark, ramp_pick(big * 0.5 + fine * 0.2, (17, 17, 16), 0.4), ramp_pick(big * 0.55 + fine * 0.25, (15, 33, 33, 12), 0.4))
        a[(yy % 24 == 0) | (xx % 24 == 0)] = 17
        shine = ~dark & ((xx + yy) % 24 == 3) & (xx % 24 < 9)
        a[shine] = 13
        a[(np.abs(noise(shape, 34, seed + 4) - 0.5) < 0.010) & (big > 0.45)] = 18
        return a
    if kind == "parquet":
        # Herringbone of oak.
        bx, by = xx // 8, yy // 8
        flip = (bx // 3 + by // 3) % 2 == 0
        lane = np.where(flip, yy % 8, xx % 8)
        tone = np.where(flip, ((by * 5 + bx // 3 * 3) % 5), ((bx * 5 + by // 3 * 3 + 2) % 5)) / 5.0
        a = ramp_pick(tone * 0.45 + big * 0.35 + fine * 0.15, (8, 7, 7, 6), 0.35)
        a[lane == 0] = 8
        a[(xx % 24 == 0) & ~flip | (yy % 24 == 0) & flip] = 18
        return a
    if kind == "slate":
        sw, sh = 48, 24
        row = yy // sh
        shift = (row * 17) % sw
        col = (xx + shift) // sw
        tone = ((row * 5 + col * 11) % 6) / 6.0
        a = ramp_pick(tone * 0.4 + big * 0.4 + fine * 0.14, (16, 16, 15, 33), 0.35)
        a[(yy % sh == 0) | ((xx + shift) % sw == 0)] = 17
        a[(yy % sh == 1) & ((xx + shift) % sw > 1)] = 33
        ink = np.abs(noise(shape, 40, seed + 4) - 0.5) < 0.012
        a[ink & (big > 0.5)] = 23
        for _ in range(90):
            px, py = int(rng.integers(4, w - 6)), int(rng.integers(4, h - 4))
            a[py, px:px + 2] = 12
        return a
    if kind == "blackstone":
        sw, sh = 44, 30
        row = yy // sh
        shift = (row % 2) * 22
        col = (xx + shift) // sw
        tone = ((row * 5 + col * 7) % 6) / 6.0
        a = ramp_pick(tone * 0.4 + big * 0.42 + fine * 0.16, (17, 16, 16, 15), 0.4)
        ix, iy = (xx + shift) % sw, yy % sh
        a[(iy == 1) | (ix == 1)] = 15
        a[(iy == 0) | (ix == 0)] = 18
        hot = ((iy == 0) | (ix == 0)) & (fbm(shape, 30, seed + 5) > 0.60)
        a[hot] = 3
        a[hot & (fbm(shape, 30, seed + 5) > 0.68)] = 2
        return a
    if kind == "rootrock":
        a = ramp_pick(0.15 + big * 0.5 + fine * 0.25, (18, 8, 8, 7, 7), 0.9)
        seam = np.abs(noise(shape, 36, seed + 4) - 0.5) < 0.014
        a[seam] = 3
        a[seam & (fine > 0.55)] = 1
        return a
    raise ValueError(kind)


def lay(c, base, desc, seed, number):
    """Patches on the ground: carpets, inlays, circles of the rite, grated channels."""
    kind, shape_kind, *v = desc
    h, w = base.shape
    yy, xx = np.mgrid[0:h, 0:w]
    if shape_kind == "rect":
        x0, y0, x1, y1 = v[0] * T, v[1] * T, (v[2] + 1) * T, (v[3] + 1) * T
        inside = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
        depth = np.minimum(np.minimum(xx - x0, x1 - 1 - xx), np.minimum(yy - y0, y1 - 1 - yy))
        r = None
    else:
        cx, cy, rx, ry = v
        r = np.hypot((xx - (cx + 0.5) * T) / (rx * T), (yy - (cy + 0.5) * T) / (ry * T))
        inside = r <= 1
        depth = (1 - r) * min(rx, ry) * T
    fine = fbm(base.shape, 8, seed)
    if kind in ("carpet", "rug"):
        # Old wine wool, half gone to shadow: a red warning on the floor must stay the reddest thing.
        a = np.full(base.shape, 21, dtype=np.uint8)
        a[(xx + yy) % 2 == 0] = 8
        a[((xx // 2 + yy) % 4 == 0)] = 17
        a[((xx + yy) % 20 == 0) | ((xx - yy) % 20 == 0)] = 8
        a[((xx % 20) == 10) & ((yy % 20) == 10)] = 4
        worn = fbm(base.shape, 20, seed + 3)
        a[(worn > 0.68) & (fine > 0.4)] = 8
        border = inside & (depth < 7)
        a[border] = 8
        a[inside & (depth >= 2) & (depth < 4)] = 4
        a[inside & (depth >= 2) & (depth < 4) & ((xx + yy) % 5 == 0)] = 1
        if kind == "carpet":
            # The ends run under the doors: only the long sides have a border.
            pass
        gone = worn > 0.80
        base[inside & ~gone] = a[inside & ~gone]
        base[inside & gone & (worn < 0.815)] = 18
    elif kind == "inlay":
        for off in (3, 6):
            line = inside & ((yy - (v[1] * T if shape_kind == "rect" else 0) == off) | ((v[3] + 1) * T - 1 - yy == off))
            base[line & (fine > 0.33)] = 5 if off == 6 else 4
        cells = inside & (np.abs(yy - (v[1] + v[3] + 1) * 8) < 9)
        ux = (xx % 64) - 32
        uy = yy - (v[1] + v[3] + 1) * 8
        flame = cells & (np.abs(ux) < np.clip(6 - np.abs(uy + 1) * 0.8 + (uy > 0) * 1.5, 0, 6))
        base[flame] = 6
        base[flame & (np.abs(ux) < 2) & (uy > -4)] = 4
    elif kind in ("ring", "rite"):
        gold = {1: 6, 2: 6, 3: 4, 4: 33, 5: 7}[number]
        light = {1: 4, 2: 4, 3: 1, 4: 28, 5: 3}[number]
        for at, wide in ((0.98, 0.016), (0.90, 0.010), (0.55, 0.012)):
            band = np.abs(r - at) < wide
            base[band] = gold
            base[band & (fine > 0.5)] = light
        ang = np.arctan2(yy - (cy + 0.5) * T, (xx - (cx + 0.5) * T) * ry / rx)
        spokes = (np.abs((ang * 12 / math.tau) % 1.0 - 0.5) < 0.035) & (r > 0.90) & (r < 0.98)
        base[spokes] = light
        if kind == "rite":
            star = (np.abs((ang * 6 / math.tau) % 1.0 - 0.5) < 0.02 / np.maximum(r, 0.15)) & (r > 0.12) & (r < 0.55)
            # The inner figure is burnt into the stone, not glowing: he fights on it, and a red warning
            # has to read on top.
            base[(np.abs(r - 0.55) < 0.012) | (star & (fine > 0.35))] = 17
            base[r < 0.12] = 17
            base[r < 0.10] = 16
            base[(r < 0.10) & (fine > 0.86)] = 7
    elif kind == "flourdust":
        m = inside & (r + (fine - 0.5) * 0.5 < 0.85)
        base[m & (bayer(base.shape) > 0.2 + r * 0.9)] = 12
        base[m & (bayer(base.shape) > 0.55 + r * 0.8)] = 10
    elif kind == "channel":
        # Fire runs under an iron grating: hot to look at, safe to walk on.
        base[inside] = 2
        flow = fbm(base.shape, 12, seed + 2)
        base[inside & (flow > 0.55)] = 1
        base[inside & (flow < 0.40)] = 3
        across = (v[2] - v[0]) < (v[3] - v[1])
        bar = (yy % 6 < 3) if across else (xx % 6 < 3)
        base[inside & bar] = 16
        top = (yy % 6 == 0) if across else (xx % 6 == 0)
        base[inside & top] = 13
        base[inside & (depth < 2)] = 18
    return base


# --- walls ------------------------------------------------------------------------------------------

CAP = {1: (18, 18, 18, 17), 2: (18, 18, 18, 8), 3: (18, 18, 18), 4: (18, 18, 17), 5: (18, 18, 18)}
LIP = {1: (33, 11), 2: (7, 5), 3: (6, 1), 4: (15, 11), 5: (17, 15)}
SIDE = {1: (15, 16), 2: (6, 7), 3: (7, 8), 4: (15, 16), 5: (16, 17)}


def front(face, shape, seed, number, high):
    """Picture of the wall fronts; `face` = px above the foot (0 = no front here)."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    up = face.astype(int)
    fine = fbm(shape, 8, seed)
    big = fbm(shape, 26, seed + 2)
    if number == 1:
        course = up // 12
        shift = (course % 2) * 15
        cell = (xx + shift) // 30
        tone = ((course * 5 + cell * 7) % 6) / 6.0
        a = ramp_pick(0.12 + tone * 0.32 + big * 0.26 + up / high * 0.2, (17, 16, 15, 33), 0.35)
        a[(up % 12 == 0) | ((xx + shift) % 30 == 0)] = 18
        a[(up > high - 9) & (up <= high - 3)] = 33          # cornice
        a[up == high - 9] = 18
        a[(up <= 8) & (up > 0)] = 16                         # base course
        a[up == 8] = 33
    elif number == 2:
        a = ramp_pick(0.18 + big * 0.42 + fine * 0.2 + up / high * 0.16, (7, 6, 6, 5, 20), 0.5)
        crack = np.abs(noise(shape, 22, seed + 4) - 0.5) < 0.013
        a[crack] = 8
        bare = fbm(shape, 18, seed + 6) > 0.70               # plaster gone: laths
        a[bare] = np.where(up % 4 < 2, 7, 8)[bare]
        beam = (xx % 60 < 6) | ((up > high - 8) & (up <= high)) | (up <= 6) | ((up > 22) & (up < 27))
        a[beam] = 7
        a[beam & (((xx % 60) == 0) | (up == high - 7) | (up == 23))] = 6
        a[((xx % 60) == 6) | (up == 7)] = 18
        diag = np.abs((xx % 60 - 6) * 16 // 27 - (up - 27)) < 3
        a[diag & (up > 27) & (up < high - 8) & ((xx // 60) % 3 == 1)] = 7
    elif number == 3:
        paper = np.full(shape, 21, dtype=np.uint8)
        paper[((xx % 16) - 8) ** 2 + ((up % 14) - 7) ** 2 < 6] = 8
        paper[(fine > 0.62)] = 8
        panel = ramp_pick(0.2 + big * 0.35 + fine * 0.15, (8, 8, 7), 0.4)
        px = xx % 32
        panel[(px == 3) | (px == 28)] = 18
        panel[(px == 4)] = 6
        panel[(up == 5) | (up == 17)] = 18
        a = np.where(up > 22, paper, panel)
        a[(up > 20) & (up <= 22)] = 4
        a[up == 20] = 18
        a[(up > high - 5)] = 7
        a[(up == high - 5)] = 4
        a[(up == high - 1)] = 1
    elif number == 4:
        # Drawers up to the ceiling, each with its slip of paper.
        dx, dy = xx % 14, up % 9
        tone = ((xx // 14) * 7 + (up // 9) * 5) % 6
        a = np.where(tone < 2, 8, 7).astype(np.uint8)
        a[tone == 5] = 6
        a[(dx == 0) | (dy == 0)] = 18
        a[(dy == 8) & (dx > 0)] = 6
        label = (dx > 3) & (dx < 11) & (dy > 2) & (dy < 6)
        a[label] = 10
        a[label & (dy == 4) & (dx > 4) & (dx < 10)] = 12
        gone = ((xx // 14) * 13 + (up // 9) * 17) % 23 == 0   # pulled out and never put back
        a[gone & (dx > 0) & (dy > 0)] = 18
        a[(up > high - 5)] = 7
        a[(up == high - 1)] = 5
        a[(xx % 112 < 7)] = 15
        a[(xx % 112 == 0)] = 13
        a[(xx % 112 == 7)] = 18
    else:
        course = up // 16
        shift = (course % 2) * 24
        cell = (xx + shift) // 48
        tone = ((course * 5 + cell * 7) % 5) / 5.0
        a = ramp_pick(0.1 + tone * 0.35 + big * 0.3 + up / high * 0.15, (18, 17, 16, 16), 0.4)
        joint = (up % 16 == 0) | ((xx + shift) % 48 == 0)
        a[joint] = 18
        heat = fbm(shape, 30, seed + 5)
        a[joint & (heat > 0.52)] = 3
        a[joint & (heat > 0.62)] = 2
        slot = (xx % 96 > 40) & (xx % 96 < 46) & (up > 12) & (up < 36)
        a[slot] = 3
        a[slot & (xx % 96 > 41) & (xx % 96 < 45)] = 2
        a[slot & (xx % 96 == 43)] = 1
        a[(xx % 96 == 40) | (xx % 96 == 46)] = np.where((up > 11) & (up < 37), 18, a)[(xx % 96 == 40) | (xx % 96 == 46)]
    a[up <= 1] = 18
    return a


def cap(shape, seed, number):
    """What lies behind the fronts, seen from above."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    a = ramp_pick(fbm(shape, 18, seed), CAP[number], 0.5)
    if number in (1, 2):
        # Roof tiles, very dark.
        row = yy // 7
        a[(yy % 7 == 0)] = 17 if number == 1 else 8
        a[((xx + (row % 2) * 5) % 10 == 0) & (yy % 7 > 0)] = 17 if number == 1 else 8
    elif number == 3:
        a[(xx % 32 == 0) | (yy % 32 == 0)] = 8
    elif number == 4:
        a[(yy % 9 == 0)] = 17
    return a
