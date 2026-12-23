#!/usr/bin/env python3
"""Bootstraps the trial-slice effects (Lô Art Thử Nghiệm):

- vfx_fire_small_0..3 (16x16): the flame of the coal furnace and the Fire Altar, 4 frames;
- vfx_attack_glint_0..3 (16x16, ASSET-130): the white four-point glint before a real boss hit;
- vfx_ash_flake (8x8): one ash flake, the particle texture of the "crumbles to ash" burst.

Writes source_art/pixel/effects/*.pxl (kind image); edit those by hand afterwards and run
build_art.py (--force here overwrites hand edits).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "source_art", "pixel", "effects")


def flame(frame):
    """Tongues of fire: red base, orange body, yellow then pale core; the tips sway each frame."""
    c = Canvas(16, 16)
    sway = [0, 1, 0, -1][frame]
    height = [10, 11, 9, 11][frame]
    base = 15
    for y in range(base, base - height, -1):
        t = (base - y) / height  # 0 at the base, 1 at the tip
        wave = math.sin(y * 1.3 + frame * 1.7)
        half = (4.8 * (1.0 - t) ** 0.7 + 0.5) * (1.0 + 0.22 * wave)
        cx = 7.5 + sway * t * 1.5 + 0.8 * wave * t
        for x in range(16):
            d = abs(x + 0.5 - cx)
            if d > half:
                continue
            k = d / max(half, 0.5)
            if k > 0.7:
                v = P.EMBER_RED
            elif k > 0.45 or t > 0.75:
                v = P.FIRE_ORANGE
            elif t > 0.45 or k > 0.25:
                v = P.FIRE_YELLOW
            else:
                v = P.FIRE_CORE
            c.set(x, y, v)
    # A side tongue licking up on alternate frames.
    tx = 4 if frame % 2 else 11
    for i in range(3):
        c.set(tx + (i if frame % 2 == 0 else -i) // 2, base - 5 - i, P.FIRE_ORANGE if i < 2 else P.EMBER_RED)
    # A spark breaking off the top.
    sx, sy = [(10, 3), (5, 2), (9, 4), (6, 3)][frame]
    c.set(sx, sy, P.FIRE_YELLOW)
    return c


def glint(frame):
    """Four-point star with a soft halo; frame 0 biggest, then it tightens toward the hit."""
    c = Canvas(16, 16)
    arm = [7, 6, 6, 5][frame]
    halo = [3.6, 3.2, 3.0, 2.6][frame]
    c.ellipse(8, 8, halo, halo, P.FIRE_CORE)
    for i in range(-arm, arm + 1):
        w = abs(i) < arm - 2
        for x, y in ((7 + i, 7), (7 + i, 8), (7, 7 + i), (8, 7 + i)) if w else ((7 + i, 7), (7, 7 + i)):
            if 0 <= x < 16 and 0 <= y < 16:
                c.set(x, y, P.INTERACT)
    for d in (2, 3) if frame < 2 else (2,):
        for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            c.set(7 + sx * d + (1 if sx > 0 else 0) - (1 if sx > 0 else 0), 7 + sy * d, P.ASH_WHITE)
    c.rect(7, 7, 2, 2, P.INTERACT)
    return c


def ash_flake():
    c = Canvas(8, 8)
    for x, y, v in [(3, 3, P.ASH_WHITE), (4, 3, P.ASH_LIGHT), (3, 4, P.ASH_LIGHT), (4, 4, P.ASH_WHITE), (5, 4, P.ASH_LIGHT)]:
        c.set(x, y, v)
    return c


def main():
    force = "--force" in sys.argv
    files = []
    fire = PxlFile("vfx_fire_small (furnace, Fire Altar)", "image", "the-last-hearth/assets/effects/vfx_fire_small_{name}.png", (16, 16))
    for i in range(4):
        fire.add(str(i), flame(i))
    files.append(("vfx_fire_small.pxl", fire))
    gl = PxlFile("ASSET-130 vfx_attack_glint", "image", "the-last-hearth/assets/effects/vfx_attack_glint_{name}.png", (16, 16))
    for i in range(4):
        gl.add(str(i), glint(i))
    files.append(("vfx_attack_glint.pxl", gl))
    ash = PxlFile("vfx_ash_flake (ash burst particle)", "image", "the-last-hearth/assets/effects/vfx_ash_flake.png", (8, 8))
    ash.add("flake", ash_flake())
    files.append(("vfx_ash_flake.pxl", ash))
    for file, pxl in files:
        path = os.path.join(SRC, file)
        if os.path.exists(path) and not force:
            print(f"{path} exists (hand edits?); use --force to overwrite")
            continue
        pxl.save(path, f"{pxl.asset} (Lô Art Thử Nghiệm). Grid characters: tools/pixel_art/palette.py.")
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
