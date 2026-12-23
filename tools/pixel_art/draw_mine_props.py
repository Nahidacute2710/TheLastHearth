#!/usr/bin/env python3
"""Bootstraps the .pxl grids of the Mine props (Lô Art Thử Nghiệm, nhóm 2):
ASSET-125 env_chest, ASSET-126 env_mine_gate, ASSET-127 env_puzzle_lamp, ASSET-128 env_mine_cart,
ASSET-129 env_mine_stairs, ASSET-131 env_foreman_furnace, ASSET-115 env_fire_altar,
ASSET-042 env_coal_vein. Overwrites hand edits only with --force.
Warm colours only where ART_BIBLE 10.1 allows them in the mine: fire, embers, rewards (chests,
key locks). Old timber stays grey-green like the tileset.
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "props")
K = P.ASH_BLACK
TIMBER, TIMBER_LIGHT, TIMBER_DARK = P.CLOTH_MOSS, P.ASH, P.SHADOW_PURPLE


# --- chest (16x16, bottom row 15 = shadow) ----------------------------------------------------
def chest(opened, locked):
    c = Canvas(16, 16)
    # body front
    c.rect(1, 8, 14, 6, P.WOOD_MID)
    c.rect(1, 13, 14, 1, P.WOOD_DARK)
    for x in (5, 10):
        c.rect(x, 8, 1, 6, P.WOOD_DARK)
    if opened:
        c.rect(1, 5, 14, 3, P.WARM_SHADOW)     # dark inside
        c.rect(2, 6, 12, 2, P.WOOD_DARK)
        c.rect(1, 1, 14, 4, P.WOOD_MID)       # lid standing open behind
        c.rect(1, 1, 14, 1, P.WOOD_LIGHT)
        c.rect(2, 3, 12, 1, P.WOOD_DARK)
        c.set(7, 6, P.GOLD)                    # a glint of what was inside
    else:
        c.rect(1, 3, 14, 3, P.WOOD_LIGHT)      # lid top face (lit)
        c.rect(1, 3, 14, 1, P.FIRE_CORE if False else P.WOOD_LIGHT)
        c.rect(2, 3, 12, 1, P.INTERACT if False else P.WOOD_LIGHT)
        c.rect(1, 6, 14, 2, P.WOOD_MID)        # lid front
        c.rect(1, 7, 14, 1, P.WOOD_DARK)
        for x in range(2, 14, 3):
            c.set(x, 4, P.WOOD_MID)
    # iron bands
    for x in (3, 12):
        top = 1 if opened else 3
        c.rect(x, top, 1, 14 - top, P.SLATE)
        c.set(x, top, P.STONE_LIGHT)
    # lock
    if locked:
        c.rect(6, 7 if not opened else 8, 4, 4, P.GOLD)
        c.rect(6, 10 if not opened else 11, 4, 1, P.FIRE_YELLOW)
        c.set(9, 7 if not opened else 8, P.FIRE_YELLOW)
        c.set(7, 8 if not opened else 9, K)
        c.set(7, 9 if not opened else 10, K)
    elif not opened:
        c.rect(7, 7, 2, 2, P.METAL)
        c.set(8, 8, P.SLATE)
    c.outline(K)
    c.shadow(8, 15, 6, 0)
    return c


# --- coal vein (32x32) -------------------------------------------------------------------------
def coal_vein():
    rng = random.Random(42)
    c = Canvas(32, 32)
    pts = [(5, 26), (3, 18), (8, 10), (15, 6), (23, 8), (28, 15), (29, 23), (25, 28), (12, 29)]
    c.poly(pts, P.SLATE)
    # top-left light, bottom-right shade
    for y in range(32):
        for x in range(32):
            if c.get(x, y) == P.SLATE:
                if x + y < 24:
                    c.set(x, y, P.STONE_LIGHT if (x + y) % 5 else P.SLATE)
                elif x + y > 44:
                    c.set(x, y, P.STONE_COLD)
    # coal seams
    for (x0, y0, x1, y1) in [(7, 20, 20, 12), (11, 25, 26, 17), (16, 9, 24, 14)]:
        c.line(x0, y0, x1, y1, K)
        c.line(x0, y0 + 1, x1, y1 + 1, K)
        c.line(x0, y0 + 2, x1, y1 + 2, P.NIGHT)
    for _ in range(16):
        x, y = rng.randint(8, 25), rng.randint(10, 25)
        if c.get(x, y) in (K, P.NIGHT):
            c.set(x, y, P.FIRE_ORANGE if rng.random() < 0.6 else P.FIRE_YELLOW)
    c.set(14, 15, P.FIRE_CORE)
    c.outline(K)
    c.shadow(16, 30, 11, 1)
    return c


# --- mine cart (32x16) -------------------------------------------------------------------------
def mine_cart():
    c = Canvas(32, 16)
    c.poly([(3, 2), (29, 2), (26, 12), (6, 12)], P.SLATE)
    c.rect(3, 2, 27, 2, P.METAL)              # rim
    c.rect(4, 4, 24, 2, P.NIGHT)              # inside
    for (x, y) in [(8, 4), (12, 3), (16, 4), (20, 3), (24, 4)]:
        c.rect(x, y, 3, 2, K)
        c.set(x, y, P.STONE_COLD)
    for x in (9, 16, 23):                      # ribs
        c.rect(x, 6, 1, 6, P.STONE_COLD)
    c.rect(6, 11, 21, 1, P.STONE_COLD)
    for x in (8, 22):                          # wheels
        c.rect(x, 11, 4, 4, K)
        c.rect(x + 1, 12, 2, 2, P.METAL)
    c.outline(K)
    return c


# --- shift lamp on a post (16x32) --------------------------------------------------------------
LAMP_GLASS = {
    "off": (P.NIGHT, P.STONE_COLD, None),
    "on_0": (P.FIRE_YELLOW, P.FIRE_CORE, P.FIRE_CORE),      # Ca Sáng
    "on_1": (P.FIRE_ORANGE, P.FIRE_YELLOW, P.FIRE_YELLOW),  # Ca Trưa
    "on_2": (P.HUSH_MAGIC, P.HUSH_BRIGHT, P.HUSH_BRIGHT),   # Ca Tối
    "on_3": (P.SHADOW_PURPLE, P.CLOTH_BLUE, P.HUSH_MAGIC),  # Ca Khuya (dim)
}


def lamp(state):
    glass, core, spark = LAMP_GLASS[state]
    c = Canvas(16, 32)
    c.rect(7, 14, 2, 16, TIMBER)              # post
    c.rect(7, 14, 1, 16, TIMBER_LIGHT)
    c.rect(5, 29, 6, 2, TIMBER)               # foot
    c.rect(5, 29, 6, 1, TIMBER_LIGHT)
    c.rect(4, 3, 8, 1, P.SLATE)               # hood
    c.rect(5, 2, 6, 1, P.STONE_LIGHT)
    c.rect(4, 4, 8, 8, glass)                 # glass
    c.rect(6, 6, 4, 4, core)
    for x in (4, 7, 11):                       # cage bars
        c.rect(x, 4, 1, 8, P.SLATE)
    c.rect(4, 12, 8, 2, P.STONE_COLD)         # base
    c.set(5, 5, P.ASH_LIGHT if state == "off" else P.INTERACT)
    if spark is not None:
        c.set(8, 7, spark)
    c.outline(K)
    c.shadow(8, 31, 3, 0)
    return c


# --- gate in a doorway (32x64, plan view; +x points from room a to room b) --------------------
def gate_frame(c):
    for y in (0, 58):
        c.rect(4, y, 24, 6, TIMBER)
        c.rect(4, y, 24, 1, TIMBER_LIGHT)
        c.rect(4, y + 5, 24, 1, TIMBER_DARK)
        c.set(8, y + 2, K)
        c.set(23, y + 2, K)


def gate(kind):
    c = Canvas(32, 64)
    gate_frame(c)
    if kind == "door":
        c.rect(11, 6, 10, 52, TIMBER)
        for y in range(10, 58, 8):
            c.rect(11, y, 10, 1, TIMBER_DARK)
        c.rect(11, 6, 1, 52, TIMBER_LIGHT)
        c.rect(2, 28, 9, 8, P.SLATE)          # bolt on room a's side
        c.rect(2, 28, 9, 1, P.STONE_LIGHT)
        c.rect(4, 30, 7, 4, P.METAL)
    elif kind in ("copper", "iron"):
        for y in range(7, 57, 7):
            c.rect(14, y, 4, 5, P.SLATE)
            c.rect(14, y, 4, 1, P.STONE_LIGHT)
            c.rect(17, y + 1, 1, 4, P.STONE_COLD)
        lock = (P.FIRE_ORANGE, P.FIRE_YELLOW, P.EMBER_RED) if kind == "copper" else (P.STONE_LIGHT, P.METAL, P.SLATE)
        c.rect(9, 25, 14, 14, lock[0])
        c.rect(9, 25, 14, 1, lock[1])
        c.rect(9, 25, 1, 14, lock[1])
        c.rect(22, 26, 1, 13, lock[2])
        c.rect(9, 38, 14, 1, lock[2])
        c.rect(14, 29, 4, 3, K)               # keyhole
        c.rect(15, 32, 2, 3, K)
    elif kind == "fence":
        for i, y in enumerate(range(8, 56, 12)):
            c.line(8, y, 24, y + 8, TIMBER)
            c.line(8, y + 1, 24, y + 9, TIMBER)
            c.line(8, y + 2, 24, y + 10, TIMBER_DARK)
            c.set(8 + (i * 5) % 14, y + 1 + ((i * 5) % 14) // 2, TIMBER_LIGHT)
    elif kind == "rubble":
        rng = random.Random(7)
        for y in range(6, 58, 7):
            x = 6 + rng.randint(0, 6)
            w = rng.randint(10, 16)
            c.rect(x, y, w, 7, P.SLATE)
            c.rect(x, y, w, 1, P.STONE_LIGHT)
            c.rect(x, y, 1, 7, P.STONE_LIGHT)
            c.rect(x + w - 1, y + 1, 1, 6, P.STONE_COLD)
    c.outline(K)
    return c


# --- stairs (32x32) ----------------------------------------------------------------------------
def stairs(down):
    c = Canvas(32, 32)
    c.rect(2, 2, 28, 28, TIMBER)
    c.rect(2, 2, 28, 1, TIMBER_LIGHT)
    c.rect(2, 2, 1, 28, TIMBER_LIGHT)
    shades = [P.SLATE, P.STONE_COLD, P.NIGHT, K] if down else [P.NIGHT, P.STONE_COLD, P.SLATE, P.STONE_LIGHT]
    for i, shade in enumerate(shades):
        y = 4 + i * 6
        c.rect(4, y, 24, 6, shade)
        c.rect(4, y, 24, 1, P.STONE_LIGHT if shade != K else P.NIGHT)
        c.rect(4, y + 5, 24, 1, K if down else P.STONE_COLD)
    if not down:
        c.rect(14, 5, 4, 3, P.STONE_LIGHT)     # arrow up
        c.rect(15, 3, 2, 2, P.STONE_LIGHT)
    c.outline(K)
    return c


# --- coal furnace (48x32) ----------------------------------------------------------------------
def furnace(state):
    c = Canvas(48, 32)
    if state == "broken":
        rng = random.Random(3)
        for (x, y, w, h) in [(6, 20, 9, 7), (16, 23, 12, 6), (29, 19, 8, 8), (37, 24, 7, 5), (12, 15, 6, 5)]:
            c.rect(x, y, w, h, P.STONE_COLD)
            c.rect(x, y, w, 1, P.SLATE)
            c.rect(x + w - 1, y + 1, 1, h - 1, P.NIGHT)
        for _ in range(14):
            c.set(rng.randint(5, 43), rng.randint(26, 30), P.ASH)
        c.set(22, 26, P.EMBER_RED)
        c.set(30, 27, P.FIRE_ORANGE)
        c.outline(K)
        return c
    hot = state == "hot"
    c.rect(18, 1, 8, 8, P.STONE_COLD)          # chimney
    c.rect(18, 1, 8, 1, P.SLATE)
    c.rect(18, 1, 1, 8, P.SLATE)
    c.rect(6, 8, 36, 5, P.SLATE)               # top face
    c.rect(6, 8, 36, 1, P.STONE_LIGHT)
    c.rect(6, 13, 36, 17, P.STONE_COLD)        # front face
    c.rect(6, 13, 1, 17, P.SLATE)
    c.rect(41, 13, 1, 17, P.NIGHT)
    for y in (18, 24):                         # iron bands with rivets
        c.rect(6, y, 36, 1, P.NIGHT)
        for x in range(9, 41, 6):
            c.set(x, y, P.SLATE)
    mouth = (P.FIRE_YELLOW, P.FIRE_CORE, P.FIRE_ORANGE) if hot else (P.EMBER_RED, P.FIRE_ORANGE, P.WARM_SHADOW)
    c.rect(16, 16, 16, 10, K)                  # firebox
    c.rect(17, 19, 14, 7, mouth[2])
    c.rect(18, 21, 12, 5, mouth[0])
    c.rect(21, 23, 6, 3, mouth[1])
    c.rect(15, 15, 18, 1, P.SLATE)             # mouth lip
    if hot:
        for (x, y) in [(10, 20), (36, 21), (12, 27), (35, 28)]:
            c.set(x, y, P.FIRE_ORANGE)        # seams glowing
        c.rect(19, 0, 6, 1, P.FIRE_ORANGE)
    c.outline(K)
    c.shadow(24, 31, 18, 0)
    return c


# --- fire altar (32x32, tavern: warm stone) ----------------------------------------------------
def fire_altar():
    c = Canvas(32, 32)
    c.rect(9, 18, 14, 11, P.BRICK)            # pedestal
    c.rect(9, 18, 1, 11, P.WOOD_MID)
    c.rect(22, 18, 1, 11, P.WARM_SHADOW)
    c.rect(9, 28, 14, 1, P.WARM_SHADOW)
    c.rect(7, 28, 18, 2, P.BRICK)             # base step
    c.rect(7, 28, 18, 1, P.WOOD_MID)
    c.rect(6, 14, 20, 4, P.BRICK)             # top slab
    c.rect(6, 14, 20, 1, P.WOOD_LIGHT)
    c.rect(6, 17, 20, 1, P.WARM_SHADOW)
    c.rect(10, 12, 12, 3, P.WARM_SHADOW)      # bowl
    c.rect(11, 12, 10, 1, P.EMBER_RED)
    for (x, y) in [(13, 22), (16, 21), (19, 22), (16, 24)]:
        c.set(x, y, P.FIRE_ORANGE)            # carved rune, faintly lit
    c.outline(K)
    c.shadow(16, 31, 10, 0)
    return c


def save(name, asset, out, cells, size):
    path = os.path.join(SRC, name + ".pxl")
    if os.path.exists(path) and "--force" not in sys.argv:
        print("skip (exists):", path)
        return
    pxl = PxlFile(asset, "image", out, size)
    for n, cv in cells:
        pxl.add(n, cv)
    pxl.save(path, f"{asset} (Lô Art Thử Nghiệm). Grid characters: tools/pixel_art/palette.py.")
    print(path)


def main():
    env = "the-last-hearth/assets/environments"
    save("env_chest", "ASSET-125 env_chest", f"{env}/mine/env_chest_{{name}}.png",
         [("closed", chest(False, False)), ("open", chest(True, False)),
          ("locked_closed", chest(False, True)), ("locked_open", chest(True, True))], (16, 16))
    save("env_coal_vein", "ASSET-042 env_coal_vein", f"{env}/mine/env_coal_vein.png", [("vein", coal_vein())], (32, 32))
    save("env_mine_cart", "ASSET-128 env_mine_cart", f"{env}/mine/env_mine_cart.png", [("cart", mine_cart())], (32, 16))
    save("env_puzzle_lamp", "ASSET-127 env_puzzle_lamp", f"{env}/mine/env_puzzle_lamp_{{name}}.png",
         [(s, lamp(s)) for s in LAMP_GLASS], (16, 32))
    save("env_mine_gate", "ASSET-126 env_mine_gate", f"{env}/mine/env_mine_gate_{{name}}.png",
         [(k, gate(k)) for k in ("door", "copper", "iron", "fence", "rubble", "open")], (32, 64))
    save("env_mine_stairs", "ASSET-129 env_mine_stairs", f"{env}/mine/env_mine_stairs_{{name}}.png",
         [("down", stairs(True)), ("up", stairs(False))], (32, 32))
    save("env_foreman_furnace", "ASSET-131 env_foreman_furnace", f"{env}/mine/env_foreman_furnace_{{name}}.png",
         [(s, furnace(s)) for s in ("normal", "hot", "broken")], (48, 32))
    save("env_fire_altar", "ASSET-115 env_fire_altar", f"{env}/tavern/env_fire_altar.png", [("altar", fire_altar())], (32, 32))


if __name__ == "__main__":
    main()
