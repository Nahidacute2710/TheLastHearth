"""Shared helpers to pose a 32x32 top-down character from small hand-drawn part grids.

A part is a list of strings in a per-character "material" alphabet (see each draw_*.py), turned
into palette indices by `part()`. Limbs and tools are drawn as short thick lines so poses can be
keyed by a few numbers per frame. The finished frame gets the 1 px dark outline and the foot
shadow (ART_BIBLE 10.5). Only the drawing script uses this: the .pxl grids it writes are the
source of truth afterwards.
"""
import math

import palette as pal
from canvas import Canvas


def part(rows, materials):
    """Grid of material letters -> Canvas of palette indices ('.' = transparent)."""
    out = Canvas(len(rows[0]), len(rows))
    for y, row in enumerate(rows):
        if len(row) != out.w:
            raise ValueError(f"part row {y}: {len(row)} != {out.w}: {row!r}")
        for x, ch in enumerate(row):
            out.px[y][x] = None if ch == "." else materials[ch]
    return out


def limb(c, x0, y0, x1, y1, color, shade, width=2):
    """Thick line from (x0, y0) to (x1, y1); the lower/right edge gets the shade (light top-left)."""
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        for dx in range(width):
            c.set(x + dx, y, color if dx < width - 1 else shade)
        if width > 1:
            c.set(x, y + 1, shade) if c.get(x, y + 1) is None else None


def stick(c, x0, y0, angle, length, color, shade=None):
    """1 px line from (x0, y0) along `angle` degrees (0 = right, 90 = down); returns its end."""
    rad = math.radians(angle)
    x1 = round(x0 + math.cos(rad) * length)
    y1 = round(y0 + math.sin(rad) * length)
    c.line(x0, y0, x1, y1, color)
    if shade is not None:
        # Shade the side away from the top-left light, one pixel beside the line.
        nx, ny = (1, 0) if abs(math.sin(rad)) > abs(math.cos(rad)) else (0, 1)
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(1, steps):
            x = round(x0 + (x1 - x0) * i / steps) + nx
            y = round(y0 + (y1 - y0) * i / steps) + ny
            if c.get(x, y) is None:
                c.set(x, y, shade)
    return x1, y1


def pickaxe(c, gx, gy, angle, handle=pal.WOOD_MID, handle_dark=pal.WOOD_DARK, metal=pal.METAL,
            metal_dark=pal.SLATE, metal_light=pal.ASH_LIGHT, length=9):
    """Pickaxe held at (gx, gy) pointing along `angle`: handle, then a curved double head."""
    rad = math.radians(angle)
    # A little of the handle shows behind the hands.
    c.line(gx, gy, round(gx - math.cos(rad) * 2), round(gy - math.sin(rad) * 2), handle_dark)
    hx, hy = stick(c, gx, gy, angle, length, handle, handle_dark)
    px, py = -math.sin(rad), math.cos(rad)  # perpendicular
    for s, tip in ((1, metal_light), (-1, metal)):
        for k in range(1, 5):
            bend = 1 if k >= 3 else 0  # the picks curve back toward the handle
            x = round(hx + px * k * s - math.cos(rad) * bend)
            y = round(hy + py * k * s - math.sin(rad) * bend)
            c.set(x, y, tip if k == 4 else (metal if s > 0 else metal_dark))
    c.set(hx, hy, metal_dark)
    return hx, hy


def finish(c, shadow_rx=6, shadow_y=30):
    c.outline(pal.ASH_BLACK)
    c.shadow(16, shadow_y, shadow_rx, 1)
    return c


def new():
    return Canvas(32, 32)
