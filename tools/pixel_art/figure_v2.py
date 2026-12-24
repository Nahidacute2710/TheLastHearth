"""Phong cách v2 (2026-12-24): helpers to build 48x48 characters from HAND-DRAWN part grids.

Every body part (head, torso, each arm pose, each leg pose, scarf flutter, weapon) is a small
grid of material letters drawn by hand in the draw_*_v2.py scripts. A frame is a key pose: a list
of parts placed at fixed pixel positions (pose-to-pose, no limbs computed from angles). This
module only places parts and adds the finishing passes of ART_BIBLE "Phong cách v2":
- selective outline: each outline pixel takes the dark tone of the material it borders
  (never pure black),
- warm rim light on the edges that face the fire (Maren and people) or a cold rim (Hollow),
- the half-transparent foot shadow.
The .pxl grids these scripts write are the source of truth afterwards (edit them by hand).
"""
import palette as pal
from canvas import Canvas

SIZE = 48
# Feet stand on this row; the foot shadow sits one row below. With the sprite centred and the
# frame 16 px taller than the 32 px placeholder, ArtSwapper.foot_shift() lifts it 8 px so the
# feet land on the body origin (hitbox unchanged).
FOOT_Y = 45


def part(rows, materials):
    """Grid of material letters -> Canvas of palette indices ('.' = transparent)."""
    width = max(len(r) for r in rows)
    out = Canvas(width, len(rows))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row.ljust(width, ".")):
            out.px[y][x] = None if ch == "." else materials[ch]
    return out


def mirrored(c):
    return c.flipped()


def rot90(c, turns=1):
    """Lossless quarter turns (clockwise) of a pixel grid."""
    out = c
    for _ in range(turns % 4):
        n = Canvas(out.h, out.w)
        for y in range(out.h):
            for x in range(out.w):
                n.px[x][out.h - 1 - y] = out.px[y][x]
        out = n
    return out


def vflip(c):
    out = Canvas(c.w, c.h)
    out.px = [row[:] for row in reversed(c.px)]
    return out


def compose(layers, size=SIZE):
    """layers: (Canvas, x, y[, flip]) back to front."""
    out = Canvas(size, size)
    for layer in layers:
        if layer is None:
            continue
        c, x, y = layer[0], layer[1], layer[2]
        flip = layer[3] if len(layer) > 3 else False
        out.paste(c, x, y, flip)
    return out


def selective_outline(c, dark_of, default=pal.WARM_SHADOW):
    """Outline on transparent pixels next to the figure, in the dark tone of the touching material.
    Below/right neighbours win (the outline is heaviest away from the light)."""
    add = []
    for y in range(c.h):
        for x in range(c.w):
            if c.px[y][x] is not None:
                continue
            tone = None
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                v = c.get(x + dx, y + dy)
                if v is not None and v != pal.SHADOW:
                    tone = dark_of.get(v, default)
            if tone is not None:
                add.append((x, y, tone))
    for x, y, tone in add:
        c.px[y][x] = tone
    return c


def rim_light(c, rim_of, side=-1, top=True):
    """Pixels on the lit edge (left when side=-1, right when side=1, plus the top) take the rim
    tone of their material. Run BEFORE the outline: the edge is where the next pixel is empty."""
    hits = []
    for y in range(c.h):
        for x in range(c.w):
            v = c.px[y][x]
            if v is None or v == pal.SHADOW or v not in rim_of:
                continue
            side_empty = c.get(x + side, y) is None
            top_empty = top and c.get(x, y - 1) is None and c.get(x + side, y - 1) is None
            if side_empty or top_empty:
                hits.append((x, y, rim_of[v]))
    for x, y, tone in hits:
        c.px[y][x] = tone
    return c


def foot_shadow(c, cx=24, cy=FOOT_Y + 1, rx=8, ry=1):
    c.shadow(cx, cy, rx, ry)
    return c


def finish(c, dark_of, rim_of, rim_side=-1, shadow_rx=8, shadow_cx=24):
    rim_light(c, rim_of, rim_side)
    selective_outline(c, dark_of)
    foot_shadow(c, shadow_cx, FOOT_Y + 1, shadow_rx)
    return c
