"""D4: ground and walls of the Cellar (paint_cellar_rooms.py). Floor 1 is the old inn: fieldstone,
lime wash and beams, the browns of the tavern above. Floor 2 is the Root Coal Road: black rock held
by roots, living coal in its cracks."""
import numpy as np

import ruins_canvas as ruins
from mine_canvas import bayer, fbm, noise, ramp_pick

T = 16
HIGH = {1: 44, 2: 50}
CAP = {1: (18, 18, 8), 2: (18, 18, 17)}
LIP = {1: (7, 5), 2: (17, 15)}
SIDE = {1: (6, 7), 2: (16, 17)}


def ground(kind, shape, seed, number):
    if kind in ("rootrock", "planks"):
        if kind == "planks":
            return ruins.ground(kind, shape, seed, number)
        # Living coal under the skin of the rock: thin and dull, so a red warning stays the reddest thing.
        big, fine = fbm(shape, 44, seed), fbm(shape, 8, seed + 9)
        a = ramp_pick(0.10 + big * 0.6 + fine * 0.25, (17, 16, 16, 15, 15, 33), 0.8)
        deep = fbm(shape, 46, seed + 21)
        for scale, thin in ((52, 0.010), (34, 0.007)):
            seam = np.abs(noise(shape, scale, seed + scale) - 0.5) < thin
            a[seam] = 18
            a[seam & (deep > 0.5)] = 21
            a[seam & (deep > 0.62)] = 3
        return a
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    big, fine = fbm(shape, 44, seed), fbm(shape, 8, seed + 9)
    if kind == "cellarstone":
        # Big worn flags, laid by hand: rows of different height, warm earth in the joints.
        edges = [0]
        rng = np.random.default_rng(seed)
        while edges[-1] < h:
            edges.append(edges[-1] + int(rng.integers(18, 30)))
        row = np.searchsorted(np.array(edges), yy, side="right") - 1
        top = np.array(edges)[row]
        shift = (row * 29) % 47
        wide = 34 + (row * 7) % 13
        col = (xx + shift) // wide
        tone = ((row * 5 + col * 11 + (row * col) % 3) % 7) / 7.0
        a = ramp_pick(0.10 + tone * 0.62 + big * 0.2 + fine * 0.08, (8, 7, 7, 6, 6, 12), 0.35)
        ix, iy = (xx + shift) % wide, yy - top
        a[(iy == 1) & (ix > 1) & (fine > 0.35)] = 5
        a[(iy == 0) | (ix == 0)] = 18
        a[(np.abs(noise(shape, 30, seed + 4) - 0.5) < 0.007) & (big > 0.58)] = 8
        return a
    if kind == "earthfloor":
        a = ramp_pick(0.18 + big * 0.44 + fine * 0.3, (8, 7, 7, 6, 5), 0.9)
        a[(fine > 0.62) & (big > 0.55)] = 5
        a[(noise(shape, 5, seed + 3) > 0.86)] = 8
        return a
    if kind == "brick":
        row = yy // 8
        shift = (row % 2) * 9
        cell = (xx + shift) // 18
        tone = ((row * 7 + cell * 5 + (row * cell) % 4) % 6) / 6.0
        a = ramp_pick(0.05 + tone * 0.42 + big * 0.36 + fine * 0.14, (8, 7, 6, 6, 5), 0.4)
        a[(yy % 8 == 0) | ((xx + shift) % 18 == 0)] = 8
        soot = fbm(shape, 34, seed + 6) > 0.70
        a[soot & (bayer(shape) > 0.45)] = 17
        return a
    if kind == "ashfloor":
        # Years of ash trodden flat: soft pale drifts over black stone.
        a = ramp_pick(0.05 + big * 0.62 + fine * 0.22, (16, 15, 33, 33, 32), 1.0)
        ripple = np.sin((yy + 14 * fbm(shape, 60, seed + 2) * 6) * 0.55) > 0.86
        a[ripple] = 33
        a[(np.abs(noise(shape, 40, seed + 4) - 0.5) < 0.008) & (big < 0.5)] = 3
        return a
    raise ValueError(kind)


