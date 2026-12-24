#!/usr/bin/env python3
"""C6.2: tiles and props of the Vael Ruins.

Identity against the Mine (brown-grey rock, timber) and the Forest (ash earth, trunks): big cut
stone, pale and broken, with cold shadows; the only colour is dull gold inlay and wine cloth, and the
only light is a few rekindled flames. One atlas per floor, same layout as tls_mine
(scenes/main/art_tiles.gd):
- tls_ruins (floor 1, the Procession Road): pale flagstones drifted with ash.
- tls_ruins_f2 (floor 2, the Hearthkeepers' Hall): blue-grey polished slabs in a checker, warm trim.
- tls_ruins_f3 (floor 3, the Unquenched Temple): black stone fired like glass, cold cracks.
Writes source_art/pixel/tilesets/tls_ruins*.pxl and source_art/pixel/props/env_ruins_*.pxl
(--force overwrites hand edits).
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel")
FORCE = "--force" in sys.argv

# base, light edge, dark joint, grit / wall top, top edge, face, face light, face dark, trim
SCHEMES = {
    "tls_ruins": dict(a=P.STONE_LIGHT, b=P.ASH, light=P.METAL, joint=P.HOLLOW_LIGHT, grit=P.ASH_WHITE,
                      top=P.STONE_COLD, edge=P.ASH_LIGHT, face=P.STONE_LIGHT, face_l=P.ASH_WHITE, face_d=P.SLATE, trim=P.WOOD_LIGHT, glow=None),
    "tls_ruins_f2": dict(a=P.HOLLOW_MID, b=P.CLOTH_BLUE, light=P.HOLLOW_LIGHT, joint=P.NIGHT, grit=P.ASH,
                         top=P.SHADOW_PURPLE, edge=P.STONE_LIGHT, face=P.HOLLOW_LIGHT, face_l=P.METAL, face_d=P.HOLLOW_MID, trim=P.WINE, glow=None),
    "tls_ruins_f3": dict(a=P.NIGHT, b=P.SHADOW_PURPLE, light=P.STONE_COLD, joint=P.ASH_BLACK, grit=P.SLATE,
                         top=P.ASH_BLACK, edge=P.SLATE, face=P.STONE_COLD, face_l=P.HOLLOW_LIGHT, face_d=P.SHADOW_PURPLE, trim=P.EMBER_RED, glow=P.HOLLOW_GLOW_DEEP),
}


def slab_floor(s, seed, checker):
    """Cut slabs: one 16 px slab, or two halves, joints dark, the top-left edges catching light."""
    rng = random.Random(seed)
    c = Canvas(16, 16, s["b"] if checker and seed % 2 else s["a"])
    c.rect(0, 0, 16, 1, s["light"])
    c.rect(0, 0, 1, 16, s["light"])
    c.rect(0, 15, 16, 1, s["joint"])
    c.rect(15, 0, 1, 16, s["joint"])
    if not checker and seed % 3 == 1:
        c.rect(0, 7, 15, 1, s["joint"])
        c.rect(1, 8, 14, 1, s["light"])
    if not checker and seed % 3 == 2:
        c.rect(7, 0, 1, 15, s["joint"])
        c.rect(8, 1, 1, 14, s["light"])
    for _ in range(4):
        c.set(rng.randrange(2, 14), rng.randrange(2, 14), s["b"] if c.get(3, 3) == s["a"] else s["a"])
    if rng.random() < 0.6:                                  # a chipped corner
        x, y = rng.choice(((1, 1), (12, 1), (1, 12), (12, 12)))
        c.rect(x, y, 2, 2, s["joint"])
    return c


def crack(c, s, seed):
    rng = random.Random(seed)
    x, y = rng.randint(1, 4), 1
    while y < 15 and x < 15:
        c.set(x, y, s["glow"] if s["glow"] is not None and rng.random() < 0.6 else s["joint"])
        if rng.random() < 0.55:
            x += 1
        else:
            y += 1
    return c


def ash_drift(c, s, seed):
    rng = random.Random(seed)
    for y in range(4, 13):
        for x in range(2, 15):
            d = ((x - 8) / 6.0) ** 2 + ((y - 9) / 3.6) ** 2
            if d < 0.45 or (d < 1.0 and (x + y) % 2 == 0):
                c.set(x, y, s["grit"])
    for _ in range(3):
        c.set(rng.randint(5, 11), rng.randint(7, 10), P.ASH_WHITE)
    return c


def chips(c, s):
    for (x, y, w) in [(3, 6, 4), (9, 10, 3), (6, 11, 2), (11, 4, 2)]:
        c.rect(x, y, w, 2, s["face"])
        c.rect(x, y, w, 1, s["face_l"])
        c.rect(x, y + 2, w, 1, s["joint"])
    return c


def shadow_top(c):
    c.rect(0, 0, 16, 2, P.ASH_BLACK)
    for x in range(16):
        if x % 2 == 0:
            c.set(x, 2, P.ASH_BLACK)
    return c


def wall_top(s, mask, seed):
    c = Canvas(16, 16, s["top"])
    rng = random.Random(seed)
    for _ in range(3):
        c.set(rng.randrange(16), rng.randrange(16), s["face_d"])
    c.rect(0, 15, 16, 1, s["face_d"])
    if mask & 1:
        c.rect(0, 0, 16, 2, s["edge"])
        c.rect(rng.randrange(12), 0, 3, 1, s["face_d"])      # broken coping
    if mask & 2:
        c.rect(14, 0, 2, 16, s["face_d"])
        c.rect(14, 0, 1, 16, s["edge"])
    if mask & 4:
        c.rect(0, 0, 2, 16, s["edge"])
    return c


def wall_face(s, ends, seed, pilaster):
    """Two courses of cut blocks under a moulding, a trim line of inlay, dark foot."""
    rng = random.Random(seed)
    c = Canvas(16, 16, s["face"])
    c.rect(0, 0, 16, 1, s["face_l"])
    c.rect(0, 1, 16, 1, s["edge"])
    c.rect(0, 2, 16, 1, s["face_d"])
    c.rect(0, 3, 16, 1, s["trim"])
    if rng.random() < 0.6:                                  # the inlay is gone in places
        c.rect(rng.randrange(11), 3, 4, 1, s["face_d"])
    c.rect(0, 9, 16, 1, s["face_d"])
    c.rect((seed * 5) % 13 + 1, 4, 1, 5, s["face_d"])
    c.rect((seed * 5 + 8) % 13 + 1, 10, 1, 4, s["face_d"])
    c.rect(0, 4, 16, 1, s["face_l"])
    c.rect(0, 14, 16, 2, s["face_d"])
    c.rect(0, 15, 16, 1, P.ASH_BLACK)
    if s["glow"] is not None:
        crack(c, dict(s, joint=s["face_d"]), seed)
    if pilaster:                                            # a fluted half-column in the wall
        c.rect(3, 0, 10, 16, s["face"])
        c.rect(3, 0, 10, 2, s["face_l"])
        c.rect(2, 2, 12, 1, s["face_d"])
        for x in (4, 7, 10):
            c.rect(x, 3, 1, 11, s["face_l"])
            c.rect(x + 1, 3, 1, 11, s["face_d"])
        c.rect(2, 13, 12, 2, s["face_l"])
        c.rect(2, 15, 12, 1, s["face_d"])
        if seed % 2:
            c.poly([(3, 5), (6, 7), (3, 9)], P.ASH_BLACK)
    if ends & 1:
        c.rect(14, 0, 2, 16, s["face_d"])
    if ends & 2:
        c.rect(0, 0, 1, 16, s["face_l"])
    return c


def tileset(name, s):
    checker = name == "tls_ruins_f2"
    pxl = PxlFile(f"ASSET-065 {name}", "atlas", f"the-last-hearth/assets/tilesets/{name}.png", (16, 16), 8)
    f = lambda seed: slab_floor(s, seed, checker)  # noqa: E731
    for i in range(4):
        pxl.add(f"floor_{i}", f(i))
    pxl.add("ash_drift", ash_drift(f(4), s, 5))
    pxl.add("chips", chips(f(6), s))
    pxl.add("crack", crack(f(8), s, 3))
    pxl.add("crack_2", crack(f(10), s, 9))
    for i in range(2):
        pxl.add(f"floor_shadow_{i}", shadow_top(f(12 + i)))
    for i in range(6):                                      # unused by ArtTiles; kept for hand use
        pxl.add(f"spare_{i}", f(20 + i))
    for m in range(8):
        pxl.add(f"wall_top_{m}", wall_top(s, m, 40 + m))
    for m in range(4):
        pxl.add(f"wall_face_{m}", wall_face(s, m, 60 + m, False))
    for m in range(4):
        pxl.add(f"wall_face_pilaster_{m}", wall_face(s, m, 70 + m, True))
    return pxl


# ------------------------------------------------------------------------------------- props
W, L, M, D, K = P.ASH_WHITE, P.METAL, P.STONE_LIGHT, P.SLATE, P.ASH_BLACK
GOLD, GOLD_D = P.WOOD_LIGHT, P.WOOD_MID


def done(c, cx=None, y=None, rx=0):
    c.outline(P.NIGHT)
    if rx:
        c.shadow(cx, y, rx, 1)
    return c


def flame(c, x, y, h):
    c.ellipse(x, y - h * 0.45, h * 0.38, h * 0.5, P.EMBER_RED)
    c.ellipse(x, y - h * 0.4, h * 0.3, h * 0.42, P.FIRE_ORANGE)
    c.ellipse(x, y - h * 0.32, h * 0.2, h * 0.3, P.FIRE_YELLOW)
    c.ellipse(x, y - h * 0.25, h * 0.1, h * 0.16, P.FIRE_CORE)
    c.set(int(x), int(y - h), P.FIRE_ORANGE)


def lamp(lit):
    c = Canvas(32, 64)
    c.rect(9, 56, 14, 4, M)
    c.rect(9, 56, 14, 1, W)
    c.rect(11, 52, 10, 4, L)
    c.rect(14, 22, 4, 30, D)                             # shaft with rings
    c.rect(14, 22, 1, 30, M)
    for y in (28, 40, 50):
        c.rect(13, y, 6, 2, GOLD_D)
        c.rect(13, y, 6, 1, GOLD)
    c.poly([(8, 16), (24, 16), (20, 22), (12, 22)], GOLD_D)  # bowl
    c.rect(8, 15, 17, 2, GOLD)
    for x in (9, 23):
        c.rect(x, 7, 1, 8, D)
    c.poly([(16, 1), (25, 7), (7, 7)], D)
    c.line(16, 1, 7, 7, M)
    if lit:
        flame(c, 16, 15, 9)
    else:
        c.rect(13, 14, 7, 1, P.ASH)
    c.rect(19, 24, 4, 12, P.WINE)                       # a strip of the procession's cloth
    c.set(19, 35, None)
    c.set(21, 35, None)
    return done(c, 16, 61, 9)


def book():
    c = Canvas(32, 32)
    c.rect(12, 18, 8, 11, M)
    c.rect(12, 18, 2, 11, L)
    c.rect(9, 28, 14, 2, D)
    c.poly([(6, 12), (26, 12), (28, 19), (4, 19)], P.WOOD_DARK)
    c.poly([(7, 12), (15, 13), (15, 18), (5, 18)], W)
    c.poly([(17, 13), (25, 12), (27, 18), (17, 18)], P.ASH_LIGHT)
    for y in (14, 16):
        c.rect(8, y, 6, 1, D)
        c.rect(18, y, 6, 1, D)
    return done(c, 16, 30, 8)


def board():
    c = Canvas(32, 32)
    for x in (7, 23):
        c.rect(x, 8, 2, 22, P.WOOD_DARK)
    c.rect(4, 6, 24, 15, P.WOOD_MID)
    c.rect(4, 6, 24, 1, GOLD)
    c.rect(4, 13, 24, 1, P.WOOD_DARK)
    c.rect(7, 8, 8, 9, P.ASH_LIGHT)
    c.rect(17, 9, 8, 10, W)
    for y in (10, 12, 14):
        c.rect(8, y, 5, 1, D)
        c.rect(18, y + 1, 5, 1, D)
    return done(c, 16, 30, 10)


def carving():
    c = Canvas(32, 32)
    c.poly([(5, 8), (16, 3), (27, 8), (27, 29), (5, 29)], M)
    c.poly([(5, 8), (16, 3), (27, 8)], W)
    c.rect(5, 9, 2, 20, L)
    c.rect(24, 9, 3, 20, D)
    c.ellipse(16, 16, 5, 6, D)                            # a keeper kneeling before a flame
    c.ellipse(16, 17, 3, 4, L)
    c.set(16, 12, GOLD)
    c.rect(15, 13, 3, 2, GOLD)
    for x in range(9, 24, 3):
        c.rect(x, 25, 2, 1, D)
    return done(c, 16, 30, 11)


def root_coal():
    c = Canvas(32, 32)
    c.ellipse(16, 22, 12, 7, K)
    c.poly([(5, 22), (9, 10), (15, 6), (20, 11), (27, 21), (22, 28), (9, 28)], P.SHADOW_PURPLE)
    c.poly([(9, 11), (15, 6), (16, 15), (10, 18)], P.NIGHT)
    for pts in ([(15, 7), (14, 14), (18, 19), (16, 26)], [(14, 14), (8, 19)], [(18, 19), (24, 22)]):
        for a, b in zip(pts, pts[1:]):
            c.line(*a, *b, P.EMBER_RED)
    c.line(15, 13, 18, 18, P.FIRE_ORANGE)
    c.set(17, 17, P.FIRE_YELLOW)
    return done(c, 16, 30, 12)


def warm_wall():
    c = Canvas(32, 32)
    for r in range(4):
        for k in range(3):
            x = k * 12 - (6 if r % 2 else 0)
            c.rect(x, 2 + r * 7, 11, 6, P.BRICK)
            c.rect(x, 2 + r * 7, 11, 1, P.WOOD_LIGHT)
    for a, b in (((17, 2), (14, 9)), ((14, 9), (19, 16)), ((19, 16), (15, 23)), ((15, 23), (18, 29)), ((19, 16), (25, 19))):
        c.line(*a, *b, P.FIRE_ORANGE)
        c.line(a[0] + 1, a[1], b[0] + 1, b[1], P.EMBER_RED)
    c.set(18, 15, P.FIRE_CORE)
    c.set(15, 22, P.FIRE_YELLOW)
    return c


def bearer(d):
    """The torch-bearer statues of the first puzzle: one arm out with a stone torch."""
    c = Canvas(32, 48)
    c.rect(8, 40, 16, 5, M)
    c.rect(8, 40, 16, 1, W)
    c.poly([(12, 18), (20, 18), (22, 40), (10, 40)], L)
    for x in (12, 15, 18):
        c.line(x, 22, x - 1, 39, M)
    c.rect(19, 20, 2, 20, M)
    c.ellipse(16, 13, 4, 5, L)
    c.poly([(11, 14), (16, 6), (21, 14), (20, 18), (12, 18)], L)
    if d == "front":
        c.ellipse(16, 14, 2.5, 3, D)
        c.line(12, 20, 13, 28, W)
        c.line(20, 20, 18, 28, M)
        c.rect(15, 22, 3, 9, GOLD_D)
        c.rect(14, 19, 5, 3, D)
    elif d == "side":
        c.ellipse(19, 14, 2, 3, D)
        c.line(17, 21, 25, 19, W)
        c.line(17, 22, 25, 20, M)
        c.rect(25, 13, 2, 11, GOLD_D)
        c.rect(24, 10, 4, 3, D)
    else:
        c.line(16, 8, 16, 17, M)
    return done(c, 16, 45, 9)


def furnace(lit):
    c = Canvas(48, 40)
    c.rect(9, 14, 30, 22, M)
    c.rect(9, 14, 30, 2, W)
    c.rect(9, 14, 3, 22, L)
    c.rect(35, 16, 4, 20, D)
    c.rect(7, 34, 34, 3, D)
    c.poly([(11, 14), (15, 8), (33, 8), (37, 14)], L)
    c.rect(15, 8, 18, 1, W)
    c.rect(17, 19, 14, 14, K)
    c.ellipse(24, 20, 7, 5, K)
    c.line(16, 20, 18, 15, GOLD)
    c.line(32, 20, 30, 15, GOLD)
    c.rect(18, 14, 12, 1, GOLD)
    if lit:
        flame(c, 24, 33, 14)
        c.rect(18, 32, 13, 1, P.EMBER_RED)
    else:
        c.rect(18, 31, 12, 2, P.ASH)
        c.rect(20, 30, 7, 1, P.ASH_LIGHT)
    return done(c, 24, 37, 17)


def stele():
    c = Canvas(272, 56)
    c.rect(2, 8, 268, 44, M)
    c.rect(2, 8, 268, 2, W)
    c.rect(2, 8, 2, 44, L)
    c.rect(266, 10, 4, 42, D)
    c.rect(0, 50, 272, 4, D)
    c.rect(0, 50, 272, 1, L)
    for k in range(1, 6):
        x = 16 + k * 40
        c.rect(x - 1, 14, 1, 32, D)
        c.rect(x, 14, 1, 32, W)
    c.rect(18, 26, 236, 14, P.STONE_COLD)                 # the band the names are cut in
    c.rect(18, 26, 236, 1, K)
    rng = random.Random(8)
    for _ in range(40):
        c.set(rng.randrange(4, 266), rng.randrange(11, 24), D)
    c.poly([(230, 8), (246, 8), (240, 14)], None)
    return done(c)


def eye(open_):
    c = Canvas(32, 48)
    c.rect(10, 12, 14, 30, M)
    c.rect(10, 12, 2, 30, L)
    c.rect(21, 12, 3, 30, D)
    c.rect(8, 40, 18, 4, D)
    c.poly([(8, 12), (17, 5), (26, 12)], L)
    c.ellipse(16, 25, 8, 5, D)
    c.ellipse(16, 25, 7, 4, W if open_ else M)
    if open_:
        c.ellipse(16, 25, 3, 3.5, P.FIRE_ORANGE)
        c.rect(16, 23, 1, 5, P.FIRE_CORE)
    else:
        c.rect(9, 25, 15, 1, D)
        for x in range(10, 24, 3):
            c.set(x, 27, D)
    return done(c, 17, 44, 9)


def pillar():
    c = Canvas(32, 48)
    c.rect(7, 40, 18, 5, D)
    c.rect(7, 40, 18, 1, L)
    c.rect(9, 10, 14, 30, M)
    c.rect(9, 10, 2, 30, W)
    c.rect(20, 10, 3, 30, D)
    c.rect(7, 6, 18, 4, L)
    c.rect(7, 6, 18, 1, W)
    c.ellipse(15.5, 21, 6, 6, P.STONE_COLD)               # the medallion the symbol glows in
    c.line(12, 32, 15, 38, D)
    return done(c, 16, 45, 9)


def cradle():
    c = Canvas(32, 24)
    c.poly([(5, 8), (27, 8), (23, 18), (9, 18)], M)
    c.rect(5, 7, 22, 2, W)
    c.poly([(7, 9), (25, 9), (23, 12), (9, 12)], K)
    c.ellipse(16, 20, 10, 2, D)
    c.rect(9, 13, 14, 1, GOLD_D)
    return done(c, 16, 22, 9)


def banner(torn):
    """Vael's banner: wine cloth, a gold flame over a door; hangs on wall faces."""
    c = Canvas(16, 32)
    c.rect(1, 1, 14, 2, GOLD_D)
    c.rect(1, 1, 14, 1, GOLD)
    c.rect(3, 3, 10, 24 if not torn else 18, P.WINE)
    c.rect(3, 3, 1, 24 if not torn else 18, P.EMBER_RED)
    c.rect(10, 3, 3, 24 if not torn else 18, P.WARM_SHADOW)
    c.rect(7, 8, 2, 5, GOLD)
    c.rect(6, 11, 4, 3, GOLD)
    c.rect(5, 15, 6, 1, GOLD_D)
    end = 26 if not torn else 20
    for x in range(3, 13):
        if (x * 5) % 4 == 0:
            c.rect(x, end - 2 - x % 3, 1, 8, None)
    if torn:
        c.poly([(9, 10), (13, 12), (13, 22), (8, 20)], None)
    return done(c)


