"""D1 (F3): index canvas and drawing helpers for the painted Mine rooms (paint_mine_rooms.py).

Everything is drawn with palette indices (palette.py), so the pictures stay inside the 36 colours;
`shade` moves pixels one or more steps along the ramps instead of blending."""
import math
import random

import numpy as np
from PIL import Image, ImageDraw

import palette as P

CLEAR = 255
BLACK = P.ASH_BLACK

DARKER = {0: 30, 30: 1, 1: 2, 2: 3, 3: 21, 21: 17, 4: 5, 5: 6, 6: 7, 7: 8, 8: 18, 9: 10, 10: 12, 12: 13, 24: 11, 11: 32, 32: 13,
          13: 33, 33: 15, 15: 16, 14: 16, 16: 17, 17: 18, 18: 18, 19: 20, 20: 6, 22: 16, 23: 16, 25: 3, 26: 22, 27: 26, 28: 32, 29: 28,
          31: 0, 34: 35, 35: 23}
LIGHTER = {18: 17, 17: 16, 16: 15, 15: 33, 33: 13, 13: 32, 32: 11, 11: 24, 24: 9, 12: 10, 10: 9, 9: 31, 14: 13, 8: 7, 7: 6, 6: 5, 5: 4,
           4: 19, 19: 0, 20: 4, 21: 3, 3: 2, 2: 1, 1: 30, 30: 0, 0: 31, 31: 31, 22: 26, 26: 27, 27: 0, 23: 35, 35: 28, 28: 29, 29: 31, 25: 2, 34: 29}


def _lut(steps):
    table = np.arange(256, dtype=np.uint8)
    source = DARKER if steps < 0 else LIGHTER
    for i in range(36):
        at = i
        for _ in range(abs(steps)):
            at = source[at]
        table[i] = at
    return table


