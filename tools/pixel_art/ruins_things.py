"""D3: the things in the painted rooms of the Vael Ruins: landmarks, solids, small dressing, door
frames, foreground. Drawn on a mine_canvas.Canvas with palette indices (paint_ruins_rooms.py)."""
import math

import numpy as np

from mine_canvas import BLACK, CLEAR, Canvas
from mine_things import BRASS, IRON, OLD_WOOD, STEEL, WOOD, _barrel, _book, _candle, _crate, _figure, _jagged, _lantern, _paper, _plinth

T = 16
OVERHANG = 14
NIGHT = (16, 15, 33)      # the blue stone of the avenue
PALE = (33, 13, 11)       # white stone of the guild
DARKS = (18, 17, 16)      # black stone
WINE = (8, 21, 3)
GOLD = (6, 4, 1)
PLASTER = (6, 5, 4)
OAK = (18, 8, 7)
IVORY = (12, 10, 9)
FIRE = (3, 2, 1, 30, 31)


# --- helpers ----------------------------------------------------------------------------------------

def _flame(c, x, y, s=1.0):
    """A flame standing on (x, y)."""
    for r, tone in ((7, 3), (5, 2), (3.4, 1), (1.8, 30)):
        r *= s
        c.poly([(x - r, y - r * 0.6), (x - r * 0.5, y - r * 1.7), (x + r * 0.1, y - r * 2.9), (x + r * 0.7, y - r * 1.5), (x + r, y - r * 0.6), (x, y + r * 0.35)], tone)


def _paper_lantern(c, x, y, r=6, tone=(3, 2, 1), torn=False):
    """A round paper lantern hanging from (x, y)."""
    r = int(r)
    c.rect(x, y, 1, 3, 13)
    cy = y + 3 + r
    c.disc(x, cy, r + 1, BLACK)
    c.disc(x, cy, r, tone[0])
    c.disc(x, cy, r * 0.72, tone[1])
    c.disc(x, cy + 1, r * 0.42, tone[2])
    for k in (-0.55, 0.0, 0.55):
        c.d.arc([x - r * abs(k) - 0.5, cy - r, x + r * abs(k) + 0.5, cy + r], 90 if k < 0 else 270, 270 if k < 0 else 90, fill=tone[0])
    c.rect(x - 2, cy - r - 1, 5, 2, 6)
    c.rect(x - 2, cy + r, 5, 2, 6)
    c.rect(x, cy + r + 2, 1, 3, 4)
    if torn:
        c.poly([(x, cy), (x + r + 1, cy - r), (x + r + 1, cy + 2)], BLACK)