def drum(kind):
    """Pieces of fallen column, flat on the ash (drawn on the floor; nothing to bump into)."""
    c = Canvas(48, 24)
    if kind == 0:
        c.rect(4, 6, 34, 12, M)
        c.rect(4, 6, 34, 2, W)
        c.rect(4, 10, 34, 1, D)
        c.rect(4, 14, 34, 1, D)
        c.rect(4, 17, 34, 2, D)
        c.ellipse(39, 12, 4, 6, L)
        c.ellipse(39, 12, 2, 3, D)
        c.poly([(3, 5), (8, 9), (4, 14), (7, 19), (3, 19)], None)
    else:
        for x, y, w in ((4, 12, 12), (20, 8, 9), (31, 14, 12)):
            c.rect(x, y, w, 7, M)
            c.rect(x, y, w, 2, W)
            c.rect(x, y + 5, w, 2, D)
    return done(c)


def brazier():
    """A ritual fire bowl, long out."""
    c = Canvas(16, 24)
    c.line(4, 12, 3, 21, D)
    c.line(11, 12, 12, 21, D)
    c.line(8, 13, 8, 20, M)
    c.poly([(1, 7), (14, 7), (11, 13), (4, 13)], GOLD_D)
    c.rect(1, 6, 14, 2, GOLD)
    c.rect(3, 5, 10, 1, P.ASH)
    c.rect(5, 4, 5, 1, P.ASH_LIGHT)
    return done(c, 8, 22, 6)


