"""D1 (F3): the things in the painted Mine rooms: landmarks, free-standing solids, small dressing,
door frames and the dark foreground. Drawn on a mine_canvas.Canvas with palette indices."""
import math

import numpy as np

from mine_canvas import BLACK, CLEAR, Canvas

T = 16
WOOD = (8, 6, 5)
OLD_WOOD = (18, 8, 7)
IRON = (16, 15, 13)
STEEL = (15, 13, 11)
RUST = (7, 6, 4)
BRASS = (6, 4, 1)
STONE = (15, 13, 11)
DARK_STONE = (17, 15, 33)
COAL = (18, 17, 15)
OVERHANG = 14


# --- helpers ----------------------------------------------------------------------------------------

def _crate(c, x, y, w, h, wood=WOOD):
    c.rect(x - 1, y - 1, w + 2, h + 2, BLACK)
    top = max(h // 3, 4)
    c.rect(x, y, w, top, wood[2])
    c.rect(x, y + top, w, h - top, wood[1])
    c.rect(x, y + top, w, 1, BLACK)
    for px in range(x + 5, x + w - 2, 6):
        c.rect(px, y, 1, top, wood[1])
        c.rect(px, y + top + 1, 1, h - top - 1, wood[0])
    c.line(x + 1, y + top + 2, x + w - 2, y + h - 2, wood[2], 2)
    c.rect(x, y + h - 2, w, 2, wood[0])
    c.rect(x, y + top, 2, h - top, wood[2])
    c.rect(x + w - 2, y + top, 2, h - top, wood[0])


def _barrel(c, x, y, w=12, h=16, mark=None):
    c.d.rounded_rectangle([x - 1, y - 1, x + w, y + h], 4, fill=BLACK)
    c.d.rounded_rectangle([x, y, x + w - 1, y + h - 1], 3, fill=WOOD[1])
    c.rect(x + 2, y + 2, 2, h - 4, WOOD[2])
    c.rect(x + w - 3, y + 2, 2, h - 4, WOOD[0])
    for by in (y + 3, y + h - 5):
        c.rect(x, by, w, 2, IRON[2])
        c.rect(x + w // 2, by, w - w // 2, 2, IRON[1])
    c.disc(x + w // 2 - 0.5, y + 1, w // 2 - 2, WOOD[0], 2)
    if mark is not None:
        c.rect(x + w // 2 - 2, y + h // 2 - 1, 4, 3, mark)


def _candle(c, x, y, tall=6):
    c.rect(x - 1, y - tall, 3, tall, 9)
    c.rect(x + 1, y - tall, 1, tall, 10)
    c.dot(x, y - tall - 1, BLACK)
    c.rect(x, y - tall - 4, 1, 3, 30)
    c.dot(x, y - tall - 2, 31)
    c.rect(x - 2, y - 1, 5, 1, 10)


def _lantern(c, x, y, lit=True):
    c.rect(x, y - 5, 1, 5, 13)
    c.rect(x - 3, y, 7, 9, BLACK)
    c.rect(x - 2, y + 1, 5, 7, 30 if lit else 16)
    if lit:
        c.rect(x - 1, y + 2, 3, 5, 31)
    c.rect(x - 3, y, 7, 1, 13)
    c.rect(x - 3, y + 8, 7, 1, 15)


def _paper(c, x, y, w=5, h=6, seal=False):
    c.rect(x, y, w, h, 9)
    c.rect(x + w - 1, y, 1, h, 10)
    for k in range(y + 1, y + h - 1, 2):
        c.rect(x + 1, k, w - 2, 1, 12)
    if seal:
        c.dot(x + w - 2, y + h - 2, 3)


def _book(c, x, y, w=12, h=8):
    c.rect(x - 1, y - 1, w + 2, h + 2, BLACK)
    c.rect(x, y, w, h, 9)
    c.rect(x + w // 2, y, 1, h, 12)
    for k in range(y + 2, y + h - 1, 2):
        c.rect(x + 1, k, w // 2 - 2, 1, 12)
        c.rect(x + w // 2 + 2, k, w // 2 - 3, 1, 12)


def _skull(c, x, y):
    c.disc(x, y, 3, 9)
    c.rect(x - 1, y + 2, 3, 2, 10)
    c.dot(x - 1, y, BLACK)
    c.dot(x + 1, y, BLACK)


def _tool(c, x, y, tall=20, head="pick"):
    c.line(x, y, x + 4, y - tall, BLACK, 3)
    c.line(x, y, x + 4, y - tall, 5, 1)
    if head == "pick":
        c.line(x - 3, y - tall + 3, x + 11, y - tall + 2, BLACK, 4)
        c.line(x - 3, y - tall + 3, x + 11, y - tall + 2, 13, 2)
    else:
        c.poly([(x + 1, y - tall - 6), (x + 8, y - tall - 5), (x + 7, y - tall + 4), (x + 2, y - tall + 3)], BLACK)
        c.poly([(x + 2, y - tall - 5), (x + 7, y - tall - 4), (x + 6, y - tall + 3), (x + 3, y - tall + 2)], 13)


def _crystal_coal(c, x, y, size, ramp=(18, 16, 13), spark=29):
    """Faceted coal sticking out of the rock."""
    c.poly([(x, y - size), (x + size * 0.8, y - size * 0.3), (x + size * 0.5, y + size * 0.6), (x - size * 0.6, y + size * 0.5), (x - size * 0.8, y - size * 0.2)], BLACK)
    c.poly([(x, y - size + 1), (x + size * 0.65, y - size * 0.3), (x, y), (x - size * 0.6, y - size * 0.2)], ramp[1])
    c.poly([(x, y), (x + size * 0.65, y - size * 0.3), (x + size * 0.4, y + size * 0.5)], ramp[0])
    c.line(x - size * 0.6, y - size * 0.2, x, y - size + 1, ramp[2])
    c.line(x, y - size + 1, x, y, ramp[2])
    if spark is not None and c.rng.random() < 0.5:
        c.dot(int(x - size * 0.2), int(y - size * 0.6), spark)


def _ember_seam(c, points, wide=3):
    c.d.line(points, fill=3, width=wide + 2)
    c.d.line(points, fill=2, width=wide)
    if wide > 1:
        c.d.line(points, fill=1, width=max(1, wide - 2))
    for px, py in points[1:-1:2]:
        c.dot(int(px), int(py), 30)


def _jagged(c, x0, y0, x1, y1, steps=8, wild=5):
    points = [(x0, y0)]
    for k in range(1, steps):
        t = k / steps
        points.append((x0 + (x1 - x0) * t + c.rng.randint(-wild, wild), y0 + (y1 - y0) * t + c.rng.randint(-wild, wild)))
    points.append((x1, y1))
    return points


def _figure(c, x, y, ramp=STONE, tall=56, lantern=False, crowned=False):
    """Stone statue of a robed person; feet at (x, y)."""
    d, m, l = ramp
    h = tall
    c.poly([(x - h * 0.26, y), (x - h * 0.17, y - h * 0.62), (x, y - h * 0.78), (x + h * 0.17, y - h * 0.62), (x + h * 0.26, y)], BLACK)
    c.poly([(x - h * 0.24, y - 1), (x - h * 0.15, y - h * 0.6), (x, y - h * 0.75), (x + h * 0.15, y - h * 0.6), (x + h * 0.24, y - 1)], m)
    c.poly([(x + 2, y - 1), (x + 3, y - h * 0.7), (x + h * 0.15, y - h * 0.6), (x + h * 0.24, y - 1)], d)
    c.line(x - h * 0.22, y - 2, x - h * 0.14, y - h * 0.59, l, 2)
    for k in (-0.1, 0.02, 0.12):
        c.line(x + h * k * 1.5, y - 2, x + h * k, y - h * 0.45, d)
    c.disc(x, y - h * 0.84, h * 0.13, BLACK)
    c.disc(x, y - h * 0.84, h * 0.11, m)
    c.disc(x + 1, y - h * 0.81, h * 0.07, 18)
    c.d.arc([x - h * 0.11, y - h * 0.95, x + h * 0.11, y - h * 0.73], 170, 300, fill=l, width=2)
    if crowned:
        for k in (-2, 0, 2):
            c.poly([(x + k * 2 - 2, y - h * 0.94), (x + k * 2, y - h * 1.06), (x + k * 2 + 2, y - h * 0.94)], l)
    # Arms.
    c.line(x - h * 0.15, y - h * 0.56, x - h * 0.02, y - h * 0.38, BLACK, 7)
    c.line(x - h * 0.15, y - h * 0.56, x - h * 0.02, y - h * 0.38, l, 4)
    if lantern:
        c.line(x + h * 0.14, y - h * 0.56, x + h * 0.32, y - h * 0.6, BLACK, 7)
        c.line(x + h * 0.14, y - h * 0.56, x + h * 0.32, y - h * 0.6, m, 4)
        _lantern(c, int(x + h * 0.34), int(y - h * 0.52))
    else:
        c.line(x + h * 0.15, y - h * 0.56, x + h * 0.02, y - h * 0.38, BLACK, 7)
        c.line(x + h * 0.15, y - h * 0.56, x + h * 0.02, y - h * 0.38, d, 4)


def _plinth(c, x, y, w, h, ramp=STONE):
    c.rect(x - 1, y - 1, w + 2, h + 2, BLACK)
    c.box(x, y, w, h, ramp)
    c.box(x + 3, y + 4, w - 6, h - 8, (ramp[0], ramp[0], ramp[1]))


# --- floor ------------------------------------------------------------------------------------------

def rails(c, x0, y0, x1, y1):
    """Track along a row or a column of tiles (tile coordinates, both ends included)."""
    if y0 == y1:
        y = y0 * T + 8
        a, b = x0 * T, (x1 + 1) * T
        for x in range(a + 2, b - 2, 9):
            c.rect(x - 1, y - 9, 6, 18, 18)
            c.rect(x, y - 8, 4, 16, 8)
            c.rect(x, y - 8, 2, 16, 7)
        for ry in (y - 6, y + 4):
            c.rect(a, ry + 1, b - a, 2, 18)
            c.rect(a, ry - 1, b - a, 2, 13)
            c.rect(a, ry - 1, b - a, 1, 11)
            for x in range(a + 3, b, 31):
                c.rect(x, ry - 1, 4, 1, 6)
    else:
        x = x0 * T + 8
        a, b = y0 * T, (y1 + 1) * T
        for y in range(a + 2, b - 2, 9):
            c.rect(x - 9, y - 1, 18, 6, 18)
            c.rect(x - 8, y, 16, 4, 8)
        for rx in (x - 6, x + 4):
            c.rect(rx, a, 2, b - a, 13)
            c.rect(rx, a, 1, b - a, 11)


def _puddle(c, x, y, w=54, h=22):
    pts = []
    for k in range(24):
        a = math.tau * k / 24
        r = 0.86 + 0.14 * math.sin(a * 3 + x)
        pts.append((x + math.cos(a) * w / 2 * r, y + math.sin(a) * h / 2 * r))
    c.poly([(px, py + 1) for px, py in pts], 33)
    c.poly(pts, 16)
    c.poly([(x + (px - x) * 0.8, y + (py - y) * 0.75) for px, py in pts], 23)
    for k in range(4):
        ly = y - h // 4 + k * h // 6
        lx = x - w // 5 + c.rng.randint(-8, 8)
        c.rect(lx, ly, c.rng.randint(6, 16), 1, 34 if k % 2 else 28)


def emblem(c, desc, number):
    """The Guild's sign in the floor: a hearth flame in a ring of picks."""
    if desc[0] == "rect":
        _, x0, y0, x1, y1 = desc
        x, y, r = (x0 + x1 + 1) * 8, (y0 + y1 + 1) * 8, min(x1 - x0, y1 - y0) * 8
    else:
        _, cx, cy, rx, ry = desc
        x, y, r = cx * T + 8, cy * T + 8, min(rx, ry) * T
    light = 13 if number < 3 else 33
    for rr in (r - 4, r - 14):
        c.ring(x, y, rr, light, 2)
        c.ring(x, y + 1, rr - 2, 18, 1)
    for k in range(12):
        a = math.tau * k / 12
        c.line(x + math.cos(a) * (r - 13), y + math.sin(a) * (r - 13), x + math.cos(a) * (r - 5), y + math.sin(a) * (r - 5), light, 2)
    s = r * 0.55
    c.poly([(x, y - s), (x + s * 0.5, y), (x + s * 0.32, y + s * 0.6), (x - s * 0.32, y + s * 0.6), (x - s * 0.5, y), (x - s * 0.15, y - s * 0.2)], light)
    c.poly([(x, y - s * 0.4), (x + s * 0.25, y + s * 0.15), (x, y + s * 0.5), (x - s * 0.25, y + s * 0.15)], 18)
    c.line(x - s * 0.8, y + s * 0.9, x + s * 0.8, y + s * 0.9, light, 2)


def floor_decor(c, room, number):
    for entry in room["decor"]:
        kind, x, y = entry[0], entry[1] * T + 8, entry[2] * T + 8
        if kind == "rails":
            rails(c, *entry[1:])
        elif kind == "puddle":
            _puddle(c, x, y)
        elif kind == "cracks":
            for k in range(5):
                a = math.tau * k / 5 + 0.4
                _ember_seam(c, _jagged(c, x, y, x + math.cos(a) * 46, y + math.sin(a) * 26, 6, 4), 3 if k % 2 else 2)
        elif kind == "channel":
            c.rect(x - 8, y - 8, 150, 13, 18)
            c.rect(x - 8, y - 6, 150, 9, 23)
            for k in range(12):
                c.rect(x - 6 + k * 12, y - 4 + (k * 5) % 6, 7, 1, 34 if k % 3 == 0 else 28)
            c.rect(x - 8, y - 8, 150, 1, 13)
        elif kind == "rubble":
            c.shadow(x - 22, y - 4, 44, 16)
            c.heap(x - 18, y - 12, 36, 18, (15, 13, 11) if number < 3 else COAL, 5)
        elif kind == "papers":
            for k in range(6):
                _paper(c, x + c.rng.randint(-26, 26), y + c.rng.randint(-12, 12), 6, 5, k == 0)
        elif kind == "boots":
            for k in (0, 7):
                c.rect(x + k, y - 6, 4, 7, 8)
                c.rect(x + k, y, 6, 3, 7)
                c.rect(x + k, y + 3, 6, 1, BLACK)
        elif kind == "bones":
            c.shadow(x - 14, y - 4, 32, 12)
            for k in range(4):
                c.line(x - 8 + k * 5, y - 3, x - 5 + k * 5, y + 5, 10, 2)
            c.line(x - 10, y + 1, x + 10, y, 9, 2)
            _skull(c, x + 14, y - 1)
        elif kind == "chain_pile":
            c.shadow(x - 18, y - 6, 40, 18)
            for k in range(26):
                a = k * 1.1
                px, py = x + math.cos(a) * (15 - k * 0.4), y + math.sin(a) * (7 - k * 0.2) - k * 0.15
                c.ring(px, py, 3, BLACK, 2)
                c.ring(px, py - 1, 2, 13 if k % 3 else 6)
        elif kind == "eggs_old":
            for k in range(5):
                px, py = x + k * 9 - 18, y + (k * 7) % 11 - 4
                c.d.arc([px - 5, py - 6, px + 5, py + 5], 20, 220, fill=33, width=2)
                c.disc(px, py + 3, 4, 17, 2)
        elif kind == "fuse_rolls":
            for k in range(3):
                c.disc(x + k * 15, y - (k % 2) * 6, 7, BLACK, 6)
                c.ring(x + k * 15, y - (k % 2) * 6, 6, 4, 2, 5)
                c.disc(x + k * 15, y - (k % 2) * 6, 2, 8)
        elif kind == "bucket":
            c.rect(x - 5, y - 8, 11, 11, BLACK)
            c.box(x - 4, y - 7, 9, 9, IRON)
            c.rect(x - 4, y - 7, 9, 2, 18)


# --- holes ------------------------------------------------------------------------------------------

def pit(c, kind, x, y, w, h, number):
    """A hole with real depth: the far (northern) wall of it shows, layer under layer."""
    rng = c.rng
    lip = {1: (7, 6), 2: (15, 13), 3: (16, 15)}[number]
    if kind == "lake":
        c.rect(x - 2, y - 2, w + 4, h + 4, lip[0])
        c.rect(x, y, w, h, 16)
        yy, xx = np.mgrid[0:c.h, 0:c.w]
        a = c.array()
        inside = (xx >= x + 2) & (xx < x + w - 2) & (yy >= y + 3) & (yy < y + h - 2)
        deep = inside & (((xx - x - w / 2) / (w * 0.42)) ** 2 + ((yy - y - h / 2) / (h * 0.4)) ** 2 < 1)
        a[inside] = 23
        a[deep] = 17
        c.put(a)
        for _ in range(26):
            lx, ly = x + rng.randint(4, w - 22), y + rng.randint(5, h - 5)
            c.rect(lx, ly, rng.randint(4, 16), 1, rng.choice([28, 34, 33]))
        c.rect(x, y, w, 2, lip[1])
        _boat(c, x + 34, y + 30)
        return
    # Ragged rim.
    c.rect(x - 3, y - 3, w + 6, h + 6, lip[0])
    c.rect(x - 3, y - 3, w + 6, 1, lip[1])
    for k in range(x - 2, x + w + 2, 7):
        c.rect(k, y - 3 + rng.randint(0, 1), rng.randint(3, 6), 2, lip[1])
    c.rect(x, y, w, h, 18)
    # The far side going down in steps, each narrower and darker.
    tones = {1: (6, 7, 8), 2: (33, 15, 16), 3: (15, 16, 17)}[number]
    top = y
    for i, tone in enumerate(tones):
        deep = max(6, h // 6)
        inset = i * max(3, w // 26)
        c.rect(x + inset, top, w - inset * 2, deep, tone)
        c.rect(x + inset, top, w - inset * 2, 1, lip[1] if i == 0 else tones[max(i - 1, 0)])
        for _ in range(w // 9):
            bx = x + inset + rng.randint(0, max(w - inset * 2 - 8, 1))
            c.rect(bx, top + rng.randint(1, deep - 2), rng.randint(3, 8), 1, tones[min(i + 1, 2)] if i < 2 else 18)
        top += deep
    hot = kind in ("great_shaft", "chasm")
    if hot:
        yy, xx = np.mgrid[0:c.h, 0:c.w]
        from mine_canvas import bayer
        d = ((xx - x - w / 2) / (w * 0.46)) ** 2 + ((yy - y - h * 0.86) / (h * 0.42)) ** 2 + (bayer((c.h, c.w)) - 0.5) * 0.4
        inside = (xx >= x) & (xx < x + w) & (yy >= top - 4) & (yy < y + h)
        a = c.array()
        a[inside & (d < 1.0)] = 21
        a[inside & (d < 0.62)] = 3
        a[inside & (d < 0.32)] = 2
        a[inside & (d < 0.1)] = 1
        c.put(a)
    if kind in ("deep_well", "great_shaft"):
        # Ladders and beams across, the lowest one a thread.
        for i, (inset, ly) in enumerate(((w * 0.12, y + h * 0.3), (w * 0.24, y + h * 0.55))):
            c.beam(int(x + inset), int(ly), int(w - inset * 2), 5 - i * 2, OLD_WOOD if i else WOOD, False)
        lx = int(x + w * 0.78)
        for ly in range(y + 2, y + h - 8, 5):
            c.rect(lx, ly, 9, 1, 6 if ly < y + h * 0.5 else 8)
        c.rect(lx, y - 2, 1, h - 6, 5)
        c.rect(lx + 8, y - 2, 1, h - 6, 7)
    if kind == "chasm":
        for ox in (int(w * 0.18), int(w * 0.82)):
            c.chain(x + ox, y - 30, y + h, STEEL)
        # The chain bridge that fell: planks still hanging on the far side.
        for k in range(9):
            c.rect(x + 40 + k * 20, y + 6 + int(10 * math.sin(k / 8 * math.pi)), 13, 4, WOOD[k % 2])
            c.rect(x + 40 + k * 20, y + 6 + int(10 * math.sin(k / 8 * math.pi)), 13, 1, WOOD[2])
        for k in range(160):
            c.rect(x + 36 + k, y + 3 + int(10 * math.sin(k / 160 * math.pi)), 1, 1, 13)
    c.rect(x, y + h - 1, w, 1, lip[0])


def _boat(c, x, y):
    c.poly([(x - 22, y - 4), (x + 24, y - 6), (x + 16, y + 7), (x - 15, y + 7)], BLACK)
    c.poly([(x - 20, y - 3), (x + 21, y - 5), (x + 14, y + 5), (x - 13, y + 5)], 6)
    c.poly([(x - 15, y - 2), (x + 15, y - 3), (x + 9, y + 2), (x - 9, y + 2)], 8)
    c.line(x - 20, y - 3, x + 21, y - 5, 4)
    c.rect(x - 4, y - 3, 3, 6, 5)
    c.line(x + 6, y + 8, x + 26, y - 14, 5, 2)


# --- walls ------------------------------------------------------------------------------------------

def _north_free(room, number):
    """x ranges (px) of the northern wall that nothing else uses."""
    taken = []
    kind, x, y, w, _h = room["land"]
    if y <= 5 and not room.get("land_pit"):
        taken.append((x * T - 6, (x + w) * T + 6))
    for entry in room["decor"]:
        if entry[0] in ("chains", "pipes_wall", "clothesline", "lockers", "maps", "banner", "clock", "pots", "sign", "shovels"):
            wide = {"pipes_wall": 96, "clothesline": 80, "lockers": 60, "maps": 46}.get(entry[0], 20)
            taken.append((entry[1] * T - 6, entry[1] * T + wide))
    return taken


def wall_dressing(c, room, number, wall, face, doors):
    """What the miners built against the northern face: timber sets on floor 1, pipes and iron on
    floor 2, buttresses and glowing seams on floor 3."""
    top_row = face.argmax(axis=0) if False else None
    taken = _north_free(room, number)
    for side, at, _k in doors:
        if side == "N":
            taken.append(((at - 3) * T, (at + 3) * T))
    h = c.h

    def foot(x):
        """y of the foot of the first tall face in this column, or None."""
        column = face[:, min(max(x, 0), c.w - 1)]
        hits = np.nonzero(column == 1)[0]
        for y in hits:
            if column[max(y - 30, 0)] >= 25 and y < h * 0.6:
                return int(y)
        return None

    def free(x0, x1):
        return all(b <= x0 or a >= x1 for a, b in taken)

    step = {1: 88, 2: 116, 3: 104}[number]
    x = 40 + c.rng.randrange(20)
    posts = []
    while x < c.w - 40:
        y = foot(x)
        if y is not None and free(x - 8, x + 14) and foot(x + 10) is not None and abs(foot(x + 10) - y) < 8:
            posts.append((x, y))
        x += step
    if number == 1:
        for x, y in posts:
            c.beam(x, y - 44, 8, 46, WOOD)
            c.rect(x - 2, y - 1, 12, 4, 15)
            c.rect(x - 2, y - 1, 12, 1, 13)
        for (x0, y0), (x1, y1) in zip(posts, posts[1:]):
            if x1 - x0 == step and free(x0, x1) and abs(y0 - y1) < 5:
                c.beam(x0 - 5, min(y0, y1) - 50, x1 - x0 + 18, 8, WOOD)
                c.slanted(x0 + 9, y0 - 26, x0 + 24, y0 - 42, 4)
                c.slanted(x1 - 2, y1 - 26, x1 - 17, y1 - 42, 4)
                if c.rng.random() < 0.6:
                    _lantern(c, (x0 + x1) // 2 + 4, min(y0, y1) - 36)
    elif number == 2:
        for x, y in posts:
            c.metal(x, y - 46, 10, 48, IRON)
            c.rect(x - 2, y - 2, 14, 4, 13)
        for (x0, y0), (x1, y1) in zip(posts, posts[1:]):
            if x1 - x0 == step and free(x0, x1) and abs(y0 - y1) < 5:
                c.pipe(x0 + 11, y0 - 36, x1, y0 - 36, 3, (16, 13, 11))
                c.pipe(x0 + 11, y0 - 26, x1, y0 - 26, 2, RUST)
                if c.rng.random() < 0.7:
                    vx = (x0 + x1) // 2
                    c.disc(vx, y0 - 31, 5, BLACK)
                    c.ring(vx, y0 - 31, 4, 3, 2)
                    c.dot(vx, y0 - 31, 11)
        # Water running down the rock.
        for _ in range(4):
            x = c.rng.randrange(40, c.w - 40)
            y = foot(x)
            if y is not None and free(x - 3, x + 4):
                c.rect(x, y - 44, 2, 46, 23)
                c.rect(x, y - 44, 1, 46, 28)
                for k in range(y - 40, y, 7):
                    c.dot(x, k, 29)
    else:
        for x, y in posts:
            c.poly([(x - 9, y + 3), (x - 5, y - 50), (x + 13, y - 50), (x + 17, y + 3)], BLACK)
            c.poly([(x - 7, y + 2), (x - 4, y - 48), (x + 12, y - 48), (x + 15, y + 2)], 16)
            c.poly([(x - 7, y + 2), (x - 4, y - 48), (x, y - 48), (x - 2, y + 2)], 15)
            for k in range(y - 40, y, 10):
                c.rect(x - 6, k, 21, 1, 18)
        for _ in range(5):
            x = c.rng.randrange(40, c.w - 60)
            y = foot(x)
            if y is not None and free(x - 4, x + 34):
                _ember_seam(c, _jagged(c, x, y - 40, x + c.rng.randint(14, 34), y - 6, 6, 4), c.rng.choice([1, 2, 3]))


def wall_decor(c, room, number):
    for entry in room["decor"]:
        kind, x, y = entry[0], entry[1] * T, entry[2] * T
        if kind == "sign":
            c.beam(x + 6, y - 8, 4, 26, WOOD)
            c.rect(x - 5, y - 13, 28, 15, BLACK)
            c.plank_wall(x - 4, y - 12, 26, 13, (7, 6, 5), 40)
            c.rect(x, y - 8, 12, 2, 8)
            c.poly([(x + 12, y - 11), (x + 19, y - 6), (x + 12, y - 2)], 8)
        elif kind == "helmets":
            c.beam(x - 4, y - 30, 40, 4, WOOD)
            for k in range(3):
                hx = x + 2 + k * 13
                c.disc(hx, y - 20, 5, BLACK)
                c.disc(hx, y - 21, 4, (13, 6, 4)[k])
                c.rect(hx - 6, y - 19, 12, 2, (11, 5, 1)[k])
        elif kind == "clothesline":
            for k in range(76):
                c.dot(x + k, y - 24 + int(5 * math.sin(k / 76 * math.pi)), 10)
            for k, (colour, dark) in enumerate(((9, 10), (3, 21), (24, 13), (4, 6))):
                cx = x + 8 + k * 17
                cy = y - 23 + int(5 * math.sin((8 + k * 17) / 76 * math.pi))
                c.rect(cx - 1, cy, 12, 14 - (k % 2) * 4, BLACK)
                c.rect(cx, cy, 10, 13 - (k % 2) * 4, colour)
                c.rect(cx + 7, cy, 3, 13 - (k % 2) * 4, dark)
                c.dot(cx + 2, cy - 1, 5)
        elif kind == "chains":
            for k in range(3):
                c.chain(x + 4 + k * 9, max(y - 62, 0), y - 8 + (k * 11) % 17, STEEL if k != 1 else (7, 6, 5))
            c.line(x + 13, y + 2, x + 13, y + 7, 13, 2)
            c.d.arc([x + 8, y + 2, x + 17, y + 11], 0, 200, fill=11, width=2)
        elif kind == "lockers":
            for k in range(4):
                c.metal(x + k * 14, y - 30, 12, 32, IRON, False)
                c.rect(x + k * 14 + 3, y - 26, 6, 1, 18)
                c.rect(x + k * 14 + 3, y - 23, 6, 1, 18)
                c.rect(x + k * 14 + 9, y - 14, 1, 3, 1)
            c.rect(x + 28, y - 30, 12, 32, 18)
            c.rect(x + 31, y - 20, 6, 12, 7)
        elif kind == "cobweb":
            for k in range(6):
                c.line(x, y - 20, x + 26 - k * 3, y - 20 + k * 6, 33)
            for r in (8, 15, 22):
                c.d.arc([x - r, y - 20 - r, x + r, y - 20 + r], 0, 80, fill=33)
        elif kind == "pipes_wall":
            c.pipe(x, y - 40, x + 92, y - 40, 4, (16, 13, 11))
            c.pipe(x + 18, y - 40, x + 18, y - 2, 3, RUST)
            c.pipe(x + 66, y - 58, x + 66, y - 2, 4, (16, 13, 11))
            c.disc(x + 42, y - 40, 8, BLACK)
            c.disc(x + 42, y - 40, 6, 9)
            c.line(x + 42, y - 40, x + 45, y - 43, 25)
            c.ring(x + 42, y - 40, 7, 4, 2)
            c.ring(x + 18, y - 24, 5, 3, 2)
        elif kind == "signal":
            c.beam(x + 6, y - 44, 4, 50, WOOD)
            c.rect(x + 1, y - 52, 14, 22, BLACK)
            c.rect(x + 2, y - 51, 12, 20, 16)
            c.disc(x + 8, y - 46, 3, 25)
            c.disc(x + 8, y - 37, 3, 22)
        elif kind == "maps":
            for k, (w, h) in enumerate(((22, 18), (16, 14))):
                mx, my = x + k * 25, y - 34 + k * 5
                c.rect(mx - 1, my - 1, w + 2, h + 2, BLACK)
                c.rect(mx, my, w, h, 10)
                c.d.line(_jagged(c, mx + 2, my + 3, mx + w - 3, my + h - 4, 5, 3), fill=6)
                c.d.line(_jagged(c, mx + 3, my + h - 4, mx + w - 4, my + 4, 4, 2), fill=23)
                c.rect(mx + w // 2, my + h // 2, 2, 2, 25)
        elif kind == "pots":
            for k in range(3):
                c.line(x + k * 14, y - 44, x + k * 14, y - 36, 13)
                c.disc(x + k * 14, y - 30, 6, BLACK)
                c.disc(x + k * 14, y - 30, 5, (6, 13, 4)[k])
                c.disc(x + k * 14 - 1, y - 32, 2, (4, 11, 1)[k])
        elif kind == "banner":
            c.beam(x - 2, y - 20 if y > 40 else 10, 30, 3, WOOD)
            top = y - 17 if y > 40 else 13
            c.poly([(x, top), (x + 25, top), (x + 25, top + 40), (x + 18, top + 32), (x + 12, top + 44), (x + 6, top + 34), (x, top + 38)], BLACK)
            c.poly([(x + 1, top), (x + 24, top), (x + 24, top + 36), (x + 18, top + 29), (x + 12, top + 41), (x + 6, top + 31), (x + 1, top + 35)], 21)
            c.rect(x + 1, top, 3, 32, 3)
            c.poly([(x + 12, top + 6), (x + 17, top + 15), (x + 12, top + 22), (x + 7, top + 15)], 1)
        elif kind == "shovels":
            for k in range(4):
                _tool(c, x + k * 13, y, 24, "shovel" if k != 2 else "pick")
        elif kind == "clock":
            c.disc(x + 8, y - 30, 14, BLACK)
            c.disc(x + 8, y - 30, 12, 9)
            c.ring(x + 8, y - 30, 13, 4, 2)
            for k in range(12):
                a = math.tau * k / 12
                c.dot(int(x + 8 + math.cos(a) * 9), int(y - 30 + math.sin(a) * 9), BLACK)
            c.line(x + 8, y - 30, x + 8, y - 38, BLACK, 2)
            c.line(x + 8, y - 30, x + 13, y - 27, 3, 1)
        elif kind == "candles":
            c.disc(x + 8, y + 9, 9, 7, 4)
            for k, tall in enumerate((5, 8, 4, 6)):
                _candle(c, x + 2 + k * 4, y + 9 - (k % 2) * 2, tall)
        elif kind == "keepsakes":
            c.shadow(x - 8, y, 40, 16)
            c.rect(x, y + 4, 8, 6, 5)          # a toy horse, a cup, a boot, a locket
            c.rect(x + 7, y + 1, 4, 5, 5)
            c.rect(x + 1, y + 10, 2, 3, 6)
            c.rect(x + 6, y + 10, 2, 3, 6)
            c.rect(x + 16, y + 5, 6, 7, 24)
            c.rect(x + 22, y + 6, 2, 4, 24)
            c.disc(x + 29, y + 10, 2, 30)
            c.d.arc([x + 24, y + 2, x + 34, y + 12], 180, 360, fill=1)
        elif kind == "bowls":
            pass  # drawn on the tables
        elif kind in ("weights", "ledger"):
            pass  # part of the scale


# --- doors ------------------------------------------------------------------------------------------

def doors(c, number, found):
    """A frame in every doorway, so an exit reads as one from across the room."""
    ramp = {1: WOOD, 2: IRON, 3: (17, 16, 15)}[number]
    for side, at, _kind in found:
        mid = at * T
        if side in ("W", "E"):
            x = 14 if side == "W" else c.w - 24
            for y0, tall in ((mid - 32 - 34, 36), (mid + 32, 14)):
                if number == 2:
                    c.metal(x, y0, 10, tall, ramp)
                else:
                    c.beam(x, y0, 10, tall, ramp)
            c.beam(x - 3, mid - 32 - 40, 16, 7, ramp, False)
            _lantern(c, x + 5, mid - 32 - 28)
            edge = 0 if side == "W" else c.w - 14
            field = np.zeros((c.h, c.w), dtype=np.float32)
            for k in range(26):
                px = k if side == "W" else c.w - 1 - k
                field[mid - 32:mid + 32, px] = -2.4 * (1 - k / 26)
            c.shade_field(field)
        else:
            top = 6 if side == "N" else c.h - 30
            for x in (mid - 42, mid + 32):
                if number == 2:
                    c.metal(x, top + 8, 10, 52 if side == "N" else 26, ramp)
                else:
                    c.beam(x, top + 8, 10, 52 if side == "N" else 26, ramp)
            if side == "N":
                _lantern(c, mid - 37, 34)
                _lantern(c, mid + 37, 34)
            field = np.zeros((c.h, c.w), dtype=np.float32)
            for k in range(30):
                py = k if side == "N" else c.h - 1 - k
                field[py, mid - 32:mid + 32] = -2.4 * (1 - k / 30)
            c.shade_field(field)


def foreground(room, number, w, h, found):
    """Close to the eye, nearly black and out of focus: only over rock, corners and door lintels."""
    c = Canvas(w, h, CLEAR, room["name"])
    dark, edge = {1: (18, 8), 2: (18, 16), 3: (18, 17)}[number]
    taken = {side: at for side, at, _k in found}
    # Lintels Maren walks under.
    for side, at in taken.items():
        if side == "N":
            c.rect(at * T - 46, 2, 92, 13, BLACK)
            c.rect(at * T - 45, 3, 90, 11, {1: 6, 2: 15, 3: 16}[number])
            c.rect(at * T - 45, 3, 90, 2, {1: 5, 2: 13, 3: 15}[number])
            c.rect(at * T - 45, 11, 90, 3, {1: 8, 2: 16, 3: 17}[number])
    # Lower corners.
    rng = c.rng
    for left in (True, False):
        for k in range(5):
            r = 26 - k * 3 + rng.randint(-3, 3)
            x = (k * 17 - 6) if left else w - (k * 17 - 6)
            c.disc(x, h + 8 + k * 3, r, dark)
            c.d.arc([x - r, h + 8 + k * 3 - r, x + r, h + 8 + k * 3 + r], 200, 300, fill=edge, width=2)
    if "S" not in taken and number == 1:
        c.poly([(w * 0.3, h), (w * 0.33, h - 13), (w * 0.62, h - 15), (w * 0.64, h)], dark)
        c.line(w * 0.33, h - 13, w * 0.62, h - 15, edge, 2)
    if "S" not in taken and number == 2:
        c.rect(int(w * 0.25), h - 12, int(w * 0.5), 7, dark)
        c.rect(int(w * 0.25), h - 12, int(w * 0.5), 1, edge)
        for x in range(int(w * 0.28), int(w * 0.75), 60):
            c.rect(x, h - 15, 9, 15, dark)
    if "S" not in taken and number == 3:
        for k in range(12):
            x = w * 0.2 + k * w * 0.05
            c.poly([(x, h), (x + 10, h - rng.randint(8, 18)), (x + 24, h)], dark)
    # Something hanging in an upper corner.
    x = 30 if rng.random() < 0.5 else w - 34
    if number == 3:
        for k in range(3):
            c.chain(x + k * 7, 0, 26 + k * 9, (18, 18, 17))
    elif number == 1:
        c.line(x - 14, 0, x + 6, 30, dark, 3)
        c.line(x + 12, 0, x + 6, 30, dark, 2)
    return c


# --- landmarks --------------------------------------------------------------------------------------

def landmark(c, desc, number):
    """desc = (kind, x, y, w, h) in tiles. Stands on its footprint, rises over the wall behind it."""
    kind, x, y, w, h = desc
    px, py, pw, ph = x * T, y * T, w * T, h * T
    c.shadow(px - 14, py + ph - 16, pw + 30, 34, -2)
    LAND[kind](c, px, py, pw, ph, number)


def headframe(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 22, f - 26, w - 44, 26, BLACK)      # the shaft mouth
    c.rect(x + 24, f - 24, w - 48, 20, 17)
    c.rect(x + 30, f - 24, w - 60, 8, 28)          # daylight falling in
    c.rect(x + 34, f - 24, w - 68, 14, 29)
    c.beam(x + 16, f - 30, w - 32, 7, WOOD)
    for sx, tx in ((x + 2, x + 34), (x + w - 2, x + w - 34)):
        c.slanted(sx, f - 2, tx, y - 56, 9)
    for sx in (x + 24, x + w - 32):
        c.beam(sx, y - 56, 8, h + 52, WOOD)
    for k in range(4):
        yy = y - 44 + k * 24
        c.beam(x + 24, yy, w - 48, 5, WOOD, False)
        if k < 3:
            c.slanted(x + 32, yy + 6, x + w - 34, yy + 22, 3)
    c.beam(x + 14, y - 62, w - 28, 8, WOOD)
    c.gear(x + w // 2, y - 50, 19, 16, IRON)
    c.rect(x + w // 2 - 1, y - 34, 1, f - y + 14, 13)
    c.rect(x + w // 2 + 2, y - 34, 1, f - y + 14, 15)
    _barrel(c, x - 6, f - 18)


def crane(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 6, f - 24, 46, 24, IRON)
    c.gear(x + 28, f - 16, 13, 12, RUST)
    c.metal(x + 20, y - 40, 14, f - y + 16, STEEL)
    c.slanted(x + 27, y - 36, x + w + 34, y - 48, 9, (7, 6, 4) if n == 1 else IRON)
    c.slanted(x + 34, y + 6, x + 72, y - 40, 5, (7, 6, 4) if n == 1 else IRON)
    for k in range(6):
        c.line(x + 40 + k * 18, y - 44 - k, x + 48 + k * 18, y - 36 - k, BLACK)
    c.disc(x + w + 32, y - 46, 7, BLACK)
    c.disc(x + w + 32, y - 46, 5, 13)
    c.rect(x + w + 36, y - 44, 2, 60, 11)
    c.rect(x + w + 24, y + 14, 26, 19, BLACK)      # the hanging tub
    c.poly([(x + w + 25, y + 15), (x + w + 49, y + 15), (x + w + 45, y + 32), (x + w + 29, y + 32)], 15)
    c.rect(x + w + 25, y + 15, 24, 3, 11)
    c.heap(x + w + 26, y + 6, 22, 11, COAL, 3)
    c.rect(x + 60, f - 14, 60, 14, BLACK)
    c.heap(x + 58, f - 22, 64, 24, (15, 13, 11) if n == 1 else COAL, 6)


def bunkhouse(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 46, w, f - y + 44, (8, 7, 6), 9)
    c.poly([(x - 10, y - 42), (x + 12, y - 62), (x + w - 12, y - 62), (x + w + 10, y - 42)], BLACK)
    c.poly([(x - 7, y - 44), (x + 13, y - 60), (x + w - 13, y - 60), (x + w + 7, y - 44)], 8)
    for k in range(9):
        c.line(x + 10 + k * (w - 20) // 8, y - 60, x - 4 + k * (w + 8) // 8, y - 45, 7, 2)
    c.rect(x - 10, y - 43, w + 20, 3, 5)
    for k in range(2):                              # lit windows
        wx = x + 20 + k * 118
        c.rect(wx - 3, y - 30, 32, 24, BLACK)
        c.rect(wx - 1, y - 28, 28, 20, 1)
        c.rect(wx + 3, y - 25, 20, 14, 30)
        c.rect(wx + 12, y - 28, 2, 20, 8)
        c.rect(wx - 1, y - 19, 28, 2, 8)
        c.rect(wx - 4, y - 5, 34, 4, 5)
    c.rect(x + 72, y - 32, 38, f - y + 32, BLACK)   # the door, ajar
    c.rect(x + 74, y - 30, 34, f - y + 28, 2)
    c.rect(x + 78, y - 26, 26, f - y + 20, 1)
    c.plank_wall(x + 92, y - 30, 16, f - y + 29, (8, 6, 5), 6)
    c.rect(x + 70, f - 3, 44, 5, 13)
    _barrel(c, x + 4, f - 18)
    _crate(c, x + w - 42, f - 18, 22, 18)
    _tool(c, x + w - 14, f - 1, 26)


def guild_arch(c, x, y, w, h, n):
    f = y + h
    ramp = STONE if n < 3 else DARK_STONE
    c.rect(x + 14, y - 24, w - 28, f - y + 22, BLACK)
    c.disc(x + w // 2, y - 22, w // 2 - 14, BLACK)
    for k in range(5):
        c.rect(x + 20 + k * 3, f - 6 - k * 9, w - 40 - k * 6, 9, (17, 17, 18, 18, 18)[k])
    for sx in (x, x + w - 18):
        _plinth(c, sx, f - 14, 18, 14, ramp)
        c.box(sx + 2, y - 30, 14, f - y + 16, ramp)
        for k in range(y - 22, f - 16, 12):
            c.rect(sx + 2, k, 14, 1, ramp[0])
        c.box(sx - 2, y - 38, 22, 9, ramp)
    for k in range(13):
        a = math.pi + math.pi * k / 12
        ax, ay = x + w // 2 + math.cos(a) * (w // 2 - 8), y - 32 + math.sin(a) * 30
        c.disc(ax, ay, 9, BLACK)
        c.disc(ax, ay, 7, ramp[1])
        c.disc(ax - 2, ay - 2, 4, ramp[2])
    c.disc(x + w // 2, y - 60 if y >= 64 else 6, 12, BLACK)
    c.disc(x + w // 2, y - 60 if y >= 64 else 6, 10, 4)
    c.poly([(x + w // 2, y - 68), (x + w // 2 + 6, y - 58), (x + w // 2, y - 52), (x + w // 2 - 6, y - 58)], 2)


def mushrooms(c, x, y, w, h, n, ramp=(22, 26, 27), stem=(6, 4, 19)):
    f = y + h
    for sx, tall, r in ((x + 24, 62, 26), (x + w - 34, 78, 34), (x + w // 2 - 4, 40, 20), (x + 6, 24, 11), (x + w - 6, 28, 13), (x + w // 2 + 22, 18, 8)):
        base = f - 3
        c.poly([(sx - r * 0.2, base - tall), (sx + r * 0.2, base - tall), (sx + r * 0.28, base), (sx - r * 0.28, base)], BLACK)
        c.poly([(sx - r * 0.16, base - tall), (sx + r * 0.16, base - tall), (sx + r * 0.22, base - 1), (sx - r * 0.22, base - 1)], stem[1])
        c.line(sx - r * 0.12, base - tall, sx - r * 0.17, base - 2, stem[2], 2)
        cy = base - tall
        c.d.pieslice([sx - r - 1, cy - r * 0.95, sx + r + 1, cy + r * 0.75], 180, 360, fill=BLACK)
        c.d.pieslice([sx - r, cy - r * 0.9, sx + r, cy + r * 0.7], 180, 360, fill=ramp[1])
        c.d.pieslice([sx - r * 0.9, cy - r * 0.86, sx + r * 0.35, cy + r * 0.3], 180, 330, fill=ramp[2])
        c.disc(sx, cy - r * 0.08, r * 0.96, ramp[0], r * 0.2)
        for k in range(int(-r * 0.8), int(r * 0.8), 3):
            c.rect(int(sx + k), int(cy - r * 0.16), 1, max(2, int(r * 0.2)), ramp[2])
        for k in range(4):
            c.disc(sx + (k - 1.5) * r * 0.42, cy - r * (0.5 if k % 3 else 0.32), max(1, r * 0.09), 31)


def scale(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 8, f - 14, w - 16, 14, IRON)
    c.beam(x + w // 2 - 6, y - 50, 12, f - y + 38, WOOD)
    c.slanted(x + 10, y - 34, x + w - 10, y - 46, 7, BRASS)
    c.disc(x + w // 2, y - 40, 8, BLACK)
    c.disc(x + w // 2, y - 40, 6, 1)
    for sx, top, bowl, load in ((x + 12, y - 34, f - 34, COAL), (x + w - 14, y - 46, f - 48, None)):
        for dx in (-16, 0, 16):
            c.line(sx, top, sx + dx, bowl, 13)
        c.d.pieslice([sx - 21, bowl - 12, sx + 21, bowl + 14], 0, 180, fill=BLACK)
        c.d.pieslice([sx - 19, bowl - 10, sx + 19, bowl + 12], 0, 180, fill=6)
        c.rect(sx - 20, bowl, 40, 3, 4)
        if load:
            c.heap(sx - 17, bowl - 14, 34, 16, COAL, 5)
        else:
            for k in range(3):
                c.box(sx - 12 + k * 8, bowl - 8 - (k % 2) * 4, 7, 9 + (k % 2) * 4, STEEL)
    c.beam(x + w - 34, f - 22, 26, 4, WOOD)
    _book(c, x + w - 32, f - 30, 16, 8)


def shift_board(c, x, y, w, h, n):
    f = y + h
    for sx in (x, x + w - 8):
        c.beam(sx, y - 54, 8, f - y + 54, WOOD)
    c.plank_wall(x + 6, y - 46, w - 12, 52, (8, 7, 6), 200)
    c.rect(x + 10, y - 43, w - 20, 11, 8)
    for k in range(9):
        c.rect(x + 16 + k * 12, y - 40, c.rng.randint(5, 10), 2, 4)
    for row in range(3):
        for col in range(9):
            tx, ty = x + 13 + col * 13, y - 28 + row * 11
            if (row * 9 + col) % 7 == 3:
                c.dot(tx + 3, ty, 13)          # a tag taken off its nail: somebody did not come back
                continue
            c.dot(tx + 3, ty - 1, 11)
            c.rect(tx, ty, 8, 7, BLACK)
            c.rect(tx, ty, 7, 6, 4 if (row + col) % 4 else 13)
            c.rect(tx + 1, ty + 2, 4, 1, 8)
    c.beam(x - 6, y - 58, w + 12, 7, WOOD)
    c.beam(x + 12, f - 12, w - 24, 5, WOOD)
    c.beam(x + 18, f - 8, 5, 8, WOOD, False)
    c.beam(x + w - 24, f - 8, 5, 8, WOOD, False)
    _lantern(c, x + w // 2, y - 60)


def keeper_statue(c, x, y, w, h, n):
    f = y + h
    ramp = STONE if n < 3 else DARK_STONE
    _plinth(c, x + 4, f - 22, w - 8, 22, ramp)
    _plinth(c, x + 12, f - 32, w - 24, 12, ramp)
    _figure(c, x + w // 2 - 6, f - 32, ramp, 74, lantern=True)
    for k in range(5):
        _candle(c, x + 10 + k * 14, f + 1 - (k % 2) * 3, 4 + (k * 3) % 4)


def vael_statue(c, x, y, w, h, n):
    f = y + h
    _plinth(c, x, f - 20, w, 20, STONE)
    _plinth(c, x + 14, f - 34, w - 28, 16, STONE)
    _figure(c, x + w // 2, f - 34, STONE, 92, crowned=True)
    # Roots hold the plinth; coins and burnt candles at its foot.
    for k in range(7):
        c.d.line(_jagged(c, x + 4 + k * (w - 8) // 6, f, x - 8 + k * (w + 16) // 6, f - 26 - (k * 13) % 17, 5, 4), fill=7, width=3)
    for k in range(7):
        _candle(c, x + 8 + k * 18, f + 4 - (k % 2) * 3, 3 + (k * 5) % 5)
        c.rect(x + 14 + k * 17, f + 6, 2, 1, 30)


def winch(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 4, f - 12, w - 8, 14, IRON)
    for sx in (x + 10, x + w - 28):
        c.metal(sx, y - 40, 18, f - y + 30, IRON)
    drum = (x + 36, y - 30, w - 72, 44)
    c.rect(drum[0] - 1, drum[1] - 1, drum[2] + 2, drum[3] + 2, BLACK)
    c.rect(*drum, 15)
    for k in range(drum[0] + 2, drum[0] + drum[2] - 3, 7):
        c.rect(k, drum[1], 5, drum[3], 13)
        c.rect(k, drum[1], 2, drum[3], 11)
        c.rect(k, drum[1] + drum[3] - 12, 5, 12, 15)
        for yy in range(drum[1] + 2, drum[1] + drum[3], 8):
            c.rect(k + 1, yy, 3, 1, 18)
    c.gear(x + 19, y - 12, 24, 14, RUST)
    c.gear(x + w - 19, y - 12, 24, 14, RUST, 0.2)
    for k in range(3):
        c.chain(x + 62 + k * 34, y + 14, f + 10 + k * 5, STEEL)
    c.slanted(x + w - 14, y - 10, x + w + 16, y - 30, 4, BRASS)
    c.disc(x + w + 16, y - 30, 4, 3)


def shelves(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 42, w, f - y + 42, (18, 8, 7), 12)
    for row in range(3):
        sy = y - 24 + row * 23
        for k in range((w - 10) // 15):
            sx = x + 6 + k * 15
            pick = (row * 5 + k * 3) % 7
            if pick in (0, 1):
                c.box(sx, sy - 11, 11, 11, WOOD)
            elif pick == 2:
                _barrel(c, sx, sy - 14, 11, 14)
            elif pick == 3:
                c.disc(sx + 5, sy - 5, 5, 13)
                c.disc(sx + 4, sy - 6, 2, 11)
            elif pick == 4:
                for j in range(3):
                    c.rect(sx + j * 4, sy - 9 + j, 3, 9 - j, (3, 23, 26)[j])
            elif pick == 5:
                c.heap(sx - 1, sy - 9, 13, 10, COAL, 3)
        c.beam(x - 3, sy, w + 6, 4, WOOD, False)
    for sx in (x - 4, x + w - 4):
        c.beam(sx, y - 46, 8, f - y + 46, WOOD)
    c.beam(x - 6, y - 50, w + 12, 7, WOOD)


def incline(c, x, y, w, h, n):
    """The hauling slope: rails going down into cold dark under a timber mouth."""
    f = y + h
    c.rect(x + 8, y - 40, w - 16, f - y + 30, BLACK)
    for k, tone in enumerate((16, 17, 17, 18, 18)):
        c.rect(x + 12 + k * 5, f - 14 - k * 13, w - 24 - k * 10, 14, tone)
    for k in range(5):
        wide = w - 60 - k * 12
        c.rect(x + w // 2 - wide // 2, f - 16 - k * 12, wide, 4, 7 if k < 2 else 8)
    c.line(x + w // 2 - 26, f - 2, x + w // 2 - 7, f - 66, 13, 2)
    c.line(x + w // 2 + 26, f - 2, x + w // 2 + 7, f - 66, 13, 2)
    c.rect(x + w // 2 - 12, f - 76, 24, 8, 35)
    c.rect(x + w // 2 - 7, f - 74, 14, 5, 34)
    for sx in (x, x + w - 12):
        c.beam(sx, y - 46, 12, f - y + 46, WOOD)
    c.beam(x - 8, y - 56, w + 16, 12, WOOD)
    c.slanted(x + 14, y - 24, x + 32, y - 44, 6)
    c.slanted(x + w - 14, y - 24, x + w - 32, y - 44, 6)
    _lantern(c, x + 24, y - 42)
    _lantern(c, x + w - 24, y - 42)


def lift_wheel(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 4, f - 16, w - 8, 18, IRON)
    for sx in (x + 8, x + w - 20):
        c.metal(sx, y - 34, 12, f - y + 22, IRON)
    c.gear(x + w // 2, y - 18, 42, 24, STEEL)
    c.gear(x + w - 10, y + 16, 17, 12, RUST)
    c.chain(x + w // 2 - 42, y - 18, f, STEEL)
    c.chain(x + w // 2 + 42, y - 18, f, STEEL)


def waterwheel(c, x, y, w, h, n):
    """Frame, trough and pool; the wheel itself is a turning sprite (env_mine_waterwheel_N)."""
    f = y + h
    c.rect(x, y - 52, w, f - y + 50, BLACK)
    c.rect(x + 2, y - 50, w - 4, f - y + 46, 17)
    for k in range(14):
        c.rect(x + 4, y - 48 + k * 11, w - 8, 1, 16)
        for j in range(5):
            c.rect(x + 10 + j * 30 + (k % 2) * 14, y - 48 + k * 11, 1, 11, 16)
    c.rect(x - 6, y - 46, w // 2 + 6, 12, BLACK)      # the trough that feeds it
    c.rect(x - 6, y - 45, w // 2 + 5, 10, 6)
    c.rect(x - 6, y - 45, w // 2 + 5, 4, 28)
    c.rect(x - 6, y - 41, w // 2 + 5, 2, 23)
    c.rect(x + 2, f - 26, w - 4, 24, 16)
    c.rect(x + 2, f - 24, w - 4, 18, 23)
    for k in range(16):
        c.rect(x + 6 + (k * 29) % (w - 26), f - 22 + (k * 5) % 15, 12, 1, 34 if k % 3 == 0 else 28)
    c.beam(x - 4, f - 6, w + 8, 8, WOOD)
    for sx in (x - 4, x + w - 8):
        c.beam(sx, y - 58, 12, f - y + 56, WOOD)
    c.beam(x - 8, y - 62, w + 16, 9, WOOD)


def timber_vault(c, x, y, w, h, n):
    f = y + h
    ramp = WOOD if n < 3 else (18, 8, 6)
    for k in range(4):
        sx = x + 4 + k * (w - 20) // 3
        c.beam(sx, y - 40, 12, f - y + 40, ramp)
        c.rect(sx - 3, f - 4, 18, 5, 13 if n < 3 else 15)
    for k in range(3):
        sx = x + 4 + k * (w - 20) // 3
        nx = x + 4 + (k + 1) * (w - 20) // 3
        c.slanted(sx + 12, y - 6, (sx + nx) // 2 + 6, y - 44, 7, ramp)
        c.slanted(nx, y - 6, (sx + nx) // 2 + 6, y - 44, 7, ramp)
    c.beam(x - 8, y - 54, w + 16, 14, ramp)
    c.beam(x - 14, y - 63, w + 28, 9, ramp)
    for k in range(3):
        c.rect(x + 20 + k * 44, y - 50, 8, 7, 13)
        c.dot(x + 24 + k * 44, y - 47, BLACK)


def boiler(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 6, f - 18, w - 12, 18, BLACK)
    for k in range(6):
        c.box(x + 8 + k * (w - 16) // 6, f - 17, (w - 16) // 6 - 1, 8, (21, 3, 2)[0:3] if False else (8, 21, 3))
        c.box(x + 2 + k * (w - 10) // 6, f - 9, (w - 10) // 6 - 1, 9, (8, 21, 3))
    c.d.rounded_rectangle([x - 1, y - 43, x + w, f - 14], 26, fill=BLACK)
    c.d.rounded_rectangle([x + 1, y - 41, x + w - 2, f - 16], 24, fill=15)
    c.d.rounded_rectangle([x + 6, y - 38, x + w - 8, y - 14], 12, fill=13)
    c.rect(x + 18, y - 36, w - 40, 4, 11)
    c.shade(np.pad(np.zeros((1, 1), bool), 0) if False else _region(c, x + 1, f - 38, w - 2, 22), -1)
    for bx in (x + 28, x + 62, x + 96):
        c.rect(bx, y - 41, 5, f - y + 26, 16)
        c.rect(bx, y - 41, 1, f - y + 26, 11)
        for yy in range(y - 36, f - 18, 8):
            c.dot(bx + 2, yy, 11)
    c.disc(x + w // 2 + 15, f - 32, 15, BLACK)         # fire door, open a crack
    c.disc(x + w // 2 + 15, f - 32, 13, 16)
    c.disc(x + w // 2 + 15, f - 32, 9, 2)
    c.disc(x + w // 2 + 14, f - 31, 6, 1)
    c.disc(x + w // 2 + 14, f - 30, 3, 0)
    for k in range(4):
        c.rect(x + w // 2 + 8 + k * 5, f - 41, 1, 18, BLACK)
    c.disc(x + 16, y - 6, 8, BLACK)
    c.disc(x + 16, y - 6, 6, 9)
    c.line(x + 16, y - 6, x + 20, y - 9, 25)
    c.pipe(x + w - 18, max(y - 80, 0), x + w - 18, y - 36, 7, (16, 13, 11))
    c.pipe(x - 20, y - 26, x + 4, y - 26, 4, RUST)


def _region(c, x, y, w, h):
    m = np.zeros((c.h, c.w), dtype=bool)
    m[max(y, 0):y + h, max(x, 0):x + w] = True
    a = c.array()
    return m & (a != BLACK)


def coal_seam(c, x, y, w, h, n, hot=False):
    f = y + h
    for _ in range(46):
        sx = x + c.rng.randint(0, w)
        sy = y - 38 + c.rng.randint(0, f - y + 34)
        inset = abs(sx - x - w / 2) / (w / 2)
        if inset > 0.86 and c.rng.random() < 0.6:
            continue
        _crystal_coal(c, sx, sy, c.rng.randint(6, 13) if hot else c.rng.randint(8, 17), (18, 17, 15) if hot else (17, 33, 24), 29 if not hot else 30)
    if not hot:
        for k in range(5):
            gx, gy = x + 10 + k * (w - 20) // 4, y - 20 + (k * 23) % 44
            _crystal_coal(c, gx, gy, 9, (35, 34, 31), 31)
    for k in range(9):
        _crystal_coal(c, x + 6 + k * (w - 12) // 8, f - 5 + (k % 2) * 3, c.rng.randint(8, 12), (18, 16, 13) if not hot else (18, 17, 15), 29 if not hot else 30)


def burning_seam(c, x, y, w, h, n):
    f = y + h
    coal_seam(c, x, y, w, h, n, True)
    for k in range(6):
        x0 = x + 4 + k * w // 6
        _ember_seam(c, _jagged(c, x0, y - 34 + (k * 17) % 22, x0 + w // 5, f - 8 - (k * 11) % 26, 7, 6), 5 if k % 2 else 3)
    for k in range(4):
        gx, gy = x + 16 + k * (w - 30) // 3, y - 6 + (k * 19) % 34
        c.glow(gx, gy, 11 + k % 2 * 4, 0, 1, 2)
        _ember_seam(c, _jagged(c, gx - 18, gy + 6, gx + 20, gy - 4, 6, 5), 3)


def tank(c, x, y, w, h, n):
    f = y + h
    for k in range(2):
        tx = x + 2 + k * (w // 2)
        tw = w // 2 - 6
        c.d.rounded_rectangle([tx - 1, y - 48, tx + tw, f], 16, fill=BLACK)
        c.d.rounded_rectangle([tx, y - 47, tx + tw - 1, f - 1], 15, fill=15)
        c.rect(tx + 6, y - 38, 6, f - y + 26, 13)
        c.rect(tx + 8, y - 38, 2, f - y + 26, 11)
        c.rect(tx + tw - 12, y - 36, 8, f - y + 26, 16)
        for yy in (y - 24, y + 4, f - 14):
            c.rect(tx, yy, tw, 4, 16)
            c.rect(tx, yy, tw, 1, 13)
        c.disc(tx + tw // 2 + 4, y - 8, 9, BLACK)
        c.disc(tx + tw // 2 + 4, y - 8, 7, 9)
        c.line(tx + tw // 2 + 4, y - 8, tx + tw // 2 + 8 - k * 9, y - 12, 25, 2)
    c.pipe(x + w // 4, max(y - 64, 2), x + w // 4 + w // 2, max(y - 64, 2), 4, RUST) if y > 68 else None
    c.pipe(x + w - 4, f - 12, x + w + 30, f - 12, 4, (16, 13, 11))


def powder_racks(c, x, y, w, h, n):
    f = y + h
    for sx in (x - 2, x + w // 2 - 4, x + w - 8):
        c.beam(sx, y - 50, 9, f - y + 50, WOOD)
    for row in range(2):
        sy = y - 14 + row * 32
        for k in range((w - 16) // 15):
            if (k + row * 3) % 8 != 5:
                _barrel(c, x + 9 + k * 15, sy - 17, 12, 17, 3)
        c.beam(x - 5, sy, w + 10, 5, WOOD)
    c.beam(x - 6, y - 54, w + 12, 7, WOOD)
    c.rect(x + w // 2 - 16, y - 47, 33, 13, BLACK)
    c.rect(x + w // 2 - 15, y - 46, 31, 11, 3)
    c.poly([(x + w // 2, y - 45), (x + w // 2 + 6, y - 37), (x + w // 2 - 6, y - 37)], 30)
    c.rect(x + w // 2, y - 43, 1, 4, BLACK)


def big_pump(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 2, f - 14, w - 4, 16, IRON)
    c.d.rounded_rectangle([x + 10, y - 36, x + 72, f - 12], 10, fill=BLACK)
    c.d.rounded_rectangle([x + 12, y - 34, x + 70, f - 14], 9, fill=6)
    c.rect(x + 18, y - 30, 7, f - y + 12, 4)
    c.rect(x + 56, y - 30, 10, f - y + 12, 7)
    for yy in (y - 18, y + 8):
        c.rect(x + 12, yy, 58, 4, 13)
    c.metal(x + 34, y - 58, 16, 26, STEEL)             # piston
    c.slanted(x + 42, y - 52, x + 136, y - 34, 9, STEEL)
    c.gear(x + 140, y - 6, 38, 20, IRON)
    c.metal(x + w - 36, y - 20, 26, f - y + 8, IRON)
    c.pipe(x + 74, f - 24, x + 112, f - 24, 6, (16, 13, 11))
    c.pipe(x + w - 10, y - 34, x + w + 26, y - 34, 5, RUST)
    c.disc(x + 41, y - 4, 9, BLACK)
    c.disc(x + 41, y - 4, 7, 9)
    c.line(x + 41, y - 4, x + 37, y - 8, 25, 2)
    _puddle(c, x + 90, f + 10, 80, 16)


def blast_face(c, x, y, w, h, n):
    f = y + h
    for k in range(18):
        _crystal_coal(c, x + c.rng.randint(4, w - 4), y - 24 + c.rng.randint(0, f - y + 14), c.rng.randint(6, 11), (18, 16, 13), 29)
    pts = []
    for k in range(7):
        hx, hy = x + 20 + k * (w - 40) // 6, y - 14 + (k % 2) * 22
        c.disc(hx, hy, 6, BLACK)
        for j in range(3):
            c.rect(hx - 5 + j * 4, hy - 4, 3, 10, 25)
            c.rect(hx - 5 + j * 4, hy - 4, 1, 10, 2)
            c.rect(hx - 5 + j * 4, hy - 5, 3, 1, 9)
        pts.append((hx, hy - 6))
    c.d.line(pts, fill=4, width=2)
    c.d.line([pts[-1], (x + w + 14, f - 4), (x + w + 30, f + 12)], fill=4, width=2)
    c.rect(x + w + 24, f + 6, 14, 12, BLACK)
    c.box(x + w + 25, f + 7, 12, 10, (8, 3, 2))
    c.rect(x + w + 30, f - 1, 2, 8, 13)
    c.rect(x + w + 27, f - 2, 8, 2, 11)
    c.heap(x + 18, f - 12, w - 60, 16, (18, 16, 13), 5)


def kitchen(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 34, max(y - 62, 0), 56, f - y + 60, BLACK)
    for row in range(11):
        for k in range(4):
            c.box(x + 36 + k * 13 + (row % 2) * 5 - (4 if row % 2 else 0), y - 58 + row * 9, 12, 8, (8, 21, 6) if (row + k) % 3 else (8, 6, 5))
    c.rect(x + 42, y - 16, 40, f - y + 16, BLACK)
    c.disc(x + 62, y - 14, 20, BLACK)
    c.glow(x + 62, f - 10, 17, 30, 1, 2)
    c.rect(x + 44, f - 6, 36, 6, 8)
    c.rect(x + 61, y - 22, 1, 14, 13)
    c.disc(x + 62, y + 2, 11, BLACK)
    c.disc(x + 62, y + 2, 9, 15)
    c.rect(x + 51, y - 6, 22, 3, 13)
    c.beam(x - 4, y - 2, 38, 8, WOOD)
    c.plank_wall(x - 2, y + 8, 34, f - y - 8, (8, 7, 6), 8)
    c.beam(x + 92, y - 2, 36, 8, WOOD)
    c.plank_wall(x + 94, y + 8, 32, f - y - 8, (8, 7, 6), 8)
    for k, colour in enumerate((9, 24, 4)):
        c.disc(x + 4 + k * 11, y - 5, 5, BLACK)
        c.disc(x + 4 + k * 11, y - 6, 4, colour)
    for k in range(3):
        c.rect(x + 98 + k * 9, y - 12, 6, 11, BLACK)
        c.rect(x + 99 + k * 9, y - 11, 4, 9, (3, 26, 4)[k])


def archive(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 1, y - 45, w + 2, f - y + 46, BLACK)
    for row in range(4):
        for k in range(4):
            bx, by = x + 1 + k * (w - 2) // 4, y - 43 + row * (f - y + 42) // 4
            bw, bh = (w - 2) // 4 - 1, (f - y + 42) // 4 - 1
            c.box(bx, by, bw, bh, WOOD)
            c.rect(bx + 5, by + 5, bw - 10, 7, 9)
            c.rect(bx + 7, by + 8, bw - 14, 1, 12)
            c.rect(bx + bw // 2 - 3, by + 16, 6, 2, 1)
    c.rect(x + 26, y + 6, 20, 14, BLACK)
    for k in range(4):
        _paper(c, x + 27 + k * 4, y + 2 + k * 2, 8, 12)
    _paper(c, x + 20, f + 4, 8, 6, True)


def forge_gate(c, x, y, w, h, n):
    f = y + h
    for sx in (x, x + w - 22):
        c.box(sx, y - 50, 22, f - y + 50, DARK_STONE)
        for yy in range(y - 40, f, 14):
            c.rect(sx, yy, 22, 1, 18)
        c.rect(sx - 1, y - 51, 24, 1, BLACK)
    c.rect(x + 22, y - 44, w - 44, f - y + 44, BLACK)
    # Doors standing a hand apart: the red of the furnaces behind.
    for k, (dx, dw) in enumerate(((x + 24, (w - 60) // 2), (x + w // 2 + 6, (w - 60) // 2))):
        c.metal(dx, y - 42, dw, f - y + 42, (17, 16, 15))
        for yy in (y - 32, y - 2, y + 28):
            c.rect(dx, yy, dw, 6, 15)
            c.rect(dx, yy, dw, 1, 13)
            for j in range(3):
                c.dot(dx + 5 + j * (dw - 10) // 2, yy + 3, 11)
    c.rect(x + w // 2 - 5, y - 42, 11, f - y + 42, 3)
    c.rect(x + w // 2 - 3, y - 42, 7, f - y + 42, 2)
    c.rect(x + w // 2 - 1, y - 40, 3, f - y + 40, 1)
    c.rect(x + w // 2, y - 30, 1, f - y + 28, 30)
    c.poly([(x + w // 2 - 6, f), (x + w // 2 + 7, f), (x + w // 2 + 26, f + 30), (x + w // 2 - 24, f + 30)], 3)
    c.poly([(x + w // 2 - 3, f), (x + w // 2 + 4, f), (x + w // 2 + 13, f + 24), (x + w // 2 - 12, f + 24)], 2)
    c.box(x - 6, y - 60, w + 12, 14, DARK_STONE)
    c.disc(x + w // 2, y - 53, 9, BLACK)
    c.disc(x + w // 2, y - 53, 7, 6)
    c.poly([(x + w // 2, y - 60), (x + w // 2 + 4, y - 53), (x + w // 2, y - 48), (x + w // 2 - 4, y - 53)], 1)


def nest(c, x, y, w, h, n):
    """The Mother's nest: spat coal in a ring, warm eggs, and in the middle what the miners left."""
    f = y + h
    for k in range(30):
        a = math.tau * k / 30
        nx, ny = x + w / 2 + math.cos(a) * w * 0.48, y + h * 0.42 + math.sin(a) * h * 0.46
        _crystal_coal(c, nx, ny, c.rng.randint(8, 14), (18, 17, 15), None)
    c.disc(x + w / 2, y + h * 0.42, w * 0.36, 18, h * 0.3)
    c.glow(x + w // 2, int(y + h * 0.44), 20, 3, 21, 17)
    things = ((-26, -4, "lamp"), (-6, 2, "hat"), (16, -6, "boot"), (6, -12, "frame"), (-18, 8, "cup"))
    for dx, dy, what in things:
        px, py = x + w // 2 + dx, int(y + h * 0.42) + dy
        if what == "lamp":
            _lantern(c, px, py, True)
        elif what == "hat":
            c.disc(px, py, 6, BLACK)
            c.disc(px, py - 1, 5, 4)
            c.rect(px - 7, py + 1, 14, 2, 1)
        elif what == "boot":
            c.rect(px, py - 6, 5, 8, 6)
            c.rect(px, py + 1, 8, 3, 7)
        elif what == "frame":
            c.rect(px, py - 4, 10, 9, 4)
            c.rect(px + 2, py - 2, 6, 5, 9)
            c.dot(px + 4, py, 6)
        else:
            c.rect(px, py, 6, 6, 24)
    for k in range(6):
        a = math.tau * k / 6 + 0.3
        ex, ey = x + w / 2 + math.cos(a) * w * 0.32, y + h * 0.42 + math.sin(a) * h * 0.27
        c.disc(ex, ey, 6, BLACK, 7)
        c.disc(ex, ey, 5, 17, 6)
        c.disc(ex - 1, ey - 1, 3, 3, 4)
        c.disc(ex - 1, ey - 2, 1, 1)


def vault(c, x, y, w, h, n):
    f = y + h
    c.box(x, y - 46, w, f - y + 46, DARK_STONE)
    for yy in range(y - 34, f, 14):
        c.rect(x, yy, w, 1, 18)
    c.disc(x + w // 2, y + 8, 46, BLACK)
    c.disc(x + w // 2, y + 8, 43, 15)
    c.ring(x + w // 2, y + 8, 40, 11, 2)
    c.disc(x + w // 2, y + 8, 33, 16)
    c.ring(x + w // 2, y + 8, 32, 13, 2)
    for k in range(12):
        a = math.tau * k / 12
        c.disc(x + w // 2 + math.cos(a) * 37, y + 8 + math.sin(a) * 37, 2, 11)
    for k in range(3):
        a = math.tau * k / 3 + 0.4
        c.line(x + w // 2, y + 8, x + w // 2 + math.cos(a) * 21, y + 8 + math.sin(a) * 21, BLACK, 6)
        c.line(x + w // 2, y + 8, x + w // 2 + math.cos(a) * 21, y + 8 + math.sin(a) * 21, 4, 3)
        c.disc(x + w // 2 + math.cos(a) * 21, y + 8 + math.sin(a) * 21, 3, 1)
    c.disc(x + w // 2, y + 8, 7, 4)
    c.disc(x + w // 2 - 1, y + 7, 3, 30)
    for k in range(24):
        c.rect(x + 4 + (k * 23) % (w - 8), f - 2 + (k * 7) % 9, 3, 2, (1, 30, 4)[k % 3])


def furnaces(c, x, y, w, h, n):
    f = y + h
    count = 4
    fw = w // count
    for k in range(count):
        fx = x + k * fw
        c.d.rounded_rectangle([fx + 2, y - 44, fx + fw - 4, f + 4], 18, fill=BLACK)
        c.d.rounded_rectangle([fx + 4, y - 42, fx + fw - 6, f + 4], 17, fill=16)
        for row in range(7):
            for j in range(4):
                c.rect(fx + 8 + j * 12 + (row % 2) * 5, y - 30 + row * 10, 10, 8, (21, 7, 8)[(row + j + k) % 3])
        lit = k != 2
        c.rect(fx + 14, y + 2, fw - 30, f - y + 1, BLACK)
        c.disc(fx + fw // 2 - 1, y + 4, (fw - 30) // 2, BLACK)
        if lit:
            c.glow(fx + fw // 2 - 1, f - 12, 16, 30, 1, 2)
            for j in range(4):
                c.poly([(fx + 17 + j * 8, f + 2), (fx + 20 + j * 8, f - 14 - (j * 7 + k * 3) % 9), (fx + 24 + j * 8, f + 2)], 1 if j % 2 else 30)
        else:
            c.heap(fx + 15, f - 14, fw - 32, 17, COAL, 4)
        for j in range(4):
            c.rect(fx + 17 + j * 8, y - 2, 2, f - y + 4, 18)
        c.pipe(fx + fw // 2, 0, fx + fw // 2, y - 40, 6, (18, 16, 15))
    c.rect(x, f + 3, w, 4, 15)


def office(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 48, w, f - y + 48, (18, 8, 7), 10)
    c.rect(x - 6, y - 54, w + 12, 7, 6)
    c.rect(x - 6, y - 54, w + 12, 2, 5)
    c.rect(x + 16, y - 36, 90, 34, BLACK)                # window onto the hall, lamp-lit
    c.rect(x + 18, y - 34, 86, 30, 2)
    c.rect(x + 22, y - 31, 78, 24, 1)
    for k in (40, 62, 84):
        c.rect(x + k, y - 34, 2, 30, 8)
    c.rect(x + 50, y - 26, 12, 22, 18)                   # a hat and coat on a stand, like someone waiting
    c.disc(x + 56, y - 26, 8, 18, 4)
    c.rect(x + 126, y - 34, 34, f - y + 34, BLACK)
    c.plank_wall(x + 128, y - 32, 30, f - y + 31, (8, 6, 5), 8)
    c.disc(x + 152, y + 6, 2, 1)
    c.rect(x + 132, y - 26, 22, 9, 9)
    c.rect(x + 135, y - 23, 16, 2, BLACK)
    c.beam(x + 14, y + 2, 94, 6, WOOD)
    for k in range(3):
        c.rect(x + 24 + k * 28, f - 22, 20, 20, BLACK)
        c.box(x + 25 + k * 28, f - 21, 18, 18, WOOD)
        c.rect(x + 31 + k * 28, f - 13, 6, 2, 1)


def great_furnace(c, x, y, w, h, n):
    f = y + h
    top = max(y - 30, 0)
    c.box(x, top, w, f - top, DARK_STONE)
    for row in range(top + 9, f, 12):
        c.rect(x, row, w, 1, 18)
        for k in range(8):
            c.rect(x + (k * 26 + (row // 12 % 2) * 13) % w, row, 1, 12, 18)
    c.d.pieslice([x + 34, f - 74, x + w - 34, f + 70], 180, 360, fill=BLACK)
    c.d.pieslice([x + 39, f - 68, x + w - 39, f + 64], 180, 360, fill=3)
    c.d.pieslice([x + 50, f - 54, x + w - 50, f + 50], 180, 360, fill=2)
    c.d.pieslice([x + 64, f - 38, x + w - 64, f + 34], 180, 360, fill=1)
    c.d.pieslice([x + 78, f - 22, x + w - 78, f + 20], 180, 360, fill=30)
    for k in range(7):
        c.rect(x + 46 + k * 17, f - 58, 4, 60, 18)
        c.rect(x + 46 + k * 17, f - 58, 1, 60, 8)
    for sx in (x - 10, x + w - 8):
        c.metal(sx, top, 18, f - top + 2, (17, 16, 15))
    c.rect(x + 30, f, w - 60, 3, 2)


def old_camp(c, x, y, w, h, n):
    f = y + h
    c.poly([(x - 6, f), (x + 34, y - 30), (x + 78, f - 4)], BLACK)
    c.poly([(x - 3, f - 1), (x + 34, y - 27), (x + 34, f - 2)], 5)
    c.poly([(x + 34, y - 27), (x + 74, f - 5), (x + 34, f - 2)], 7)
    c.poly([(x + 14, f - 1), (x + 30, y + 2), (x + 36, f - 2)], 18)
    c.line(x + 34, y - 27, x + 34, y - 34, 6, 2)
    for k in range(9):                                   # a ring of stones, laid as at the inn's hearth
        a = math.tau * k / 9
        sx, sy = x + 100 + math.cos(a) * 15, f + 4 + math.sin(a) * 8
        c.disc(sx, sy, 4, BLACK, 3)
        c.disc(sx - 1, sy - 1, 3, 13, 2)
    c.disc(x + 100, f + 4, 9, 17, 4)
    c.rect(x + 97, f + 2, 7, 2, 10)


def root_wall(c, x, y, w, h, n):
    f = y + h
    for k in range(16):
        x0 = x + k * w // 15
        pts = _jagged(c, x0, y - 44, x0 + c.rng.randint(-20, 20), f + 4, 9, 7)
        wide = c.rng.randint(4, 9)
        c.d.line(pts, fill=BLACK, width=wide + 2)
        c.d.line(pts, fill=7, width=wide)
        c.d.line([(px - wide // 3, py) for px, py in pts], fill=5, width=max(1, wide // 3))
    for k in range(8):
        c.disc(x + 10 + k * w // 8, y - 10 + (k * 17) % 40, 2, 2)


def root_coal_crates(c, x, y, w, h, n):
    f = y + h
    for row in range(3):
        for k in range(4 - row % 2):
            cx = x + 6 + k * 46 + (row % 2) * 22
            cy = f - 26 - row * 25
            _crate(c, cx, cy, 42, 26, WOOD)
            c.rect(cx + 12, cy + 12, 18, 9, BLACK)
            c.disc(cx + 21, cy + 16, 4, 3)
            c.disc(cx + 20, cy + 15, 2, 1)
    for k in range(6):
        c.glow(x + 20 + k * 30, f - 28 - (k % 3) * 25, 6, 30, 1, 2)


LAND = {
    "headframe": headframe, "crane": crane, "bunkhouse": bunkhouse, "guild_arch": guild_arch, "mushrooms": mushrooms, "scale": scale,
    "shift_board": shift_board, "keeper_statue": keeper_statue, "winch": winch, "shelves": shelves, "incline": incline, "vael_statue": vael_statue,
    "lift_wheel": lift_wheel, "waterwheel": waterwheel, "timber_vault": timber_vault, "boiler": boiler, "coal_seam": coal_seam, "tank": tank,
    "powder_racks": powder_racks, "big_pump": big_pump, "blast_face": blast_face, "kitchen": kitchen, "archive": archive, "forge_gate": forge_gate,
    "burning_seam": burning_seam, "nest": nest, "vault": vault, "furnaces": furnaces, "office": office, "great_furnace": great_furnace,
    "old_camp": old_camp, "root_wall": root_wall, "root_coal_crates": root_coal_crates,
    "pale_mushrooms": lambda c, x, y, w, h, n: mushrooms(c, x, y, w, h, n, (33, 24, 29), (33, 11, 9)),
}


# --- free-standing solids ---------------------------------------------------------------------------

def solid(kind, w, h, number):
    """Picture of a thing standing in the room; its footprint is the lower h tiles, OVERHANG rises above."""
    pw, ph = w * T, h * T
    c = Canvas(pw + 4, ph + OVERHANG + 4, CLEAR, "%s%d%d" % (kind, w, h))
    x, y, f = 2, OVERHANG, OVERHANG + ph
    if kind == "crates":
        _crate(c, x, f - 24, 25 if pw > 40 else pw - 8, 24)
        if pw > 40:
            _crate(c, x + 27, f - 20, 19, 20, (7, 5, 4))
            _crate(c, x + 9, f - 42, 23, 20)
        else:
            _crate(c, x + 4, f - 42, 20, 20, (7, 5, 4))
    elif kind == "cart_old":
        c.poly([(x, y + 4), (x + pw - 6, y - 4), (x + pw - 12, f - 8), (x + 8, f - 4)], BLACK)
        c.poly([(x + 1, y + 5), (x + pw - 8, y - 2), (x + pw - 13, f - 9), (x + 9, f - 6)], 7)
        c.poly([(x + 3, y + 6), (x + pw - 10, y), (x + pw - 13, y + 7), (x + 7, y + 13)], 18)
        c.line(x + 1, y + 5, x + pw - 8, y - 2, 4, 2)
        for k in range(3):
            c.line(x + 12 + k * 11, y + 12 - k, x + 13 + k * 10, f - 9, 8)
        c.disc(x + 11, f - 4, 5, BLACK)
        c.ring(x + 11, f - 4, 4, 13, 2)
        c.disc(x + pw - 6, f - 5, 6, BLACK, 4)
        c.ring(x + pw - 6, f - 5, 5, 6, 2, 3)
    elif kind in ("ore_heap", "coal_heap"):
        c.heap(x, y - 10, pw, ph + 10, (7, 6, 4) if kind == "ore_heap" and number == 1 else COAL, 7)
        if kind == "ore_heap":
            for k in range(6):
                c.rect(x + 8 + k * 6, y + 8 + (k * 7) % 12, 2, 2, 1)
        else:
            for k in range(7):
                c.dot(x + 8 + k * 5, y + 4 + (k * 7) % 14, 29)
    elif kind == "bunk":
        c.beam(x, y - 12, 4, ph + 10, WOOD, False)
        c.beam(x + pw - 4, y - 12, 4, ph + 10, WOOD, False)
        for k, blanket in enumerate((3, 23)):
            by = y - 6 + k * 23
            c.rect(x + 1, by, pw - 2, 18, BLACK)
            c.rect(x + 2, by + 1, pw - 4, 16, blanket)
            c.rect(x + 3, by + 1, pw - 8, 5, 9)
            c.rect(x + 2, by + 8, pw - 4, 1, {3: 2, 23: 28}[blanket])
            c.rect(x + 2, by + 17, pw - 4, 4, 6)
        c.rect(x, f - 3, pw, 3, 8)
    elif kind in ("table", "long_table", "desk"):
        c.rect(x, y, pw, ph - 6, BLACK)
        c.rect(x + 1, y + 1, pw - 2, ph - 14, 5)
        for k in range(y + 5, y + ph - 14, 6):
            c.rect(x + 1, k, pw - 2, 1, 6)
        c.rect(x + 1, y + 1, pw - 2, 1, 4)
        c.rect(x + 1, y + ph - 13, pw - 2, 6, 7)
        for lx in (x + 2, x + pw - 7):
            c.rect(lx, y + ph - 7, 5, 7, 8)
        if kind == "desk":
            _book(c, x + 6, y + 2, 16, 10)
            _candle(c, x + pw - 9, y + 10, 7)
            c.rect(x + 28, y + 6, 5, 5, 23) if pw > 40 else None
        else:
            for k in range(pw // 26):
                bx = x + 12 + k * 26
                c.disc(bx, y + 9, 5, BLACK, 4)
                c.disc(bx, y + 8, 4, (24, 4, 9)[k % 3], 3)
                c.disc(bx, y + 8, 2, 7, 1)
                c.rect(bx + 9, y + 3, 4, 5, (13, 6)[k % 2])
            _candle(c, x + pw // 2 + 1, y + 8, 7)
    elif kind == "stove":
        c.rect(x + 11, 0, 8, y + 4, BLACK)
        c.rect(x + 12, 0, 6, y + 4, 15)
        c.rect(x + 12, 0, 2, y + 4, 13)
        c.metal(x + 2, y + 2, pw - 4, ph - 4, IRON)
        c.rect(x + 7, y + 13, 18, 11, BLACK)
        c.rect(x + 8, y + 14, 16, 9, 2)
        c.rect(x + 11, y + 17, 10, 6, 30)
        for k in range(4):
            c.rect(x + 10 + k * 4, y + 13, 1, 11, 18)
    elif kind == "roots":
        for k in range(7):
            a = math.pi + math.pi * k / 6
            c.d.line(_jagged(c, x + pw // 2, y + 4, x + pw // 2 + math.cos(a) * pw * 0.48, f - 2 + math.sin(a) * 6, 5, 3), fill=BLACK, width=7)
            c.d.line(_jagged(c, x + pw // 2, y + 4, x + pw // 2 + math.cos(a) * pw * 0.44, f - 3 + math.sin(a) * 6, 5, 2), fill=6, width=4)
        c.disc(x + pw // 2, y + 4, 9, BLACK, 8)
        c.disc(x + pw // 2, y + 3, 8, 7, 7)
        c.disc(x + pw // 2 - 2, y + 1, 4, 5, 3)
    elif kind == "boulder":
        ramp = {1: (7, 6, 5), 2: (15, 33, 13), 3: (17, 16, 15)}[number]
        c.poly([(x + 3, f - 1), (x, y + 14), (x + pw * 0.25, y - 6), (x + pw * 0.62, y - 10), (x + pw - 3, y + 6), (x + pw - 1, f - 3)], BLACK)
        c.poly([(x + 5, f - 3), (x + 2, y + 14), (x + pw * 0.26, y - 4), (x + pw * 0.6, y - 8), (x + pw - 5, y + 7), (x + pw - 4, f - 4)], ramp[1])
        c.poly([(x + 2, y + 14), (x + pw * 0.26, y - 4), (x + pw * 0.6, y - 8), (x + pw * 0.5, y + 6), (x + pw * 0.2, y + 12)], ramp[2])
        c.poly([(x + pw * 0.5, y + 6), (x + pw - 5, y + 7), (x + pw - 4, f - 4), (x + pw * 0.55, f - 4)], ramp[0])
        c.line(x + pw * 0.5, y + 6, x + pw * 0.4, f - 6, ramp[0])
    elif kind in ("sacks",):
        for sx, sy in ((x + 1, f - 19), (x + 17, f - 18), (x + 32, f - 20), (x + 9, f - 34), (x + 25, f - 33)):
            c.d.rounded_rectangle([sx - 1, sy - 1, sx + 16, sy + 18], 6, fill=BLACK)
            c.d.rounded_rectangle([sx, sy, sx + 15, sy + 17], 5, fill=5)
            c.rect(sx + 2, sy + 4, 3, 10, 4)
            c.rect(sx + 12, sy + 4, 3, 11, 6)
            c.rect(sx + 5, sy - 2, 6, 4, 6)
            c.rect(sx + 6, sy + 7, 4, 4, 8)
    elif kind == "bench":
        ramp = STONE if number < 3 else DARK_STONE
        c.rect(x - 1, y - 3, pw + 2, 12, BLACK)
        c.rect(x, y - 2, pw, 6, ramp[2] if number < 3 else 33)
        c.rect(x, y + 4, pw, 4, ramp[1])
        for lx in (x + 4, x + pw - 11):
            c.box(lx, y + 8, 7, ph - 8, ramp)
    elif kind == "pipes":
        c.pipe(x, y + 2, x + pw, y + 2, 4, (16, 13, 11))
        c.pipe(x, y + 11, x + pw, y + 11, 3, RUST)
        for k in (x + 16, x + pw - 20):
            c.metal(k, y - 5, 7, ph + 4, IRON, False)
    elif kind == "pump":
        c.metal(x + 1, f - 12, pw - 2, 12, IRON)
        c.d.rounded_rectangle([x + 4, y - 6, x + 26, f - 10], 6, fill=BLACK)
        c.d.rounded_rectangle([x + 5, y - 5, x + 25, f - 11], 5, fill=6)
        c.rect(x + 8, y, 4, ph - 16, 4)
        c.rect(x + 13, y - 13, 5, 9, 13)
        if pw > 40:
            c.gear(x + 36, y + 8, 11, 10, IRON)
    elif kind == "logs":
        for row in range(3):
            for k in range(2):
                ly = f - 10 - row * 9
                if row == 2 and k:
                    continue
                c.beam(x + row * 3, ly - k * 0, pw - row * 6, 9, WOOD)
            c.disc(x + row * 3 + 4, f - 6 - row * 9, 4, 4)
            c.disc(x + row * 3 + 4, f - 6 - row * 9, 2, 6)
        for k in (x + 14, x + pw - 18):
            c.rect(k, y - 4, 3, ph + 2, 13)
    elif kind == "shelf":
        c.beam(x, y - 12, pw, ph + 12, (18, 8, 7), False)
        for row in range(ph // 14 + 1):
            sy = y - 8 + row * 14
            c.rect(x + 2, sy, pw - 4, 11, 18)
            for k in range(2):
                c.rect(x + 3 + k * 5, sy + 2, 4, 9, (3, 25, 13, 4)[(row + k) % 4])
                c.rect(x + 3 + k * 5, sy + 2, 1, 9, (2, 2, 11, 19)[(row + k) % 4])
            c.rect(x + 1, sy + 11, pw - 2, 2, 5)
    elif kind == "shelf_low":
        c.rect(x, y - 6, pw, ph + 6, BLACK)
        c.rect(x + 1, y - 5, pw - 2, 3, 5)
        for k in range(pw // 6 - 1):
            c.rect(x + 3 + k * 6, y + (k * 3) % 4, 4, ph - 3 - (k * 3) % 4, (3, 23, 26, 6, 21)[k % 5])
            c.rect(x + 3 + k * 6, y + 3 + (k * 3) % 4, 4, 1, 30)
        c.rect(x + 1, f - 2, pw - 2, 2, 6)
    elif kind == "coins":
        c.rect(x + 1, y + 2, pw - 2, ph - 2, BLACK)
        c.box(x + 2, y + 10, pw - 4, ph - 11, WOOD)
        c.rect(x + 2, y + 16, pw - 4, 3, 13)
        c.box(x + 2, y - 8, pw - 4, 10, WOOD)
        c.heap(x + 3, y, pw - 6, 12, (4, 1, 30), 3)
        c.rect(x + pw // 2 - 3, y + 14, 6, 7, 1)
    else:
        raise ValueError(kind)
    c.outline()
    return c


def push_cart():
    """The cart that can be sent down its rail (PushCart)."""
    c = Canvas(40, 34, CLEAR, "cart")
    c.poly([(2, 9), (37, 9), (32, 26), (7, 26)], 15)
    c.poly([(2, 9), (9, 9), (11, 26), (7, 26)], 13)
    c.poly([(30, 9), (37, 9), (32, 26), (28, 26)], 16)
    c.rect(1, 7, 38, 4, 13)
    c.rect(1, 7, 38, 1, 11)
    c.heap(4, 0, 32, 10, COAL, 4)
    for x in (8, 19, 30):
        c.dot(x, 14, 11)
        c.dot(x, 22, 11)
    c.rect(10, 17, 21, 2, 6)
    c.rect(6, 26, 28, 2, 8)
    for x in (11, 29):
        c.disc(x, 28, 4, BLACK)
        c.ring(x, 28, 3, 13, 1)
        c.dot(x, 28, 11)
    c.outline()
    return c


def roof_prop():
    """Timber that holds cracked rock up (RoofProp)."""
    c = Canvas(44, 62, CLEAR, "prop")
    c.poly([(3, 10), (8, 1), (20, 4), (33, 0), (41, 9)], 15)
    c.poly([(3, 10), (8, 1), (20, 4), (18, 9)], 13)
    c.line(20, 4, 25, 9, BLACK)
    c.line(12, 4, 15, 9, BLACK)
    c.beam(5, 10, 34, 7, WOOD)
    c.slanted(12, 28, 20, 18, 4)
    c.slanted(32, 28, 25, 18, 4)
    c.beam(18, 18, 9, 40, WOOD)
    c.rect(15, 56, 15, 4, 13)
    c.rect(15, 56, 15, 1, 11)
    c.rect(18, 36, 9, 4, 25)                 # the red band every miner knew: do not strike
    c.rect(18, 36, 3, 4, 2)
    c.outline()
    return c


def shutter(number_of_bars=8, wide=68, side=False):
    """The grate that falls into a doorway (DoorShutter): from the front, or seen along its edge."""
    if side:
        c = Canvas(18, 100, CLEAR, "side")
        for k in range(8):
            y = 26 + k * 9
            c.rect(6, y - 24, 6, 26, BLACK)
            c.rect(7, y - 24, 4, 24, 15)
            c.rect(7, y - 24, 1, 24, 11)
            c.poly([(6, y), (12, y), (9, y + 5)], 13)
        c.beam(3, 2, 12, 8, WOOD)
        c.outline()
        return c
    c = Canvas(wide, 40, CLEAR, "front")
    for y in (12, 24):
        c.rect(1, y, wide - 2, 4, BLACK)
        c.rect(1, y + 1, wide - 2, 2, 13)
    for k in range(number_of_bars):
        x = 5 + k * 8
        c.rect(x - 2, 6, 6, 29, BLACK)
        c.rect(x - 1, 6, 4, 28, 15)
        c.rect(x - 1, 6, 1, 28, 11)
        c.poly([(x - 2, 33), (x + 3, 33), (x + 0.5, 39)], 13)
        for y in (13, 25):
            c.dot(x, y, 9)
    c.beam(1, 1, wide - 2, 7, WOOD)
    c.outline()
    return c


def waterwheel_frames(count=8, r=46):
    """The turning wheel of room 2-02."""
    frames = []
    for k in range(count):
        c = Canvas(2 * r + 12, 2 * r + 12, CLEAR, "wheel")
        m = r + 6
        turn = math.tau / 12 * k / count
        for j in range(12):
            a = turn + math.tau * j / 12
            x, y = m + math.cos(a) * (r - 1), m + math.sin(a) * (r - 1)
            nx, ny = -math.sin(a), math.cos(a)
            c.line(m, m, m + math.cos(a) * (r - 6), m + math.sin(a) * (r - 6), 8, 5)
            c.line(m, m, m + math.cos(a) * (r - 6), m + math.sin(a) * (r - 6), 6, 3)
            c.line(x - math.cos(a) * 12, y - math.sin(a) * 12, x + math.cos(a) * 3, y + math.sin(a) * 3, 8, 7)
            c.line(x - math.cos(a) * 12 + nx, y - math.sin(a) * 12 + ny, x + math.cos(a) * 3 + nx, y + math.sin(a) * 3 + ny, 5, 3)
            if math.sin(a) > 0.35 or math.cos(a) < -0.6:
                c.disc(x, y, 3, 28)
                c.disc(x, y, 1, 29)
        for rr, w in ((r - 6, 5), (r - 20, 3)):
            c.ring(m, m, rr, 8, w + 2)
            c.ring(m, m, rr - 1, 6, w)
            c.ring(m, m, rr - 1, 5, 1)
        c.disc(m, m, 8, 8)
        c.disc(m, m, 6, 13)
        c.disc(m - 1, m - 1, 3, 11)
        c.outline()
        frames.append(c)
    return frames
