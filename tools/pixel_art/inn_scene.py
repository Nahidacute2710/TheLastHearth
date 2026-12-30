"""D6: The Last Hearth seen from the road at night, and the lettering of its name.

Used by paint_menu.py (main menu) and paint_steam.py (store pictures), so that both show the same
house. Everything is palette indices on a mine_canvas.Canvas; the same parts are placed again for
every format instead of cutting one picture. ART_BIBLE "Menu chính và logo (D6)".
"""
import math
import random

import numpy as np

from forest_things import _post
from mine_canvas import BLACK, CLEAR, Canvas, bayer, fbm, noise, ramp_pick
from mine_things import _barrel, _crate

INN_W, EAVES, ROOF = 196, 88, 58
STONES = (16, 15, 33)
TIMBER = (18, 8, 7)
PLASTER = (8, 7, 6)
TILES = (18, 17, 15)
# Lit windows and door, offsets from (inn x, foot): x, y, w, h. The menu makes them breathe.
LIT = [(16, -74, 15, 17), (54, -74, 15, 17), (128, -74, 15, 17), (166, -74, 15, 17), (18, -33, 24, 18), (126, -33, 26, 18), (82, -35, 20, 35), (92, -122, 13, 14)]
CHIMNEY = (162, -191)          # top of the flue
SIGN = (62, -44)


# --- sky and land ---------------------------------------------------------------------------------------

