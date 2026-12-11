#!/usr/bin/env python3
"""Draws the placeholder sprites of the Ash Forest batch (Lô Rừng Tro, R0-R5).

Every sprite is a simple shape in colours from ART_BIBLE 10.2, so each kind of thing can be told
apart by shape AND colour until the real art (ASSET_GUIDELINES 8.9) replaces it. Files end in
_placeholder.png. Only the Python standard library is used.

Run from the repo root:  python3 tools/gen_forest_placeholders.py
"""
import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth", "assets")

# ART_BIBLE 10.2 palette (index: hex).
P = {
    1: "FFE9A8", 2: "F7B54A", 3: "E07B2E", 4: "A9432A", 5: "C98E5A", 6: "8A5A3B", 7: "6E4A3A",
    8: "5A3626", 9: "33201A", 10: "E3E1DA", 11: "C9C6C0", 12: "9AA3AD", 13: "8E8C8A", 14: "5F6670",
    15: "4A5A5E", 16: "3E4452", 17: "24303A", 18: "2E2838", 19: "16141C", 20: "E8B796", 21: "B07A5A",
    22: "7A2E35", 23: "4E5B3A", 24: "3B4E6B", 25: "B9C2C9", 26: "C23B3B", 27: "6FA35A", 28: "9FD67A",
    29: "8FB8D9", 30: "CFE6F2", 31: "FFD35C", 32: "FFF4D6",
}


