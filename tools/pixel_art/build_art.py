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
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from canvas import Canvas, PxlFile, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(ROOT, "source_art", "pixel")
DIR_ORDER = ["down", "up", "side"]


PACKED = ("windup_", "attack_", "recover", "cracked", "relit", "reel", "breathe", "stride")


def pack_moves(pxl, actions, path):
    """D7: the many wind-ups and blows of a creature share one picture (a file each would be hundreds).
    Takes them out of `actions`; returns [[animation, column, row, frames], ...] for the .tres."""
    names = [a for a in actions if a.startswith(PACKED) and not re.fullmatch(r"(windup|attack)_p\d", a)] if pxl.moves else []
    w, h = pxl.size
    rows, listing, widest = [], [], 0
    for name in names:
        dirs = actions.pop(name)
        partner = rows[-1] if rows and name.startswith("attack_") and rows[-1][0] == "windup_" + name[7:] else None
        row = partner or [name, []]
        if partner is None:
            rows.append(row)
        for d in [d for d in DIR_ORDER if d in dirs] or ["-"]:
            cells = [dirs[d][i] for i in range(len(dirs[d]))]
            listing.append([name + ("" if d == "-" else "_" + d), len(row[1]), rows.index(row), len(cells)])
            row[1].extend(cells)
        widest = max(widest, len(row[1]))
    if not rows:
        return []
    sheet = Canvas(widest * w, len(rows) * h)
    for y, (_, cells) in enumerate(rows):
        for x, cell in enumerate(cells):
            sheet.paste(cell, x * w, y * h)
    write_png(path, sheet)
    return listing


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
        folder = os.path.dirname(os.path.join(ROOT, pxl.out))
        prefix = os.path.basename(pxl.out)
        packed = pack_moves(pxl, actions, os.path.join(folder, prefix + "_acting.png"))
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
        if packed:
            outs.append(pxl.out + "_acting.png")
        subprocess.run([sys.executable, "-B", os.path.join(ROOT, "tools", "build_sprite_frames.py"), folder,
                        "--prefix", prefix, "--frame", f"{w}x{h}"] + (["--packed", json.dumps(packed)] if packed else []) + [a for item in pxl.fps for a in ("--fps", item)], check=True, stdout=subprocess.DEVNULL)
        if pxl.moves:
            with open(os.path.join(folder, prefix + "_frames.tres"), "a", encoding="utf-8", newline="\n") as f:
                f.write("metadata/moves = {" + ", ".join(f'&"{m}": &"{g}"' for m, g in pxl.moves.items()) + "}\n")
        if pxl.holds:
            entries = ", ".join(f'"{name}": PackedInt32Array({", ".join(str(v) for v in values)})' for name, values in pxl.holds.items())
            with open(os.path.join(folder, prefix + "_frames.tres"), "a", encoding="utf-8", newline="\n") as f:
                f.write("metadata/holds = {" + entries + "}\n")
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
