#!/usr/bin/env python3
"""D4: paints every room of the Cellar from tools/cellar/rooms.py, with the painter of the Ruins
(paint_ruins_rooms.py) and its own ground, walls and things (cellar_canvas.py, cellar_things.py).

Output: assets/environments/cellar/{rooms,solids}/env_cellar_*.png. ART_BIBLE "Phòng Tầng Hầm (D4)".

Run from the repo root:  python3 tools/pixel_art/paint_cellar_rooms.py [room ids... | solids]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
sys.dont_write_bytecode = True
import cellar_canvas  # noqa: E402
import cellar_things  # noqa: E402
import gen_cellar_floors  # noqa: E402
import paint_ruins_rooms as base  # noqa: E402

base.gen = gen_cellar_floors.gen
base.walls = cellar_canvas
base.things = cellar_things
ROOT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "environments", "cellar")


def main():
    asked = sys.argv[1:]
    for sub in ("rooms", "solids"):
        os.makedirs(os.path.join(ROOT, sub), exist_ok=True)
    kinds = set()
    for number, floor in base.gen.FLOORS.items():
        for room_id, room in floor["rooms"].items():
            kinds.update((k, w, h, number) for k, _x, _y, w, h in room["solid"])
            if asked and room_id not in asked:
                continue
            canvas, front = base.paint(number, floor, room_id)
            name = "env_cellar_room_%s" % room_id.replace("-", "_").lower()
            canvas.rgba().convert("RGB").save(os.path.join(ROOT, "rooms", name + ".png"))
            front.save(os.path.join(ROOT, "rooms", name + "_front.png"))
    if not asked or "solids" in asked:
        for kind, w, h, number in sorted(kinds):
            cellar_things.solid(kind, w, h, number).save(os.path.join(ROOT, "solids", "env_cellar_solid_%s_%dx%d_%d.png" % (kind, w, h, number)))
        for name, picture in cellar_things.extras().items():
            picture.save(os.path.join(ROOT, "env_%s.png" % name))


if __name__ == "__main__":
    main()