def rgba(index, alpha=255):
    h = P[index]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[(0, 0, 0, 0)] * w for _ in range(h)]

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)

    def disc(self, cx, cy, r, c):
        for y in range(self.h):
            for x in range(self.w):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.set(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(self.h):
            for x in range(self.w):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.set(x, y, c)

    def outline(self, c):
        """1 px outline around every opaque pixel (ART_BIBLE 10.5)."""
        solid = [[self.px[y][x][3] > 0 for x in range(self.w)] for y in range(self.h)]
        for y in range(self.h):
            for x in range(self.w):
                if solid[y][x]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and solid[ny][nx]:
                        self.px[y][x] = c
                        break

    def save(self, rel):
        path = os.path.join(ROOT, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        raw = b"".join(b"\x00" + b"".join(struct.pack("4B", *p) for p in row) for row in self.px)

        def chunk(kind, data):
            body = kind + data
            return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
        with open(path, "wb") as f:
            f.write(png)
        return path


def map_board():
    """R0: wooden board on two posts with a pinned map (three coloured marks = three areas)."""
    c = Canvas(32, 32)
    c.rect(5, 18, 7, 31, rgba(8))
    c.rect(24, 18, 26, 31, rgba(8))
    c.rect(3, 4, 28, 20, rgba(6))
    c.rect(5, 6, 26, 18, rgba(11))
    c.rect(8, 9, 10, 11, rgba(14))   # mine: grey
    c.rect(15, 12, 17, 14, rgba(23))  # forest: green
    c.rect(21, 8, 23, 10, rgba(18))  # ruins: shadow
    c.rect(14, 3, 17, 5, rgba(26))   # red pin
    c.outline(rgba(19))
    return c.save("environments/tavern/env_map_board_placeholder.png")


def forest_tiles():
    """R1 tileset: tile 0 ash ground (cold blue-grey with ash specks), tile 1 dead tree seen from
    above (round dark canopy with a lighter rim and a brown trunk showing at the bottom)."""
    c = Canvas(32, 16)
    c.rect(0, 0, 15, 15, rgba(17))
    for (x, y) in ((2, 3), (9, 1), (13, 7), (5, 10), (11, 13), (1, 14), (7, 6)):
        c.set(x, y, rgba(14))
    c.rect(16, 0, 31, 15, rgba(17))
    c.disc(24, 7, 7.5, rgba(18))
    c.disc(23, 6, 5.5, rgba(15))
    c.disc(22, 5, 2.5, rgba(14))
    c.rect(23, 12, 25, 15, rgba(9))
    return c.save("tilesets/tls_ash_forest_placeholder.png")


def lantern(lit):
    """R1: iron lantern on a post. Unlit: grey glass. Lit: yellow-orange glass with a halo."""
    c = Canvas(16, 32)
    c.rect(7, 12, 8, 31, rgba(8))
    c.rect(4, 4, 11, 13, rgba(16))
    c.rect(5, 6, 10, 11, rgba(2) if lit else rgba(14))
    if lit:
        c.rect(6, 7, 9, 10, rgba(1))
    c.rect(6, 2, 9, 3, rgba(16))
    c.outline(rgba(19))
    return c.save("environments/forest/env_lantern_%s_placeholder.png" % ("lit" if lit else "unlit"))


def forest_exit():
    """R1: wooden signpost with an arrow pointing back up the road (the way home)."""
    c = Canvas(16, 32)
    c.rect(7, 10, 8, 31, rgba(8))
    c.rect(2, 6, 13, 11, rgba(6))
    c.rect(3, 8, 10, 9, rgba(1))
    c.set(11, 8, rgba(1))
    c.set(11, 9, rgba(1))
    c.set(10, 7, rgba(1))
    c.set(10, 10, rgba(1))
    c.outline(rgba(19))
    return c.save("environments/forest/env_forest_exit_placeholder.png")


def ash_wolf():
    """R2: low, long four-legged body (wide, not tall), ash grey with a darker back, pale eyes."""
    c = Canvas(32, 32)
    c.ellipse(15, 21, 10, 4.5, rgba(13))
    c.rect(8, 17, 22, 19, rgba(14))
    c.ellipse(25, 17, 4, 3.5, rgba(13))
    c.rect(28, 17, 30, 18, rgba(14))
    for x in (8, 11, 19, 22):
        c.rect(x, 24, x + 1, 28, rgba(14))
    c.rect(4, 18, 6, 19, rgba(14))
    c.set(26, 16, rgba(30))
    c.set(27, 16, rgba(30))
    c.outline(rgba(19))
    return c.save("enemies/ash_wolf/enm_ash_wolf_placeholder.png")


def hollow_root():
    """R2: squat dead stump with roots spreading on the ground, a pale blue crack (Tro Lặng)."""
    c = Canvas(32, 32)
    c.rect(10, 10, 21, 26, rgba(9))
    c.rect(12, 8, 19, 10, rgba(9))
    c.rect(3, 25, 28, 27, rgba(8))
    c.rect(1, 27, 6, 28, rgba(8))
    c.rect(25, 27, 30, 28, rgba(8))
    c.rect(15, 13, 16, 21, rgba(29))
    c.rect(13, 11, 18, 11, rgba(7))
    c.outline(rgba(19))
    return c.save("enemies/hollow_root/enm_hollow_root_placeholder.png")


def ash_wisp():
    """R2: small floating orb of cinders, pale blue core and orange rim, a faint tail below."""
    c = Canvas(32, 32)
    c.rect(15, 22, 16, 26, rgba(14))
    c.disc(16, 16, 6.5, rgba(3))
    c.disc(16, 16, 4.5, rgba(29))
    c.disc(16, 15, 2.0, rgba(30))
    c.outline(rgba(19))
    return c.save("enemies/ash_wisp/enm_ash_wisp_placeholder.png")


def wolf_meat():
    """R2 loot: red-brown meat chunk with a white bone end."""
    c = Canvas(16, 16)
    c.ellipse(7, 9, 5, 4, rgba(22))
    c.ellipse(6, 8, 3, 2, rgba(4))
    c.rect(11, 5, 14, 6, rgba(10))
    c.rect(13, 4, 14, 7, rgba(10))
    c.outline(rgba(19))
    return c.save("items/itm_ash_wolf_meat_placeholder.png")


def tree_sap():
    """R2 loot: amber drop (tall teardrop), bright highlight."""
    c = Canvas(16, 16)
    c.disc(8, 10, 4.5, rgba(3))
    c.rect(7, 3, 8, 6, rgba(3))
    c.rect(6, 5, 9, 7, rgba(3))
    c.rect(6, 8, 7, 9, rgba(1))
    c.outline(rgba(19))
    return c.save("items/itm_tree_sap_placeholder.png")


def ash_trunk():
    """R3: fallen tree trunk lying sideways (wide, low), grey-brown bark, pale cut end with rings."""
    c = Canvas(32, 32)
    c.rect(3, 14, 26, 25, rgba(7))
    c.rect(3, 14, 26, 16, rgba(13))
    c.disc(26, 19, 5.5, rgba(5))
    c.disc(26, 19, 3.0, rgba(20))
    c.set(26, 19, rgba(6))
    c.rect(8, 11, 9, 14, rgba(8))
    c.outline(rgba(19))
    return c.save("environments/forest/env_ash_trunk_placeholder.png")


def berry_bush(full):
    """R3: round dark-green bush; full = dotted with deep-blue night berries, picked = bare."""
    c = Canvas(32, 32)
    c.ellipse(16, 20, 11, 8, rgba(23))
    c.ellipse(13, 17, 6, 5, rgba(15))
    if full:
        for x, y in ((9, 18), (14, 22), (19, 16), (22, 21), (16, 13), (11, 24), (24, 18)):
            c.disc(x, y, 1.6, rgba(24))
            c.set(x, y - 1, rgba(29))
    c.outline(rgba(19))
    return c.save("environments/forest/env_berry_bush_%s_placeholder.png" % ("full" if full else "picked"))


def ash_wood():
    """R3 item: two stacked grey-brown logs with pale ends."""
    c = Canvas(16, 16)
    c.rect(2, 9, 13, 13, rgba(7))
    c.rect(3, 4, 12, 8, rgba(13))
    c.disc(13, 11, 2.0, rgba(20))
    c.disc(12, 6, 2.0, rgba(20))
    c.outline(rgba(19))
    return c.save("items/itm_ash_wood_placeholder.png")


def night_berry():
    """R3 item: cluster of three deep-blue berries with a green leaf."""
    c = Canvas(16, 16)
    for x, y in ((6, 10), (10, 10), (8, 6)):
        c.disc(x, y, 2.6, rgba(24))
        c.set(x - 1, y - 1, rgba(29))
    c.rect(9, 2, 12, 3, rgba(27))
    c.outline(rgba(19))
    return c.save("items/itm_night_berry_placeholder.png")


def berry_tart():
    """R3 dish: round tart, golden crust ring, deep-blue berry filling."""
    c = Canvas(16, 16)
    c.ellipse(8, 9, 6.5, 4.5, rgba(2))
    c.ellipse(8, 9, 4.5, 3.0, rgba(24))
    c.set(6, 8, rgba(29))
    c.set(10, 9, rgba(29))
    c.outline(rgba(19))
    return c.save("items/itm_night_berry_tart_placeholder.png")


def glazed_meat():
    """R3 dish: wolf meat on a stick with a shiny amber sap glaze (stick diagonal)."""
    c = Canvas(16, 16)
    for i in range(12):
        c.set(2 + i, 14 - i, rgba(6))
    c.ellipse(8, 8, 4, 3, rgba(22))
    c.ellipse(8, 7, 3, 1.5, rgba(3))
    c.set(7, 6, rgba(1))
    c.outline(rgba(19))
    return c.save("items/itm_sap_glazed_meat_placeholder.png")


def woodcutter_axe():
    """R3 weapon: long brown haft, wide single steel blade with a green-grey edge (not the hammer's block)."""
    c = Canvas(16, 16)
    for i in range(11):
        c.set(3 + i, 14 - i, rgba(6))
        c.set(4 + i, 14 - i, rgba(8))
    c.rect(9, 1, 13, 6, rgba(12))
    c.rect(13, 1, 14, 7, rgba(25))
    c.outline(rgba(19))
    return c.save("items/itm_woodcutter_axe_placeholder.png")


def ash_antler():
    """R4 boss (64x64): big grey-brown deer seen from the side, long legs, and wide branching antlers
    with orange-yellow flames on the tips (the only boss with fire on its head)."""
    c = Canvas(64, 64)
    c.ellipse(30, 42, 16, 7, rgba(13))
    c.rect(18, 38, 42, 40, rgba(14))
    for x in (18, 22, 36, 40):
        c.rect(x, 46, x + 2, 60, rgba(14))
    c.rect(42, 28, 47, 40, rgba(13))
    c.ellipse(49, 26, 6, 4, rgba(13))
    c.rect(54, 26, 57, 28, rgba(14))
    c.set(50, 24, rgba(30))
    for (x0, y0, x1, y1) in ((44, 22, 45, 8), (46, 12, 52, 11), (42, 14, 37, 13), (50, 22, 51, 6),
                              (52, 9, 58, 8), (40, 18, 40, 10)):
        c.rect(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1), rgba(8))
    for (x, y) in ((45, 7), (52, 5), (58, 7), (37, 12), (40, 9), (52, 10)):
        c.disc(x, y, 2.2, rgba(3))
        c.set(x, y - 1, rgba(31))
    c.outline(rgba(19))
    return c.save("enemies/ash_antler/enm_ash_antler_placeholder.png")


def smoked_stew():
    """R4 dish: dark bowl with brown meat stew, blue berries on top and a smoke curl."""
    c = Canvas(16, 16)
    c.ellipse(8, 11, 6.5, 3.5, rgba(9))
    c.ellipse(8, 9, 5.5, 2.0, rgba(6))
    c.set(6, 9, rgba(24))
    c.set(10, 9, rgba(24))
    c.rect(7, 2, 7, 5, rgba(11))
    c.rect(8, 1, 8, 2, rgba(11))
    c.outline(rgba(19))
    return c.save("items/itm_smoked_wolf_stew_placeholder.png")


def inn_ledger():
    """R5: guest-room desk: dark wood desk, open pale ledger book, a key board with 3 brass keys above."""
    c = Canvas(32, 32)
    c.rect(4, 4, 27, 11, rgba(8))
    for x in (9, 15, 21):
        c.rect(x, 6, x + 1, 9, rgba(31))
    c.rect(3, 18, 28, 27, rgba(7))
    c.rect(3, 18, 28, 19, rgba(6))
    c.rect(9, 14, 22, 18, rgba(10))
    c.rect(15, 14, 16, 18, rgba(11))
    c.rect(5, 27, 6, 30, rgba(8))
    c.rect(25, 27, 26, 30, rgba(8))
    c.outline(rgba(19))
    return c.save("environments/tavern/env_inn_ledger_placeholder.png")


def hunter():
    """R5 customer: tall figure in a dark green hooded cloak with a brown fur collar and a bow on the back."""
    c = Canvas(32, 32)
    c.rect(11, 12, 20, 28, rgba(23))
    c.rect(12, 6, 19, 12, rgba(23))
    c.rect(13, 8, 18, 11, rgba(20))
    c.rect(10, 12, 21, 14, rgba(21))
    for i in range(14):
        c.set(22, 8 + i, rgba(6))
    c.set(21, 7, rgba(6))
    c.set(21, 22, rgba(6))
    c.rect(12, 28, 14, 30, rgba(9))
    c.rect(17, 28, 19, 30, rgba(9))
    c.outline(rgba(19))
    return c.save("characters/customers/chr_hunter_placeholder.png")


def ash_road_tin():
    """R5 quest item: dented tin box, grey-blue with a brass clasp and a red ribbon."""
    c = Canvas(16, 16)
    c.rect(2, 5, 13, 13, rgba(24))
    c.rect(2, 5, 13, 6, rgba(12))
    c.rect(7, 8, 8, 10, rgba(31))
    c.rect(2, 9, 13, 9, rgba(26))
    c.outline(rgba(19))
    return c.save("items/itm_ash_road_tin_placeholder.png")


SPRITES = [map_board, forest_tiles, lambda: lantern(False), lambda: lantern(True), forest_exit,
           ash_wolf, hollow_root, ash_wisp, wolf_meat, tree_sap, ash_trunk,
           lambda: berry_bush(True), lambda: berry_bush(False), ash_wood, night_berry, berry_tart,
           glazed_meat, woodcutter_axe, ash_antler, smoked_stew,
           inn_ledger, hunter, ash_road_tin]

if __name__ == "__main__":
    for draw in SPRITES:
        print("wrote", draw())
