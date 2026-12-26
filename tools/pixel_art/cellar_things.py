"""D4: the things in the painted rooms of the Cellar (paint_cellar_rooms.py). Upstairs in older wood on
floor 1; on floor 2 rock, roots, and the three old places seen through cracks."""
import math

import numpy as np

import mine_things as mine
import ruins_things as ruins
from forest_things import _amber, _fern, _post
from mine_canvas import BLACK, CLEAR, Canvas, bayer
from mine_things import WOOD, _barrel, _candle, _jagged, _lantern, _paper, _tool
from ruins_things import _bowl, _brick_oven, _chair, _flame, _shelf, _strip, _table

T = 16
OLD = (8, 7, 6)
STONE = (14, 13, 12)
ROCK = (17, 16, 15)


def _root(c, points, w0, w1, ramp=(18, 8, 7, 6)):
    """A root along points, tapering: smooth however long and thin it is."""
    far = sum(math.dist(points[k], points[k + 1]) for k in range(len(points) - 1))
    n = max(int(far), 12)
    path = []
    for i in range(n + 1):
        t = i / n * (len(points) - 1)
        k = min(int(t), len(points) - 2)
        u = (t - k) ** 2 * (3 - 2 * (t - k))
        path.append((points[k][0] + (points[k + 1][0] - points[k][0]) * u, points[k][1] + (points[k + 1][1] - points[k][1]) * (t - k), w0 + (w1 - w0) * i / n))
    for grow, i, dx, dy in ((1.3, BLACK, 0, 0), (0, ramp[1], 0, 0), (-0.35, ramp[2], -0.2, -0.1), (-0.75, ramp[3], -0.4, -0.2)):
        for px, py, pw in path:
            r = pw * (1 + min(grow, 0)) + max(grow, 0)
            if r >= 0.5:
                c.disc(px + dx * pw, py + dy * pw, r, i)


# --- floor ------------------------------------------------------------------------------------------

def floor_decor(c, room, number):
    kept = []
    for entry in room["decor"]:
        kind, x, y = entry[0], entry[1] * T + 8, entry[2] * T + 8
        if kind == "rails":
            mine.rails(c, entry[1], entry[2], entry[3], entry[4])
            # The last sleepers hang over nothing: broken off.
            end = (entry[3] + 1) * T
            c.d.line(_jagged(c, end, y - 14, end, y + 14, 6, 5), fill=18, width=6)
        elif kind == "puddle":
            mine._puddle(c, x, y)
        elif kind == "chips":
            for _ in range(40):
                c.rect(x + c.rng.randint(-46, 46), y + c.rng.randint(-12, 14), c.rng.randint(2, 6), 1, c.rng.choice((4, 5, 20)))
        elif kind == "roots":
            for k in range(3):
                _root(c, [(x - 40 + k * 26, y - 20), (x - 20 + k * 22, y - 4 + k * 5), (x + 6 + k * 24, y + 12 - k * 4)], 4 - k, 1)
        else:
            kept.append(entry)
    ruins.floor_decor(c, dict(room, decor=kept), 5)
    if room["land"][0] == "coal_river":
        river(c, room)