LUTS = {n: _lut(n) for n in range(-4, 5)}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def bayer(shape):
    return np.tile(BAYER, (shape[0] // 4 + 1, shape[1] // 4 + 1))[:shape[0], :shape[1]]


def noise(shape, cell, seed):
    """Smooth value noise 0..1."""
    rng = np.random.default_rng(seed)
    h, w = shape
    small = rng.random((h // cell + 3, w // cell + 3)).astype(np.float32)
    big = Image.fromarray(small).resize((small.shape[1] * cell, small.shape[0] * cell), Image.BICUBIC)
    return np.clip(np.asarray(big)[cell // 2:cell // 2 + h, cell // 2:cell // 2 + w], 0, 1)


def fbm(shape, cell, seed):
    return noise(shape, cell, seed) * 0.6 + noise(shape, max(cell // 2, 2), seed + 1) * 0.28 + noise(shape, max(cell // 4, 1) if cell >= 8 else 2, seed + 2) * 0.12


def ramp_pick(value, ramp, dither=0.7):
    """0..1 field to the indices of `ramp` (dark to light), ordered dither between neighbours."""
    n = len(ramp)
    at = np.floor(np.clip(value, 0, 0.999) * n + (bayer(value.shape) - 0.5) * dither).astype(int)
    return np.asarray(ramp, dtype=np.uint8)[np.clip(at, 0, n - 1)]


class Canvas:
    def __init__(self, w, h, fill=CLEAR, seed="x"):
        self.w, self.h = w, h
        self.img = Image.new("L", (w, h), fill)
        self.d = ImageDraw.Draw(self.img)
        self.rng = random.Random(seed)

    # --- arrays
    def array(self):
        return np.array(self.img)

    def put(self, a):
        self.img = Image.fromarray(a.astype(np.uint8))
        self.d = ImageDraw.Draw(self.img)

    def shade(self, mask, steps):
        a = self.array()
        a[mask] = LUTS[steps][a[mask]]
        self.put(a)

    def shade_field(self, field):
        """field: float steps per pixel (negative = darker), dithered."""
        a = self.array()
        steps = np.clip(np.floor(field + bayer(field.shape)), -4, 4).astype(int)
        for n in np.unique(steps):
            if n:
                m = steps == n
                a[m] = LUTS[int(n)][a[m]]
        self.put(a)

    def shadow(self, x, y, w, h, steps=-2):
        """Soft shadow lying on the floor (ellipse)."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = ((xx - x - w / 2) / (w / 2)) ** 2 + ((yy - y - h / 2) / (h / 2)) ** 2
        self.shade_field(np.where(d < 1, steps * np.clip(1.5 - 1.3 * d, 0, 1), 0.0))

    # --- shapes
    def rect(self, x, y, w, h, i):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=i)

    def dot(self, x, y, i):
        self.d.point([(x, y)], fill=i)

    def line(self, x0, y0, x1, y1, i, w=1):
        self.d.line([(x0, y0), (x1, y1)], fill=i, width=w)

    def poly(self, points, i):
        self.d.polygon(points, fill=i)

    def disc(self, x, y, r, i, ry=None):
        ry = r if ry is None else ry
        self.d.ellipse([x - r, y - ry, x + r, y + ry], fill=i)

    def ring(self, x, y, r, i, w=1, ry=None):
        ry = r if ry is None else ry
        self.d.ellipse([x - r, y - ry, x + r, y + ry], outline=i, width=w)

    # --- materials in objects
    def box(self, x, y, w, h, ramp):
        """Bevelled block: ramp = (dark, mid, light)."""
        self.rect(x, y, w, h, ramp[1])
        self.rect(x, y, w, 1, ramp[2])
        self.rect(x, y, 1, h, ramp[2])
        self.rect(x + w - 1, y, 1, h, ramp[0])
        self.rect(x, y + h - 1, w, 1, ramp[0])

    def beam(self, x, y, w, h, ramp=(8, 6, 5), grain=True):
        """Squared timber, lying or standing."""
        self.rect(x, y, w, h, ramp[1])
        if w >= h:
            self.rect(x, y, w, max(1, h // 4), ramp[2])
            self.rect(x, y + h - max(1, h // 4), w, max(1, h // 4), ramp[0])
            if grain:
                for _ in range(w // 14):
                    gx = x + self.rng.randrange(max(w - 6, 1))
                    self.rect(gx, y + h // 2, self.rng.randrange(3, 8), 1, ramp[0])
        else:
            self.rect(x, y, max(1, w // 4), h, ramp[2])
            self.rect(x + w - max(1, w // 4), y, max(1, w // 4), h, ramp[0])
            if grain:
                for _ in range(h // 14):
                    gy = y + self.rng.randrange(max(h - 6, 1))
                    self.rect(x + w // 2, gy, 1, self.rng.randrange(3, 8), ramp[0])
        self.d.rectangle([x - 1, y - 1, x + w, y + h], outline=BLACK)

    def slanted(self, x0, y0, x1, y1, w, ramp=(8, 6, 5)):
        self.line(x0, y0, x1, y1, BLACK, w + 2)
        self.line(x0, y0, x1, y1, ramp[1], w)
        self.line(x0, y0 - w // 2 + 1, x1, y1 - w // 2 + 1, ramp[2], 1)
        self.line(x0, y0 + w // 2 - 1, x1, y1 + w // 2 - 1, ramp[0], 1)

    def plank_wall(self, x, y, w, h, ramp=(8, 7, 6), step=7):
        self.rect(x, y, w, h, ramp[1])
        for at in range(x, x + w, step):
            self.rect(at, y, 1, h, ramp[0])
            self.rect(at + 1, y, 1, h, ramp[2])
            if self.rng.random() < 0.5:
                gy = y + self.rng.randrange(max(h - 8, 1))
                self.rect(at + 3, gy, 1, 6, ramp[0])
        self.d.rectangle([x - 1, y - 1, x + w, y + h], outline=BLACK)

    def metal(self, x, y, w, h, ramp=(16, 15, 13), rivets=True):
        self.d.rectangle([x - 1, y - 1, x + w, y + h], outline=BLACK)
        self.box(x, y, w, h, ramp)
        if rivets and w > 8 and h > 6:
            for rx in range(x + 3, x + w - 2, 8):
                self.dot(rx, y + 2, 11)
                self.dot(rx, y + h - 3, 11)

    def pipe(self, x0, y0, x1, y1, r=3, ramp=(16, 13, 11)):
        """Straight pipe, horizontal or vertical, r = half thickness."""
        x0, x1 = sorted((x0, x1))
        y0, y1 = sorted((y0, y1))
        if y1 - y0 <= 1:
            self.rect(x0, y0 - r - 1, x1 - x0, 2 * r + 2, BLACK)
            self.rect(x0, y0 - r, x1 - x0, 2 * r, ramp[1])
            self.rect(x0, y0 - r, x1 - x0, 1, ramp[2])
            self.rect(x0, y0 + r - 2, x1 - x0, 2, ramp[0])
            for x in range(x0 + 10, x1 - 4, 34):
                self.rect(x, y0 - r - 1, 4, 2 * r + 2, ramp[1])
                self.rect(x, y0 - r - 1, 1, 2 * r + 2, ramp[2])
        else:
            self.rect(x0 - r - 1, y0, 2 * r + 2, y1 - y0, BLACK)
            self.rect(x0 - r, y0, 2 * r, y1 - y0, ramp[1])
            self.rect(x0 - r, y0, 1, y1 - y0, ramp[2])
            self.rect(x0 + r - 2, y0, 2, y1 - y0, ramp[0])
            for y in range(y0 + 8, y1 - 4, 30):
                self.rect(x0 - r - 1, y, 2 * r + 2, 4, ramp[1])
                self.rect(x0 - r - 1, y, 2 * r + 2, 1, ramp[2])

    def gear(self, cx, cy, r, teeth, ramp=(16, 13, 11), turn=0.0, hub=True):
        points = []
        for k in range(teeth * 4):
            a = turn + math.tau * k / (teeth * 4)
            rr = r if k % 4 in (0, 1) else r - max(2, r // 7)
            points.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        self.d.polygon([(px + 1, py + 2) for px, py in points], fill=BLACK)
        self.d.polygon(points, fill=ramp[1], outline=BLACK)
        self.ring(cx, cy, int(r * 0.78), ramp[2], 1)
        self.ring(cx, cy, int(r * 0.70), ramp[0], max(1, r // 10))
        if hub:
            for k in range(6):
                a = turn + math.tau * k / 6
                self.line(cx, cy, cx + math.cos(a) * r * 0.66, cy + math.sin(a) * r * 0.66, ramp[0], max(2, r // 8))
            self.disc(cx, cy, max(2, r // 4), ramp[2])
            self.disc(cx, cy, max(1, r // 7), BLACK)

    def chain(self, x, y0, y1, ramp=(16, 13, 11)):
        for k, y in enumerate(range(y0, y1, 3)):
            if k % 2:
                self.rect(x, y, 1, 3, ramp[1])
            else:
                self.rect(x - 1, y, 3, 3, ramp[0])
                self.dot(x, y + 1, BLACK)
                self.dot(x - 1, y, ramp[2])

    def heap(self, x, y, w, h, ramp, bits=5):
        """Pile standing on y + h: rounded lumps, lit from the top left."""
        lumps = []
        for _ in range(max(6, w * h // 26)):
            t = self.rng.random()
            px = x + bits + self.rng.random() * max(w - 2 * bits, 1)
            top = h * (1 - (abs(px - x - w / 2) / (w / 2)) ** 2)
            lumps.append((y + h - bits * 0.7 - t * max(top - bits, 0), px, self.rng.randrange(max(bits - 2, 2), bits + 1)))
        for ly, lx, r in sorted(lumps):
            ly, lx = int(ly), int(lx)
            self.disc(lx, ly, r + 1, BLACK)
            self.disc(lx, ly, r, ramp[0])
            self.disc(lx - 1, ly - 1, r - 1, ramp[1])
            self.disc(lx - r // 3 - 1, ly - r // 3 - 1, max(r // 3, 1), ramp[2])

    def glow(self, x, y, r, inner=30, mid=2, outer=3):
        """A hot spot with dithered fall-off."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = np.sqrt((xx - x) ** 2 + (yy - y) ** 2) / r + (bayer((self.h, self.w)) - 0.5) * 0.35
        a = self.array()
        a[d < 1.0] = outer
        a[d < 0.66] = mid
        a[d < 0.33] = inner
        self.put(a)

    def lighten(self, x, y, r, steps=1.6):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = np.sqrt((xx - x) ** 2 + ((yy - y) * 1.25) ** 2) / r
        a = self.array()
        field = np.where(a == CLEAR, 0, np.clip(1 - d, 0, 1) * steps)
        self.shade_field(field)

    def outline(self):
        """Dark edge around everything drawn on a clear canvas."""
        a = self.array()
        solid = a != CLEAR
        near = np.zeros_like(solid)
        near[1:] |= solid[:-1]
        near[:-1] |= solid[1:]
        near[:, 1:] |= solid[:, :-1]
        near[:, :-1] |= solid[:, 1:]
        a[near & ~solid] = BLACK
        self.put(a)

    def paste(self, other, x, y):
        mask = Image.fromarray(((np.array(other.img) != CLEAR) * 255).astype(np.uint8))
        self.img.paste(other.img, (x, y), mask)
        self.d = ImageDraw.Draw(self.img)

    # --- output
    def rgba(self, alpha=255):
        table = np.zeros((256, 4), dtype=np.uint8)
        for i, rgb in enumerate(P.RGB):
            table[i] = rgb + (alpha,)
        return Image.fromarray(table[self.array()], "RGBA")

    def save(self, path, alpha=255):
        self.rgba(alpha).save(path)
