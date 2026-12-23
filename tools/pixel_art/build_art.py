#!/usr/bin/env python3
"""Turns every .pxl grid in source_art/pixel/ into the PNGs the game loads (Lô Art Thử Nghiệm).

Usage (from the repo root):  python3 tools/pixel_art/build_art.py [name-filter ...]

- kind=atlas: cells left to right, `@cols` per row, one PNG at @out (tilesets).
- kind=image: one PNG per cell; "{name}" in @out is replaced by the cell name (icons, props).
- kind=sheet: cells "<action> <dir> <frame>"; one PNG per action "<@out>_<action>.png", columns =
  frames, rows = down/up/side (or a single row for dir "-"), then tools/build_sprite_frames.py
  makes the SpriteFrames .tres next to it (SpriteAnimator, ART_BIBLE 10.6).
The .pxl files are the source of truth: edit them pixel by pixel, then run this again.
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from canvas import Canvas, PxlFile, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(ROOT, "source_art", "pixel")
DIR_ORDER = ["down", "up", "side"]


def build(pxl):
    w, h = pxl.size
    if pxl.kind == "atlas":
        cols = pxl.cols or len(pxl.cells)
        rows = (len(pxl.cells) + cols - 1) // cols
        sheet = Canvas(cols * w, rows * h)
        for i, (_, cell) in enumerate(pxl.cells):
            sheet.paste(cell, (i % cols) * w, (i // cols) * h)
        write_png(os.path.join(ROOT, pxl.out), sheet)
        return [pxl.out]
    if pxl.kind == "image":
        outs = []
        for name, cell in pxl.cells:
            out = pxl.out.replace("{name}", name)
            write_png(os.path.join(ROOT, out), cell)
            outs.append(out)
        return outs
    if pxl.kind == "sheet":
        actions = {}
        for name, cell in pxl.cells:
            action, direction, frame = name.split()
            actions.setdefault(action, {}).setdefault(direction, {})[int(frame)] = cell
        outs = []
        for action, dirs in actions.items():
            order = [d for d in DIR_ORDER if d in dirs] if "-" not in dirs else ["-"]
            if len(order) not in (1, 3):
                raise ValueError(f"{pxl.asset} {action}: needs 1 or 3 directions, has {order}")
            frames = max(len(f) for f in dirs.values())
            sheet = Canvas(frames * w, len(order) * h)
            for r, d in enumerate(order):
                for c in range(frames):
                    if c not in dirs[d]:
                        raise ValueError(f"{pxl.asset} {action} {d}: frame {c} missing")
                    sheet.paste(dirs[d][c], c * w, r * h)
            out = f"{pxl.out}_{action}.png"
            write_png(os.path.join(ROOT, out), sheet)
            outs.append(out)
        folder = os.path.dirname(os.path.join(ROOT, pxl.out))
        prefix = os.path.basename(pxl.out)
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build_sprite_frames.py"), folder,
                        "--prefix", prefix, "--frame", f"{w}x{h}"] + [a for item in pxl.fps for a in ("--fps", item)], check=True, stdout=subprocess.DEVNULL)
        return outs
    raise ValueError(f"{pxl.asset}: unknown kind {pxl.kind}")


def all_sources():
    for base, _, files in os.walk(SOURCE):
        for name in sorted(files):
            if name.endswith(".pxl"):
                yield os.path.join(base, name)


def main(filters):
    count = 0
    for path in sorted(all_sources()):
        if filters and not any(f in path for f in filters):
            continue
        outs = build(PxlFile.load(path))
        count += len(outs)
        print(f"{os.path.relpath(path, ROOT)} -> {', '.join(outs)}")
    print(f"{count} PNG written")


if __name__ == "__main__":
    main(sys.argv[1:])