def river(c, room):
    """Living coal flowing under two bridges of stone."""
    pits = room["pits"]
    x0, w = pits[0][0] * T, pits[0][2] * T
    y0, y1 = pits[0][1] * T - 10, (pits[-1][1] + pits[-1][3]) * T + 14
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    bank = x0 + np.round(3 * np.sin(yy * 0.13)) + 2
    far = x0 + w + np.round(3 * np.sin(yy * 0.11 + 2)) - 2
    inside = (xx >= bank) & (xx < far) & (yy >= y0) & (yy < y1)
    from mine_canvas import fbm
    flow = fbm((c.h, c.w), 9, 77) * 0.6 + 0.4 * np.sin(yy * 0.30 + np.sin(xx * 0.4) * 2.0) * 0.5 + 0.2
    a = c.array()
    edge = ((xx >= bank - 4) & (xx < far + 4) & (yy >= y0) & (yy < y1)) & ~inside
    a[edge] = 18
    a[inside] = 3
    a[inside & (flow > 0.38)] = 2
    a[inside & (flow > 0.56)] = 1
    a[inside & (flow > 0.72)] = 30
    a[inside & (flow < 0.2)] = 21
    c.put(a)
    for bx, by, bw, bh in room["bridges"]:
        px, py, pw, ph = bx * T - 8, by * T, bw * T + 16, bh * T
        c.rect(px - 1, py - 2, pw + 2, ph + 9, BLACK)
        c.rect(px, py + ph, pw, 6, 17)
        for r in range(0, ph, 12):
            for k in range(0, pw, 16):
                off = (r // 12 % 2) * 6
                c.box(px + max(k - off, 0), py + r, min(16, pw - max(k - off, 0)), min(12, ph - r), (16, 15, 33))
        c.rect(px, py + ph + 5, pw, 1, 2)


def book_well(c, x, y, w, h, number):
    pass


# --- walls ------------------------------------------------------------------------------------------

def wall_dressing(c, room, number, face, doors):
    """What hangs along the northern fronts, wherever nothing else stands."""
    _kind, lx, ly, lw, _lh = room["land"]
    taken = [(lx * T - 14, (lx + lw) * T + 14)] if ly <= 7 else []
    taken += [(at * T - 60, at * T + 60) for side, at, _k in doors if side == "N"]
    taken += [(e[1] * T - 6, e[1] * T + 92) for e in room["decor"] if e[0] in ("washing", "shelf_pots", "strips")]
    for i, x in enumerate(range(44, c.w - 40, 58)):
        a, b = ruins._foot(face, c, x), ruins._foot(face, c, x + 26)
        if a is None or a != b or any(q > x - 4 and p < x + 30 for p, q in taken):
            continue
        y = a
        if number == 1:
            if i % 4 == 0:                                # onions and herbs on a string
                c.rect(x + 2, y - 36, 24, 1, 8)
                for k in range(4):
                    gx = x + 4 + k * 6
                    c.rect(gx, y - 35, 1, 5 + k % 2 * 3, 5)
                    c.disc(gx, y - 28 + k % 2 * 3, 3, BLACK)
                    c.disc(gx, y - 28 + k % 2 * 3, 2, (4, 22, 20)[k % 3])
            elif i % 4 == 1:
                c.rect(x + 8, y - 34, 10, 2, 13)
                _lantern(c, x + 13, y - 30, False)
            elif i % 4 == 2:                              # a niche with jars
                c.rect(x + 1, y - 34, 26, 18, BLACK)
                c.rect(x + 2, y - 33, 24, 16, 18)
                c.rect(x + 1, y - 17, 26, 2, 5)
                for k in range(3):
                    c.rect(x + 4 + k * 8, y - 26, 6, 9, (22, 4, 13)[k])
                    c.rect(x + 4 + k * 8, y - 28, 6, 2, 9)
        else:
            _root(c, [(x + 4, y - 48), (x + 12 + i % 3 * 5, y - 24), (x + 6 + i % 2 * 12, y + 1)], 4, 1.5)
            if i % 3 == 0:
                c.disc(x + 14, y - 20, 3, 3)
                c.disc(x + 14, y - 20, 1, 1)


def wall_decor(c, room, number):
    ruins.wall_decor(c, dict(room, decor=[e for e in room["decor"] if e[0] in ("washing", "shelf_pots", "strips", "keepsakes", "candles")]), number)
    for entry in room["decor"]:
        if entry[0] == "axe":
            x, y = entry[1] * T, entry[2] * T
            c.disc(x + 8, y + 10, 10, BLACK, 7)
            c.disc(x + 8, y + 8, 9, 6, 6)
            c.disc(x + 8, y + 7, 7, 4, 4)
            c.ring(x + 8, y + 7, 4, 5, 1, 2)
            _tool(c, x + 6, y + 8, 22, "axe")


# --- doors ------------------------------------------------------------------------------------------

def doors(c, number, found):
    ruins.doors(c, 2 if number == 1 else 5, found)


def foreground(room, number, w, h, found):
    """A low ceiling: beams (or roots) at the top edge, nearly black."""
    c = Canvas(w, h, CLEAR, room["name"])
    north = [at * T for side, at, _k in found if side == "N"]
    if number == 1:
        for x in (0, w - 74):
            c.poly([(x, 0), (x + 74, 0), (x + (58 if x == 0 else 74), 15), (x + (0 if x == 0 else 16), 15)], 18)
            c.rect(x + 6, 13, 60, 1, 8)
        for at in north:
            c.rect(at - 46, 2, 92, 13, BLACK)
            c.box(at - 45, 3, 90, 11, OLD)
    else:
        rng = c.rng
        for x in (6, 44, w - 70, w - 30):
            if any(abs(x - at) < 70 for at in north):
                continue
            _root(c, [(x, -6), (x + rng.randint(-10, 12), 14), (x + rng.randint(-14, 16), 30 + rng.randint(0, 16))], 6, 1, (18, 18, 17, 8))
        for at in north:
            _root(c, [(at - 52, -4), (at - 20, 9), (at + 20, 6), (at + 54, 12)], 6, 4, (18, 18, 8, 7))
    return c


# --- landmarks --------------------------------------------------------------------------------------

def landmark(c, desc, number):
    kind, x, y, w, h = desc
    if kind == "coal_river":
        return
    px, py, pw, ph = x * T, y * T, w * T, h * T
    c.shadow(px - 12, py + ph - 14, pw + 26, 30, -2)
    LAND[kind](c, px, py, pw, ph, number)


def cellar_stairs(c, x, y, w, h, n):
    """The way up: light of the inn falls down the steps."""
    f = y + h
    c.rect(x - 1, y - 48, w + 2, f - y + 48, BLACK)
    steps = 9
    for k in range(steps):
        t = k / (steps - 1)
        half = (w / 2 - 6) * (1 - 0.34 * t)
        sy = f - 9 - k * 9
        cx = x + w // 2
        lit = (6, 5, 5, 4, 4, 20, 19, 1, 0)[k]
        c.rect(int(cx - half), sy, int(half * 2), 9, (8, 7, 7, 6, 6, 5, 5, 4, 1)[k])
        c.rect(int(cx - half), sy, int(half * 2), 2, lit)
    c.rect(x + 34, y - 48, w - 68, 9, 30)
    c.rect(x + 40, y - 48, w - 80, 5, 31)
    for side in (x, x + w - 9):
        c.beam(side, y - 48, 9, f - y + 48, WOOD)
    c.beam(x - 4, y - 52, w + 8, 8, WOOD)
    # Coats on their pegs, one of them small.
    for k, (tone, dark, tall) in enumerate(((21, 8, 30), (23, 17, 28), (22, 14, 16))):
        gx = x + w + 6 + k * 13
        c.rect(gx + 4, y - 30, 2, 3, 13)
        c.poly([(gx, y - 26), (gx + 10, y - 26), (gx + 12, y - 26 + tall), (gx - 2, y - 26 + tall)], BLACK)
        c.poly([(gx + 1, y - 25), (gx + 9, y - 25), (gx + 11, y - 27 + tall), (gx - 1, y - 27 + tall)], tone)
        c.rect(gx + 7, y - 24, 2, tall - 4, dark)
    c.rect(x + w + 4, y - 32, 42, 2, 5)


def cellar_racks(c, x, y, w, h, n):
    ruins.cellar_racks(c, x, y, w, h, n)


def wood_stack(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 1, y - 34, w + 2, f - y + 35, BLACK)
    for r, yy in enumerate(range(f - 7, y - 34, -12)):
        for k, xx in enumerate(range(x + 7 + (r % 2) * 6, x + w - 5, 13)):
            rad = 6 + (r * 3 + k * 5) % 2
            c.disc(xx, yy, rad, BLACK)
            c.disc(xx, yy, rad - 1, (6, 5, 7)[(r + k * 2) % 3])
            c.disc(xx, yy, rad - 2, (4, 20, 5)[(r * 2 + k) % 3])
            c.ring(xx, yy, 3, 5, 1)
            c.dot(xx, yy, 7)
    for side in (x - 5, x + w - 2):
        c.beam(side, y - 40, 7, f - y + 42, WOOD)


def old_kitchen(c, x, y, w, h, n):
    f = y + h
    # The flue goes up through the ceiling, into the hearth everybody knows.
    c.rect(x + 14, 0, 48, y - 20, BLACK)
    for r, yy in enumerate(range(0, y - 20, 7)):
        c.rect(x + 15, yy, 46, 6, (6, 7)[r % 2])
        for k in range(3):
            c.rect(x + 15 + k * 16 + (r % 2) * 8, yy, 1, 6, 8)
    _brick_oven(c, x, y - 24, 76, f, (x + 38, 23), True, (8, 6, 5))
    c.beam(x - 4, y - 28, 84, 6, WOOD)
    c.d.arc([x + 28, f - 40, x + 48, f - 22], 180, 360, fill=13, width=1)
    c.disc(x + 38, f - 17, 9, BLACK, 7)
    c.disc(x + 38, f - 18, 8, 15, 6)
    c.disc(x + 38, f - 21, 7, 2, 2)
    _shelf(c, x + 86, y - 38, 54, y + 6, (18, 7, 6), 0.0)
    for r in range(3):
        for k in range(4):
            c.disc(x + 94 + k * 12, y - 30 + r * 13, 4, (4, 13, 22, 20)[(k + r * 3) % 4], 3)
            c.rect(x + 92 + k * 12, y - 34 + r * 13, 5, 1, 10)
    _table(c, x + 86, f - 26, 54, 26)
    _bowl(c, x + 98, f - 20)
    c.rect(x + 112, f - 23, 16, 4, 4)
    c.rect(x + 112, f - 23, 16, 1, 19)


def old_bedroom(c, x, y, w, h, n):
    """A bed for two seasons of sleep, a cot with marks climbing its post."""
    f = y + h
    c.beam(x, f - 46, 62, 14, WOOD)
    c.rect(x + 1, f - 34, 60, 32, BLACK)
    c.rect(x + 2, f - 33, 58, 29, 9)
    c.rect(x + 2, f - 22, 58, 18, 3)
    for k in range(5):
        c.rect(x + 4 + k * 12, f - 20, 5, 6, (1, 23, 22, 4, 21)[k])
        c.rect(x + 9 + k * 12, f - 12, 5, 6, (22, 4, 21, 23, 1)[k])
    c.rect(x + 6, f - 33, 22, 9, 31)
    c.rect(x + 2, f - 4, 58, 4, 7)
    # The cot.
    cx = x + 76
    c.rect(cx - 1, f - 30, 46, 30, BLACK)
    c.rect(cx, f - 26, 44, 20, 10)
    c.rect(cx, f - 16, 44, 10, 28)
    for k in range(9):
        c.rect(cx + 1 + k * 5, f - 29, 2, 26, 5)
        c.rect(cx + 1 + k * 5, f - 29, 1, 26, 4)
    c.beam(cx - 1, f - 31, 46, 4, WOOD, False)
    c.beam(cx + 44, f - 74, 6, 74, (7, 5, 4), False)
    for k in range(7):                                   # one line every birthday, the last one deep
        yy = f - 24 - k * 7
        c.rect(cx + 44, yy, 5 if k < 6 else 7, 1, 18 if k < 6 else 3)
        c.rect(cx + 51, yy - 1, 3 + k % 3, 1, 10 if k < 6 else 2)
    c.rect(x + 30, y - 40, 24, 16, BLACK)                # a drawing pinned to the wall
    c.rect(x + 31, y - 39, 22, 14, 9)
    c.poly([(x + 35, y - 29), (x + 41, y - 36), (x + 47, y - 29)], 3)
    c.rect(x + 37, y - 29, 8, 3, 5)
    c.dot(x + 41, y - 28, 1)


def old_dining(c, x, y, w, h, n):
    f = y + h
    for k in range(5):
        _chair(c, x + 12 + k * 33, y - 2, OLD)
    _table(c, x, y - 2, w, h + 2, WOOD)
    for k in range(5):
        _bowl(c, x + 18 + k * 33, y + 14, (24, 4, 24, 9, 24)[k], 14)
    for k in range(4):
        _bowl(c, x + 34 + k * 33, y + 36, (9, 24, 4, 24)[k], 14)
    for bx in (x + 48, x + 116):
        c.rect(bx - 6, y + 23, 12, 3, 13)
        _candle(c, bx, y + 24, 7)
    c.disc(x + 84, y + 25, 9, BLACK, 6)
    c.disc(x + 84, y + 24, 8, 15, 5)
    c.disc(x + 84, y + 22, 6, 8, 3)
    for k in range(4):
        _chair(c, x + 30 + k * 34, f + 6, OLD, False)


def lamp_board(c, x, y, w, h, n):
    """Four hooks, four worn outlines: here hung the evening."""
    f = y + h
    c.plank_wall(x, y - 34, w, f - y + 22, (7, 6, 5), 9)
    c.beam(x - 3, y - 38, w + 6, 5, WOOD)
    for k in range(4):
        cx = x + 15 + k * 27
        c.rect(cx, y - 30, 1, 5, 13)
        c.rect(cx - 6, y - 25, 13, 18, 8)
        c.rect(cx - 5, y - 24, 11, 16, 7)
        c.rect(cx - 1, y - 21, 3, 8, 8)
        c.rect(cx - 5, y - 2, 11, 5, 10)
        c.rect(cx - 3, y, 7 - k % 2 * 2, 1, 15)


def locked_door(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 8, y - 46, w + 16, f - y + 46, BLACK)
    for r, yy in enumerate(range(y - 45, f, 12)):
        for side in (x - 7, x + w - 5):
            c.box(side, yy, 12, 11, (14, 13, 12) if r % 2 else (8, 14, 13))
    c.rect(x + 5, y - 38, w - 10, f - y + 38, 18)
    c.rect(x + 8, y - 36, w - 16, f - y + 34, 21)          # warm dark behind it
    c.rect(x + 16, y - 10, w - 32, f - y + 8, 3)
    for side, way in ((x + 5, 1), (x + w - 6, -1)):       # both leaves pushed open
        leaf = [(side, y - 38), (side + way * 34, y - 30), (side + way * 34, f + 4), (side, f)]
        c.poly(leaf, BLACK)
        c.poly([(side + way, y - 36), (side + way * 32, y - 28), (side + way * 32, f + 1), (side + way, f - 2)], 7)
        for k in range(5, 32, 7):
            c.line(side + way * k, y - 36 + k // 4, side + way * k, f - 1 + k // 10, 8)
            c.line(side + way * (k + 1), y - 36 + k // 4, side + way * (k + 1), f - 1 + k // 10, 6)
        for yy in (y - 24, y + 4, f - 14):
            c.line(side + way, yy, side + way * 32, yy + 4, 13, 3)
    c.beam(x + 14, f - 4, w - 28, 5, (8, 6, 5))            # the bar, lifted off and laid down


def root_wall(c, x, y, w, h, n):
    f = y + h
    for k in range(9):
        x0 = x + 6 + k * (w - 12) // 8
        _root(c, [(x0, y - 50), (x0 + c.rng.randint(-12, 12), y - 16), (x0 + c.rng.randint(-18, 18), f + 2)], c.rng.randint(4, 7), 2)
    for k in range(6):
        ex, ey = x + 14 + k * (w - 26) // 5, y - 20 + (k * 17) % 40
        c.glow(ex, ey, 7, 0, 1, 3)


def coal_seam(c, x, y, w, h, n):
    mine.burning_seam(c, x, y, w, h, n)


def _crack(c, x, y, w, h, fill):
    """A torn hole in the rock; returns the mask of the inside."""
    f = y + h
    top, low = [], []
    for k in range(13):
        t = k / 12
        lift = math.sin(t * math.pi) ** 0.55
        top.append((x + t * w, y + 10 - lift * 58 + c.rng.randint(-4, 4)))
        low.append((x + t * w, y + 12 + lift * (f - y - 16) + c.rng.randint(-3, 3)))
    ring = top + low[::-1]
    cx, cy = x + w / 2, y
    c.poly([(cx + (px - cx) * 1.05, cy + (py - cy) * 1.12) for px, py in ring], BLACK)
    c.poly([(cx + (px - cx) * 1.03, cy + (py - cy) * 1.06) for px, py in ring], 15)
    before = c.array()
    c.poly(ring, fill)
    after = c.array()
    return after != before


def _inside_only(c, before, mask):
    a = c.array()
    a[~mask] = before[~mask]
    c.put(a)


def mine_crack(c, x, y, w, h, n):
    f = y + h
    mask = _crack(c, x, y, w, h, 17)
    before = c.array()
    c.rect(x, y - 60, w, f - y + 60, 17)
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    a = c.array()
    d = np.hypot((xx - x - w * 0.62) / 60.0, (yy - y + 12) / 44.0) + (bayer((c.h, c.w)) - 0.5) * 0.3
    a[mask & (d < 1.0)] = 16
    a[mask & (d < 0.6)] = 15
    c.put(a)
    for k in range(3):                                    # galleries far below, each with its timber
        yy0 = y - 38 + k * 24
        c.rect(x, yy0 + 16, w, 3, (33, 15, 16)[k])
        for bx in range(x + 8 + k * 9, x + w, 34):
            c.beam(bx, yy0, 4, 17, WOOD, False)
            c.beam(bx - 5, yy0 - 3, 14, 3, WOOD, False)
    for k, ry in enumerate((y - 14, y - 8)):               # a stretch of track hanging in the air
        c.line(x - 4, ry + 4, x + w * 0.66, ry + 14, 13, 2)
    for k in range(9):
        c.line(x + 4 + k * 12, y - 14 + k, x + 6 + k * 12, y + 4 + k, 6, 3)
    c.chain(x + int(w * 0.62), y - 58, y - 24)
    _lantern(c, x + int(w * 0.62), y - 20)
    c.glow(x + int(w * 0.62), y - 15, 5, 31, 30, 1)
    _inside_only(c, before, mask)


def forest_crack(c, x, y, w, h, n):
    f = y + h
    mask = _crack(c, x, y, w, h, 16)
    before = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    a = c.array()
    d = (yy - y + 50) / 90.0 + (bayer((c.h, c.w)) - 0.5) * 0.25
    a[mask] = 16
    a[mask & (d > 0.45)] = 14
    a[mask & (d > 0.8)] = 22
    c.put(a)
    for k in range(6):
        tx = x + 10 + k * (w - 20) // 5
        c.rect(tx, y - 60, 5 + k % 2 * 3, 82 + k % 3 * 6, (17, 18, 8)[k % 3])
        c.rect(tx, y - 60, 1, 82 + k % 3 * 6, 14)
    _post(c, x + w // 3, y + 24, True, 36)
    c.glow(x + w // 3 + 8, y - 2, 6, 31, 30, 1)
    _post(c, x + int(w * 0.7), y + 10, True, 24)
    _amber(c, x + w - 48, y + 14, 22, 16)
    for k in range(5):
        _fern(c, x + 20 + k * 34, y + 32, 10)
    _inside_only(c, before, mask)
    for k in range(4):
        gx = x + 6 + k * (w - 12) // 3
        _root(c, [(gx, y - 58), (gx + (-14, 12, -10, 14)[k], y - 20), (gx + (-20, 6, 8, 22)[k], f + 10)], 6, 2)


def vael_crack(c, x, y, w, h, n):
    f = y + h
    mask = _crack(c, x, y, w, h, 23)
    before = c.array()
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    a = c.array()
    d = np.hypot((xx - x - w / 2) / (w * 0.5), (yy - y + 8) / 52.0) + (bayer((c.h, c.w)) - 0.5) * 0.3
    a[mask] = 17
    a[mask & (d < 1.0)] = 23
    a[mask & (d < 0.6)] = 35
    a[mask & (d < 0.28)] = 34
    c.put(a)
    for k in range(4):                                    # white arches of the capital
        ax = x + 6 + k * 40
        c.rect(ax, y - 34, 5, 60, 33)
        c.rect(ax, y - 34, 1, 60, 12)
        c.d.arc([ax + 2, y - 52, ax + 44, y - 14], 180, 360, fill=33, width=4)
    for k in range(11):
        _strip(c, x + 10 + k * (w - 24) // 10, y - 58 + (k * 13) % 24, 24 + (k * 17) % 34, (10, 9, 10)[k % 3])
    _inside_only(c, before, mask)
    for k in range(5):
        _strip(c, x + 16 + k * 28, f - 20 + (k * 7) % 9, 16 + k % 3 * 5, 9)


def table_for_two(c, x, y, w, h, n):
    f = y + h
    _chair(c, x - 4, y + 22, (8, 6, 5), True, 13)
    _chair(c, x + w - 10, y + 22, (7, 5, 4), True, 13)
    _table(c, x + 16, y - 2, w - 32, h + 2, WOOD, 13)  # grey linen: her lamp makes it warm
    for k in (0, 1):
        bx = x + 34 + k * 60
        _bowl(c, bx, y + 16, 24, 2 if k == 0 else 14)
        c.rect(bx + 8, y + 11, 1, 9, 2)
        c.rect(bx + 7, y + 11, 3, 3, 2)
    c.rect(x + w // 2 - 5, y + 13, 11, 3, 2)
    _candle(c, x + w // 2, y + 14, 9)
    c.rect(x + w // 2 - 14, y + 26, 28, 4, 4)
    c.rect(x + w // 2 - 14, y + 26, 28, 1, 19)
    # Marks on the wall behind it: one for every supper.
    for k in range(48):
        c.rect(x - 60 + (k % 24) * 10 + (k // 24) * 3, y - 78 + (k // 24) * 13, 1, 8, 10 if k % 5 else 12)


def keeper_seat(c, x, y, w, h, n):
    """A chair, a blanket, and a ring of stones like the hearth upstairs."""
    f = y + h
    for k in range(12):
        a = math.tau * k / 12
        sx, sy = x + w / 2 + math.cos(a) * 44, y + 10 + math.sin(a) * 15
        c.disc(sx, sy, 7, BLACK, 5)
        c.disc(sx, sy - 1, 6, 33, 4)
        c.disc(sx - 1, sy - 2, 3, 12, 2)
    c.disc(x + w / 2, y + 10, 34, 18, 9)
    for k in range(7):
        c.glow(x + 24 + k * 8, y + 10 + (k % 2) * 3, 5, 0, 2, 3)
    cx = x + w // 2 - 11
    c.rect(cx - 2, y - 38, 26, 44, BLACK)                  # high back, worn arms
    c.box(cx, y - 36, 22, 34, (8, 6, 5))
    for k in range(3):
        c.rect(cx + 4 + k * 6, y - 32, 3, 24, 7)
    c.rect(cx - 4, y - 10, 30, 14, BLACK)
    c.box(cx - 3, y - 9, 28, 11, (8, 6, 5))
    c.rect(cx - 1, y - 8, 24, 9, 21)
    for k in range(4):
        c.rect(cx + 1 + k * 6, y - 8, 2, 9, 4)
    c.d.arc([cx - 8, y - 2, cx + 30, y + 14], 20, 160, fill=6, width=3)


LAND = {name: fn for name, fn in globals().items() if callable(fn) and not name.startswith("_") and fn.__module__ == __name__ and fn.__code__.co_argcount == 6 and name != "book_well"}


# --- free-standing solids ---------------------------------------------------------------------------

def solid(kind, w, h, number):
    if kind == "boulder":
        return mine.solid(kind, w, h, 3)
    if kind in ("barrels", "table"):
        return ruins.solid(kind, w, h, 2)
    pw, ph = w * T, h * T
    rise = {"logs": 14, "sideboard": 30, "shelf_low": 18, "stump": 12}[kind]
    c = Canvas(pw + 4, ph + rise + 4, CLEAR, "%s%d%d" % (kind, w, h))
    x, y, f = 2, rise, rise + ph
    if kind == "logs":
        for r in range(4):
            for k in range(pw // 13 - r // 2):
                xx, yy = x + 7 + k * 13 + (r % 2) * 6, f - 7 - r * 11
                c.disc(xx, yy, 7, BLACK)
                c.disc(xx, yy, 6, (6, 5, 7)[(r + k) % 3])
                c.disc(xx, yy, 5, (4, 20, 5)[(r * 2 + k) % 3])
                c.ring(xx, yy, 3, 5, 1)
    elif kind == "sideboard":
        c.box(x, y - 26, pw, 24, OLD)
        for k in range(4):
            c.disc(x + 7 + k * 11, y - 14, 4, (24, 9, 4, 24)[k])
            c.disc(x + 7 + k * 11, y - 14, 2, (13, 12, 5, 13)[k])
        c.box(x, y - 2, pw, ph + 2, (8, 6, 5))
        c.rect(x + pw // 2, y, 1, ph, 18)
        c.dot(x + pw // 2 - 4, y + 7, 1)
        c.dot(x + pw // 2 + 4, y + 7, 1)
    elif kind == "shelf_low":
        c.box(x, y - 14, pw, ph + 14, OLD)
        c.rect(x + 2, y - 12, pw - 4, 10, 18)
        for k in range(pw // 5):
            c.rect(x + 3 + k * 5, y - 11 + (k * 3) % 3, 4, 9, (21, 23, 22, 4, 8)[k % 5])
        c.rect(x + 2, y + 1, pw - 4, 9, 18)
        c.box(x + 6, y + 3, 9, 7, (6, 4, 1))
    elif kind == "stump":
        c.poly([(x + 1, f), (x + 5, y + 8), (x + pw - 6, y + 8), (x + pw - 1, f)], 7)
        c.disc(x + pw // 2, y + 6, pw // 2 - 4, 6, 7)
        c.disc(x + pw // 2, y + 5, pw // 2 - 6, 5, 5)
        c.ring(x + pw // 2, y + 5, 6, 7, 1, 3)
        c.line(x + 8, y + 12, x + 6, f - 2, 5, 2)
    c.outline()
    return c


# --- things with a life of their own (scripts draw these) -----------------------------------------------

def _bowl_stand(lit):
    c = Canvas(30, 34, CLEAR, "bowl")
    for k in (-1, 0, 1):
        c.line(15, 22, 15 + k * 9, 31, 13, 2)
    c.d.pieslice([2, 4, 27, 30], 0, 180, fill=15)
    c.rect(2, 16, 26, 3, 13)
    c.rect(2, 16, 26, 1, 11)
    c.disc(15, 17, 10, 17 if not lit else 3, 2)
    if lit:
        for k in (-5, 0, 5):
            _flame(c, 15 + k, 17, 0.55 if k else 0.85)
    c.outline()
    return c


def _echo():
    """A bent pipe of old brick with a cup at its mouth: one leans close and hears the inn."""
    c = Canvas(30, 48, CLEAR, "echo")
    for r in range(6):
        c.box(9 + (r % 2), 2 + r * 6, 13, 6, (8, 6, 5) if r % 2 else (8, 7, 6))
    c.disc(15, 38, 12, 14, 7)
    c.disc(15, 36, 11, 13, 6)
    c.disc(15, 36, 8, 18, 4)
    c.disc(15, 36, 4, 3, 2)
    c.rect(4, 42, 23, 4, 14)
    c.rect(4, 42, 23, 1, 12)
    c.outline()
    return c


def _shutter(number, side=False):
    c = ruins._shutter(2, side) if number == 1 else ruins._shutter(5, side)
    return c


def extras():
    out = {"cellar_bowl_cold": _bowl_stand(False), "cellar_bowl_lit": _bowl_stand(True), "cellar_echo": _echo()}
    for number in (1, 2):
        out["cellar_shutter_%d" % number] = _shutter(number)
        out["cellar_shutter_side_%d" % number] = _shutter(number, True)
    return out