def exit_arch():
    c = Canvas(32, 32)
    c.rect(3, 6, 26, 25, M)
    c.poly([(3, 6), (16, 1), (29, 6)], L)
    c.rect(3, 6, 26, 1, W)
    c.rect(3, 7, 3, 24, L)
    c.rect(26, 7, 3, 24, D)
    c.rect(9, 14, 14, 17, K)
    c.ellipse(15.5, 14, 7, 5, K)
    c.rect(11, 12, 10, 8, P.NIGHT)
    c.set(16, 5, GOLD)
    c.rect(8, 9, 1, 22, GOLD_D)
    c.rect(23, 9, 1, 22, GOLD_D)
    return done(c)


def gate_seal():
    """A door of the Hearthkeepers in a doorway (32x64, plan view): pale stone, a flame in a circle."""
    c = Canvas(32, 64)
    for y in (0, 58):
        c.rect(4, y, 24, 6, D)
        c.rect(4, y, 24, 1, L)
    c.rect(10, 6, 12, 52, M)
    c.rect(10, 6, 1, 52, W)
    c.rect(21, 6, 1, 52, D)
    for y in (16, 47):
        c.rect(10, y, 12, 1, D)
    c.rect(10, 31, 12, 1, K)                 # where the two leaves meet
    c.ellipse(15.5, 31.5, 10, 10, GOLD_D)
    c.ellipse(15.5, 31.5, 9, 9, GOLD)
    c.ellipse(15.5, 31.5, 7, 7, K)
    c.poly([(16, 25), (20, 32), (18, 37), (13, 37), (11, 32)], P.EMBER_RED)
    c.poly([(16, 28), (18, 33), (17, 36), (14, 36), (13, 33)], P.FIRE_ORANGE)
    c.rect(15, 33, 2, 3, P.FIRE_YELLOW)
    c.outline(K)
    return c


