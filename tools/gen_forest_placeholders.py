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


SPRITES = [map_board, forest_tiles, lambda: lantern(False), lambda: lantern(True), forest_exit]

if __name__ == "__main__":
    for draw in SPRITES:
        print("wrote", draw())