def sky(c, horizon, seed=4, moon=None):
    """Night over ash: deep at the top, a last grey light at the horizon, torn clouds."""
    a = c.array()
    yy = np.linspace(0, 1, horizon)[:, None] * np.ones((1, c.w))
    cloud = fbm((horizon, c.w * 2), 46, seed)[:, ::2]
    value = yy * 0.62 + (cloud - 0.5) * 0.55
    a[:horizon] = ramp_pick(np.clip(value, 0, 1), (18, 18, 17, 17, 16, 16, 15, 33), 0.8)
    c.put(a)
    rng = random.Random(seed)
    for _ in range(c.w * horizon // 2600):
        x, y = rng.randrange(c.w), rng.randrange(max(horizon * 6 // 10, 1))
        if cloud[y, x] < 0.46:
            c.dot(x, y, rng.choice((13, 33, 11)))
    if moon:
        c.disc(moon[0], moon[1], moon[2], 11)
        c.disc(moon[0] - 1, moon[1] - 1, moon[2] - 1, 24)
        a = c.array()
        near = np.hypot(np.arange(c.w)[None, :] - moon[0], (np.arange(c.h)[:, None] - moon[1])) < moon[2] + 1
        a[near & (fbm(a.shape, 10, seed + 2) > 0.58)] = 33
        c.put(a)


def hills(c, base, height, ink, seed, rough=34, trees=0.0):
    """One line of hills, a dead wood on its back."""
    line = noise((1, c.w + 64), rough, seed)[0] * 0.7 + noise((1, c.w + 64), max(rough // 3, 4), seed + 1)[0] * 0.3
    rng = random.Random(seed)
    for x in range(c.w):
        top = int(base - height * line[x])
        c.rect(x, top, 1, c.h - top, ink)
        if rng.random() < trees:
            tall = rng.randrange(5, 14)
            c.rect(x, top - tall, 1, tall, ink)
            for k in range(rng.randrange(2, 5)):
                y = top - tall + rng.randrange(tall)
                s = rng.choice((-1, 1))
                c.line(x, y, x + s * rng.randrange(2, 5), y - rng.randrange(1, 4), ink)


def ground(c, foot, seed=8, path_x=None, light=None):
    """Ash like old snow, wheel ruts, a trodden path to the door."""
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    a = c.array()
    depth = np.clip((yy - foot) / max(c.h - foot, 1), 0, 1)
    wave = noise((1, c.w), 40, seed)[0] * 6
    zone = yy > foot - 5 + wave[None, :] * 0.6
    value = fbm(a.shape, 18, seed) * 0.45 + 0.36 - depth * 0.42
    painted = ramp_pick(np.clip(value, 0, 1), (18, 17, 16, 16, 15, 33, 33), 0.8)
    a[zone] = painted[zone]
    c.put(a)
    if path_x is not None:
        half = 11 + (yy - foot) * 0.55
        middle = path_x + np.sin((yy - foot) / 23.0) * 9 - (yy - foot) * 0.35
        trodden = zone & (np.abs(xx - middle) < half + noise(a.shape, 6, seed + 5) * 7 - 3)
        c.shade(trodden & (bayer(a.shape) > 0.3), -1)
    rng = random.Random(seed)
    for _ in range(c.w * (c.h - foot) // 240):
        x, y = rng.randrange(c.w), rng.randrange(foot + 4, max(c.h, foot + 5))
        c.rect(x, y, rng.randrange(2, 6), 1, rng.choice((17, 33, 13)))
    if light:
        for lx, ly, rx, ry, steps in light:
            d = ((xx - lx) / rx) ** 2 + ((yy - ly) / ry) ** 2
            warm = zone & (d < 1) & (np.clip(1 - d, 0, 1) * 1.15 * steps > bayer(a.shape))
            a = c.array()
            hot = warm & (np.clip(1 - d * 2.4, 0, 1) * steps > bayer(a.shape))
            a[warm] = np.where(a[warm] == 18, 8, 7)
            a[hot] = 5
            c.put(a)


def dead_tree(c, x, foot, tall, seed, ramp=(18, 17, 16), lean=0.0):
    rng = random.Random(seed)

    def limb(x0, y0, angle, length, w, depth):
        x1, y1 = x0, y0
        for _ in range(3):
            angle += rng.uniform(-0.18, 0.18)
            x1, y1 = x0 + math.cos(angle) * length / 3, y0 + math.sin(angle) * length / 3
            c.line(x0, y0, x1, y1, ramp[0], max(int(w), 1))
            if w >= 3:
                c.line(x0 - w * 0.3, y0, x1 - w * 0.3, y1, ramp[2], 1)
            x0, y0 = x1, y1
        if depth:
            for s in (-1, 1):
                limb(x1, y1, angle + s * rng.uniform(0.3, 0.75), length * rng.uniform(0.55, 0.8), w * 0.62, depth - 1)
    limb(x, foot, -math.pi / 2 + lean, tall * 0.42, max(tall / 13, 2), 4)
    for s in (-1, 1):
        c.line(x, foot - 3, x + s * tall * 0.09, foot + 1, ramp[0], 2)


def fence(c, x0, x1, foot, seed=5, ramp=(18, 8, 7)):
    rng = random.Random(seed)
    last = None
    for x in range(x0, x1, 15):
        tall = rng.randrange(11, 17)
        c.beam(x, foot - tall, 3, tall, ramp, False)
        if last is not None and rng.random() < 0.75:
            for up in (5, 10):
                c.line(last, foot - up - rng.randrange(-1, 2), x + 2, foot - up + rng.randrange(-1, 2), ramp[1], 2)
        last = x


# --- the house ---------------------------------------------------------------------------------------------

def _lit_window(c, x, y, w, h, bars=2, shutters=True):
    c.rect(x - 3, y - 3, w + 6, h + 6, BLACK)
    c.rect(x - 2, y - 2, w + 4, h + 4, TIMBER[2])
    c.rect(x, y, w, h, 2)
    c.rect(x + 1, y + 1, w - 2, h - 2, 1)
    c.rect(x + 2, y + h // 3, w - 4, h // 2, 30)
    for k in range(1, bars + 1):
        c.rect(x + w * k // (bars + 1), y, 1, h, 8)
    c.rect(x, y + h // 2, w, 1, 8)
    c.rect(x - 4, y + h + 2, w + 8, 2, 5)
    if shutters:
        for side in (-10, w + 4):
            c.rect(x + side - 1, y - 2, 8, h + 4, BLACK)
            c.plank_wall(x + side, y - 1, 6, h + 2, (8, 21, 7), 3)


def _stone_wall(c, x, y, w, h):
    c.rect(x - 1, y, w + 2, h, BLACK)
    for r, sy in enumerate(range(y, y + h, 7)):
        sx = x - (r % 2) * 6
        while sx < x + w:
            sw = 9 + (sx * 7 + r * 5) % 7
            x0, x1 = max(sx, x), min(sx + sw, x + w)
            if x1 - x0 > 1:
                tone = STONES[(sx * 3 + r * 7) % 3 if (sx + r) % 4 else 1]
                c.rect(x0, sy, x1 - x0 - 1, min(6, y + h - sy), tone)
                c.rect(x0, sy, x1 - x0 - 1, 1, 33 if tone != 33 else 13)
            sx += sw


def inn(c, x, foot):
    """The Last Hearth from the road: stone below, timber above, a chimney too big for the house."""
    top = foot - EAVES
    # chimney, behind the roof
    cx = x + 150
    _stone_wall(c, cx, foot - 182, 24, 100)
    c.box(cx - 3, foot - 186, 30, 5, (17, 33, 13))
    c.rect(cx + 4, foot - 191, 16, 5, BLACK)
    c.rect(cx + 5, foot - 190, 14, 2, 3)
    c.rect(cx + 8, foot - 190, 8, 1, 2)
    # wood store on the left, lean-to
    c.poly([(x - 34, foot - 28), (x + 2, foot - 44), (x + 2, foot - 38), (x - 34, foot - 22)], BLACK)
    c.poly([(x - 33, foot - 27), (x + 2, foot - 42), (x + 2, foot - 39), (x - 33, foot - 24)], 17)
    c.rect(x - 30, foot - 24, 30, 24, BLACK)
    for r in range(4):
        for k in range(5):
            lx, ly = x - 27 + k * 6 - (r % 2) * 2, foot - 3 - r * 5
            c.disc(lx, ly, 2, 7)
            c.dot(lx - 1, ly - 1, 4)
    c.beam(x - 32, foot - 24, 3, 24, TIMBER, False)
    # upper floor, hanging over the lower
    c.rect(x - 6, top, INN_W + 12, 42, BLACK)
    c.rect(x - 5, top, INN_W + 10, 41, PLASTER[1])
    rng = random.Random(6)
    for _ in range(130):
        c.rect(x - 4 + rng.randrange(INN_W + 4), top + rng.randrange(40), rng.randrange(2, 8), 1, rng.choice((8, 6)))
    for bx in (-5, 38, 78, 114, 151, INN_W + 1):
        c.beam(x + bx, top, 5, 41, TIMBER, False)
    for bx, s in ((4, 1), (100, -1), (86, 1), (INN_W - 7, -1)):
        c.slanted(x + bx, top + 38, x + bx + s * 9, top + 24, 3, TIMBER)
    c.beam(x - 7, top + 38, INN_W + 14, 6, TIMBER)
    for k in range(9):
        c.rect(x + 2 + k * 24, top + 45, 5, 4, BLACK)
        c.rect(x + 3 + k * 24, top + 45, 3, 3, 7)
    # lower floor, stone
    _stone_wall(c, x, foot - 44, INN_W, 44)
    for bx in (74, 108):
        c.beam(x + bx, foot - 44, 6, 44, TIMBER, False)
    # roof: long, a little sagged, ash lying on it like snow
    crest = top - ROOF
    for r in range(ROOF + 4):
        t = r / (ROOF + 3)
        half0, half1 = x + 26 - 40 * t, x + INN_W - 26 + 40 * t
        y = crest + r
        c.rect(int(half0) - 1, y, int(half1 - half0) + 2, 1, BLACK)
        sag = 0
        c.rect(int(half0), y + sag, int(half1 - half0), 1, TILES[1] if r % 5 else TILES[0])
        if r % 5 == 1:
            for k in range(int(half0) + (r // 5 % 2) * 4, int(half1) - 2, 8):
                c.rect(k, y, 4, 1, TILES[2] if (k * 7 + r) % 5 else 33)
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    a = c.array()
    drift = noise(a.shape, 13, 31) * 0.6 + noise(a.shape, 5, 32) * 0.4
    slope = np.clip((yy - crest) / ROOF, 0, 1)
    inside = (yy >= crest) & (yy < top + 2) & (xx > x + 26 - 40 * slope) & (xx < x + INN_W - 26 + 40 * slope) & np.isin(a, TILES + (33,))
    a[inside & (drift > 0.42 + slope * 0.36)] = 33
    a[inside & (drift > 0.52 + slope * 0.36)] = 13
    a[inside & (drift > 0.62 + slope * 0.36)] = 12
    c.put(a)
    c.beam(x + 22, crest - 3, INN_W - 44, 4, TIMBER, False)
    c.rect(x + 26, crest - 4, INN_W - 60, 1, 13)
    c.rect(x - 15, top + 2, INN_W + 30, 3, BLACK)
    c.rect(x - 14, top + 2, INN_W + 28, 1, 8)
    # dormer
    dx, dy = x + 98, crest + 24
    c.poly([(dx - 17, dy + 4), (dx, dy - 13), (dx + 17, dy + 4), (dx + 17, dy + 8), (dx - 17, dy + 8)], BLACK)
    c.poly([(dx - 15, dy + 5), (dx, dy - 11), (dx + 15, dy + 5)], 17)
    c.line(dx - 15, dy + 4, dx, dy - 11, 13)
    c.rect(dx - 11, dy + 5, 22, 25, BLACK)
    c.rect(dx - 10, dy + 6, 20, 23, PLASTER[0])
    for i, (wx, wy, w, h) in enumerate(LIT):
        if i == 6:
            continue
        _lit_window(c, x + wx, foot + wy, w, h, 1 if w < 20 else 2, shutters=i < 4)
    # the door, open a hand's breadth: whoever is on the road may come in
    wx, wy, w, h = LIT[6]
    c.rect(x + wx - 4, foot + wy - 5, w + 8, h + 5, BLACK)
    c.beam(x + wx - 3, foot + wy - 4, w + 6, 4, (8, 6, 5), False)
    c.rect(x + wx, foot + wy, w, h, 2)
    c.rect(x + wx + 7, foot + wy + 1, w - 8, h - 1, 1)
    c.rect(x + wx + 11, foot + wy + 3, w - 13, h - 5, 30)
    c.poly([(x + wx, foot + wy), (x + wx + 7, foot + wy + 3), (x + wx + 7, foot + 2), (x + wx, foot)], 7)
    c.line(x + wx + 7, foot + wy + 3, x + wx + 7, foot + 2, 8)
    c.dot(x + wx + 5, foot - 17, 1)
    c.box(x + wx - 6, foot, w + 12, 3, (17, 33, 13))
    # the sign: a flame in a ring
    sx, sy = x + SIGN[0], foot + SIGN[1]
    c.rect(sx - 13, sy - 4, 24, 2, 16)
    c.chain(sx - 8, sy - 2, sy + 3)
    c.chain(sx + 6, sy - 2, sy + 3)
    c.disc(sx - 1, sy + 11, 10, BLACK)
    c.disc(sx - 1, sy + 11, 9, 8)
    c.ring(sx - 1, sy + 11, 9, 5)
    flame_mark(c, sx - 1, sy + 17, 0.62)
    # what stands about the door
    _barrel(c, x + 56, foot - 15)
    _crate(c, x + 156, foot - 13, 15, 13)
    # warm light from the windows on the wall below them
    a = c.array()
    shape = a.shape
    glow = np.zeros(shape)
    for wx, wy, w, h in LIT:
        d = np.hypot((xx - x - wx - w / 2) / (w * 1.7), (yy - foot - wy - h / 2) / (h * 1.25))
        glow = np.maximum(glow, np.clip(1.15 - d, 0, 1))
    house = (yy > crest) & (yy < foot + 3) & (xx > x - 14) & (xx < x + INN_W + 14)
    warm = house & (glow > bayer(shape) * 1.1 + 0.05)
    table = {8: 7, 7: 6, 6: 5, 5: 4, 15: 7, 16: 8, 33: 6, 17: 8, 13: 5, 12: 20}
    b = a.copy()
    for old, new in table.items():
        b[warm & (a == old)] = new
    c.put(b)


def flame_mark(c, x, foot, s=1.0, inks=(3, 2, 1, 30)):
    """The sign of the house: one flame, leaning a little."""
    outer = [(-9, -3), (-10, -10), (-6, -17), (-7, -23), (-1, -19), (1, -30), (6, -21), (7, -14), (10, -9), (8, -2), (3, 0), (-4, 0)]
    for k, share in enumerate((1.0, 0.74, 0.5, 0.28)):
        c.poly([(x + px * share * s, foot + (py * share - k * 0.6) * s) for px, py in outer], inks[k])


def road_lamp(c, x, foot, tall=40):
    _post(c, x, foot, True, tall)


# --- the lettering --------------------------------------------------------------------------------------------

GLYPHS = {
    "T": ["#########", "#########", "#..###..#", "...###...", "...###...", "...###...", "...###...", "...###...", "...###...", "...###...", "..#####.."],
    "H": ["###...###", "###...###", ".#.....#.", ".##...##.", ".#######.", ".#######.", ".##...##.", ".##...##.", ".##...##.", "###...###", "###...###"],
    "E": ["########", "########", ".##...#.", ".##.....", ".#####..", ".#####..", ".##.....", ".##.....", ".##...#.", "########", "########"],
    "L": ["####....", "####....", ".##.....", ".##.....", ".##.....", ".##.....", ".##.....", ".##....#", ".##...##", "########", "########"],
    "A": ["...###...", "...###...", "..##.##..", "..##.##..", ".##...##.", ".##...##.", ".#######.", ".#######.", ".##...##.", "###...###", "###...###"],
    "S": [".######.", "########", "##....##", "##......", "######..", ".######.", "...#####", "......##", "##....##", "########", ".######."],
    "R": ["#######.", "########", ".##...##", ".##...##", ".######.", ".#####..", ".##.##..", ".##..##.", ".##...##", "####..##", "####...#"],
    "N": ["###...###", "####..###", ".###...#.", ".####..#.", ".##.#..#.", ".##.##.#.", ".##..#.#.", ".##..###.", ".##...##.", "###...###", "###....##"],
    "M": ["###.....###", "####...####", ".###...###.", ".####.####.", ".##.#.#.##.", ".##.###.##.", ".##..#..##.", ".##.....##.", ".##.....##.", "###.....###", "###.....###"],
    "I": ["#####", "#####", ".###.", ".###.", ".###.", ".###.", ".###.", ".###.", ".###.", "#####", "#####"],
    "C": [".######.", "########", "###...##", "##.....#", "##......", "##......", "##......", "##.....#", "###...##", "########", ".######."],
    "G": [".######.", "########", "###...##", "##......", "##......", "##..####", "##..####", "##....##", "###...##", "########", ".#####.#"],
    "O": [".######.", "########", "###..###", "##....##", "##....##", "##....##", "##....##", "##....##", "###..###", "########", ".######."],
}
# Vietnamese letters: the plain letter, a mark four rows high above it (centred), a horn for the u.
GLYPHS["Ư"] = ["###...###..", "###...###.#", ".##...##.##", ".##...####.", ".##...##...", ".##...##...", ".##...##...", ".##...##...", ".###.###...", ".#######...", "..#####...."]
MARKS = {"Ữ": ("Ư", [".##..#", "#.##.#", "#..##."]), "Á": ("A", ["...##", "..##.", ".##.."]), "Ê": ("E", ["..##..", ".####.", "##..##"])}


def word_size(word, scale, gap=2):
    return sum(len(_glyph(ch)[0]) for ch in word) * scale + gap * scale * (len(word) - 1), (11 + _above(word)) * scale


def _glyph(ch):
    return GLYPHS[MARKS[ch][0] if ch in MARKS else ch]


def _above(word):
    """Rows kept free over the letters for the marks."""
    return 4 if any(ch in MARKS for ch in word) else 0


def _letters(word, scale, gap):
    w, h = word_size(word, scale, gap)
    mask = np.zeros((h, w), dtype=bool)
    x = 0
    down = _above(word) * scale
    block = np.ones((scale, scale), dtype=bool)
    for ch in word:
        big = np.kron(np.array([[p == "#" for p in row] for row in _glyph(ch)]), block)
        mask[down:down + big.shape[0], x:x + big.shape[1]] = big
        if ch in MARKS:
            mark = np.kron(np.array([[p == "#" for p in row] for row in MARKS[ch][1]]), block)
            wide = 9 * scale if ch == "Ữ" else big.shape[1]
            left = x + (wide - mark.shape[1]) // 2 // scale * scale
            mask[:mark.shape[0], left:left + mark.shape[1]] |= mark
        x += big.shape[1] + gap * scale
    if scale > 2:   # rounded corners: hammered iron, not blocks
        inner = np.pad(mask, 1)
        corner = np.zeros_like(mask)
        for dy, dx in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
            side = ~inner[1 + dy:1 + dy + h, 1:1 + w] & ~inner[1:1 + h, 1 + dx:1 + dx + w]
            corner |= mask & side
        mask &= ~corner
    return mask


def letter(c, word, x, y, scale, gap=2, hot=True, rim=1):
    """A word of the title: iron at the top, glowing toward the foot, a dark edge all round."""
    mask = _letters(word, scale, gap)
    h, w = mask.shape
    a = c.array()
    pad = rim + 1
    field = np.zeros((c.h + 2 * pad, c.w + 2 * pad), dtype=bool)
    field[y + pad:y + pad + h, x + pad:x + pad + w] = mask
    edge = np.zeros_like(field)
    for dy in range(-pad, pad + 1):
        for dx in range(-pad, pad + 1):
            if dy * dy + dx * dx <= pad * pad + 1:
                edge |= np.roll(np.roll(field, dy, 0), dx, 1)
    edge |= np.roll(edge, 1, 0)
    a[edge[pad:-pad, pad:-pad]] = BLACK
    yy = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    grain = noise((h, w), max(scale * 2, 3), 9) * 0.22 - 0.11
    ramp = (31, 0, 30, 1, 1, 2, 2, 3) if hot else (13, 12, 11, 24, 9, 9)
    inks = ramp_pick(np.clip(yy + grain, 0, 1), ramp, 0.7)
    spot = np.zeros_like(a, dtype=bool)
    spot[y:y + h, x:x + w] = mask
    a[spot] = inks[mask]
    top = spot & ~np.roll(spot, 1, 0)
    a[top] = 31 if hot else 31
    low = spot & ~np.roll(spot, -1, 0)
    a[low] = 3 if hot else 13
    c.put(a)


def _line_size(words, scale, gap, space):
    sizes = [word_size(word, scale, gap) for word in words]
    return sum(w for w, _ in sizes) + space * scale * (len(words) - 1), max(h for _, h in sizes)


def _line(c, words, x, y, scale, gap, space, hot, rim=1):
    tall = _line_size(words, scale, gap, space)[1]
    for word in words:
        w, h = word_size(word, scale, gap)
        letter(c, word, x, y + tall - h, scale, gap, hot, rim)
        x += w + space * scale


# The name of the game: what still glows (hot) and the ash it lies in (iron). (words, times the scale, gap, space, hot)
NAME = {
    "en": [(["NAMES"], 2, 2, 0, True), (["IN", "THE", "ASH"], 1, 2, 6, False)],
    "vi": [(["NHỮNG", "CÁI", "TÊN"], 1, 1, 5, True), (["TRONG", "TRO"], 1, 1, 6, False)],
}
BETWEEN = 4


def title_size(scale, language="en"):
    sizes = [_line_size(words, scale * times, gap, space) for words, times, gap, space, _ in NAME[language]]
    return max(w for w, _ in sizes), sum(h for _, h in sizes) + BETWEEN * scale


def title(c, x, y, scale, language="en", flakes=True):
    """NAMES IN THE ASH: the names glow, the rest is cold; flakes come loose at the end of the big
    line and drift off. Returns the size drawn."""
    w, h = title_size(scale, language)
    at = y
    for words, times, gap, space, hot in NAME[language]:
        lw, lh = _line_size(words, scale * times, gap, space)
        _line(c, words, x + (w - lw) // 2, at, scale * times, gap, space, hot)
        if hot and flakes:
            _flakes(c, x + w, at, lh, max(scale // 2, 1), scale)
        at += lh + BETWEEN * scale
    return w, h


def _flakes(c, right, top, tall, size, scale):
    """The last letter crumbles: bites out of its edge, the crumbs beside and above it."""
    spots = [(1, 0.10, 3), (3, 0.02, 9), (2, 0.30, 2), (5, 0.18, 9), (4, 0.42, 1), (7, 0.06, 24), (6, 0.32, 24), (9, 0.20, 11), (3, 0.56, 3)]
    for dx, share, ink in spots:
        c.rect(int(right + (dx - 1) * scale), int(top + tall * share), size, size, ink)


def seal(c, x, y, scale):
    """For the smallest pictures: the big word alone."""
    letter(c, "NAMES", x, y, scale)
    return word_size("NAMES", scale)[0]