PROPS = {
    "gate_seal": gate_seal,
    "lamp_lit": lambda: lamp(True), "lamp_dark": lambda: lamp(False), "book": book, "board": board,
    "carving": carving, "root_coal": root_coal, "warm_wall": warm_wall,
    "statue_side": lambda: bearer("side"), "statue_front": lambda: bearer("front"), "statue_back": lambda: bearer("back"),
    "furnace_lit": lambda: furnace(True), "furnace_dark": lambda: furnace(False), "stele": stele,
    "eye_open": lambda: eye(True), "eye_shut": lambda: eye(False), "pillar": pillar, "cradle": cradle,
    "banner": lambda: banner(False), "banner_torn": lambda: banner(True),
    "column_fallen": lambda: drum(0), "column_drums": lambda: drum(1), "brazier": brazier, "exit": exit_arch,
}

TRES = '''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/tilesets/{n}.png" id="1_tiles"]

[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_{n}"]
texture = ExtResource("1_tiles")
texture_region_size = Vector2i(16, 16)
{cells}
[resource]
sources/0 = SubResource("TileSetAtlasSource_{n}")
'''


def main():
    for name, scheme in SCHEMES.items():
        out = os.path.join(SRC, "tilesets", name + ".pxl")
        if FORCE or not os.path.exists(out):
            tileset(name, scheme).save(out, f"C6.2 {name}: Vael Ruins tiles (draw_ruins_scene.py).")
            print(out)
        tres = os.path.join(ROOT, "the-last-hearth", "resources", "tilesets", name + ".tres")
        if not os.path.exists(tres):
            cells = "".join(f"{x}:{y}/0 = 0\n" for y in range(4) for x in range(8))
            open(tres, "w", newline="\n").write(TRES.format(n=name, cells=cells))
    for name, make in PROPS.items():
        out = os.path.join(SRC, "props", f"env_ruins_{name}.pxl")
        if os.path.exists(out) and not FORCE:
            continue
        c = make()
        pxl = PxlFile(f"ASSET-066 env_ruins_{name}", "image", f"the-last-hearth/assets/environments/ruins/env_ruins_{name}.png", (c.w, c.h))
        pxl.add(name, c)
        pxl.save(out, f"C6.2 {name}: Vael Ruins prop (draw_ruins_scene.py).")
        print(out)


if __name__ == "__main__":
    main()