def lay(c, base, desc, seed, number):
    kind, _shape, *v = desc
    h, w = base.shape
    yy, xx = np.mgrid[0:h, 0:w]
    if kind == "moss":
        cx, cy, rx, ry = v
        r = np.hypot((xx - (cx + 0.5) * T) / (rx * T), (yy - (cy + 0.5) * T) / (ry * T))
        n = fbm(base.shape, 14, seed)
        on = r + (n - 0.5) * 0.9 < 0.8
        base[on] = ramp_pick(n + 0.1, (14, 22, 22, 26), 0.8)[on]
        return base
    if kind == "breath":
        # Rings the thing has breathed into the ash, one for every night.
        cx, cy, rx, ry = v
        r = np.hypot((xx - (cx + 0.5) * T) / (rx * T), (yy - (cy + 0.5) * T) / (ry * T))
        n = fbm(base.shape, 26, seed)
        for k, at in enumerate((0.98, 0.84, 0.7, 0.56, 0.42, 0.28)):
            band = np.abs(r + (n - 0.5) * 0.05 - at) < 0.016
            base[band & (fbm(base.shape, 9, seed + 5) > 0.36)] = 32
            base[np.abs(r + (n - 0.5) * 0.05 - at - 0.03) < 0.010] = 15
        return base
    return ruins.lay(c, base, (kind, _shape, *v), seed, 2)


def front(face, shape, seed, number, high):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    up = face.astype(int)
    fine, big = fbm(shape, 8, seed), fbm(shape, 26, seed + 2)
    if number == 1:
        # Fieldstone, a beam under the ceiling, flaking lime wash.
        course = up // 11
        shift = (course * 13) % 23
        cell = (xx + shift) // 21
        tone = ((course * 5 + cell * 7) % 6) / 6.0
        a = ramp_pick(0.08 + tone * 0.38 + big * 0.28 + up / high * 0.18, (8, 15, 15, 13, 13, 12), 0.35)
        a[(up % 11 == 0) | ((xx + shift) % 21 == 0)] = 8
        a[(up % 11 == 10) & ((xx + shift) % 21 > 1) & (tone > 0.3)] = 12
        lime = fbm(shape, 24, seed + 5) > 0.70
        a[lime & (up > 12) & (fine > 0.3)] = ramp_pick(big + 0.2, (5, 20, 4), 0.5)[lime & (up > 12) & (fine > 0.3)]
        beam = (up > high - 10) & (up <= high)
        a[beam] = 7
        a[(up == high - 1)] = 5
        a[(up == high - 10)] = 18
        a[beam & (fine > 0.62)] = 8
        post = xx % 112 < 8
        a[post & (up > 0)] = 6
        a[(xx % 112 == 0) & (up > 0)] = 4
        a[(xx % 112 == 8) & (up > 0)] = 18
    else:
        a = ramp_pick(0.05 + big * 0.5 + fine * 0.25 + up / high * 0.18, (18, 17, 16, 15, 33), 0.7)
        for k, wide in enumerate((0.020, 0.014)):
            root = np.abs(noise(shape, 30 - k * 9, seed + 11 + k) - 0.5) < wide
            a[root] = 7
            a[np.roll(root, -1, axis=0) & root & (fine > 0.45)] = 5
        hot = np.abs(noise(shape, 40, seed + 4) - 0.5) < 0.012
        a[hot & (big > 0.52)] = 3
        a[hot & (big > 0.66)] = 2
    a[up <= 1] = 18
    return a


def cap(shape, seed, number):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    a = ramp_pick(fbm(shape, 18, seed), CAP[number], 0.5)
    if number == 1:
        a[(yy % 13 == 0) & (noise(shape, 9, seed) > 0.3)] = 8
    else:
        a[np.abs(noise(shape, 26, seed + 3) - 0.5) < 0.014] = 8
    return a
