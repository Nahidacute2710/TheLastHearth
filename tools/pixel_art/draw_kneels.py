#!/usr/bin/env python3
"""D2: the human bosses on their knees, the last picture of their fight (COMBAT_V2.md 8.4).

Three frames per boss, built from the standing "idle down 0" and new bent legs: the knees give,
he is down, the head sinks. Adds or replaces the "kneel" cells of each .pxl and leaves the rest."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palette as pal
from canvas import Canvas, PxlFile

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "source_art", "pixel", "enemies")
# head: rows of the head; hip: where the legs begin; foot: last boot row; cx: middle; thigh: half width of one
# bent leg; gap: from the middle to the middle of a knee; colours cloth, cloth light, boot.
BOSSES = {
    "chain_overseer": dict(head=19, hip=48, foot=60, cx=32, thigh=5, gap=7, cloth=pal.SLATE, light=pal.STONE_LIGHT, boot=pal.ASH_BLACK),
    "hollow_demolisher": dict(head=17, hip=40, foot=60, cx=32, thigh=7, gap=9, cloth=pal.STONE_COLD, light=pal.SLATE, boot=pal.ASH_BLACK),
    "hollow_foreman": dict(head=50, hip=82, foot=92, cx=45, thigh=8, gap=10, cloth=pal.STONE_COLD, light=pal.SLATE, boot=pal.WOOD_DARK),
}


def paste(c, src, y0, y1, dy, skip=()):
    for y in range(y0, y1):
        for x in range(src.w):
            v = src.get(x, y)
            if v is not None and v not in skip and v >= 0:
                c.set(x, y + dy, v)


def kneel(src, p, k):
    """k 0: the knees give; 1: down; 2: the head hangs."""
    c = Canvas(src.w, src.h)
    f, cx = p["foot"], p["cx"]
    legs = f - p["hip"]
    drop = max(int(legs * 0.75), 7)
    drop = (drop // 2, drop, drop)[k]
    top = p["hip"] + drop - 3
    for s in (-1, 1):  # what is left of the standing legs, or the shins folded behind him
        x = cx + s * p["gap"]
        c.ellipse(x + s * 4, f - 1, p["thigh"] + 1, 2, p["boot"])
        c.rect(x - p["thigh"] + 1, top, p["thigh"] * 2 - 2, f - top, pal.ASH_BLACK)
        c.rect(x - p["thigh"] + 2, top, p["thigh"] * 2 - 4, f - top - 1, p["cloth"])
    paste(c, src, p["head"], p["hip"], drop)
    paste(c, src, 0, p["head"], drop + (0, 1, 4)[k])
    if k > 0:  # the knees come forward, over the hem of the coat
        for s in (-1, 1):
            x, y = cx + s * p["gap"], f - 5
            c.ellipse(x, y, p["thigh"], 6, pal.ASH_BLACK)
            c.ellipse(x, y, p["thigh"] - 1, 5, p["cloth"])
            c.ellipse(x - 1, y - 2, p["thigh"] - 3, 1, p["light"])
    return c


def main():
    for enemy, p in BOSSES.items():
        path = os.path.join(SRC, f"enm_{enemy}_v2.pxl")
        with open(path, encoding="utf-8") as f:
            header = f.readline()[2:].strip()
        pxl = PxlFile.load(path)
        src = dict(pxl.cells)["idle down 0"]
        pxl.cells = [(n, c) for n, c in pxl.cells if not n.startswith("kneel")]
        for k in range(3):
            pxl.add(f"kneel - {k}", kneel(src, p, k))
        pxl.fps = [item for item in pxl.fps if not item.startswith("kneel")] + ["kneel=3"]
        pxl.save(path, header)
        print(f"wrote {path}")


if __name__ == "__main__":
    main()