def _garland(c, x0, y0, wide, sag=14, step=26, tones=((3, 2, 1), (21, 3, 2), (2, 1, 30))):
    last = (x0, y0)
    for k in range(1, wide // 4 + 1):
        t = k * 4 / wide
        at = (x0 + k * 4, y0 + sag * 4 * t * (1 - t))
        c.line(last[0], last[1], at[0], at[1], BLACK, 2)
        c.line(last[0], last[1], at[0], at[1], 6)
        last = at
    for i, gx in enumerate(range(step // 2, wide - 6, step)):
        t = gx / wide
        _paper_lantern(c, int(x0 + gx), int(y0 + sag * 4 * t * (1 - t)), 5 + (i * 7) % 3, tones[i % len(tones)], i % 7 == 5)


def _cloth(c, x, y, w, tall, tone=WINE, sign=True, torn=False):
    """A hanging banner with the Order's flame."""
    end = [(x, y), (x + w, y), (x + w, y + tall), (x + w // 2, y + tall - 6), (x, y + tall)]
    if torn:
        end = [(x, y), (x + w, y), (x + w, y + tall * 0.7), (x + w * 0.8, y + tall * 0.62), (x + w * 0.6, y + tall), (x + w * 0.4, y + tall * 0.75), (x + w * 0.2, y + tall * 0.9), (x, y + tall * 0.6)]
    c.poly([(px - 1 if px == x else px + 1, py + 1) for px, py in end], BLACK)
    c.poly(end, tone[1])
    for k in range(3, w - 1, 5):
        c.rect(x + k, y + 1, 1, int(tall * 0.62), tone[0] if (k // 5) % 2 else tone[2])
    c.rect(x - 2, y - 2, w + 4, 3, 6)
    c.rect(x - 2, y - 2, w + 4, 1, 4)
    if sign and w >= 11:
        cx, cy = x + w // 2, y + int(tall * 0.42)
        c.poly([(cx, cy - 7), (cx + 4, cy), (cx + 2, cy + 5), (cx - 2, cy + 5), (cx - 4, cy)], 4)
        c.poly([(cx, cy - 3), (cx + 2, cy + 1), (cx, cy + 4), (cx - 2, cy + 1)], 1)


def _column(c, x, top, foot, w=16, ramp=NIGHT, broken=False):
    """Round column: x = left edge of the shaft."""
    c.rect(x - 4, foot - 6, w + 8, 7, BLACK)
    c.box(x - 3, foot - 6, w + 6, 6, ramp)
    c.rect(x - 1, top, w + 2, foot - top - 6, BLACK)
    c.rect(x, top, w, foot - top - 6, ramp[1])
    c.rect(x, top, max(2, w // 5), foot - top - 6, ramp[2])
    c.rect(x + w - max(3, w // 4), top, max(3, w // 4), foot - top - 6, ramp[0])
    for k in range(x + w // 3, x + w - 3, 4):
        c.rect(k, top + 2, 1, foot - top - 9, ramp[0])
    if broken:
        c.poly([(x - 2, top - 1), (x + w * 0.3, top + 7), (x + w * 0.6, top + 2), (x + w + 2, top + 9), (x + w + 2, top - 2)], BLACK)
        c.line(x, top + 2, x + w * 0.3, top + 8, ramp[2])
    else:
        c.rect(x - 4, top - 7, w + 8, 8, BLACK)
        c.box(x - 3, top - 6, w + 6, 6, ramp)


def _statue(c, x, foot, ramp=PALE, tall=44, torch=False):
    _figure(c, x, foot, ramp, tall, lantern=False)
    if torch:
        c.line(x + 7, foot - tall * 0.45, x + 13, foot - tall * 0.98, BLACK, 4)
        c.line(x + 7, foot - tall * 0.45, x + 13, foot - tall * 0.98, ramp[1], 2)
        c.poly([(x + 10, foot - tall * 0.95), (x + 13, foot - tall * 1.2), (x + 17, foot - tall * 0.95)], ramp[2])


def _window(c, x, y, w, h, lit=True, frame=7, cross=True, arch=False):
    c.rect(x - 2, y - 2, w + 4, h + 4, BLACK)
    if arch:
        c.disc(x + w / 2 - 0.5, y, w / 2 + 1, BLACK)
        c.disc(x + w / 2 - 0.5, y, w / 2 - 1, 2 if lit else 17)
    c.rect(x, y, w, h, 2 if lit else 17)
    if lit:
        c.rect(x + 1, y + 1, w - 2, h - 3, 1)
        c.rect(x + 2, y + h // 3, w - 4, h // 3, 30)
    else:
        c.rect(x + 1, y + 1, w // 2 - 1, h // 2, 16)
    if cross:
        c.rect(x + w // 2, y, 1, h, frame)
        c.rect(x, y + h // 2, w, 1, frame)
    c.rect(x - 3, y + h + 1, w + 6, 2, frame)


def _door(c, x, top, w, foot, tone=(8, 7, 6), lit=False, open_=False):
    c.rect(x - 3, top - 3, w + 6, foot - top + 3, BLACK)
    c.rect(x - 2, top - 2, w + 4, 2, 6)
    if open_:
        c.rect(x, top, w, foot - top, 2 if lit else 18)
        if lit:
            c.rect(x + 3, top + 3, w - 6, foot - top - 4, 1)
        c.poly([(x, top), (x + w * 0.35, top + 4), (x + w * 0.35, foot + 2), (x, foot)], tone[1])
        c.line(x + w * 0.35, top + 4, x + w * 0.35, foot + 2, tone[0])
    else:
        c.plank_wall(x, top, w, foot - top, tone, 5)
        c.rect(x, top + 5, w, 2, 13)
        c.rect(x, foot - 9, w, 2, 13)
        c.dot(x + w - 4, (top + foot) // 2, 1)
        c.dot(x + w - 4, (top + foot) // 2 + 1, 4)


def _tiles_roof(c, x, y, w, h, tone=(8, 21, 7), over=8):
    """A sloping tiled roof, seen from the front."""
    c.poly([(x - over - 2, y + h + 1), (x + 6, y - 2), (x + w - 6, y - 2), (x + w + over + 2, y + h + 1)], BLACK)
    for r in range(h):
        t = r / max(h - 1, 1)
        x0, x1 = x + 6 - (over + 6) * t, x + w - 6 + (over + 6) * t
        c.rect(int(x0), y + r, int(x1 - x0), 1, tone[1] if r % 5 else tone[0])
        if r % 5 == 1:
            for k in range(int(x0) + (r // 5 % 2) * 4, int(x1), 8):
                c.rect(k, y + r, 3, 1, tone[2])
    c.rect(x - over, y + h - 1, w + over * 2, 2, tone[2])


def _house(c, x, y, w, foot, roof=16, lit=(True,), door=None, tone=PLASTER, awning=None, sign=None, flowers=True, tiles=(8, 21, 7)):
    """A timber-framed front; `lit` = its windows from left to right, `door` = its place (0..1)."""
    c.rect(x - 1, y - 1, w + 2, foot - y + 1, BLACK)
    c.rect(x, y, w, foot - y, tone[1])
    for k in range(w * (foot - y) // 90):
        c.rect(x + c.rng.randrange(max(w - 6, 1)), y + c.rng.randrange(max(foot - y - 2, 1)), c.rng.randrange(2, 7), 1, tone[c.rng.choice((0, 2))])
    for bx in (x, x + w - 5):
        c.beam(bx, y, 5, foot - y, (8, 7, 6), False)
    c.beam(x, y + (foot - y) // 2 - 2, w, 4, (8, 7, 6), False)
    c.slanted(x + 6, y + (foot - y) // 2 - 4, x + 18, y + 2, 3, (8, 7, 6))
    c.slanted(x + w - 6, y + (foot - y) // 2 - 4, x + w - 18, y + 2, 3, (8, 7, 6))
    if roof:
        _tiles_roof(c, x, y - roof, w, roof, tiles)
    n = len(lit)
    for i, on in enumerate(lit):
        wx = int(x + (i + 0.5) * w / n) - 6
        if door is not None and abs(wx + 6 - (x + door * w)) < 16:
            continue
        _window(c, wx, y + 9, 13, 14, on)
        for side in (-7, 16):
            c.rect(wx + side, y + 8, 5, 17, BLACK)
            c.rect(wx + side + 1, y + 9, 3, 15, 22 if i % 2 else 21)
        if flowers:
            c.rect(wx - 3, y + 26, 19, 4, 8)
            for k in range(5):
                c.disc(wx - 1 + k * 4, y + 25, 2, 22)
                c.dot(wx - 1 + k * 4, y + 24, (3, 1, 9)[(k + i) % 3])
    if door is not None:
        dx = int(x + door * w) - 9
        _door(c, dx, foot - 34, 18, foot, (8, 21, 3) if sign else (8, 7, 6))
        c.rect(dx - 5, foot - 1, 28, 3, 13)
    if awning:
        for k in range(0, w - 8, 8):
            c.poly([(x + 4 + k, y + 30), (x + 12 + k, y + 30), (x + 12 + k + 2, y + 42), (x + 2 + k, y + 42)], (awning, 9)[(k // 8) % 2])
        c.rect(x + 2, y + 29, w - 4, 2, 7)


def _stone_arch(c, x, y, w, foot, ramp, inside=18, thick=12):
    """An open arch; (x, y, w) = the opening, y = where its round part starts."""
    c.rect(x - thick - 1, y - 2, w + thick * 2 + 2, foot - y + 2, BLACK)
    c.disc(x + w / 2, y, w / 2 + thick + 1, BLACK)
    for side in (x - thick, x + w):
        c.rect(side, y, thick, foot - y, ramp[1])
        for k in range(y + 6, foot, 11):
            c.rect(side, k, thick, 1, ramp[0])
        c.rect(side, y, 2, foot - y, ramp[2])
        c.rect(side + thick - 2, y, 2, foot - y, ramp[0])
    c.disc(x + w / 2, y, w / 2 + thick, ramp[1])
    for k in range(13):
        a = math.pi + math.pi * k / 12
        c.line(x + w / 2 + math.cos(a) * w / 2, y + math.sin(a) * w / 2, x + w / 2 + math.cos(a) * (w / 2 + thick), y + math.sin(a) * (w / 2 + thick), ramp[0])
    c.d.arc([x - thick, y - w / 2 - thick, x + w + thick, y + w / 2 + thick], 180, 290, fill=ramp[2], width=2)
    c.disc(x + w / 2, y, w / 2, BLACK)
    c.disc(x + w / 2, y, w / 2 - 1, inside)
    c.rect(x, y, w, foot - y, inside)


def _shelf(c, x, top, w, foot, ramp=OAK, fill=1.0, papers=True, rows=None):
    """A bookcase against the wall."""
    c.rect(x - 2, top - 2, w + 4, foot - top + 3, BLACK)
    c.rect(x, top, w, foot - top, 18)
    n = rows or max(1, (foot - top) // 13)
    for r in range(n):
        sy = top + 2 + r * (foot - top - 4) // n
        sh = (foot - top - 4) // n - 2
        k = x + 3
        while k < x + w - 5:
            bw = c.rng.randrange(2, 5)
            bh = sh - c.rng.randrange(1, 4)
            if c.rng.random() < fill:
                tone = c.rng.choice((21, 8, 23, 22, 7, 10, 16, 6))
                c.rect(k, sy + sh - bh, bw, bh, tone)
                c.rect(k, sy + sh - bh, 1, bh, {21: 3, 8: 7, 23: 28, 22: 26, 7: 5, 10: 9, 16: 15, 6: 4}[tone])
                if papers and c.rng.random() < 0.3:
                    c.rect(k, sy + sh - bh + 3, bw, 1, 9)
            else:
                bw = c.rng.randrange(4, 9)
            k += bw + (1 if c.rng.random() < 0.2 else 0)
        c.rect(x, sy + sh, w, 2, ramp[2])
        c.rect(x, sy + sh + 1, w, 1, ramp[1])
    c.rect(x, top, 3, foot - top, ramp[2])
    c.rect(x + w - 3, top, 3, foot - top, ramp[1])
    c.rect(x - 2, top - 4, w + 4, 4, ramp[2])


def _drawers(c, x, top, w, foot, open_at=None, step=(14, 9)):
    c.rect(x - 2, top - 3, w + 4, foot - top + 4, BLACK)
    for r, yy in enumerate(range(top, foot - step[1] + 1, step[1])):
        for k, xx in enumerate(range(x, x + w - step[0] + 1, step[0])):
            tone = ((r * 5 + k * 3) % 4)
            c.rect(xx + 1, yy + 1, step[0] - 1, step[1] - 1, (7, 7, 6, 8)[tone])
            c.rect(xx + 1, yy + 1, step[0] - 1, 1, 5)
            c.rect(xx + 4, yy + 3, 6, 3, 10)
            c.rect(xx + 5, yy + 4, 4, 1, 12)
            if open_at == (k, r):
                c.rect(xx + 1, yy + 1, step[0] - 1, step[1] - 1, 18)
                c.rect(xx - 1, yy + 5, step[0] + 3, step[1] + 2, BLACK)
                c.rect(xx, yy + 6, step[0] + 1, step[1], 6)
                c.rect(xx + 2, yy + 7, step[0] - 3, 3, 18)
                c.rect(xx + 4, yy + 11, 7, 3, 9)
    c.rect(x - 3, top - 5, w + 6, 4, 6)
    c.rect(x - 3, top - 5, w + 6, 1, 4)


def _brick_oven(c, x, y, w, foot, mouth, hot=True, ramp=(8, 21, 7)):
    """A masonry front with a round mouth; mouth = (cx, r)."""
    c.rect(x - 1, y - 1, w + 2, foot - y + 2, BLACK)
    c.rect(x, y, w, foot - y, ramp[1])
    for r, yy in enumerate(range(y, foot, 6)):
        c.rect(x, yy, w, 1, ramp[0])
        for xx in range(x + (r % 2) * 6, x + w, 12):
            c.rect(xx, yy, 1, 6, ramp[0])
        for xx in range(x + 3 + (r % 3) * 9, x + w - 6, 30):
            c.rect(xx, yy + 2, 6, 2, ramp[2])
    cx, r = mouth
    c.disc(cx, foot - r * 0.9, r + 5, BLACK)
    c.rect(cx - r - 5, foot - int(r * 0.9), r * 2 + 10, int(r * 0.9), BLACK)
    c.d.arc([cx - r - 4, foot - r * 0.9 - r - 4, cx + r + 4, foot - r * 0.9 + r + 4], 180, 360, fill=ramp[2], width=3)
    c.disc(cx, foot - r * 0.9, r, 3 if hot else 17)
    c.rect(cx - r, foot - int(r * 0.9), r * 2, int(r * 0.9) - 2, 3 if hot else 17)
    if hot:
        c.d.pieslice([cx - r * 0.8, foot - 3 - r * 1.3, cx + r * 0.8, foot - 3 + r * 1.3], 180, 360, fill=2)
        c.d.pieslice([cx - r * 0.55, foot - 3 - r * 0.8, cx + r * 0.55, foot - 3 + r * 0.8], 180, 360, fill=1)
        for k in (-0.5, 0.0, 0.45):
            _flame(c, cx + k * r, foot - 4, r / 16.0)
    c.rect(cx - r - 6, foot - 3, r * 2 + 12, 4, 13)


def _table(c, x, y, w, h, tone=WOOD, cloth=None):
    c.rect(x - 1, y - 1, w + 2, h + 2, BLACK)
    c.rect(x, y, w, h - 7, tone[2])
    for k in range(y + 4, y + h - 8, 5):
        c.rect(x, k, w, 1, tone[1])
    c.rect(x, y + h - 7, w, 3, tone[1])
    for lx in (x + 1, x + w - 6):
        c.rect(lx, y + h - 5, 5, 5, tone[0])
    if cloth is not None:
        c.rect(x + 3, y, w - 6, h - 9, cloth)
        c.rect(x + 3, y + h - 10, w - 6, 1, 1)


def _chair(c, x, y, tone=(8, 7, 6), back=True, wide=11):
    if back:
        c.rect(x - 1, y - 17, wide + 2, 19, BLACK)
        c.box(x, y - 16, wide, 14, tone)
        c.rect(x + 3, y - 13, wide - 6, 8, tone[0])
    c.rect(x - 1, y - 4, wide + 2, 7, BLACK)
    c.box(x, y - 3, wide, 5, tone)


def _bowl(c, x, y, tone=24, inside=13):
    c.disc(x, y, 5, BLACK, 4)
    c.disc(x, y - 1, 4, tone, 3)
    c.disc(x, y - 1, 3, inside, 1.6)


def _name(c, x, y, wide, tone=12):
    """A name nobody can read any more: a few strokes."""
    k = 0
    while k < wide:
        n = c.rng.randrange(1, 4)
        c.rect(x + k, y + (k % 2), min(n, wide - k), 1, tone)
        k += n + 1


def _strip(c, x, y, tall, tone=10):
    c.rect(x - 1, y, 6, tall + 1, BLACK)
    c.rect(x, y, 4, tall, tone)
    c.rect(x + 3, y, 1, tall, 12)
    for k in range(y + 3, y + tall - 3, 4):
        c.rect(x + 1, k, 2, 1, 23 if (k + x) % 3 else 35)
    c.poly([(x, y + tall), (x + 2, y + tall + 3), (x + 4, y + tall)], tone)


def _scales_fire(c, x, foot, s=1.0, ramp=DARKS):
    """A fire bowl on a stem."""
    c.poly([(x - 5 * s, foot), (x - 2 * s, foot - 14 * s), (x + 2 * s, foot - 14 * s), (x + 5 * s, foot)], BLACK)
    c.poly([(x - 4 * s, foot - 1), (x - 1.4 * s, foot - 14 * s), (x + 1.4 * s, foot - 14 * s), (x + 4 * s, foot - 1)], ramp[2])
    c.d.pieslice([x - 13 * s, foot - 26 * s, x + 13 * s, foot - 8 * s], 0, 180, fill=BLACK)
    c.d.pieslice([x - 11 * s, foot - 24 * s, x + 11 * s, foot - 10 * s], 0, 180, fill=6)
    c.rect(int(x - 11 * s), int(foot - 18 * s), int(22 * s), 2, 4)
    _flame(c, x, foot - 18 * s, 1.3 * s)


# --- floor ------------------------------------------------------------------------------------------

def floor_decor(c, room, number):
    for entry in room["decor"]:
        kind, x, y = entry[0], entry[1] * T + 8, entry[2] * T + 8
        rng = c.rng
        if kind == "ash":
            for _ in range(46):
                a, r = rng.random() * math.tau, rng.random() ** 0.6
                px, py = int(x + math.cos(a) * 34 * r), int(y + math.sin(a) * 11 * r)
                c.rect(px, py, rng.randrange(2, 7), 1, rng.choice((12, 14, 13)))
        elif kind == "petals":
            for _ in range(34):
                c.rect(x + rng.randint(-60, 60), y + rng.randint(-26, 26), 2, 1, rng.choice((3, 3, 2, 21, 9)))
        elif kind == "papers":
            for k in range(8):
                _paper(c, x + rng.randint(-32, 32), y + rng.randint(-14, 14), rng.choice((5, 6, 7)), 5, k == 0)
        elif kind == "shoes":
            for k in (0, 7, 20, 26):
                c.rect(x + k, y - 2, 4, 5, (7, 21)[k > 10])
                c.rect(x + k, y + 3, 5, 1, BLACK)
        elif kind == "cracks":
            for k in range(6):
                a = math.tau * k / 6 + 0.4
                pts = _jagged(c, x, y, x + math.cos(a) * 44, y + math.sin(a) * 24, 6, 4)
                c.d.line(pts, fill=18, width=4)
                c.d.line(pts, fill=3, width=2)
                c.d.line(pts[:4], fill=1, width=1)
        elif kind == "vegetables":
            for k in range(9):
                c.disc(x + rng.randint(-18, 18), y + rng.randint(-8, 8), 2, (22, 3, 5)[k % 3])
        elif kind == "plates":
            for k in range(3):
                _bowl(c, x - 14 + k * 14, y + (k % 2) * 6)
        elif kind == "coal":
            c.heap(x - 14, y - 8, 28, 14, (18, 17, 15), 4)
        elif kind == "fallen_chair":
            c.shadow(x - 12, y - 4, 28, 12)
            c.poly([(x - 12, y - 5), (x + 4, y - 8), (x + 7, y + 1), (x - 9, y + 5)], BLACK)
            c.poly([(x - 10, y - 4), (x + 3, y - 6), (x + 5, y), (x - 8, y + 3)], 7)
            c.line(x + 4, y - 6, x + 14, y - 10, 6, 2)
            c.line(x + 6, y, x + 16, y - 2, 6, 2)
        elif kind == "toys":
            c.rect(x, y - 4, 8, 5, 5)
            c.rect(x + 7, y - 8, 4, 5, 5)
            c.rect(x + 1, y + 1, 2, 3, 6)
            c.rect(x + 6, y + 1, 2, 3, 6)
            c.disc(x + 20, y, 4, BLACK)
            c.disc(x + 20, y, 3, 3)
            c.rect(x + 17, y, 7, 1, 9)
            c.box(x - 14, y - 2, 7, 6, (6, 4, 1))
        elif kind == "books":
            for k in range(3):
                c.box(x - 8 + (k % 2) * 3, y + 2 - k * 4, 14, 4, ((8, 21, 3), (17, 23, 28), (8, 7, 5))[k])
        elif kind == "cat":
            c.shadow(x - 9, y, 20, 7)
            c.disc(x, y, 6, BLACK, 5)
            c.disc(x, y - 1, 5, 6, 4)
            c.disc(x + 5, y - 5, 4, BLACK)
            c.disc(x + 5, y - 5, 3, 5)
            c.poly([(x + 3, y - 7), (x + 3, y - 11), (x + 6, y - 8)], 6)
            c.poly([(x + 6, y - 8), (x + 9, y - 11), (x + 8, y - 6)], 6)
            c.d.arc([x - 14, y - 6, x - 2, y + 5], 60, 220, fill=5, width=2)
            c.dot(x + 6, y - 5, 30)


def book_well(c, x, y, w, h, number):
    """V4-03: a shaft lined with books, going down until the light is ink."""
    c.rect(x - 5, y - 5, w + 10, h + 10, BLACK)
    c.box(x - 4, y - 4, w + 8, h + 8, PALE)
    c.rect(x, y, w, h, 18)
    for ring in range(4):
        ix, iy = ring * 11, ring * 8
        x0, y0, ww = x + ix, y + iy, w - ix * 2
        tones = ((21, 8, 23, 7, 10, 22), (8, 23, 7, 21, 16, 8), (16, 23, 17, 8, 16, 23), (17, 23, 17, 16, 23, 17))[ring]
        for k in range(x0, x0 + ww - 2, 3):
            c.rect(k, y0 + c.rng.randrange(0, 2), 2, 11, tones[c.rng.randrange(6)])
        c.rect(x0, y0 + 11, ww, 2, (6, 7, 15, 16)[ring])
        for side in (x0, x0 + ww - 7):
            for k in range(y0 + 13, y + h - iy // 2 - 4, 5):
                c.rect(side, k, 7, 3, tones[(k // 5) % 6])
            c.rect(side if side != x0 else side + 7, y0 + 11, 1, y + h - y0 - iy // 2 - 14, (6, 7, 15, 16)[ring])
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    d = np.hypot((xx - x - w / 2) / (w * 0.30), (yy - y - h * 0.72) / (h * 0.30))
    from mine_canvas import bayer
    d = d + (bayer(d.shape) - 0.5) * 0.35
    a = c.array()
    a[d < 1.0] = 23
    a[d < 0.7] = 35
    a[d < 0.35] = 34
    c.put(a)
    for k in range(5):
        _paper(c, x + w // 3 + k * 13, y + h // 2 + (k * 17) % 26, 5, 4)
    c.rect(x + w - 34, y - 12, 3, h - 10, 6)
    c.rect(x + w - 24, y - 12, 3, h - 10, 6)
    for k in range(y - 8, y + h - 26, 6):
        c.rect(x + w - 34, k, 13, 2, 5)


# --- walls ------------------------------------------------------------------------------------------

def _foot(face, c, x):
    column = face[:, min(max(int(x), 0), c.w - 1)]
    for y in np.nonzero(column == 1)[0]:
        if column[max(y - 30, 0)] >= 25 and y < c.h * 0.62:
            return int(y)
    return None


def wall_dressing(c, room, number, face, doors):
    """What repeats along the northern fronts of a floor, wherever nothing else stands."""
    kind, lx, ly, lw, _lh = room["land"]
    taken = [(lx * T - 14, (lx + lw) * T + 14)] if ly <= 7 else []
    for entry in room["decor"]:
        if entry[0] in ("banners", "washing", "shelf_pots", "strips", "garland"):
            wide = {"banners": 24, "washing": 92, "shelf_pots": 60, "strips": 50, "garland": 0}[entry[0]]
            if wide:
                taken.append((entry[1] * T - 6, entry[1] * T + wide))
    for side, at, _k in doors:
        if side == "N":
            taken.append(((at - 3) * T - 4, (at + 3) * T + 4))

    def free(x0, x1):
        a, b = _foot(face, c, x0), _foot(face, c, x1)
        return a is not None and a == b and all(q <= x0 or p >= x1 for p, q in taken)

    step = {1: 74, 2: 60, 3: 64, 4: 112, 5: 96}[number]
    for i, x in enumerate(range({1: 40, 2: 66, 3: 48, 4: 60, 5: 88}[number], c.w - 40, step)):
        y = _foot(face, c, x + 8)
        if y is None:
            continue
        if number == 1 and free(x - 6, x + 26):
            if i % 3 == 1:
                _column(c, x, y - 44, y + 2, 14, NIGHT)
            else:
                _window(c, x, y - 32, 16, 18, i % 5 == 0, 15, True, True)
        elif number == 2 and free(x - 4, x + 46):
            if i % 3 == 2:
                _door(c, x + 12, y - 32, 18, y, ((8, 22, 26), (8, 21, 3), (17, 23, 28))[i % 9 // 3])
            else:
                _window(c, x + 14, y - 38, 14, 14, i % 4 == 0)
                c.rect(x + 11, y - 21, 20, 4, 8)
                for k in range(5):
                    c.disc(x + 13 + k * 4, y - 22, 2, 22)
        elif number == 3 and free(x - 4, x + 26):
            if i % 2 == 0:
                _column(c, x, y - 44, y + 1, 12, (8, 6, 4))
                c.rect(x - 2, y - 48, 16, 2, 1)
            else:
                c.rect(x + 2, y - 26, 12, 3, 6)
                for k in (3, 8, 12):
                    _candle(c, x + k, y - 26, 4)
        elif number == 4 and free(x - 4, x + 34):
            if i % 2:
                c.rect(x, y - 50, 3, 52, 6)
                c.rect(x + 14, y - 50, 3, 52, 6)
                c.rect(x + 17, y - 50, 1, 52, 18)
                for k in range(y - 46, y, 7):
                    c.rect(x, k, 17, 2, 5)
            else:
                c.rect(x + 6, y - 34, 12, 2, 13)
                _lantern(c, x + 12, y - 33)
        elif number == 5 and free(x - 6, x + 26):
            _column(c, x, y - 44, y + 3, 18, DARKS)
            c.rect(x + 7, y - 34, 4, 26, 18)
            c.rect(x + 8, y - 33, 2, 24, 2)
            c.rect(x + 8, y - 28, 1, 14, 1)


def wall_decor(c, room, number):
    for entry in room["decor"]:
        kind, x, y = entry[0], entry[1] * T, entry[2] * T
        if kind == "banners":
            _cloth(c, x, max(y - 56, 8), 20, 44, torn=(entry[1] % 3 == 0))
        elif kind == "garland":
            _garland(c, x, max(y - 46, 4), entry[3] * T)
        elif kind == "candles":
            c.disc(x + 8, y + 9, 10, 8, 4)
            for k, tall in enumerate((5, 8, 4, 6)):
                _candle(c, x + 1 + k * 4, y + 9 - (k % 2) * 2, tall)
        elif kind == "washing":
            for k in range(90):
                c.dot(x + k, y - 24 + int(5 * math.sin(k / 90 * math.pi)), 10)
            for k, (tone, dark, tall) in enumerate(((9, 10, 13), (3, 21, 9), (24, 13, 14), (22, 14, 8), (9, 12, 11))):
                cx = x + 6 + k * 17
                cy = y - 23 + int(5 * math.sin((8 + k * 17) / 90 * math.pi))
                c.rect(cx - 1, cy, 13, tall + 1, BLACK)
                c.rect(cx, cy, 11, tall, tone)
                c.rect(cx + 8, cy, 3, tall, dark)
        elif kind == "shelf_pots":
            c.beam(x, y - 26, 56, 4, WOOD, False)
            for k in range(4):
                c.disc(x + 7 + k * 14, y - 32, 6, BLACK, 5)
                c.disc(x + 7 + k * 14, y - 33, 5, (6, 13, 3, 24)[k], 4)
                c.disc(x + 6 + k * 14, y - 35, 2, (4, 11, 2, 9)[k], 1)
        elif kind == "strips":
            for k in range(6):
                _strip(c, x + k * 8, max(y - 58, 0), 26 + (k * 11) % 22, (10, 9, 10)[k % 3])
        elif kind == "keepsakes":
            c.shadow(x - 8, y, 44, 16)
            c.ring(x + 4, y + 6, 3, 1, 1)
            c.rect(x + 12, y + 2, 2, 10, 13)
            c.rect(x + 10, y + 11, 6, 3, 6)
            c.rect(x + 22, y + 6, 6, 7, 24)
            c.disc(x + 35, y + 10, 2, 30)


# --- doors ------------------------------------------------------------------------------------------

def doors(c, number, found):
    """A frame in every doorway, so an exit reads as one from across the room."""
    ramp = {1: NIGHT, 2: (8, 7, 6), 3: (8, 6, 4), 4: (16, 15, 13), 5: DARKS}[number]
    glow = {1: 1, 2: 1, 3: 1, 4: 34, 5: 2}[number]
    for side, at, _kind in found:
        mid = at * T
        if side in ("W", "E"):
            x = 14 if side == "W" else c.w - 24
            for y0, tall in ((mid - 32 - 34, 36), (mid + 32, 14)):
                c.rect(x - 1, y0 - 1, 12, tall + 2, BLACK)
                c.box(x, y0, 10, tall, ramp)
            c.rect(x - 4, mid - 73, 18, 9, BLACK)
            c.box(x - 3, mid - 72, 16, 7, ramp)
            if number == 1:
                _paper_lantern(c, x + 5, mid - 62, 5)
            else:
                c.rect(x + 2, mid - 58, 7, 9, BLACK)
                c.rect(x + 3, mid - 57, 5, 7, glow)
                c.rect(x + 4, mid - 55, 3, 4, 31)
            field = np.zeros((c.h, c.w), dtype=np.float32)
            for k in range(26):
                field[mid - 32:mid + 32, k if side == "W" else c.w - 1 - k] = -2.0 * (1 - k / 26)
            c.shade_field(field)
        else:
            top = 6 if side == "N" else c.h - 30
            for x in (mid - 42, mid + 32):
                c.rect(x - 1, top + 7, 12, 54 if side == "N" else 28, BLACK)
                c.box(x, top + 8, 10, 52 if side == "N" else 26, ramp)
                if side == "N":
                    c.rect(x + 2, 34, 7, 9, BLACK)
                    c.rect(x + 3, 35, 5, 7, glow)
                    c.rect(x + 4, 37, 3, 4, 31)
            field = np.zeros((c.h, c.w), dtype=np.float32)
            for k in range(30):
                field[k if side == "N" else c.h - 1 - k, mid - 32:mid + 32] = -2.0 * (1 - k / 30)
            c.shade_field(field)


def foreground(room, number, w, h, found):
    """Close to the eye, nearly black: only over walls, corners and lintels."""
    c = Canvas(w, h, CLEAR, room["name"])
    taken = {side: at for side, at, _k in found}
    edge = {1: 17, 2: 8, 3: 8, 4: 16, 5: 17}[number]
    if "N" in taken:
        at = taken["N"] * T
        c.rect(at - 46, 2, 92, 13, BLACK)
        c.box(at - 45, 3, 90, 11, {1: NIGHT, 2: (8, 7, 6), 3: (8, 6, 4), 4: (16, 15, 13), 5: DARKS}[number])
        if number in (1, 3):
            c.poly([(at, 3), (at + 5, 9), (at, 14), (at - 5, 9)], 1)
    rng = c.rng
    if number == 1:
        for x in (10, w - 40):
            _cloth(c, x, -6, 26, 34 + rng.randint(0, 12), (18, 8, 21), False, rng.random() < 0.5)
    elif number == 2:
        for left in (True, False):
            x = 0 if left else w - 60
            c.poly([(x, h), (x, h - 26 if left else h - 10), (x + 60, h - 10 if left else h - 26), (x + 60, h)], 18)
            c.line(x, h - 26 if left else h - 10, x + 60, h - 10 if left else h - 26, edge, 2)
            for k in range(4):
                c.line(x + 8 + k * 14, h, x + 8 + k * 14, h - 14, edge)
    elif number == 3:
        for x, way in ((0, 1), (w, -1)):
            c.poly([(x, 0), (x + way * 46, 0), (x + way * 26, 30), (x + way * 12, 70), (x, 90)], 18)
            c.poly([(x + way * 40, 0), (x + way * 46, 0), (x + way * 26, 30), (x + way * 12, 70), (x + way * 8, 70), (x + way * 21, 30)], 8)
            c.rect(x if way > 0 else x - 14, 66, 14, 4, 6)
    elif number == 4:
        for k in range(5):
            x = (14 + k * 12) if k < 3 else w - 20 - (k - 3) * 13
            tall = 28 + rng.randint(0, 22)
            c.rect(x, 0, 6, tall, 16)
            c.poly([(x, tall), (x + 3, tall + 4), (x + 6, tall)], 16)
        for x in (0, w - 34):
            for k in range(3):
                c.rect(x + k * 3, h - 10 - k * 6, 32 - k * 5, 6, 18 if k % 2 else 17)
    else:
        for x in (22, w - 26):
            for k in range(3):
                c.chain(x + k * 7, 0, 26 + k * 9, (18, 18, 17))
        for k in range(12):
            x = w * 0.1 + k * w * 0.07
            if "S" in taken and abs(x + 12 - taken["S"] * T) < 60:
                continue
            c.poly([(x, h), (x + 9, h - rng.randint(6, 14)), (x + 24, h)], 18)
    return c


# --- landmarks --------------------------------------------------------------------------------------

def landmark(c, desc, number):
    """desc = (kind, x, y, w, h) in tiles. Stands on its footprint, rises over the wall behind it."""
    kind, x, y, w, h = desc
    px, py, pw, ph = x * T, y * T, w * T, h * T
    c.shadow(px - 12, py + ph - 14, pw + 26, 30, -2)
    LAND[kind](c, px, py, pw, ph, number)


# 1. The avenue

def city_gate(c, x, y, w, h, n):
    f = y + h
    for tx in (x, x + w - 34):
        c.rect(tx - 1, 6, 36, f - 6, BLACK)
        c.rect(tx, 7, 34, f - 8, 15)
        for r, yy in enumerate(range(8, f - 4, 12)):
            c.rect(tx, yy, 34, 1, 17)
            for k in range(tx + (r % 2) * 9, tx + 34, 18):
                c.rect(k, yy, 1, 12, 17)
        c.rect(tx, 7, 4, f - 8, 33)
        c.rect(tx + 28, 7, 6, f - 8, 16)
        for k in range(3):
            c.box(tx - 2 + k * 13, 2, 11, 9, NIGHT)
        _window(c, tx + 12, 32, 9, 14, True, 15, False, True)
    _stone_arch(c, x + 44, y - 4, w - 88, f - 2, NIGHT, 17, 10)
    for k in range(4):
        c.rect(x + 46, f - 6 - k * 7, w - 92, 7, (16, 16, 17, 17)[k])
    for side in (0, 1):     # both leaves stand open
        dx = x + 46 if side == 0 else x + w - 58
        c.plank_wall(dx, y - 2, 11, f - y - 2, (8, 21, 3), 4)
        c.rect(dx, y + 12, 11, 2, 13)
        c.rect(dx, y + 32, 11, 2, 13)
    _cloth(c, x + 9, 52, 17, 46)
    _cloth(c, x + w - 26, 52, 17, 46)
    c.rect(x + 40, 8, w - 80, 14, BLACK)
    c.box(x + 41, 9, w - 82, 12, NIGHT)
    _name(c, x + 48, 14, w - 98, 11)


def lantern_float(c, x, y, w, h, n):
    """The litter of the procession: a flame of paper as tall as a house."""
    f = y + h
    cx = x + w // 2
    c.beam(x - 10, f - 20, w + 20, 7, (8, 21, 3))
    for k in (x + 8, x + w - 20):
        c.disc(k + 6, f - 6, 11, BLACK)
        c.ring(k + 6, f - 6, 9, 6, 3)
        for a in range(4):
            c.line(k + 6, f - 6, k + 6 + math.cos(a * 0.8) * 8, f - 6 + math.sin(a * 0.8) * 8, 5)
    c.rect(x + 10, f - 34, w - 20, 15, BLACK)
    c.box(x + 11, f - 33, w - 22, 13, WINE)
    for k in range(x + 16, x + w - 18, 14):
        c.poly([(k, f - 31), (k + 5, f - 26), (k, f - 21), (k - 5, f - 26)], 4)
    for s, tone in ((1.0, BLACK), (0.95, 3), (0.76, 2), (0.54, 1), (0.30, 30)):
        c.poly([(cx - 34 * s, f - 34 - 6 * (1 - s) * 5), (cx - 40 * s, f - 62), (cx - 22 * s, f - 60 - 26 * s), (cx - 14 * s, f - 72 - 8 * s), (cx - 2 * s, f - 72 - 36 * s),
                (cx + 14 * s, f - 72 - 12 * s), (cx + 24 * s, f - 60 - 24 * s), (cx + 40 * s, f - 60), (cx + 34 * s, f - 34 - 6 * (1 - s) * 5)], tone)
    for k in (-26, -13, 0, 13, 26):
        c.line(cx + k, f - 36, cx + k * 0.7, f - 74 + abs(k), 21)
    for k in (-1, 1):
        _paper_lantern(c, cx + k * (w // 2 - 4), f - 58, 7)
        c.rect(cx + k * (w // 2 - 4), f - 60, 1, 26, 6)


def lantern_arch(c, x, y, w, h, n):
    f = y + h
    for px in (x + 2, x + w // 2 - 4, x + w - 10):
        c.beam(px, y - 48, 8, f - y + 48, (8, 21, 3), False)
        c.rect(px - 3, f - 4, 14, 5, 13)
    for r in range(4):
        by = y - 48 + r * 19
        c.beam(x - 6, by, w + 12, 4, (8, 21, 3), False)
        for k in range(8):
            lx = x + 4 + k * (w - 6) // 8 + (r % 2) * 8
            _paper_lantern(c, lx, by + 4, 5 + (k + r) % 2, ((3, 2, 1), (21, 3, 2), (2, 1, 30), (10, 9, 31))[(k * 3 + r) % 4], (k + r * 5) % 11 == 3)


def dry_basin(c, x, y, w, h, n):
    f = y + h
    c.disc(x + w // 2, f - 14, w // 2 + 2, BLACK, 17)
    c.disc(x + w // 2, f - 16, w // 2, 13, 15)
    c.disc(x + w // 2, f - 18, w // 2 - 5, 17, 11)
    c.disc(x + w // 2 + 2, f - 16, w // 2 - 12, 16, 6)
    for k in range(6):
        c.dot(x + 14 + k * 4, f - 17 + (k * 3) % 5, 1)
    _statue(c, x + w // 2, f - 20, PALE, 40, True)


def torch_racks(c, x, y, w, h, n):
    f = y + h
    for r in range(3):
        by = y - 40 + r * 32
        c.beam(x, by + 20, w, 6, WOOD)
        for k in range(12):
            tx = x + 8 + k * (w - 14) // 12
            if (k * 5 + r * 3) % 7 == 0:
                continue
            c.rect(tx - 1, by + 1, 5, 24, BLACK)
            c.rect(tx, by + 5, 3, 19, 6)
            c.rect(tx, by + 5, 1, 19, 5)
            c.rect(tx - 1, by, 5, 7, 10)
            c.rect(tx, by + 1, 3, 5, 9)
    for px in (x - 4, x + w - 4):
        c.beam(px, y - 46, 8, f - y + 46, WOOD)
    c.beam(x - 6, y - 52, w + 12, 7, WOOD)
    c.rect(x + 40, y - 49, w - 80, 2, 1)


def dry_fountain(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    c.disc(cx, f - 26, w // 2 + 5, BLACK, h // 2 + 3)
    c.disc(cx, f - 29, w // 2 + 3, 13, h // 2 + 1)
    c.disc(cx, f - 31, w // 2 - 4, 33, h // 2 - 5)
    c.disc(cx, f - 29, w // 2 - 6, 16, h // 2 - 7)
    for _ in range(34):
        a, r = c.rng.random() * math.tau, c.rng.random() ** 0.5
        px, py = int(cx + math.cos(a) * r * 36), int(f - 28 + math.sin(a) * r * 18)
        c.rect(px, py, 2, 1, c.rng.choice((4, 1, 11, 6)))
    _column(c, cx - 9, f - 66, f - 28, 18, PALE)
    c.d.pieslice([cx - 24, f - 86, cx + 24, f - 54], 0, 180, fill=BLACK)
    c.d.pieslice([cx - 22, f - 84, cx + 22, f - 56], 0, 180, fill=13)
    c.rect(cx - 22, f - 71, 44, 3, 11)
    c.poly([(cx, f - 104), (cx + 9, f - 84), (cx + 5, f - 71), (cx - 5, f - 71), (cx - 9, f - 84)], BLACK)
    c.poly([(cx, f - 101), (cx + 7, f - 84), (cx + 4, f - 72), (cx - 4, f - 72), (cx - 7, f - 84)], 33)
    c.line(cx - 2, f - 95, cx - 5, f - 80, 11, 2)


def road_shrine(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 4, y - 14, w - 8, f - y + 12, BLACK)
    c.box(x + 5, y - 13, w - 10, f - y + 10, NIGHT)
    _tiles_roof(c, x + 2, y - 36, w - 4, 22, (17, 16, 15), 8)
    c.rect(x + 16, y - 2, w - 32, f - y - 12, BLACK)
    c.rect(x + 18, y, w - 36, f - y - 16, 21)
    _flame(c, x + w // 2, f - 18, 1.4)
    c.box(x + 8, f - 14, w - 16, 14, NIGHT)
    for k in range(9):
        _candle(c, x + 10 + k * 7, f - 8 + (k * 5) % 9, 3 + (k * 7) % 5)


def grandstand(c, x, y, w, h, n):
    f = y + h
    for r in range(4):
        ty, inset = y - 34 + r * 25, (3 - r) * 7
        c.rect(x + inset - 1, ty - 1, w - inset * 2 + 2, f - ty + 1, BLACK)
        c.rect(x + inset, ty, w - inset * 2, 14, 21 if r else 21)
        for k in range(x + inset + 2, x + w - inset - 14, 17):
            c.rect(k, ty + 1, 14, 9, 3 if (k // 17 + r) % 4 else 8)
            c.rect(k, ty + 1, 14, 1, 2)
        c.rect(x + inset, ty + 14, w - inset * 2, 11, 15)
        c.rect(x + inset, ty + 14, w - inset * 2, 1, 13)
    cx = x + w // 2
    c.rect(cx - 25, y - 58, 50, 60, BLACK)      # the box of the highest house
    c.rect(cx - 23, y - 56, 46, 56, 8)
    for k in (-1, 1):
        c.poly([(cx + k * 23, y - 56), (cx + k * 4, y - 56), (cx + k * 16, y - 26), (cx + k * 23, y - 2)], 3)
        c.line(cx + k * 5, y - 55, cx + k * 16, y - 26, 2)
    _chair(c, cx - 7, y - 4, (6, 4, 1), True, 14)
    c.rect(cx - 27, y - 62, 54, 7, 4)
    c.rect(cx - 27, y - 62, 54, 1, 1)


def banner_store(c, x, y, w, h, n):
    f = y + h
    for k in range(11):
        bx = x + 4 + k * (w - 8) // 11
        tall = 60 + (k * 23) % 34
        tone = (WINE, (17, 23, 28), WINE, (6, 4, 1))[k % 4]
        c.rect(bx - 1, f - tall - 6 - (k % 2) * 6, 13, tall + 5, BLACK)
        c.box(bx, f - tall - 5 - (k % 2) * 6, 11, tall, tone)
        for q in range(f - tall + 4, f - 10, 15):
            c.rect(bx, q - (k % 2) * 6, 11, 2, 4)
        c.rect(bx + 4, f - tall - 13 - (k % 2) * 6, 3, 9, 5)
    c.beam(x - 4, f - 26, w + 8, 5, WOOD)
    _cloth(c, x + w - 6, y - 22, 24, 52)


def fallen_litter(c, x, y, w, h, n):
    f = y + h
    c.line(x - 14, f - 8, x + w + 10, f - 40, BLACK, 9)
    c.line(x - 14, f - 8, x + w + 10, f - 40, 4, 6)
    c.line(x - 14, f - 10, x + w + 10, f - 42, 1, 1)
    c.poly([(x + 6, f - 4), (x + 22, y - 32), (x + w - 14, y - 42), (x + w - 4, f - 20)], BLACK)
    c.poly([(x + 9, f - 6), (x + 24, y - 29), (x + w - 17, y - 38), (x + w - 8, f - 21)], 21)
    c.poly([(x + 30, f - 16), (x + 40, y - 14), (x + w - 30, y - 22), (x + w - 24, f - 24)], 18)
    c.poly([(x + 30, f - 16), (x + 40, y - 14), (x + 54, y - 15), (x + 44, f - 18)], 3)
    c.poly([(x + 16, y - 26), (x + w - 12, y - 38), (x + w - 24, y - 54), (x + 36, y - 46)], BLACK)
    c.poly([(x + 20, y - 28), (x + w - 16, y - 38), (x + w - 26, y - 51), (x + 38, y - 44)], 4)
    c.line(x + 20, y - 28, x + w - 16, y - 38, 1, 2)
    for k in range(5):
        _flame(c, x + 60 + k * 9, y - 10 + (k * 7) % 12, 0.6 + (k % 2) * 0.3)
    for k in range(6):
        c.disc(x + 4 + k * 20, f + 2 + (k % 2) * 3, 3, (3, 1)[k % 2])


def lamp_ladder(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 52, y - 50, 6, f - y + 50, BLACK)
    c.rect(x + 53, y - 50, 4, f - y + 50, 15)
    c.rect(x + 53, y - 50, 1, f - y + 50, 11)
    c.line(x + 55, y - 46, x + 34, y - 50, 15, 3)
    _paper_lantern(c, x + 34, y - 50, 9, (2, 1, 30))
    for k in (0, 1):
        c.slanted(x + 10 + k * 18, f, x + 26 + k * 12, y - 34, 4)
        c.slanted(x + 66 + k * 4, f, x + 34 + k * 5, y - 34, 3, OLD_WOOD)
    for k in range(7):
        c.rect(x + 13 + k * 2, f - 8 - k * 10, 19 - k, 3, 5)
    for k in range(3):
        c.box(x + 2 + k * 9, f - 9, 7, 9, (6, 4, 1))


def guard_statue(c, x, y, w, h, n):
    f = y + h
    _plinth(c, x + 2, f - 24, w - 4, 24, NIGHT)
    _statue(c, x + w // 2 - 4, f - 24, PALE, 70)
    c.d.rounded_rectangle([x + 10, f - 68, x + 34, f - 22], 6, fill=BLACK)
    c.d.rounded_rectangle([x + 12, f - 66, x + 32, f - 24], 5, fill=13)
    c.rect(x + 13, f - 64, 3, 36, 11)
    c.poly([(x + 22, f - 58), (x + 28, f - 46), (x + 22, f - 34), (x + 16, f - 46)], 33)
    c.rect(x + w - 16, f - 112, 3, 90, 15)
    c.poly([(x + w - 18, f - 110), (x + w - 14, f - 124), (x + w - 10, f - 110)], 11)


def shield_wall(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 48, w, f - y + 46, OAK, 12)
    for r in range(2):
        for k in range(6):
            sx, sy = x + 8 + k * 25, y - 42 + r * 44
            if (k, r) == (4, 1):
                c.rect(sx + 8, sy + 4, 3, 3, 13)      # one hook is empty
                continue
            c.d.rounded_rectangle([sx - 1, sy - 1, sx + 20, sy + 37], 6, fill=BLACK)
            c.d.rounded_rectangle([sx + 1, sy + 1, sx + 18, sy + 35], 5, fill=15)
            c.rect(sx + 2, sy + 5, 3, 26, 13)
            c.rect(sx + 9, sy + 2, 2, 32, 16)
            c.poly([(sx + 10, sy + 8), (sx + 15, sy + 18), (sx + 10, sy + 28), (sx + 5, sy + 18)], 21)
            c.dot(sx + 10, sy + 18, 1)
    c.beam(x - 4, y - 54, w + 8, 7, WOOD)


def lamp_monument(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    _plinth(c, x, f - 18, w, 18, NIGHT)
    _plinth(c, x + 14, f - 34, w - 28, 18, NIGHT)
    _column(c, cx - 10, y - 26, f - 32, 20, NIGHT)
    c.rect(cx - 20, y - 62, 41, 40, BLACK)
    c.rect(cx - 18, y - 58, 37, 32, 2)
    c.rect(cx - 14, y - 55, 29, 27, 1)
    c.rect(cx - 9, y - 50, 19, 18, 30)
    for k in (-18, -7, 6, 18):
        c.rect(cx + k, y - 60, 2, 36, 6)
    c.rect(cx - 22, y - 27, 45, 4, 4)
    c.poly([(cx - 24, y - 60), (cx, y - 63 if y < 70 else y - 78), (cx + 25, y - 60)], 6)
    for k in range(9):
        _candle(c, x + 6 + k * 10, f + 1 - (k % 2) * 3, 4 + (k * 3) % 5)


def inner_gate(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 34, y + 4, w - 68, f - 2, NIGHT, 17, 16)
    for k in range(5):
        c.rect(x + 38 + k * 2, f - 9 - k * 8, w - 76 - k * 4, 8, (15, 16, 16, 17, 17)[k])
        c.rect(x + 38 + k * 2, f - 9 - k * 8, w - 76 - k * 4, 1, 33)
    c.rect(x + w // 2 - 14, y - 6, 28, 36, 6)
    c.rect(x + w // 2 - 11, y - 2, 22, 30, 1)
    for sx in (x + 8, x + w - 10):
        _statue(c, sx, f - 2, PALE, 66, True)
    c.rect(x + 22, 4, w - 44, 14, BLACK)
    c.box(x + 23, 5, w - 46, 12, NIGHT)
    _name(c, x + 34, 10, w - 70, 1)


def broken_lantern_pile(c, x, y, w, h, n):
    f = y + h
    for k in range(34):
        t = c.rng.random()
        px = x + 6 + c.rng.random() * (w - 12)
        top = 66 * (1 - abs(px - x - w / 2) / (w / 2) * 0.7)
        _paper_lantern(c, int(px), int(f - 18 - t * top), c.rng.randrange(5, 9), c.rng.choice(((8, 21, 3), (3, 2, 1), (12, 10, 9), (17, 16, 15), (6, 4, 1))), k % 4 == 0)


# 2. The homes

def street_sign_house(c, x, y, w, h, n):
    f = y + h
    _house(c, x, y - 34, w, f, 26, (True, False, True), 0.5)
    c.rect(x + w - 8, y - 12, 26, 3, 6)
    c.rect(x + w + 4, y - 9, 20, 13, BLACK)
    c.rect(x + w + 5, y - 8, 18, 11, 5)
    _name(c, x + w + 7, y - 3, 13, 8)


def row_houses(c, x, y, w, h, n):
    f = y + h
    third = w // 3
    _house(c, x, y - 52, third - 2, f, 18, (True, False), 0.28, (6, 5, 4))
    _house(c, x + third, y - 62, third - 2, f, 16, (False, True), 0.72, (12, 10, 9), tiles=(17, 16, 15))
    _house(c, x + third * 2, y - 48, third, f, 20, (True, False), 0.3, (7, 20, 19), tiles=(8, 7, 6))


def market_hall(c, x, y, w, h, n):
    f = y + h
    for k in range(4):
        c.beam(x + 4 + k * (w - 16) // 3, y - 26, 8, f - y + 26, OLD_WOOD if k == 2 else WOOD)
    _tiles_roof(c, x, y - 58, w, 32, (8, 21, 7), 10)
    c.poly([(x + w * 0.52, y - 60), (x + w * 0.60, y - 40), (x + w * 0.56, y - 24), (x + w * 0.76, y - 24), (x + w * 0.80, y - 44), (x + w * 0.74, y - 60)], 18)
    for k in range(5):
        c.line(x + w * 0.56 + k * 9, y - 58, x + w * 0.56 + k * 9, y - 26, 8, 3)
        c.dot(int(x + w * 0.56 + k * 9), y - 30 - (k * 7) % 20, 2)
    for k, tone in enumerate((3, 22, 23)):
        sx = x + 14 + k * 60
        _table(c, sx, f - 22, 50, 22)
        for q in range(7):
            c.disc(sx + 6 + q * 6, f - 22 - (q % 2) * 2, 3, BLACK)
            c.disc(sx + 6 + q * 6, f - 23 - (q % 2) * 2, 2, (tone, 5, 1)[q % 3])
        for q in range(0, 48, 8):
            c.poly([(sx + q, y - 18), (sx + q + 8, y - 18), (sx + q + 9, y - 4), (sx + q - 1, y - 4)], (tone, 9)[(q // 8) % 2])


def quiet_houses(c, x, y, w, h, n):
    f = y + h
    _house(c, x, y - 40, w // 2 - 2, f, 22, (False, False), 0.5, (6, 5, 4))
    _house(c, x + w // 2, y - 46, w // 2, f, 18, (False, False), 0.5, (12, 14, 10), tiles=(17, 16, 15))


def supper_table(c, x, y, w, h, n):
    f = y + h
    for k in range(3):
        _chair(c, x + 14 + k * 34, y - 2)
    _table(c, x, y - 2, w, h + 2, WOOD, 9)
    for k in range(4):
        _bowl(c, x + 16 + k * 26, y + 14, 24, 14)
        c.rect(x + 24 + k * 26, y + 11, 1, 6, 13)
    _candle(c, x + w // 2, y + 12, 8)
    c.disc(x + 30, y + 26, 7, BLACK, 5)
    c.disc(x + 30, y + 25, 6, 5, 4)
    c.rect(x + 26, y + 24, 8, 1, 4)
    c.box(x + w + 2, f - 30, 11, 30, (8, 7, 5))      # the high chair
    c.rect(x + w + 1, f - 18, 13, 3, 4)


def watch_post(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x + 6, y - 40, w - 12, f - y + 38, (8, 7, 6), 7)
    _tiles_roof(c, x + 4, y - 58, w - 8, 20, (17, 16, 15), 8)
    c.rect(x + 16, y - 24, w - 32, 34, BLACK)
    c.rect(x + 18, y - 22, w - 36, 30, 1)
    c.rect(x + 24, y - 16, w - 48, 14, 30)
    c.rect(x + 14, y + 8, w - 28, 5, 5)
    _book(c, x + 24, y + 2, 16, 8)
    c.rect(x + w - 4, y - 50, 3, 22, 13)             # the bell of the hours
    c.d.pieslice([x + w - 10, y - 34, x + w + 8, y - 10], 180, 360, fill=4)
    c.rect(x + w - 11, y - 23, 20, 3, 1)
    c.disc(x + w - 1, y - 18, 2, 6)
    _paper(c, x + 9, y + 18, 9, 12)
    _paper(c, x + 22, y + 17, 11, 13, True)


def street_well(c, x, y, w, h, n):
    f = y + h
    c.disc(x + w // 2, f - 16, w // 2, BLACK, 17)
    c.rect(x, f - 32, w, 17, BLACK)
    c.disc(x + w // 2, f - 17, w // 2 - 1, 15, 15)
    c.rect(x + 1, f - 33, w - 2, 17, 15)
    for r in range(2):
        for k in range(5):
            c.box(x + 2 + k * 12 + r * 5 - 3, f - 28 + r * 11, 11, 10, NIGHT)
    c.disc(x + w // 2, f - 33, w // 2, 13, 10)
    c.disc(x + w // 2, f - 33, w // 2 - 7, 18, 6)
    c.disc(x + w // 2, f - 31, w // 2 - 12, 23, 3)
    for sx in (x + 3, x + w - 9):
        c.beam(sx, f - 92, 6, 62, WOOD)
    _tiles_roof(c, x - 2, f - 112, w + 4, 22, (8, 21, 7), 8)
    c.beam(x + 6, f - 80, w - 12, 6, WOOD)
    c.rect(x + w // 2, f - 74, 1, 24, 10)
    c.box(x + w // 2 - 6, f - 52, 13, 12, WOOD)
    c.rect(x + w // 2 - 6, f - 48, 13, 2, 13)


def flour_loft(c, x, y, w, h, n):
    f = y + h
    c.beam(x - 4, y - 24, w + 8, 9, WOOD)
    for k in range(3):
        c.beam(x + 2 + k * (w - 12) // 2, y - 15, 8, f - y + 15, WOOD)
    for r, count, by in ((0, 9, y - 25), (1, 6, y - 42)):
        for k in range(count):
            sx = x + 6 + k * 20 + r * 16
            c.d.rounded_rectangle([sx - 1, by - 19, sx + 18, by + 1], 6, fill=BLACK)
            c.d.rounded_rectangle([sx, by - 18, sx + 17, by], 5, fill=10)
            c.rect(sx + 3, by - 15, 3, 11, 9)
            c.rect(sx + 14, by - 14, 3, 12, 12)
    for k in range(4):
        sx = x + 22 + k * 42
        c.d.rounded_rectangle([sx - 1, f - 27, sx + 26, f], 8, fill=BLACK)
        c.d.rounded_rectangle([sx, f - 26, sx + 25, f - 1], 7, fill=10)
        c.rect(sx + 4, f - 22, 4, 17, 9)
        c.rect(sx + 20, f - 20, 4, 17, 12)
        c.rect(sx + 9, f - 14, 8, 6, 3 if k % 2 else 12)
    for k in range(8):
        c.rect(x + w - 34, y - 14 + k * 9, 18, 3, 5)
    c.slanted(x + w - 36, f, x + w - 30, y - 22, 3)
    c.slanted(x + w - 16, f, x + w - 14, y - 22, 3)


def lantern_shop(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 40, w, f - y + 38, (18, 8, 7), 10)
    for r in range(3):
        c.beam(x - 2, y - 44 + r * 26, w + 4, 4, WOOD, False)
        for k in range(10):
            _paper_lantern(c, x + 9 + k * (w - 10) // 10, y - 40 + r * 26, 6 + (k * 5 + r) % 3, ((3, 2, 1), (21, 3, 2), (10, 9, 31), (22, 26, 27), (17, 23, 28), (2, 1, 30))[(k * 5 + r * 2) % 6])
    _table(c, x + 24, f - 20, w - 60, 20, (8, 21, 3))
    c.disc(x + 50, f - 20, 5, 5, 3)
    c.rect(x + 80, f - 25, 12, 5, 9)
    c.rect(x + 104, f - 28, 2, 8, 6)


def ash_garden(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 2, y - 2, w + 4, h + 4, BLACK)
    for r in range(5):
        by = y + 2 + r * 15
        c.rect(x, by, w, 14, (8, 14)[r % 2])
        c.rect(x, by, w, 3, 7)
        for k in range(0, w - 4, 5):
            tall = 13 + (k * 7 + r * 5) % 7
            sx = x + 3 + k
            c.line(sx, by + 9, sx + (k % 3) - 1, by + 9 - tall, 6)
            c.rect(sx + (k % 3) - 2, by + 6 - tall, 3, 6, 4)
            c.rect(sx + (k % 3) - 2, by + 6 - tall, 1, 5, 1)
    c.line(x + w - 26, f - 22, x + w - 26, y + 6, 6, 3)          # the scarecrow
    c.line(x + w - 42, y + 22, x + w - 10, y + 22, 6, 3)
    c.poly([(x + w - 40, y + 20), (x + w - 12, y + 20), (x + w - 18, y + 46), (x + w - 34, y + 46)], 23)
    c.disc(x + w - 26, y + 10, 7, 5)
    c.rect(x + w - 36, y + 4, 21, 3, 7)
    c.rect(x + w - 31, y - 2, 11, 6, 7)


def barricade(c, x, y, w, h, n):
    f = y + h
    for k in range(6):
        c.slanted(x + 2 + k * 15, f - 2, x + 16 + k * 13, y - 26 - (k * 7) % 14, 6, WOOD if k % 2 else OLD_WOOD)
        c.slanted(x + 16 + k * 14, f - 2, x + 2 + k * 14, y - 22 - (k * 5) % 12, 5, OLD_WOOD)
    c.beam(x - 6, y - 4, w + 12, 8, WOOD)
    _crate(c, x + 6, f - 22, 24, 22)
    _barrel(c, x + 36, f - 20, 14, 20)
    c.plank_wall(x + 56, f - 34, 34, 30, (8, 21, 3), 6)
    c.rect(x + 30, y + 6, 34, 15, BLACK)
    c.rect(x + 31, y + 7, 32, 13, 9)
    _name(c, x + 34, y + 11, 26, 25)
    _name(c, x + 34, y + 15, 20, 25)


def great_oven(c, x, y, w, h, n):
    f = y + h
    _brick_oven(c, x, y - 40, w, f, (x + 42, 25))
    c.rect(x + 34, 0, 26, y - 38, BLACK)
    c.box(x + 35, 0, 24, y - 40, (8, 21, 7))
    c.beam(x - 4, y - 44, w + 8, 7, WOOD)
    for k in range(3):
        c.beam(x + 82, y - 24 + k * 22, 42, 4, WOOD, False)
        for q in range(4):
            c.disc(x + 87 + q * 10, y - 27 + k * 22, 5, BLACK, 4)
            c.disc(x + 87 + q * 10, y - 28 + k * 22, 4, (5, 4)[q % 2], 3)
            c.dot(x + 86 + q * 10, y - 29 + k * 22, 19)
    c.line(x + 78, f - 2, x + 74, y - 34, 6, 3)
    c.rect(x + 68, y - 46, 13, 15, 5)


def writer_room(c, x, y, w, h, n):
    f = y + h
    _window(c, x + 14, y - 38, 26, 24, False, 6)
    c.rect(x + 18, y - 34, 18, 12, 33)
    _table(c, x + 4, f - 30, 66, 30)
    for k in range(5):
        c.box(x + 8 + (k % 2) * 3, f - 34 - k * 4, 22, 4, IVORY)
    _book(c, x + 38, f - 27, 22, 13)
    _candle(c, x + 64, f - 19, 9)
    c.beam(x + 84, f - 34, 56, 9, WOOD)
    c.rect(x + 86, f - 26, 52, 22, 22)
    c.rect(x + 86, f - 26, 52, 3, 26)
    c.rect(x + 86, f - 33, 16, 8, 9)
    c.rect(x + 84, f - 5, 5, 5, 7)
    c.rect(x + 135, f - 5, 5, 5, 7)
    for k in range(6):
        _paper(c, x + 82 + k * 10, y - 38 + (k * 13) % 24, 8, 10)


def guild_steps(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 44, y - 14, w - 88, f - 40, PALE, 17, 12)
    c.rect(x + 50, y - 10, w - 100, 44, 2)
    c.rect(x + 58, y - 4, w - 116, 38, 1)
    for k in range(6):
        inset = (5 - k) * 7
        c.rect(x + inset - 1, f - 46 + k * 8, w - inset * 2 + 2, 9, BLACK)
        c.rect(x + inset, f - 46 + k * 8, w - inset * 2, 5, 11)
        c.rect(x + inset, f - 41 + k * 8, w - inset * 2, 3, 13)
    for sx in (x + 14, x + w - 16):
        _statue(c, sx, f - 20, PALE, 64, True)


def cellar_racks(c, x, y, w, h, n):
    f = y + h
    for r in range(3):
        for k in range(5):
            bx, by = x + 12 + k * 25, y - 26 + r * 27
            c.disc(bx, by + 9, 12, BLACK)
            c.disc(bx, by + 9, 11, 7)
            c.disc(bx, by + 9, 8, 6)
            c.ring(bx, by + 9, 11, 13, 2)
            c.rect(bx - 1, by + 8, 3, 3, 8)
    for r in range(3):
        c.beam(x - 4, y - 6 + r * 27, w + 8, 4, WOOD, False)
    c.rect(x + 6, f - 6, 40, 9, 21)
    c.rect(x + 8, f - 6, 14, 5, 9)
    c.rect(x + 60, f - 4, 40, 8, 23)


# 3. The hall of the guild

def _gold_frame(c, x, y, w, h, tone=17):
    c.rect(x - 4, y - 4, w + 8, h + 8, BLACK)
    c.box(x - 3, y - 3, w + 6, h + 6, GOLD)
    c.rect(x, y, w, h, tone)


def grand_doors(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 34, y - 20, w - 68, f, (8, 6, 4), 8, 12)
    mid = x + w // 2
    for side in (-1, 1):
        dx = mid if side == 1 else mid - (w - 68) // 2
        c.plank_wall(dx + 1, y - 34, (w - 68) // 2 - 2, f - y + 32, (8, 21, 3), 9)
        for k in range(3):
            c.box(dx + 6, y - 28 + k * 20, (w - 68) // 2 - 12, 14, (8, 8, 21))
        c.disc(mid + side * 6, y + 4, 3, 1)
    for sx in (x, x + w - 16):
        _column(c, sx, y - 44, f, 16, PALE)
    c.poly([(mid, y - 62), (mid + 8, y - 48), (mid, y - 38), (mid - 8, y - 48)], 1)


def portrait_wall(c, x, y, w, h, n):
    f = y + h
    for k in range(6):
        px = x + 6 + k * (w - 10) // 6
        big = k % 2 == 0
        ph, pw = (44, 26) if big else (34, 22)
        py = y - 46 if big else y - 38
        _gold_frame(c, px, py, pw, ph, (17, 8, 16)[k % 3])
        c.poly([(px + 3, py + ph), (px + pw * 0.3, py + ph * 0.55), (px + pw * 0.7, py + ph * 0.55), (px + pw - 3, py + ph)], (21, 23, 22)[k % 3])
        c.disc(px + pw / 2, py + ph * 0.38, pw * 0.22, 19)
        c.disc(px + pw / 2, py + ph * 0.36, pw * 0.27, 12)     # ash over the face
        c.disc(px + pw / 2 - 1, py + ph * 0.34, pw * 0.16, 14)
        c.rect(px + 5, py + ph + 6, pw - 10, 5, 4)
    c.rect(x, f - 14, w, 14, BLACK)
    c.box(x + 1, f - 13, w - 2, 12, (8, 6, 4))


def _hearth(c, x, y, w, f, ramp, hot=True, crest=True):
    c.rect(x - 1, y - 1, w + 2, f - y + 1, BLACK)
    c.box(x, y, w, f - y, ramp)
    c.rect(x - 6, y - 7, w + 12, 9, BLACK)
    c.box(x - 5, y - 6, w + 10, 7, ramp)
    ow = int(w * 0.56)
    ox = x + (w - ow) // 2
    top = f - int((f - y) * 0.62)
    c.rect(ox - 2, top - 2, ow + 4, f - top + 2, BLACK)
    c.rect(ox, top, ow, f - top - 2, 18)
    if hot:
        c.d.pieslice([ox + ow * 0.06, f - 3 - (f - top) * 0.5, ox + ow * 0.94, f - 3 + (f - top) * 0.5], 180, 360, fill=3)
        for k in (-0.26, 0.0, 0.24):
            _flame(c, ox + ow / 2 + k * ow, f - 5, ow / 40.0 + 0.35 - abs(k))
        c.beam(ox + 5, f - 8, ow - 10, 5, OLD_WOOD, False)
    else:
        c.heap(ox + 4, f - 14, ow - 8, 12, (17, 14, 12), 3)
    if crest:
        cx, cy = x + w // 2, (y + top) // 2 + 1
        c.disc(cx, cy, 8, BLACK)
        c.disc(cx, cy, 6, 4)
        c.poly([(cx, cy - 5), (cx + 3, cy), (cx, cy + 4), (cx - 3, cy)], 1)


def dining_hearth(c, x, y, w, h, n):
    f = y + h
    _hearth(c, x + 4, y - 30, w - 8, f, PALE)
    c.rect(x + 14, 0, w - 28, y - 38, BLACK)
    c.box(x + 15, 0, w - 30, y - 39, PALE)
    for k in range(4):
        _candle(c, x + 12 + k * 33, y - 36, 6)


def name_banner(c, x, y, w, h, n):
    f = y + h
    _plinth(c, x, f - 12, w, 12, PALE)
    c.rect(x + w // 2 - 2, f - 104, 4, 92, 6)
    _cloth(c, x + 6, f - 100, w - 12, 82, WINE, False)
    for k in range(9):
        _name(c, x + 11, f - 92 + k * 7, w - 24, 1 if k % 3 else 4)


def robe_rack(c, x, y, w, h, n):
    f = y + h
    c.plank_wall(x, y - 40, w, f - y + 38, (8, 7, 6), 14)
    c.beam(x - 3, y - 32, w + 6, 5, (8, 6, 4), False)
    for k in range(13):
        hx = x + 5 + k * (w - 8) // 13
        c.rect(hx + 2, y - 28, 2, 4, 1)
        if k == 9:                    # one hook without a robe
            continue
        tone = (8, 21, 3) if k % 2 else (18, 8, 21)
        c.poly([(hx, y - 24), (hx + 7, y - 24), (hx + 8, f - 20), (hx - 1, f - 20)], BLACK)
        c.poly([(hx + 1, y - 23), (hx + 6, y - 23), (hx + 7, f - 21), (hx, f - 21)], tone[1])
        c.line(hx + 1, y - 22, hx, f - 22, tone[2])
        c.rect(hx, f - 24, 7, 2, 4)
    c.beam(x, f - 10, w, 5, (8, 6, 4), False)
    for k in range(6):
        c.rect(x + 8 + k * 17, f - 14, 8, 4, 8)


def blackboard(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 2, y - 44, w - 4, 56, BLACK)
    c.box(x + 3, y - 43, w - 6, 54, (8, 6, 5))
    c.rect(x + 7, y - 39, w - 14, 46, 16)
    c.poly([(x + 26, y - 32), (x + 34, y - 18), (x + 26, y - 8), (x + 18, y - 18)], 10)
    c.poly([(x + 26, y - 27), (x + 31, y - 18), (x + 26, y - 11), (x + 21, y - 18)], 16)
    for k in range(4):
        _name(c, x + 46, y - 32 + k * 9, 48 - k * 6, 11)
    c.line(x + w - 22, y - 2, x + w - 19, y + 1, 9)      # the small Y in the corner
    c.line(x + w - 16, y - 2, x + w - 19, y + 1, 9)
    c.line(x + w - 19, y + 1, x + w - 19, y + 5, 9)
    c.beam(x + 2, y + 12, w - 4, 4, WOOD, False)
    _table(c, x + 10, f - 14, w - 20, 14)
    c.rect(x + 20, f - 18, 12, 5, 3)
    c.rect(x + 40, f - 17, 9, 4, 9)


def grand_stair(c, x, y, w, h, n):
    f = y + h
    for k in range(9):
        inset = (8 - k) * 3
        c.rect(x + inset, y - 26 + k * 12, w - inset * 2, 12, BLACK)
        c.rect(x + inset + 1, y - 26 + k * 12, w - inset * 2 - 2, 7, 11 if k % 2 else 13)
        c.rect(x + inset + 1, y - 19 + k * 12, w - inset * 2 - 2, 5, 33)
        c.rect(x + w // 2 - 16, y - 26 + k * 12, 32, 7, 3)
        c.rect(x + w // 2 - 16, y - 19 + k * 12, 32, 5, 21)
        c.rect(x + w // 2 - 16, y - 26 + k * 12, 2, 12, 4)
        c.rect(x + w // 2 + 14, y - 26 + k * 12, 2, 12, 4)
    for side in (0, 1):
        for k in range(8):
            px = x + (22 - k * 3 if side == 0 else w - 26 + k * 3)
            c.rect(px, y - 34 + k * 12, 5, 14, 6)
            c.rect(px, y - 36 + k * 12, 5, 2, 1)
    c.poly([(x + 20, y - 58), (x + w - 18, y - 58), (x + w - 28, y - 28), (x + 30, y - 28)], 18)
    c.heap(x + 26, y - 40, w - 52, 18, PALE, 6)          # the floor above came down


def guild_vault(c, x, y, w, h, n):
    f = y + h
    _shelf(c, x, y - 40, w, f - 20, OAK, 0.0)
    for r in range(3):
        for k in range(6):
            sx, sy = x + 8 + k * 19, y - 26 + r * 19
            if (k + r) % 3 == 0:
                c.d.rounded_rectangle([sx, sy - 11, sx + 13, sy + 2], 4, fill=3 if r % 2 else 23)
                c.rect(sx, sy - 6, 14, 2, 9)
            elif (k + r) % 3 == 1:
                _crate(c, sx, sy - 9, 13, 11)
            else:
                c.heap(sx - 1, sy - 9, 16, 12, (18, 17, 15), 3)
    _crate(c, x + 6, f - 22, 26, 22)
    c.heap(x + 38, f - 22, 50, 22, (18, 17, 15), 6)
    _crate(c, x + w - 34, f - 24, 28, 24, (7, 5, 4))


def mirror_frame(c, x, y, w, h, n):
    f = y + h
    c.poly([(x + 4, f - 2), (x + 14, y - 22), (x + w - 8, y - 14), (x + w - 14, f - 2)], BLACK)
    c.poly([(x + 6, f - 4), (x + 15, y - 19), (x + w - 11, y - 12), (x + w - 16, f - 4)], 4)
    c.poly([(x + 11, f - 7), (x + 18, y - 14), (x + w - 16, y - 8), (x + w - 20, f - 7)], 16)
    c.poly([(x + 20, y - 10), (x + 34, y - 8), (x + 24, y + 8)], 11)
    c.poly([(x + 16, y + 6), (x + 22, y + 12), (x + 14, y + 20)], 28)
    for k in range(5):
        c.poly([(x + 6 + k * 12, f + 2), (x + 10 + k * 12, f - 2), (x + 13 + k * 12, f + 4)], (11, 28)[k % 2])


def debate_seats(c, x, y, w, h, n):
    f = y + h
    for r, tall in ((0, 34), (1, 12)):
        for k in range(7 - r):
            sx = x + 6 + k * 24 + r * 12
            sy = y - tall + 24 + r * 6
            if (r, k) == (1, 5):
                continue               # the thirteenth stands elsewhere, knocked over
            c.rect(sx - 1, sy - 30, 21, 34, BLACK)
            c.box(sx, sy - 29, 19, 32, (8, 7, 6))
            c.rect(sx + 3, sy - 24, 13, 16, 21)
            c.rect(sx + 3, sy - 24, 13, 1, 3)
            c.poly([(sx + 9, sy - 34), (sx + 13, sy - 29), (sx + 5, sy - 29)], 4)
            c.rect(sx, sy - 6, 19, 3, 5)
        c.rect(x - 2, y - tall + 30 + r * 6, w + 4, 8, BLACK)
        c.box(x - 1, y - tall + 31 + r * 6, w + 2, 6, (8, 7, 6))


def guild_kitchen(c, x, y, w, h, n):
    f = y + h
    _brick_oven(c, x, y - 26, 68, f, (x + 34, 20), True, (17, 15, 33))
    c.poly([(x + 6, y - 26), (x + 20, y - 58), (x + 48, y - 58), (x + 62, y - 26)], BLACK)
    c.poly([(x + 8, y - 27), (x + 21, y - 56), (x + 47, y - 56), (x + 60, y - 27)], 15)
    _shelf(c, x + 76, y - 40, 52, y + 4, OAK, 0.0)
    for r in range(3):
        for k in range(4):
            c.disc(x + 84 + k * 12, y - 32 + r * 13, 4, (13, 4, 24, 6)[(k + r) % 4], 3)
    _table(c, x + 74, f - 24, 56, 24)
    c.disc(x + 90, f - 24, 7, 13, 4)
    c.disc(x + 90, f - 25, 5, 3, 2)
    c.rect(x + 108, f - 26, 14, 4, 5)


def small_altar(c, x, y, w, h, n):
    f = y + h
    _window(c, x + w // 2 - 15, y - 44, 30, 30, True, 6, True, True)
    c.rect(x + 6, f - 32, w - 12, 32, BLACK)
    c.box(x + 7, f - 31, w - 14, 30, PALE)
    c.rect(x + 14, f - 32, w - 28, 18, 21)
    c.rect(x + 14, f - 15, w - 28, 2, 1)
    _flame(c, x + w // 2, f - 33, 1.4)
    for k in range(6):
        _candle(c, x + 12 + k * 14, f - 31, 5 + (k * 5) % 6)


def judge_bench(c, x, y, w, h, n):
    f = y + h
    for r, (dy, inset, tall) in enumerate(((-44, 44, 66), (-14, 20, 50), (16, 0, 48))):
        c.rect(x + inset - 1, y + dy - 1, w - inset * 2 + 2, tall, BLACK)
        c.box(x + inset, y + dy, w - inset * 2, tall - 2, (8, 7, 6))
        c.rect(x + inset - 3, y + dy - 4, w - inset * 2 + 6, 5, 5)
        c.rect(x + inset - 3, y + dy - 4, w - inset * 2 + 6, 1, 1)
        for k in range(x + inset + 8, x + w - inset - 18, 24):
            c.box(k, y + dy + 8, 18, tall - 18, (18, 8, 7))
    c.poly([(x + w // 2, y - 58), (x + w // 2 + 8, y - 46), (x + w // 2, y - 36), (x + w // 2 - 8, y - 46)], 1)
    c.rect(x + w // 2 + 20, y - 52, 10, 5, 6)              # the hammer
    c.rect(x + w // 2 + 24, y - 47, 2, 6, 5)
    _book(c, x + w // 2 - 34, y - 24, 22, 10)


def ink_desk(c, x, y, w, h, n):
    f = y + h
    _shelf(c, x + 4, y - 44, w - 8, y - 2, OAK, 0.9)
    _table(c, x, f - 34, w, 34, (8, 7, 6), 21)
    _book(c, x + 14, f - 34, 38, 20)
    for k in range(6):
        c.rect(x + 62 + k * 5, f - 36 - (k * 5) % 9, 3, 14, (23, 16)[k % 2])
        c.rect(x + 62 + k * 5, f - 38 - (k * 5) % 9, 3, 3, 35)
    for k in range(7):
        _paper(c, x + 98 + (k * 11) % 44, f - 32 + (k * 7) % 14, 11, 8)
    _candle(c, x + 58, f - 24, 11)
    _candle(c, x + w - 8, f - 26, 9)
    c.rect(x + 40, f - 12, 6, 16, 23)                      # ink run over the edge
    c.rect(x + 42, f - 2, 3, 12, 35)


def iron_door(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 20, y - 8, w - 40, f - 2, NIGHT, 16, 14)
    c.metal(x + 24, y - 12, w - 48, f - y + 6, IRON)
    for k in range(4):
        c.rect(x + 24, y - 4 + k * 13, w - 48, 3, 13)
        c.rect(x + 24, y - 1 + k * 13, w - 48, 1, 18)
    c.disc(x + w // 2, y + 18, 8, BLACK)
    c.ring(x + w // 2, y + 18, 7, 11, 2)
    c.rect(x + w // 2 + 6, y - 12, 4, f - y + 6, 18)       # it stands open a hand's breadth
    c.rect(x + w // 2 + 7, y - 10, 2, f - y + 2, 35)
    c.rect(x + 8, 6, w - 16, 12, BLACK)
    c.box(x + 9, 7, w - 18, 10, NIGHT)
    _name(c, x + 18, 11, w - 38, 34)


def plain_room(c, x, y, w, h, n):
    f = y + h
    c.beam(x, f - 40, 70, 12, WOOD)
    c.rect(x + 1, f - 30, 68, 26, BLACK)
    c.rect(x + 2, f - 29, 66, 23, 9)
    c.rect(x + 2, f - 20, 66, 14, 3)
    c.rect(x + 2, f - 20, 66, 2, 2)
    c.rect(x + 6, f - 29, 20, 9, 31)
    _window(c, x + 84, y - 38, 20, 22, False, 6)
    c.rect(x + 88, y - 34, 12, 8, 24)
    _table(c, x + 82, f - 24, 40, 24)
    c.rect(x + 90, f - 30, 8, 7, 24)
    c.line(x + 94, f - 31, x + 92, f - 42, 22)
    c.disc(x + 92, f - 43, 3, 1)
    c.rect(x + 128, y - 26, 3, 14, 13)                      # a lamp hook with no lamp
    c.d.arc([x + 124, y - 14, x + 134, y - 5], 0, 200, fill=13, width=2)


# 4. The store of names

def name_counter(c, x, y, w, h, n):
    f = y + h
    _drawers(c, x, y - 48, w, y - 4)
    c.rect(x - 1, y - 6, w + 2, f - y + 6, BLACK)
    c.box(x, y - 5, w, f - y + 4, (8, 7, 6))
    c.rect(x - 4, y + 12, w + 8, 6, 5)
    c.rect(x - 4, y + 12, w + 8, 1, 4)
    for k in range(3):                    # three windows, one still lit
        wx = x + 14 + k * 56
        c.rect(wx - 2, y - 34, 38, 46, BLACK)
        c.rect(wx, y - 32, 34, 42, 1 if k == 1 else 17)
        if k == 1:
            c.rect(wx + 6, y - 24, 22, 26, 30)
        for q in range(4):
            c.rect(wx + 6 + q * 8, y - 32, 1, 42, 13)
        c.rect(wx + 9, y + 6, 16, 5, 18)
        _paper(c, wx + 12, y + 14, 9, 6, True)
    c.rect(x + 20, y + 26, w - 40, 12, 6)
    _name(c, x + 30, y + 31, w - 60, 9)


def drawer_wall(c, x, y, w, h, n):
    f = y + h
    _drawers(c, x, y - 54, w, f - 2)
    c.rect(x + 60, y - 58, 4, f - y + 60, 6)
    c.rect(x + 78, y - 58, 4, f - y + 60, 6)
    for k in range(y - 52, f, 8):
        c.rect(x + 60, k, 22, 2, 5)
    c.rect(x - 4, y - 62, w + 8, 3, 13)
    for k in range(3):
        _strip(c, x + 130 + k * 22, y - 40 + k * 9, 30)


def chronicle_stand(c, x, y, w, h, n):
    f = y + h
    _plinth(c, x, f - 16, w, 16, PALE)
    c.rect(x + w // 2 - 5, f - 44, 10, 30, BLACK)
    c.box(x + w // 2 - 4, f - 44, 8, 29, (8, 7, 6))
    c.poly([(x - 4, f - 50), (x + w + 4, f - 50), (x + w - 2, f - 36), (x + 2, f - 36)], BLACK)
    c.poly([(x - 2, f - 49), (x + w + 2, f - 49), (x + w - 4, f - 38), (x + 4, f - 38)], 9)
    c.line(x + w // 2, f - 49, x + w // 2, f - 38, 12)
    for k in range(3):
        _name(c, x + 5, f - 47 + k * 3, 15, 23)
        _name(c, x + w // 2 + 4, f - 47 + k * 3, 15, 23)
    c.d.arc([x - 2, f - 96, x + w + 2, f - 52], 180, 360, fill=4, width=2)
    _lantern(c, x + w // 2, f - 90)


def binding_press(c, x, y, w, h, n):
    f = y + h
    for sx in (x + 8, x + w - 20):
        c.metal(sx, y - 46, 12, f - y + 40, IRON)
    c.metal(x + 2, y - 52, w - 4, 12, STEEL)
    c.rect(x + w // 2 - 4, y - 40, 8, 34, 13)
    for k in range(y - 38, y - 8, 4):
        c.rect(x + w // 2 - 5, k, 10, 1, 16)
    c.metal(x + 22, y - 8, w - 44, 9, STEEL)
    for k in range(4):
        c.box(x + 28, y + 2 + k * 7, w - 56, 6, ((8, 21, 3), (17, 23, 28), (8, 7, 5), (14, 22, 26))[k])
        c.rect(x + w - 32, y + 3 + k * 7, 3, 4, 9)
    c.beam(x, f - 16, w, 14, WOOD)
    c.disc(x + w // 2, y - 46, 17, BLACK, 5)
    c.ring(x + w // 2, y - 46, 16, 11, 2, 4)


def tall_desk(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 6, y + 4, w - 12, f - y - 4, BLACK)
    c.box(x + 7, y + 5, w - 14, f - y - 6, (8, 7, 6))
    for k in range(3):
        c.box(x + 14, y + 14 + k * 14, w - 28, 11, (18, 8, 7))
        c.rect(x + w // 2 - 3, y + 18 + k * 14, 6, 2, 4)
    c.poly([(x - 2, y + 4), (x + w + 2, y + 4), (x + w - 8, y - 22), (x + 8, y - 22)], BLACK)
    c.poly([(x + 1, y + 2), (x + w - 1, y + 2), (x + w - 10, y - 20), (x + 10, y - 20)], 5)
    c.poly([(x + 14, y - 1), (x + w - 20, y - 1), (x + w - 24, y - 17), (x + 18, y - 17)], 9)
    for k in range(4):
        _name(c, x + 22, y - 15 + k * 4, w - 50, 23)       # the same name, over and over
    c.rect(x + w - 18, y - 28, 7, 8, 23)
    c.line(x + w - 14, y - 27, x + w - 6, y - 46, 9, 2)
    _strip(c, x + 4, y - 60, 30)
    _strip(c, x + 13, y - 60, 22)


def reading_hearth(c, x, y, w, h, n):
    f = y + h
    _hearth(c, x + 6, y - 14, w - 12, f, (8, 7, 6))
    _shelf(c, x - 4, y - 50, 30, y - 22, OAK, 0.9)
    _shelf(c, x + w - 26, y - 50, 30, y - 22, OAK, 0.9)
    c.rect(x + 36, y - 20, 8, 5, 24)
    _candle(c, x + 56, y - 20, 6)


def open_drawer(c, x, y, w, h, n):
    f = y + h
    _drawers(c, x, y - 52, w, f - 2, (4, 5))
    c.lighten(x + 65, y - 2, 26, 1.8)


def curator_cabinet(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 2, y - 46, w + 4, f - y + 46, BLACK)
    c.box(x, y - 44, w, f - y + 42, (8, 7, 6))
    for r in range(3):
        for k in range(4):
            sx, sy = x + 6 + k * (w - 8) // 4, y - 38 + r * 26
            c.rect(sx, sy, (w - 8) // 4 - 6, 20, 17)
            c.rect(sx, sy + 19, (w - 8) // 4 - 6, 2, 5)
            cx, base = sx + (w - 8) // 8 - 3, sy + 18
            pick = (r * 4 + k) % 8
            if pick == 0:
                c.rect(cx - 6, base - 6, 9, 5, 5)
                c.rect(cx + 2, base - 10, 4, 5, 5)
            elif pick == 1:
                c.disc(cx, base - 5, 5, 3)
                c.rect(cx - 5, base - 5, 10, 1, 9)
            elif pick == 2:
                for q in range(5):
                    c.line(cx, base, cx - 6 + q * 3, base - 13, 4)
                    c.dot(cx - 6 + q * 3, base - 13, 1)
            elif pick == 3:
                _paper(c, cx - 5, base - 8, 10, 7, True)
            elif pick == 4:
                c.rect(cx - 3, base - 11, 6, 11, 23)
                c.rect(cx - 1, base - 14, 2, 3, 28)
            elif pick == 5:
                c.disc(cx, base - 5, 4, 9)
                c.dot(cx - 1, base - 6, 18)
                c.dot(cx + 2, base - 6, 18)
            elif pick == 6:
                c.ring(cx, base - 4, 4, 1, 2)
            else:
                c.box(cx - 6, base - 7, 12, 7, (17, 23, 28))
    c.rect(x - 4, y - 50, w + 8, 6, 5)


def stamp_machine(c, x, y, w, h, n):
    f = y + h
    c.metal(x + 4, f - 26, w - 8, 26, IRON)
    for sx in (x + 10, x + w - 24):
        c.metal(sx, y - 40, 14, f - y + 14, IRON)
    c.metal(x + 2, y - 50, w - 4, 14, STEEL)
    c.gear(x + 24, y - 18, 20, 12, BRASS)
    c.gear(x + w - 22, y - 26, 15, 10, STEEL, 0.3)
    c.metal(x + w // 2 - 18, y - 36, 36, 42, STEEL)
    c.metal(x + w // 2 - 24, y + 6, 48, 12, (8, 21, 3))
    c.rect(x + w // 2 - 20, y + 24, 40, 12, 9)
    c.ring(x + w // 2, y + 30, 6, 25, 2, 5)
    _name(c, x + w // 2 - 5, y + 30, 10, 25)
    for k in range(4):
        c.box(x + w - 6, f - 10 - k * 5, 24, 5, IVORY)
    for k in range(3):
        c.pipe(x - 4 - k * 6, y - 30, x - 4 - k * 6, f - 4, 2, (6, 4, 1))


def strip_forest(c, x, y, w, h, n):
    for r in range(3):
        for k in range(w // 13):
            sx = x + 2 + k * 13 + (r % 2) * 6
            tall = 40 + (k * 17 + r * 29) % 38 + r * 9
            if sx < x + w - 4:
                _strip(c, sx, 2 + r * 5, min(tall, y + h - 12 - r * 5), (12, 10, 9)[r])
    c.beam(x - 4, 0, w + 8, 7, OAK)
    for k in range(4):
        c.lighten(x + 24 + k * 48, y + 6, 26, 1.0)


def bell_frame(c, x, y, w, h, n):
    f = y + h
    for sx in (x + 2, x + w - 12):
        c.beam(sx, y - 40, 10, f - y + 40, WOOD)
    c.beam(x - 6, y - 48, w + 12, 10, WOOD)
    cx = x + w // 2
    c.rect(cx - 3, y - 38, 6, 8, 13)
    c.poly([(cx - 26, y + 26), (cx - 20, y - 6), (cx - 14, y - 30), (cx + 14, y - 30), (cx + 20, y - 6), (cx + 26, y + 26)], BLACK)
    c.poly([(cx - 23, y + 24), (cx - 18, y - 6), (cx - 12, y - 28), (cx + 12, y - 28), (cx + 18, y - 6), (cx + 23, y + 24)], 6)
    c.poly([(cx - 19, y + 20), (cx - 14, y - 6), (cx - 9, y - 27), (cx - 3, y - 27), (cx - 8, y + 20)], 4)
    c.rect(cx - 23, y + 18, 46, 3, 1)
    c.rect(cx - 16, y - 10, 32, 2, 8)
    c.disc(cx, y + 28, 5, 13)
    c.rect(cx - 9, y + 25, 18, 7, 21)                      # the clapper wrapped in cloth
    c.rect(cx - 9, y + 25, 18, 1, 3)


def small_drawers(c, x, y, w, h, n):
    f = y + h
    _drawers(c, x, f - 48, w, f - 2, (3, 2), (18, 11))
    for k in range(5):
        px = x + 6 + k * 25
        _paper(c, px, y - 40 + (k * 9) % 14, 16, 14)
        c.d.line([(px + 3, y - 32 + (k * 9) % 14), (px + 8, y - 37 + (k * 9) % 14), (px + 13, y - 32 + (k * 9) % 14)], fill=(3, 23, 22, 2, 25)[k])
        c.rect(px + 5, y - 32 + (k * 9) % 14, 6, 4, (3, 23, 22, 2, 25)[k])


def temple_descent(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 34, y - 10, w - 68, f, DARKS, 18, 16)
    for k in range(6):
        c.rect(x + 36 + k * 4, f - 8 - k * 8, w - 72 - k * 8, 8, (16, 16, 17, 21, 3, 2)[k])
        c.rect(x + 36 + k * 4, f - 8 - k * 8, w - 72 - k * 8, 1, (15, 15, 16, 3, 2, 1)[k])
    for sx in (x + 8, x + w - 8):
        _scales_fire(c, sx, f, 1.2)
    c.rect(x + 28, y - 60, w - 56, 3, 3)


def book_furnace(c, x, y, w, h, n):
    f = y + h
    _brick_oven(c, x, y - 36, w, f, (x + w // 2, 27), True, DARKS)
    c.rect(x + w // 2 - 18, 0, 36, y - 34, BLACK)
    c.box(x + w // 2 - 17, 0, 34, y - 36, DARKS)
    for k in range(9):
        px, py = x + 6 + (k * 31) % (w - 16), f - 6 + (k * 5) % 9
        c.box(px, py, 12, 4, ((8, 21, 3), (17, 23, 28), (12, 10, 9))[k % 3])


def banned_shelf(c, x, y, w, h, n):
    f = y + h
    _shelf(c, x, y - 46, w, f, OAK, 0.55)
    for k in range(2):
        yy = y - 24 + k * 44
        for q in range(x, x + w, 5):
            c.ring(q, yy + int(6 * math.sin((q - x) / w * math.pi)), 3, 13, 1, 2)
    c.disc(x + w // 2, y + 2, 8, BLACK)
    c.box(x + w // 2 - 6, y - 4, 13, 12, (6, 4, 1))
    c.rect(x + w // 2 - 1, y, 3, 5, 18)


# 5. The temple

def temple_doors(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 44, y - 22, w - 88, f, DARKS, 3, 16)
    c.disc(x + w // 2, y - 22, (w - 88) // 2 - 3, 2)
    c.rect(x + 47, y - 22, w - 94, f - y + 20, 2)
    c.rect(x + 56, y - 16, w - 112, f - y + 14, 1)
    c.rect(x + 66, y - 6, w - 132, f - y + 4, 30)
    for sx in (x + 4, x + w - 26):
        _column(c, sx, y - 48, f, 22, DARKS)
        c.rect(sx + 9, y - 38, 4, 60, 2)
        c.rect(sx + 10, y - 34, 2, 50, 1)


def fire_channel_wall(c, x, y, w, h, n):
    f = y + h
    for k in range(4):
        sx = x + 8 + k * (w - 16) // 4
        c.rect(sx - 2, y - 44, 38, f - y + 40, BLACK)
        c.box(sx, y - 42, 34, f - y + 36, DARKS)
        c.poly([(sx + 17, y - 38), (sx + 25, y - 22), (sx + 17, y - 6), (sx + 9, y - 22)], 3)
        c.poly([(sx + 17, y - 33), (sx + 22, y - 22), (sx + 17, y - 11), (sx + 12, y - 22)], 1)
        c.rect(sx + 14, y - 5, 6, f - y, 3)
        c.rect(sx + 15, y - 5, 4, f - y, 2)
        c.rect(sx + 16, y - 5, 2, f - y, 1)
    c.rect(x, f - 8, w, 8, BLACK)
    c.rect(x + 1, f - 7, w - 2, 6, 2)
    for k in range(x + 1, x + w - 2, 5):
        c.rect(k, f - 7, 2, 6, 16)


def twin_furnaces(c, x, y, w, h, n):
    f = y + h
    half = w // 2 - 6
    for k in range(2):
        sx = x + k * (half + 12)
        _brick_oven(c, sx, y - 40, half, f, (sx + half // 2, 23), True, DARKS)
        c.rect(sx + half // 2 - 9, 0, 18, y - 38, BLACK)
        c.box(sx + half // 2 - 8, 0, 16, y - 40, DARKS)
        for q in (6, half - 12):
            c.rect(sx + q, y - 30, 4, 44, 3)
            c.rect(sx + q + 1, y - 28, 2, 40, 1)
    c.pipe(x + half - 4, y - 20, x + half + 16, y - 20, 5, DARKS)


def cradle_niche(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 8, f - 40, w - 16, f, DARKS, 3, 8)
    c.disc(x + w // 2, f - 30, 11, 2)
    for k in range(5):
        _candle(c, x + 10 + k * 7, f - 2, 4 + (k * 5) % 6)


def root_coal(c, x, y, w, h, n):
    f = y + h
    pts = [(x + 4, f - 4), (x + 2, y + 20), (x + 20, y - 18), (x + 46, y - 30), (x + 74, y - 14), (x + w - 4, y + 18), (x + w - 6, f - 6)]
    c.poly([(px + (2 if px > x + 40 else -2), py - 2) for px, py in pts], BLACK)
    c.poly(pts, 17)
    c.poly([(x + 20, y - 16), (x + 46, y - 27), (x + 50, y + 14), (x + 28, y + 24)], 16)
    c.poly([(x + 6, y + 20), (x + 20, y - 16), (x + 28, y + 24), (x + 12, f - 8)], 15)
    c.poly([(x + 74, y - 12), (x + w - 6, y + 18), (x + w - 10, f - 8), (x + 66, f - 6)], 18)
    crack = _jagged(c, x + 52, y - 28, x + 44, f - 4, 8, 6)
    c.d.line(crack, fill=3, width=11)
    c.d.line(crack, fill=2, width=7)
    c.d.line(crack, fill=1, width=4)
    c.d.line(crack, fill=30, width=1)
    for k in range(5):
        c.d.line(_jagged(c, x + 6 + k * 18, f, x - 10 + k * 26, f - 30, 5, 5), fill=8, width=4)


def fire_lake_gate(c, x, y, w, h, n):
    f = y + h
    _stone_arch(c, x + 34, y - 12, w - 68, f, DARKS, 3, 14)
    c.rect(x + 36, y - 6, w - 72, f - y + 4, 2)
    for k in range(7):
        c.rect(x + 38 + (k * 13) % (w - 86), y + 2 + k * 7, 12, 2, 1)
    for sx in (x + 8, x + w - 10):
        _statue(c, sx, f, DARKS, 72, True)
        _flame(c, sx + 13, f - 84, 0.8)


def offering_racks(c, x, y, w, h, n):
    f = y + h
    for r in range(3):
        by = y - 14 + r * 28
        c.beam(x - 4, by, w + 8, 5, OAK, False)
        for k in range(9):
            sx = x + 6 + k * (w - 8) // 9
            pick = (k * 5 + r * 3) % 6
            if pick == 0:
                c.line(sx, by, sx + 5, by - 24, 5, 2)
                c.rect(sx + 2, by - 29, 8, 9, 13)
            elif pick == 1:
                c.poly([(sx, by), (sx + 4, by - 16), (sx + 8, by)], 11)
                c.rect(sx + 2, by - 5, 5, 5, 6)
            elif pick == 2:
                c.disc(sx + 5, by - 6, 6, 4)
                c.disc(sx + 5, by - 6, 3, 18)
            elif pick == 3:
                c.rect(sx, by - 8, 9, 8, 24)
            elif pick == 4:
                c.box(sx, by - 11, 10, 11, WOOD)
            else:
                c.ring(sx + 5, by - 4, 3, 1, 1)
    for sx in (x - 6, x + w - 2):
        c.beam(sx, y - 46, 8, f - y + 46, OAK)


def scratched_wall(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 1, y - 50, w + 2, f - y + 50, BLACK)
    c.box(x, y - 49, w, f - y + 48, (17, 16, 15))
    for r in range(10):
        for k in range(8):
            _name(c, x + 7 + k * 23, y - 43 + r * 8, 17, 33 if (r + k) % 3 else 13)
    for k in range(34):
        sx, sy = x + c.rng.randrange(w - 20), y - 48 + c.rng.randrange(f - y + 26)
        for q in range(4):
            c.line(sx + q * 3, sy, sx + q * 3 + 12, sy + 16, 18, 2)
            c.line(sx + q * 3 + 1, sy, sx + q * 3 + 13, sy + 16, 17)


def honey_wall(c, x, y, w, h, n):
    f = y + h
    _statue(c, x + w // 2, f, DARKS, 78, False)
    for k in range(60):
        gx, gy = k % 12, k // 12
        cx = x + 4 + gx * 12 + (gy % 2) * 6
        cy = y - 38 + gy * 11
        if abs(cx - x - w // 2) < 16 and gy > 0:
            continue
        lit = (k * 7) % 5
        c.d.regular_polygon((cx, cy, 7), 6, fill=BLACK)
        c.d.regular_polygon((cx, cy, 6), 6, fill=6)
        c.d.regular_polygon((cx, cy, 4), 6, fill=(1, 2, 4, 30, 8)[lit])
    for k in range(7):
        dx = x + 10 + k * 19
        c.rect(dx, y + 16, 3, 10 + (k * 7) % 16, 2)
        c.rect(dx, y + 16, 1, 9 + (k * 7) % 16, 1)
    for k in range(9):
        c.rect(x + (k * 37) % w, y - 44 + (k * 23) % 80, 2, 1, 1)


def wash_basin(c, x, y, w, h, n):
    f = y + h
    for k in range(4):
        c.rect(x + 8 + k * 22, y - 40, 3, 20, 13)
        c.poly([(x + 2 + k * 22, y - 22), (x + 16 + k * 22, y - 22), (x + 17 + k * 22, y + 4), (x + 1 + k * 22, y + 4)], (12, 10, 12, 14)[k])
    c.rect(x - 1, f - 34, w + 2, 34, BLACK)
    c.box(x, f - 33, w, 32, DARKS)
    c.rect(x + 6, f - 30, w - 12, 12, 18)
    c.rect(x + 8, f - 27, w - 16, 8, 23)
    c.rect(x + 14, f - 26, w - 40, 1, 14)
    c.rect(x + 30, f - 23, w - 50, 1, 12)
    for k in range(3):
        c.rect(x + 18 + k * 28, f - 46, 4, 14, 13)
        c.rect(x + 18 + k * 28, f - 46, 10, 4, 13)


def great_bellows(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    c.poly([(x, f - 6), (x, y - 26), (x + w - 50, y - 6), (x + w - 50, f - 22)], BLACK)
    c.poly([(x + 3, f - 9), (x + 3, y - 22), (x + w - 53, y - 3), (x + w - 53, f - 25)], 7)
    for k in range(8):
        px = x + 6 + k * (w - 62) // 8
        t = k / 8.0
        c.line(px, y - 20 + 18 * t, px, f - 10 - 15 * t, 8 if k % 2 else 5, 4)
    c.beam(x - 4, y - 34, 14, f - y + 32, WOOD)
    c.beam(x + w - 62, y - 12, 12, f - y - 6, WOOD)
    c.poly([(x + w - 50, y + 6), (x + w - 10, y + 16), (x + w - 10, y + 30), (x + w - 50, y + 40)], BLACK)
    c.poly([(x + w - 49, y + 9), (x + w - 12, y + 18), (x + w - 12, y + 28), (x + w - 49, y + 37)], 13)
    c.rect(x + w - 12, y - 48, 14, f - y + 46, BLACK)
    c.rect(x + w - 10, y - 46, 10, f - y + 42, 3)
    c.rect(x + w - 8, y - 44, 6, f - y + 38, 2)
    c.slanted(x + 10, y - 40, cx + 30, y - 56, 7)
    c.chain(cx + 28, y - 56, y - 2, STEEL)


def last_lamp(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    _plinth(c, x + 10, f - 16, w - 20, 16, DARKS)
    c.rect(cx - 4, y - 24, 8, f - y + 10, BLACK)
    c.rect(cx - 3, y - 24, 6, f - y + 9, 6)
    c.rect(cx - 3, y - 24, 1, f - y + 9, 1)
    c.rect(cx - 17, y - 58, 35, 36, BLACK)
    c.rect(cx - 15, y - 55, 31, 30, 1)
    c.rect(cx - 10, y - 50, 21, 21, 30)
    c.rect(cx - 5, y - 45, 11, 12, 31)
    for k in (-15, -1, 14):
        c.rect(cx + k, y - 58, 2, 36, 6)
    for k in range(5):
        _candle(c, x + 14 + k * 16, f + 1, 4 + (k * 3) % 5)


def unfading_altar(c, x, y, w, h, n):
    f = y + h
    cx = x + w // 2
    for k in range(4):
        inset = (3 - k) * 14
        c.rect(x + inset - 1, y - 8 + k * 18, w - inset * 2 + 2, 19, BLACK)
        c.rect(x + inset, y - 8 + k * 18, w - inset * 2, 11, 16)
        c.rect(x + inset, y - 8 + k * 18, w - inset * 2, 1, 33)
        c.rect(x + inset, y + 3 + k * 18, w - inset * 2, 7, 17)
        for q in range(x + inset + 8, x + w - inset - 8, 18):
            c.rect(q, y + 4 + k * 18, 7, 4, 3)
            c.rect(q + 1, y + 5 + k * 18, 5, 2, 1)
    c.d.pieslice([cx - 42, y - 44, cx + 42, y + 12], 0, 180, fill=BLACK)
    c.d.pieslice([cx - 39, y - 42, cx + 39, y + 9], 0, 180, fill=6)
    c.rect(cx - 42, y - 20, 84, 5, 4)
    c.rect(cx - 42, y - 20, 84, 1, 1)
    for k, s in ((-22, 1.6), (22, 1.7), (-9, 2.4), (10, 2.5), (0, 3.4)):
        _flame(c, cx + k, y - 18, s * 0.86)
    for sx in (x + 6, x + w - 6):
        _statue(c, sx, f, DARKS, 80, True)
        _flame(c, sx + 13, f - 94, 0.9)


def warm_wall(c, x, y, w, h, n):
    f = y + h
    c.rect(x - 1, y - 44, w + 2, f - y + 44, BLACK)
    c.rect(x, y - 43, w, f - y + 42, 6)
    for r, yy in enumerate(range(y - 43, f, 11)):
        c.rect(x, yy, w, 1, 8)
        for k in range(x + (r % 2) * 12, x + w, 24):
            c.rect(k, yy, 1, 11, 8)
            c.rect(k + 3, yy + 3, 12, 2, 5)
    c.lighten(x + w // 2, y + 4, 44, 2.0)
    cx = x + w // 2
    c.poly([(cx, y - 16), (cx + 10, y + 4), (cx + 6, y + 16), (cx - 6, y + 16), (cx - 10, y + 4)], BLACK)
    c.poly([(cx, y - 13), (cx + 8, y + 4), (cx + 5, y + 14), (cx - 5, y + 14), (cx - 8, y + 4)], 18)
    c.rect(x + 14, y - 32, 3, 16, 13)
    c.d.arc([x + 10, y - 20, x + 21, y - 10], 0, 200, fill=13, width=2)
    for k in range(6):
        c.d.line(_jagged(c, x - 6 + k * 20, y - 50, x + k * 18, y - 30 + (k * 7) % 14, 5, 4), fill=8, width=5)


def unlit_hearth(c, x, y, w, h, n):
    f = y + h
    c.rect(x + 12, y - 16, w - 24, f - y + 16, BLACK)
    for r in range(5):
        for k in range(5):
            c.d.rounded_rectangle([x + 14 + k * 17 + (r % 2) * 4 - 2, y - 14 + r * 12, x + 28 + k * 17 + (r % 2) * 4 - 2, y - 4 + r * 12], 3, fill=(15, 6, 33, 7)[(k + r * 2) % 4])
    c.rect(x + 32, f - 32, w - 64, 32, BLACK)
    c.rect(x + 34, f - 30, w - 68, 28, 18)
    c.disc(x + w // 2, f - 6, 11, 17, 4)
    c.rect(x + w // 2 - 3, f - 9, 7, 3, 12)
    c.rect(x + w // 2 - 1, y - 32, 3, 12, 13)
    c.d.arc([x + w // 2 - 5, y - 22, x + w // 2 + 6, y - 12], 0, 200, fill=13, width=2)


LAND = {name: fn for name, fn in globals().items() if callable(fn) and not name.startswith("_") and fn.__module__ == __name__ and fn.__code__.co_argcount == 6}


# --- free-standing solids ---------------------------------------------------------------------------

def solid(kind, w, h, number):
    """Picture of a thing standing in the room; its footprint is the lower h tiles, OVERHANG rises above."""
    rise = {"banner": 44, "column": 34, "statue": 34, "bookcase": 34, "stall": 28, "banner_rolls": 26, "fire_bowl": 20, "flour_sacks": 18, "stove": 26, "bunk": 14, "ladder": 40}.get(kind, OVERHANG)
    pw, ph = w * T, h * T
    c = Canvas(pw + 4, ph + rise + 4, CLEAR, "%s%d%d" % (kind, w, h))
    x, y, f = 2, rise, rise + ph
    stone = {1: NIGHT, 2: NIGHT, 3: PALE, 4: (16, 15, 33), 5: DARKS}[number]
    if kind == "banner":
        c.rect(x + 3, f - 5, 10, 5, 13)
        c.rect(x + 7, 2, 2, f - 6, 6)
        _cloth(c, x + 2, 4, 12, 40, WINE, True)
    elif kind == "column":
        _column(c, x + 6, 8, f, pw - 12, stone)
    elif kind == "column_drums":
        for dx, dy, r in ((0, 0, 11), (20, 3, 10), (10, -14, 9)):
            c.d.rounded_rectangle([x + dx, f - 22 + dy, x + dx + 26, f - 2 + dy], 8, fill=BLACK)
            c.d.rounded_rectangle([x + dx + 1, f - 21 + dy, x + dx + 25, f - 3 + dy], 7, fill=stone[1])
            c.rect(x + dx + 5, f - 20 + dy, 15, 3, stone[2])
            c.disc(x + dx + 21, f - 12 + dy, 5, stone[2], 8)
            c.disc(x + dx + 21, f - 12 + dy, 2, stone[0], 4)
    elif kind in ("bench", "pew"):
        tone = stone if kind == "bench" else (8, 7, 6)
        if kind == "pew":
            c.rect(x - 1, y - 12, pw + 2, 14, BLACK)
            c.box(x, y - 11, pw, 12, tone)
            for k in range(x + 5, x + pw - 6, 14):
                c.box(k, y - 8, 10, 7, (18, 8, 7))
        c.rect(x - 1, y, pw + 2, 9, BLACK)
        c.box(x, y + 1, pw, 6, tone)
        for lx in (x + 3, x + pw - 10):
            c.box(lx, y + 7, 7, ph - 7, tone)
    elif kind == "handcart":
        c.poly([(x, y + 2), (x + pw - 8, y - 2), (x + pw - 13, f - 9), (x + 6, f - 7)], BLACK)
        c.poly([(x + 2, y + 3), (x + pw - 10, y), (x + pw - 14, f - 10), (x + 7, f - 9)], 6)
        for k in range(4):
            _paper_lantern(c, x + 8 + k * 8, y - 9 + (k % 2) * 3, 4, ((3, 2, 1), (10, 9, 31))[k % 2], k == 2)
        c.line(x + pw - 9, y + 4, x + pw - 1, y + 14, 5, 2)
        c.disc(x + 14, f - 7, 7, BLACK)
        c.ring(x + 14, f - 7, 6, 5, 2)
        c.disc(x + 32, f - 7, 7, BLACK)
        c.ring(x + 32, f - 7, 6, 5, 2)
    elif kind in ("table", "long_table"):
        _table(c, x, y, pw, ph, (8, 7, 6), 21 if kind == "long_table" else None)
        for k in range(pw // 22):
            _bowl(c, x + 12 + k * 22, y + 10, (24, 4, 9)[k % 3], (13, 14)[k % 2])
        _candle(c, x + pw // 2, y + 8, 7)
    elif kind == "crates":
        _crate(c, x, f - 24, 25 if pw > 40 else pw - 8, 24)
        if pw > 40:
            _crate(c, x + 27, f - 20, 19, 20, (7, 5, 4))
            _crate(c, x + 9, f - 42, 23, 20)
    elif kind == "statue":
        _plinth(c, x + 2, f - 12, pw - 4, 12, stone)
        _statue(c, x + pw // 2 - 2, f - 12, PALE if number != 5 else DARKS, 44, True)
    elif kind == "banner_rolls":
        for k in range(4):
            tone = (WINE, (17, 23, 28), WINE, GOLD)[k]
            c.rect(x + k * 11 + 1, 4 + (k * 7) % 11, 11, f - 6 - (k * 7) % 11, BLACK)
            c.box(x + k * 11 + 2, 5 + (k * 7) % 11, 9, f - 8 - (k * 7) % 11, tone)
            c.rect(x + k * 11 + 2, 22 + (k * 5) % 9, 9, 2, 4)
    elif kind == "bunk":
        for k, blanket in enumerate((21, 23)):
            by = y - 6 + k * 24
            c.beam(x, by - 6, pw, 4, WOOD, False)
            c.rect(x + 1, by, pw - 2, 19, BLACK)
            c.rect(x + 2, by + 1, pw - 4, 17, blanket)
            c.rect(x + 3, by + 1, pw - 8, 5, 9)
            c.rect(x + 2, by + 8, pw - 4, 1, {21: 3, 23: 28}[blanket])
        c.rect(x, f - 3, pw, 3, 8)
        for lx in (x, x + pw - 3):
            c.rect(lx, y - 12, 3, ph + 10, 6)
    elif kind == "flowerbox":
        c.rect(x, f - 11, pw, 11, BLACK)
        c.box(x + 1, f - 10, pw - 2, 9, WOOD)
        for k in range(pw // 5):
            c.disc(x + 4 + k * 5, f - 13 - (k * 3) % 5, 4, 22)
            c.disc(x + 4 + k * 5, f - 15 - (k * 3) % 5, 2, (26, 3, 1, 9)[k % 4])
    elif kind == "barrels":
        for k in range(3):
            _barrel(c, x + 1 + k * 15, f - 22 + (k % 2) * 2, 14, 21)
    elif kind == "stall":
        _table(c, x, y + 4, pw, ph - 4)
        for k in range(9):
            c.disc(x + 7 + k * 6, y + 9 + (k % 3) * 3, 3, BLACK)
            c.disc(x + 7 + k * 6, y + 8 + (k % 3) * 3, 2, (3, 22, 5, 1)[k % 4])
        for sx in (x + 1, x + pw - 5):
            c.rect(sx, 10, 4, y + 6, 6)
        for q in range(0, pw, 8):
            c.poly([(x + q, 2), (x + q + 8, 2), (x + q + 9, 17), (x + q - 1, 17)], (3, 9)[(q // 8) % 2])
            c.rect(x + q, 15, 8, 2, (21, 12)[(q // 8) % 2])
    elif kind == "stove":
        c.rect(x + 11, 0, 8, y + 4, BLACK)
        c.rect(x + 12, 0, 6, y + 4, 15)
        c.metal(x + 2, y + 2, pw - 4, ph - 4, IRON)
        c.rect(x + 8, y + 13, 16, 10, 2)
        c.rect(x + 11, y + 16, 10, 6, 30)
        c.disc(x + 16, y + 1, 8, BLACK, 5)
        c.disc(x + 16, y, 7, 13, 4)
    elif kind == "flour_sacks":
        for sx, sy in ((x + 1, f - 19), (x + 17, f - 18), (x + 32, f - 20), (x + 9, f - 34), (x + 25, f - 33)):
            c.d.rounded_rectangle([sx - 1, sy - 1, sx + 16, sy + 18], 6, fill=BLACK)
            c.d.rounded_rectangle([sx, sy, sx + 15, sy + 17], 5, fill=10)
            c.rect(sx + 2, sy + 4, 3, 10, 9)
            c.rect(sx + 12, sy + 4, 3, 11, 12)
            c.rect(sx + 5, sy - 2, 6, 4, 12)
    elif kind == "fence":
        for k in range(pw // 8):
            c.rect(x + k * 8 + 1, y - 8, 5, ph + 7, BLACK)
            c.rect(x + k * 8 + 2, y - 7, 3, ph + 5, 6)
        c.rect(x, y + 1, pw, 3, 5)
    elif kind == "pupil_desk":
        c.rect(x, y - 4, pw, 16, BLACK)
        c.box(x + 1, y - 3, pw - 2, 12, (8, 6, 5))
        c.rect(x + 6, y - 1, 11, 7, 16)
        _name(c, x + 8, y + 2, 7, 9)
        _paper(c, x + 26, y - 1, 9, 7)
        for lx in (x + 2, x + pw - 5):
            c.rect(lx, y + 10, 3, ph - 10, 7)
    elif kind == "pulpit":
        c.rect(x + 2, y - 8, pw - 4, ph + 8, BLACK)
        c.box(x + 3, y - 7, pw - 6, ph + 6, (8, 7, 6))
        _book(c, x + 6, y - 12, pw - 12, 9)
    elif kind == "bookcase":
        _shelf(c, x + 1, 6, pw - 2, f - 1, OAK, 0.9)
    elif kind == "ladder":
        for lx in (x + 4, x + 18):
            c.slanted(lx, f - 1, lx + 6, 4, 3)
        for k in range(8):
            c.rect(x + 6 + k // 2, f - 8 - k * 6, 15, 2, 5)
    elif kind == "armchair":
        c.d.rounded_rectangle([x, y - 13, x + pw, f], 7, fill=BLACK)
        c.d.rounded_rectangle([x + 1, y - 12, x + pw - 1, f - 2], 6, fill=21)
        c.d.rounded_rectangle([x + 6, y - 9, x + pw - 6, y + 3], 4, fill=3)
        c.rect(x + 5, y + 4, pw - 10, 8, 8)
        c.rect(x + 5, y + 4, pw - 10, 2, 3)
    elif kind == "low_shelf":
        _shelf(c, x + 1, y - 10, pw - 2, f - 1, (8, 7, 5), 0.8, rows=1)
        c.rect(x + 8, y - 20, 8, 5, 5)
        c.rect(x + 14, y - 24, 4, 5, 5)
    elif kind == "book_heap":
        for k in range(26):
            t = c.rng.random()
            px = x + 2 + c.rng.random() * (pw - 18)
            top = (ph + 8) * (1 - abs(px + 8 - x - pw / 2) / (pw / 2) * 0.8)
            tone = c.rng.choice(((8, 21, 3), (17, 23, 28), (8, 7, 5), (12, 10, 9), (14, 22, 26)))
            by = int(f - 6 - t * top)
            c.rect(int(px) - 1, by - 1, 17, 7, BLACK)
            c.box(int(px), by, 15, 5, tone)
    elif kind == "fire_bowl":
        c.disc(x + pw / 2, f - 7, pw * 0.36, BLACK, 7)
        _scales_fire(c, x + pw / 2, f - 2, 1.15)
    elif kind == "coal_heap":
        c.heap(x, y - 8, pw, ph + 8, (18, 17, 15), 7)
        for k in range(8):
            c.dot(x + 8 + k * 6, y + 6 + (k * 7) % 16, 2)
    elif kind == "pipes":
        c.pipe(x, y + 2, x + pw, y + 2, 4, (6, 4, 1))
        c.pipe(x, y + 11, x + pw, y + 11, 3, (17, 16, 15))
        for k in (x + 16, x + pw - 20):
            c.metal(k, y - 5, 7, ph + 4, IRON, False)
    else:
        raise ValueError(kind)
    c.outline()
    return c


# --- things with a life of their own (scripts draw these) -----------------------------------------------

def _shutter(number, side=False):
    """What closes a doorway of each floor in a fight."""
    if side:
        c = Canvas(18, 100, CLEAR, "side%d" % number)
        for k in range(8):
            y = 26 + k * 9
            if number == 2:
                c.beam(5, y - 24, 8, 26, WOOD, False)
            elif number in (1, 5):
                c.rect(6, y - 24, 6, 26, BLACK)
                c.rect(7, y - 24, 4, 24, 15 if number == 1 else 16)
                c.rect(7, y - 24, 1, 24, 1 if number == 5 else 11)
            else:
                c.rect(5, y - 24, 8, 26, BLACK)
                c.rect(6, y - 24, 6, 24, 21 if number == 3 else 10)
                c.rect(6, y - 24, 1, 24, 4 if number == 3 else 9)
        c.outline()
        return c
    c = Canvas(68, 40, CLEAR, "front%d" % number)
    if number == 2:
        for k in range(4):
            c.beam(2, 4 + k * 9, 64, 6, WOOD if k % 2 else OLD_WOOD)
        c.slanted(6, 38, 60, 4, 5)
    elif number in (3, 4):
        c.rect(1, 1, 66, 38, BLACK)
        c.box(2, 2, 32, 36, (8, 21, 3) if number == 3 else (16, 15, 13))
        c.box(35, 2, 31, 36, (8, 21, 3) if number == 3 else (16, 15, 13))
        for x in (6, 39):
            c.box(x, 7, 22, 12, (8, 8, 21) if number == 3 else (17, 16, 15))
            c.box(x, 22, 22, 12, (8, 8, 21) if number == 3 else (17, 16, 15))
        c.disc(31, 21, 2, 1)
        c.disc(38, 21, 2, 1)
    else:
        for y in (10, 24):
            c.rect(1, y, 66, 4, BLACK)
            c.rect(1, y + 1, 66, 2, 13 if number == 1 else 3)
        for k in range(8):
            x = 5 + k * 8
            c.rect(x - 2, 3, 6, 33, BLACK)
            c.rect(x - 1, 3, 4, 31, 15 if number == 1 else 16)
            c.rect(x - 1, 3, 1, 31, 11 if number == 1 else 2)
            c.poly([(x - 2, 34), (x + 3, 34), (x + 0.5, 39)], 4 if number == 1 else 1)
    c.outline()
    return c


def _street_lamp(lit):
    c = Canvas(28, 64, CLEAR, "lamp")
    c.rect(9, 57, 11, 5, 15)
    c.rect(12, 18, 4, 41, 15)
    c.rect(12, 18, 1, 41, 11)
    c.rect(6, 20, 16, 2, 15)
    c.rect(8, 4, 13, 16, BLACK)
    c.rect(9, 6, 11, 13, 1 if lit else 17)
    if lit:
        c.rect(11, 8, 7, 9, 30)
        c.rect(12, 10, 5, 5, 31)
    c.rect(8, 6, 1, 13, 6)
    c.rect(20, 6, 1, 13, 6)
    c.rect(14, 6, 1, 13, 6)
    c.poly([(6, 5), (14, 0), (22, 5)], 6)
    c.outline()
    return c


def _leaning(kind):
    """RoofProp in these rooms: a cracked column, a bookcase about to go."""
    c = Canvas(40, 62, CLEAR, kind)
    if kind == "column":
        _column(c, 12, 10, 58, 16, PALE)
        c.d.line([(13, 26), (19, 31), (17, 37), (26, 43)], fill=BLACK, width=2)
        c.d.line([(25, 18), (20, 24), (24, 30)], fill=BLACK)
    else:
        _shelf(c, 5, 6, 30, 58, OAK, 0.85)
        c.slanted(2, 60, 14, 40, 3)
    c.outline()
    return c


def extras():
    out = {"ruins_street_lamp_lit": _street_lamp(True), "ruins_street_lamp_dark": _street_lamp(False), "ruins_cracked_column": _leaning("column"), "ruins_leaning_shelf": _leaning("shelf")}
    for number in (1, 2, 3, 4, 5):
        out["ruins_shutter_%d" % number] = _shutter(number)
        out["ruins_shutter_side_%d" % number] = _shutter(number, True)
    return out
