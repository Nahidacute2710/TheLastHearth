"""Small pixel canvas (palette indices only), .pxl grid files and a PNG writer.

Standard library only. A Canvas holds palette indices (palette.py) or None for transparent; it
can never hold a colour outside the palette, which is the whole point.

.pxl file (the editable source of a pixel asset, see source_art/pixel/README.md):
    # comment
    @asset ASSET-040 tls_mine          (id + name from ASSET_GUIDELINES)
    @kind atlas|sheet|image
    @out <path of the PNG, or of the sheet prefix for kind=sheet, from the repo root>
    @size 16x16                         (size of one cell / frame)
    @cols 8                             (atlas only: cells per row)
    == <name>                           (atlas/image: cell name; sheet: "<action> <dir> <frame>")
    <rows of grid characters>
"""
import os
import struct
import zlib

import palette as pal


class Canvas:
    def __init__(self, w, h, fill=None):
        self.w = w
        self.h = h
        self.px = [[fill] * w for _ in range(h)]

    # --- basic access -------------------------------------------------------------------
    def inside(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def get(self, x, y):
        return self.px[y][x] if self.inside(x, y) else None

    def set(self, x, y, c):
        if self.inside(x, y):
            self.px[y][x] = c

    def copy(self):
        out = Canvas(self.w, self.h)
        out.px = [row[:] for row in self.px]
        return out

    # --- shapes -------------------------------------------------------------------------
    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def frame(self, x, y, w, h, c):
        for xx in range(x, x + w):
            self.set(xx, y, c)
            self.set(xx, y + h - 1, c)
        for yy in range(y, y + h):
            self.set(x, yy, c)
            self.set(x + w - 1, yy, c)

    def line(self, x0, y0, x1, y1, c):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.set(x0, y0, c)
            if x0 == x1 and y0 == y1:
                return
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def ellipse(self, cx, cy, rx, ry, c):
        """Filled ellipse centred on (cx, cy) (half-pixel centres allowed)."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if rx <= 0 or ry <= 0:
                    continue
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.set(x, y, c)

    def poly(self, points, c):
        """Filled polygon (even-odd) through integer points."""
        ys = [p[1] for p in points]
        for y in range(min(ys), max(ys) + 1):
            xs = []
            for i in range(len(points)):
                (x0, y0), (x1, y1) = points[i], points[(i + 1) % len(points)]
                if y0 == y1:
                    continue
                if min(y0, y1) <= y + 0.5 < max(y0, y1):
                    xs.append(x0 + (y + 0.5 - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(round(xs[i])), int(round(xs[i + 1]))):
                    self.set(x, y, c)

    def recolor(self, mapping):
        for y in range(self.h):
            for x in range(self.w):
                v = self.px[y][x]
                if v in mapping:
                    self.px[y][x] = mapping[v]

    def paste(self, other, ox, oy, flip=False):
        for y in range(other.h):
            for x in range(other.w):
                v = other.px[y][other.w - 1 - x if flip else x]
                if v is not None:
                    self.set(ox + x, oy + y, v)

    def flipped(self):
        out = Canvas(self.w, self.h)
        out.px = [row[::-1] for row in self.px]
        return out

    def shifted(self, dx, dy):
        out = Canvas(self.w, self.h)
        out.paste(self, dx, dy)
        return out

    # --- shading helpers ----------------------------------------------------------------
    def outline(self, c=pal.ASH_BLACK, diagonal=False):
        """1 px outline around every opaque pixel (ART_BIBLE 10.5), drawn on transparent pixels."""
        add = []
        dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            dirs += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is not None:
                    continue
                for dx, dy in dirs:
                    v = self.get(x + dx, y + dy)
                    if v is not None and v != pal.SHADOW:
                        add.append((x, y))
                        break
        for x, y in add:
            self.px[y][x] = c

    def shadow(self, cx, cy, rx, ry=1):
        """Foot shadow (half-transparent ellipse) under what is already drawn."""
        for y in range(cy - ry, cy + ry + 1):
            for x in range(cx - rx, cx + rx + 1):
                if ((x - cx) / max(rx, 0.5)) ** 2 + ((y - cy) / max(ry + 0.5, 0.5)) ** 2 <= 1.0:
                    if self.get(x, y) is None:
                        self.set(x, y, pal.SHADOW)

    def colors(self):
        return {v for row in self.px for v in row if v is not None}

    # --- text grid ----------------------------------------------------------------------
    def rows(self):
        return ["".join(pal.char_of(v) for v in row) for row in self.px]

    @staticmethod
    def from_rows(rows):
        h = len(rows)
        w = len(rows[0]) if rows else 0
        out = Canvas(w, h)
        for y, row in enumerate(rows):
            if len(row) != w:
                raise ValueError(f"row {y} has {len(row)} characters, expected {w}")
            for x, ch in enumerate(row):
                out.px[y][x] = pal.index_of(ch)
        return out


# --- PNG ----------------------------------------------------------------------------------
def write_png(path, canvas):
    raw = bytearray()
    for row in canvas.px:
        raw.append(0)
        for v in row:
            raw.extend(pal.rgba(v))
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", canvas.w, canvas.h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def scaled(canvas, k, bg=None):
    out = Canvas(canvas.w * k, canvas.h * k, bg)
    for y in range(canvas.h):
        for x in range(canvas.w):
            v = canvas.px[y][x]
            if v is None:
                continue
            for yy in range(k):
                for xx in range(k):
                    out.px[y * k + yy][x * k + xx] = v
    return out


# --- .pxl files ---------------------------------------------------------------------------
class PxlFile:
    def __init__(self, asset, kind, out, size, cols=0):
        self.asset = asset
        self.kind = kind
        self.out = out
        self.size = size
        self.cols = cols
        self.cells = []  # (name, Canvas)
        self.fps = []  # "action=N" overrides for kind=sheet (line "@fps death=20 ...")
        # D7: "<action>_<dir>" -> x, y, angle, flags per frame: where the held weapon goes (HeldWeapon).
        self.holds = {}
        # D7: move id of the game -> gesture that pictures it (acting.py, SpriteAnimator).
        self.moves = {}

    def add(self, name, canvas):
        if (canvas.w, canvas.h) != self.size:
            raise ValueError(f"{self.asset} {name}: {canvas.w}x{canvas.h}, expected {self.size}")
        self.cells.append((name, canvas))

    def save(self, path, header=""):
        lines = []
        for h in header.strip().splitlines():
            lines.append("# " + h if h else "#")
        lines += [f"@asset {self.asset}", f"@kind {self.kind}", f"@out {self.out}",
                  f"@size {self.size[0]}x{self.size[1]}"]
        if self.kind == "atlas":
            lines.append(f"@cols {self.cols}")
        if self.fps:
            lines.append("@fps " + " ".join(self.fps))
        if self.moves:
            lines.append("@moves " + " ".join(f"{move}={gesture}" for move, gesture in self.moves.items()))
        for name, values in self.holds.items():
            lines.append(f"@hold:{name} " + " ".join(str(v) for v in values))
        for name, canvas in self.cells:
            lines.append(f"== {name}")
            lines += canvas.rows()
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")

    @staticmethod
    def load(path):
        meta = {}
        cells = []
        name, rows = None, []
        with open(path, encoding="utf-8") as f:
            for line in f.read().splitlines():
                if line.startswith("#") or not line.strip():
                    continue
                if line.startswith("@"):
                    key, _, value = line[1:].partition(" ")
                    meta[key] = value.strip()
                elif line.startswith("== "):
                    if name is not None:
                        cells.append((name, Canvas.from_rows(rows)))
                    name, rows = line[3:].strip(), []
                else:
                    rows.append(line.rstrip("\n"))
        if name is not None:
            cells.append((name, Canvas.from_rows(rows)))
        w, h = (int(v) for v in meta["size"].split("x"))
        out = PxlFile(meta["asset"], meta["kind"], meta["out"], (w, h), int(meta.get("cols", 0)))
        out.fps = [item for item in meta.get("fps", "").split() if "=" in item]
        out.holds = {key[5:]: [int(v) for v in value.split()] for key, value in meta.items() if key.startswith("hold:")}
        out.moves = dict(item.split("=") for item in meta.get("moves", "").split())
        for n, c in cells:
            out.add(n, c)
        return out
