#!/usr/bin/env python3
"""Lô A10: the trees of the Ash Forest. One atlas per floor, drawn over the wall cells by
scenes/dungeon/forest/forest_trees.gd (order of the cells: ForestTrees.Kind).

Each floor has its own tree, told apart by its outline alone (before any lantern is lit):
- f1 Ash Road: tall burnt ash trees, straight and thin, arms thrown upwards, snapped tops.
- f2 Sap Wood: squat, swollen, leaning trees on stilt roots, crowns like torn umbrellas; amber runs.
- f3 Moon Clearing: slim pale birches in twos and threes, crowns weeping to the ground.
Cell 48x64, feet on the last row but two, centred on x = 24. Light from the top left.
Running this again OVERWRITES hand edits (use --force).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W, H, FOOT = 48, 64, 61
K = P.ASH_BLACK
# body, lit edge, shade, deep
BARK = {1: (P.SLATE, P.ASH, P.STONE_COLD, P.NIGHT), 2: (P.WOOD_DARK, P.WOOD_MID, P.WARM_SHADOW, K), 3: (P.HOLLOW_LIGHT, P.METAL, P.HOLLOW_MID, P.STONE_COLD)}
# brush: body, lit, shade
BRUSH = {1: (P.STONE_COLD, P.SLATE, P.NIGHT), 2: (P.CLOTH_MOSS, P.WOOD_MID, P.WARM_SHADOW), 3: (P.CLOTH_BLUE, P.HOLLOW_GLOW_DEEP, P.NIGHT)}


def limb(c, pts, w0, w1, bark):
    """A tapering limb through `pts`: lit on its left, shaded on its right."""
    body, light, dark, _ = bark
    total = sum(math.dist(a, b) for a, b in zip(pts, pts[1:])) or 1
    run = 0.0
    for a, b in zip(pts, pts[1:]):
        n = max(int(math.dist(a, b) * 1.5), 1)
        for i in range(n + 1):
            t = i / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            w = w0 + (w1 - w0) * (run + math.dist(a, b) * t) / total
            wi = max(1, round(w))
            x0 = round(x - wi / 2)
            for k in range(wi):
                col = body
                if wi >= 2 and k == 0:
                    col = light
                elif wi >= 3 and k >= wi - max(1, wi // 3):
                    col = dark
                c.set(x0 + k, round(y), col)
        run += math.dist(a, b)


def branch(c, rng, x, y, ang, length, w, depth, bark, lift):
    """Bare forking branch; `lift` bends every fork up (> 0) or down (< 0)."""
    mid = (x + math.cos(ang) * length * 0.5 + rng.uniform(-1, 1), y + math.sin(ang) * length * 0.5)
    ang2 = ang + (-math.pi / 2 - ang) * lift if lift > 0 else ang + (math.pi / 2 - ang if ang > -math.pi / 2 else -3 * math.pi / 2 - ang) * -lift
    end = (mid[0] + math.cos(ang2) * length * 0.5, mid[1] + math.sin(ang2) * length * 0.5)
    limb(c, [(x, y), mid, end], w, max(1, w * 0.55), bark)
    if depth > 0:
        for s in (-1, 1):
            branch(c, rng, *(mid if s < 0 else end), ang2 + s * rng.uniform(0.35, 0.75), length * rng.uniform(0.5, 0.72), max(1, w * 0.55), depth - 1, bark, lift)
    return end


def roots(c, rng, x, y, w, bark, reach, n):
    """Feet that grip the ground on both sides."""
    for k in range(n):
        s = -1 if k % 2 else 1
        r = reach * rng.uniform(0.6, 1.0)
        dy = rng.randrange(-1, 3)
        limb(c, [(x + s * w * 0.3, y - 5), (x + s * (w * 0.5 + r * 0.4), y - 2), (x + s * (w * 0.5 + r), min(y + dy, FOOT + 1))], 3, 1, bark)


def rim(c):
    """Selective outline: only the shaded side and the feet, so crowns stay thin."""
    add = []
    for y in range(H):
        for x in range(W):
            if c.get(x, y) is None and (c.get(x - 1, y) not in (None, K, P.SHADOW)) and (c.get(x - 2, y) not in (None, K, P.SHADOW)):
                add.append((x, y))
    for p in add:
        c.set(*p, K)
    c.shadow(24, FOOT, 13, 2)
    return c


# ---------------------------------------------------------------------------------- f1 Ash Road
def ash_tree(seed, w, height, snapped=False):
    c, rng, b = Canvas(W, H), random.Random(seed), BARK[1]
    lean = rng.uniform(-3, 3)
    top = (24 + lean, FOOT - height)
    mid = (24 + lean * 0.2 + rng.uniform(-1.5, 1.5), FOOT - height * 0.5)
    roots(c, rng, 24, FOOT, w, b, 6, 4)
    limb(c, [(24, FOOT), mid, top], w, max(2, w * 0.45), b)
    for k in range(3 + height // 14):
        t = 0.38 + 0.6 * k / (2 + height // 14)
        x = 24 + (top[0] - 24) * t
        s = -1 if (k + seed) % 2 else 1
        branch(c, rng, x + s * w * 0.2, FOOT - height * t, -math.pi / 2 + s * rng.uniform(0.75, 1.15), rng.uniform(9, 14) * (1.15 - t * 0.35), 2, 1, b, 0.55)
    if snapped:                                                # splintered where the crown broke off
        for q in (-2, 0, 2):
            c.line(round(top[0]) + q, round(top[1]), round(top[0]) + q, round(top[1]) - 2 - (q + seed) % 4, b[1] if q < 1 else b[2])
    else:
        for s in (-1, 1):
            branch(c, rng, *top, -math.pi / 2 + s * 0.4, 9, 1.6, 1, b, 0.4)
    for _ in range(w):                                         # charred bark, a few dead embers
        x, y = 24 + rng.randrange(-w // 3, w // 3 + 1), FOOT - rng.randrange(5, int(height * 0.6))
        if c.get(x, y) is not None:
            c.line(x, y, x, y + rng.randrange(2, 5), b[3])
    if w >= 6:
        c.rect(24, FOOT - 14, 2, 4, K)
        c.set(24, FOOT - 11, P.EMBER_RED)
    return rim(c)


# ----------------------------------------------------------------------------------- f2 Sap Wood
def crown(c, rng, x, y, rx, ry, br):
    """A torn umbrella: flat clump with a ragged, dripping underside."""
    for dx in range(-rx, rx + 1):
        e = math.sqrt(max(0.0, 1 - (dx / rx) ** 2))
        up, down = round(ry * e + rng.uniform(-0.6, 0.6)), round(1 + e * 2 + (rng.randrange(0, 7) if rng.random() < 0.45 else 0))
        for yy in range(-up, down + 1):
            col = br[0]
            if yy <= -up + 1 and dx < rx * 0.5:
                col = br[1]
            elif yy > 0 or dx > rx * 0.55:
                col = br[2]
            elif (dx * 5 + yy * 3 + x) % 7 == 0:
                col = br[2]
            c.set(round(x) + dx, round(y) + yy, col)


def sap_tree(seed, w, height, lean, crowns):
    c, rng, b = Canvas(W, H), random.Random(seed), BARK[2]
    top = (24 + lean, FOOT - height)
    knee = (24 - lean * 0.5, FOOT - height * 0.45)
    for k in range(6):                                         # stilt roots, daylight between them
        x = 24 + (k - 2.5) * w * 0.62
        limb(c, [(24 + (k - 2.5) * w * 0.2, FOOT - 13), (x, FOOT - 8), (x + (k - 2.5) * 1.2, FOOT + (k % 2))], 3, 2, b)
    limb(c, [(24, FOOT - 9), knee, top], w, w * 0.6, b)
    c.ellipse(knee[0], knee[1] + 2, w * 0.62, w * 0.5, b[0])   # a swollen knot
    c.ellipse(knee[0] + 1, knee[1] + 3, w * 0.45, w * 0.36, b[2])
    c.ellipse(knee[0], knee[1] + 2, 2.4, 3.2, K)
    for i, (dx, dy, rx) in enumerate(crowns):
        limb(c, [top, (top[0] + dx * 0.6, top[1] + dy * 0.3), (top[0] + dx, top[1] + dy)], w * 0.5, 2, b)
    for i, (dx, dy, rx) in enumerate(crowns):
        crown(c, rng, top[0] + dx, top[1] + dy, rx, 4, BRUSH[2] if i % 2 else (P.BRICK, P.WOOD_MID, P.WARM_SHADOW))
    x, y = round(knee[0]), round(knee[1]) + 4                  # the amber it bleeds
    c.rect(x - 1, y - 2, 2, 3, P.FIRE_YELLOW)
    c.line(x, y, x, min(y + 11, FOOT - 4), P.FIRE_ORANGE)
    c.line(x + 2, y, x + 2, min(y + 6, FOOT - 6), P.EMBER_RED)
    c.rect(x - 1, min(y + 11, FOOT - 4), 3, 2, P.FIRE_ORANGE)
    return rim(c)


# ------------------------------------------------------------------------------ f3 Moon Clearing
def birch_stem(c, rng, x, foot, height, lean, w):
    b = BARK[3]
    top = (x + lean, foot - height)
    limb(c, [(x, foot), (x + lean * 0.3, foot - height * 0.5), top], w, max(1, w - 2), b)
    for y in range(foot - height + 6, foot - 1, 5):
        xx = round(x + lean * (foot - y) / height)
        c.rect(xx - w // 2 + rng.randrange(2), y + rng.randrange(-1, 2), max(1, w - 2), 1, K)
    limb(c, [(x - 1, foot - 3), (x - 4, foot + 1)], 2, 1, b)
    limb(c, [(x + 1, foot - 3), (x + 5, foot)], 2, 1, (b[2],) * 4)
    return top


def weep(c, rng, top, spread, drop):
    """Arched twigs with strands that hang almost to the ground."""
    cols = (P.HOLLOW_GLOW_DEEP, P.HUSH_MAGIC, P.CLOTH_BLUE)
    for k in range(-spread, spread + 1, 2):
        u = k / max(spread, 1)
        y0 = round(top[1] - 5 * (1 - u * u) + rng.uniform(-0.5, 0.5))
        x0 = round(top[0] + k)
        ln = round(drop * (0.55 + 0.45 * abs(u)) * rng.uniform(0.75, 1.0))
        for y in range(ln):
            if (y + k) % 7 == 6:                               # leaves are beads, not a curtain
                continue
            c.set(x0 + round(u * 2 * y / max(ln, 1)), y0 + y, cols[2] if k > spread * 0.5 else cols[1] if y < 3 or (y * 3 + k) % 8 == 0 else cols[0])
        c.set(x0, y0 - 1, BARK[3][2])
        c.set(x0 + 1, y0 - 1, BARK[3][2])


def birch(seed, stems, spread, drop):
    c, rng = Canvas(W, H), random.Random(seed)
    tops = []
    for dx, dy, height, lean, w in stems:
        tops.append(birch_stem(c, rng, 24 + dx, FOOT + dy, height, lean, w))
    for i, t in enumerate(tops):
        weep(c, rng, t, spread if i == 0 else spread - 3, drop if i == 0 else drop - 5)
    for dx, dy, height, lean, w in stems[:1]:                  # the front stem stays readable
        birch_stem(c, random.Random(seed), 24 + dx, FOOT + dy, height - 8, lean * (height - 8) / height, w)
    return rim(c)


# ------------------------------------------------------------------------------------- low growth
def stump(n):
    c, rng, b = Canvas(W, H), random.Random(90 + n), BARK[n]
    roots(c, rng, 24, FOOT, 10, b, 7, 5)
    c.rect(18, FOOT - 9, 12, 9, b[0])
    c.rect(18, FOOT - 9, 2, 9, b[1])
    c.rect(26, FOOT - 9, 4, 9, b[2])
    c.ellipse(24, FOOT - 10, 6, 2.4, b[1])
    c.ellipse(24, FOOT - 10, 3.6, 1.3, b[2])
    for k, h in enumerate((5, 2, 7)):
        c.line(19 + k * 4, FOOT - 11, 19 + k * 4, FOOT - 11 - h, b[k % 2])
    if n == 2:
        c.rect(21, FOOT - 8, 1, 7, P.FIRE_ORANGE)
    if n == 3:
        for x, y in ((17, FOOT - 6), (30, FOOT - 4), (28, FOOT - 7)):        # pale mushrooms
            c.rect(x, y, 3, 1, P.HUSH_BRIGHT)
            c.set(x + 1, y + 1, P.HUSH_MAGIC)
    return rim(c)


def bush(n, seed):
    c, rng, br = Canvas(W, H), random.Random(seed), BRUSH[n]
    if n == 1:                                                 # thorn twigs, no leaf left
        for k in range(11):
            a = -math.pi / 2 + (k - 5) * 0.23
            ln = rng.uniform(8, 14)
            e = (24 + (k - 5) + math.cos(a) * ln, FOOT + math.sin(a) * ln)
            c.line(24 + (k - 5), FOOT, round(e[0]), round(e[1]), br[1] if k % 3 == 0 else br[0] if k % 3 == 1 else P.ASH)
            c.line(round(e[0]), round(e[1]) + 3, round(e[0]) + (2 if k % 2 else -2), round(e[1]), br[1])
    elif n == 2:                                               # broad-leafed clumps and a bracket fungus
        for x, y, r in ((17, 5, 6), (30, 4, 6), (24, 9, 7)):
            crown(c, rng, x, FOOT - y, r, 4, br)
        c.rect(27, FOOT - 5, 4, 1, P.FIRE_ORANGE)
    else:                                                      # ferns arching out of blue ash
        for k in range(9):
            s = -1 if k < 4 else 1
            r = 4 + abs(k - 4) * 2.4
            for t in range(12):
                u = t / 11
                x, y = 24 + s * r * u, FOOT - math.sin(u * 2.4) * (12 - abs(k - 4))
                c.set(round(x), round(y), br[1] if u < 0.75 else P.HUSH_MAGIC)
                if t % 2:
                    c.set(round(x), round(y) + 1, br[0])
    c.shadow(24, FOOT, 10, 1)
    return c


def fallen(n, seed):
    """A trunk lying along the edge, snapped, with a root plate or a crown at one end."""
    c, rng, b = Canvas(W, H), random.Random(seed), BARK[n]
    s = 1 if seed % 2 else -1
    r = {1: 5, 2: 8, 3: 4}[n]
    for x in range(-19, 20):
        y = FOOT - r - round(1.5 * math.sin(x * 0.12 + seed))
        for k in range(r):
            c.set(24 + x, y + k, b[1] if k == 0 else b[0] if k < r * 0.6 else b[2])
        if n == 3 and x % 5 == 0:
            c.rect(24 + x, y, 1, r - 1, K)
        elif n != 3 and rng.random() < 0.25:
            c.set(24 + x, y + rng.randrange(1, r), b[3])
    c.ellipse(24 - s * 19, FOOT - r / 2 - 1, 2, r / 2 + 1, b[1])
    c.ellipse(24 - s * 19, FOOT - r / 2 - 1, 1, r / 2 - 0.5, b[2])
    for k in range(5):
        a = (0 if s > 0 else math.pi) + (k - 2) * 0.5
        limb(c, [(24 + s * 17, FOOT - r / 2), (24 + s * 17 + math.cos(a) * 6, FOOT - r / 2 + min(math.sin(a) * 9, r / 2))], 2, 1, b)
    if n == 2:
        c.rect(20, FOOT - 5, 6, 1, P.FIRE_YELLOW)
        c.line(22, FOOT - 5, 22, FOOT, P.FIRE_ORANGE)
    for k in range(3):
        branch(c, rng, 12 + k * 9, FOOT - r, -math.pi / 2 + rng.uniform(-0.6, 0.6), 7, 1.4, 0, b, 0.1)
    c.shadow(24, FOOT + 1, 20, 1)
    return c


TREES = {
    1: [lambda: ash_tree(11, 7, 50), lambda: ash_tree(12, 4, 42), lambda: ash_tree(13, 9, 44, True), lambda: ash_tree(14, 5, 34), lambda: ash_tree(15, 3, 30), lambda: ash_tree(16, 6, 27, True)],
    2: [lambda: sap_tree(21, 12, 33, 4, ((-9, -5, 11), (9, -8, 11), (0, -13, 9))), lambda: sap_tree(22, 9, 29, -6, ((8, -7, 12), (-8, -4, 8))),
        lambda: sap_tree(23, 15, 28, 3, ((-11, -4, 9), (10, -6, 12), (1, -11, 10))), lambda: sap_tree(24, 8, 24, 5, ((-5, -6, 12), (8, -3, 7))),
        lambda: sap_tree(25, 7, 20, -4, ((3, -5, 11),)), lambda: sap_tree(26, 11, 21, 0, ((-8, -3, 8), (8, -5, 9)))],
    3: [lambda: birch(31, ((0, 0, 50, 3, 4), (7, -2, 40, 5, 3)), 12, 24), lambda: birch(32, ((-2, 0, 44, -3, 4),), 11, 27),
        lambda: birch(33, ((0, 0, 46, 0, 5), (-7, -2, 38, -4, 3), (6, -3, 34, 4, 3)), 10, 20), lambda: birch(34, ((0, 0, 36, 4, 3),), 10, 22),
        lambda: birch(35, ((-3, 0, 30, -3, 3), (4, -1, 26, 3, 2)), 8, 16), lambda: birch(36, ((0, 0, 28, 0, 4),), 9, 18)],
}


def main():
    for n in (1, 2, 3):
        out = os.path.join(ROOT, "source_art", "pixel", "props", f"env_forest_trees_f{n}.pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists; use --force to overwrite")
            continue
        pxl = PxlFile(f"ASSET-151 env_forest_trees_f{n}", "atlas", f"the-last-hearth/assets/environments/forest/env_forest_trees_f{n}.png", (W, H), 6)
        cells = [make() for make in TREES[n]] + [stump(n), bush(n, 70 + n), bush(n, 80 + n), fallen(n, 40 + n * 2), fallen(n, 41 + n * 2), stump(n).flipped()]
        for i, c in enumerate(cells):
            pxl.add(f"tree_{i:02d}", c)
        pxl.save(out, f"A10 trees of forest floor {n} (draw_forest_trees.py). Order: ForestTrees.Kind.")


if __name__ == "__main__":
    main()
