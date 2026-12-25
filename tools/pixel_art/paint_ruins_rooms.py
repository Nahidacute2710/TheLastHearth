#!/usr/bin/env python3
"""D3: paints every room of the Vael Ruins from tools/ruins/rooms.py.

Per room: assets/environments/ruins/rooms/env_ruins_room_<id>.png (floor, walls, landmark) and
..._front.png (dark things close to the eye). Per solid thing standing in a room:
assets/environments/ruins/solids/env_ruins_solid_<kind>_<w>x<h>_<floor>.png, sorted with Maren.
ART_BIBLE "Phòng Tàn Tích (D3)".

Run from the repo root:  python3 tools/pixel_art/paint_ruins_rooms.py [room ids... | solids]
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
sys.dont_write_bytecode = True
import gen_ruins_floors as area  # noqa: E402
import ruins_canvas as walls  # noqa: E402
import ruins_things as things  # noqa: E402
from mine_canvas import BLACK, Canvas  # noqa: E402
from paint_mine_rooms import run_to_floor, smooth  # noqa: E402

gen = area.gen
ROOT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "environments", "ruins")
T = 16


def open_grid(floor, room_id):
    grid = gen.build(floor, room_id)
    for lane in gen.door_tiles(floor, room_id):
        for d in range(0, len(lane), 4):
            tiles = lane[d:d + 4]
            if d > 0 and all(grid[y][x] == " " for x, y in tiles):
                break
            for x, y in tiles:
                grid[y][x] = " "
    return grid


def paint(number, floor, room_id):
    room = floor["rooms"][room_id]
    w, h = gen.mine.size_of(room)
    seed = sum(ord(ch) * (i + 3) * 131 for i, ch in enumerate(room_id))
    shape = (h * T, w * T)
    grid = open_grid(floor, room_id)
    hard = np.kron(np.array([[ch == "#" for ch in row] for row in grid]), np.ones((T, T), dtype=bool)).astype(bool)
    round_room = any(s[0] == "ell" for s in room["carve"]) or number == 5 and room["floor"] == "rootrock"
    wall = smooth(hard, seed) if round_room else hard
    c = Canvas(w * T, h * T, 18, room_id)
    base = walls.ground(room["floor"], shape, seed, number)
    for i, desc in enumerate(room["mats"]):
        base = walls.lay(c, base, desc, seed + 40 + i, number)
    c.put(base)
    things.floor_decor(c, room, number)
    for rect in gen.pit_rects(room):
        things.book_well(c, *[v * T for v in rect], number)

    # Shade on the floor: deep under the tall northern front, thin at the sides.
    field = np.zeros(shape, dtype=np.float32)
    down = np.zeros(shape[1], dtype=np.int32) + 99
    for y in range(shape[0]):
        down = np.where(wall[y], 0, down + 1)
        field[y] -= np.clip(1.7 - down / 9.0, 0, 1.7)
    for order in (range(shape[1]), range(shape[1] - 1, -1, -1)):
        run = np.zeros(shape[0], dtype=np.int32) + 99
        for x in order:
            run = np.where(wall[:, x], 0, run + 1)
            field[:, x] -= np.clip(0.8 - run / 8.0, 0, 0.8)
    field[wall] = 0
    c.shade_field(field)

    high = walls.HIGH[number]
    face = run_to_floor(wall, high)
    is_face = face > 0
    a = c.array()
    a[wall] = walls.cap(shape, seed + 11, number)[wall]
    fronts = walls.front(face, shape, seed + 7, number, high)
    a[is_face] = fronts[is_face]
    c.put(a)
    c.shade_field(np.where(is_face, -np.clip(1.0 - face / 8.0, 0, 1.0), 0))
    a = c.array()
    top = np.zeros_like(wall)
    top[1:] = is_face[1:] & ~is_face[:-1]
    lip = walls.LIP[number]
    for k, colour in enumerate(lip[::-1]):
        rolled = np.zeros_like(top)
        rolled[k:] = top[:top.shape[0] - k]
        a[rolled & wall] = colour
    above = np.zeros_like(top)
    above[:-1] = top[1:]
    a[above & wall] = 18
    # The other sides: a low coping seen from above.
    south = np.zeros_like(wall)
    south[1:] = wall[1:] & ~wall[:-1]
    for k in range(5):
        rolled = np.zeros_like(south)
        rolled[k:] = south[:south.shape[0] - k]
        a[rolled & wall & ~is_face] = lip[0] if k == 0 else (walls.SIDE[number][0] if k < 3 else walls.SIDE[number][1])
    for flip in (False, True):
        m = wall[:, ::-1] if flip else wall
        side = np.zeros_like(m)
        side[:, 1:] = m[:, 1:] & ~m[:, :-1]
        for k in range(4):
            rolled = np.zeros_like(side)
            rolled[:, k:] = side[:, :side.shape[1] - k]
            hit = rolled & m
            hit = hit[:, ::-1] if flip else hit
            a[hit & ~is_face & (a != lip[0])] = lip[0] if k == 0 else walls.SIDE[number][0 if k < 3 else 1]
    c.put(a)

    doors = gen.mine.doors_of(floor, room_id)
    things.wall_dressing(c, room, number, face, doors)
    if not room.get("land_pit"):
        things.landmark(c, room["land"], number)
    things.wall_decor(c, room, number)
    things.doors(c, number, doors)
    light_up(c, room, wall)
    return c, things.foreground(room, number, c.w, c.h, doors)


def light_up(c, room, wall):
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    near = np.full((c.h, c.w), 9.0)
    for x, y, _kind, radius in room["lights"]:
        near = np.minimum(near, np.hypot(xx - x * T - 8, (yy - y * T - 8) * 1.2) / radius)
    field = np.where(near < 0.8, (0.8 - near) * 1.2, 0.0) - np.clip((near - 1.5) * 0.45, 0, 0.8)
    c.shade_field(np.where(wall, field * 0.6, field))


def main():
    asked = sys.argv[1:]
    for sub in ("rooms", "solids"):
        os.makedirs(os.path.join(ROOT, sub), exist_ok=True)
    kinds = set()
    for number, floor in gen.FLOORS.items():
        for room_id, room in floor["rooms"].items():
            kinds.update((k, w, h, number) for k, _x, _y, w, h in room["solid"])
            if asked and room_id not in asked and "F%d" % number not in asked:
                continue
            canvas, front = paint(number, floor, room_id)
            name = "env_ruins_room_%s" % room_id.replace("-", "_").lower()
            canvas.rgba().convert("RGB").save(os.path.join(ROOT, "rooms", name + ".png"))
            front.save(os.path.join(ROOT, "rooms", name + "_front.png"))
    if not asked or "solids" in asked:
        for kind, w, h, number in sorted(kinds):
            things.solid(kind, w, h, number).save(os.path.join(ROOT, "solids", "env_ruins_solid_%s_%dx%d_%d.png" % (kind, w, h, number)))
        for name, picture in things.extras().items():
            picture.save(os.path.join(ROOT, "env_%s.png" % name))


if __name__ == "__main__":
    main()
