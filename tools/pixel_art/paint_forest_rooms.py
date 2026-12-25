#!/usr/bin/env python3
"""D2 (E): paints every room of the Ash Forest from tools/forest/rooms.py.

Per room: assets/environments/forest/rooms/env_forest_room_<id>.png (ground, trees, landmark) and
..._front.png (branches close to the eye). Per solid thing standing in a room:
assets/environments/forest/solids/env_forest_solid_<kind>_<w>x<h>_<floor>.png, sorted with Maren.
ART_BIBLE "Phòng Rừng (D2)".

Run from the repo root:  python3 tools/pixel_art/paint_forest_rooms.py [room ids... | solids]
"""
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
sys.dont_write_bytecode = True
import gen_forest_floors as area  # noqa: E402
import forest_things as things  # noqa: E402
import paint_mine_rooms as mine_paint  # noqa: E402
from forest_canvas import WOODS, bush, ground, tree  # noqa: E402
from mine_canvas import BLACK, Canvas, fbm, ramp_pick  # noqa: E402

gen = area.gen
ROOT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "environments", "forest")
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


def soft(mask, seed):
    """The edge of the thicket: rounded, frayed, at most half a tile off the collision."""
    m = mask.astype(np.float32)
    for _ in range(5):
        p = np.pad(m, 3, mode="edge")
        m = (p[3:-3, 3:-3] + p[:-6, 3:-3] + p[6:, 3:-3] + p[3:-3, :-6] + p[3:-3, 6:]) / 5
    return m > 0.5 + (fbm(mask.shape, 12, seed) - 0.5) * 0.6


def distance(mask, limit=90):
    """Steps (px, city block) from each True pixel to the nearest False one."""
    out = np.where(mask, limit, 0).astype(np.int32)
    for y in range(1, out.shape[0]):
        out[y] = np.minimum(out[y], out[y - 1] + 1)
    for y in range(out.shape[0] - 2, -1, -1):
        out[y] = np.minimum(out[y], out[y + 1] + 1)
    for x in range(1, out.shape[1]):
        out[:, x] = np.minimum(out[:, x], out[:, x - 1] + 1)
    for x in range(out.shape[1] - 2, -1, -1):
        out[:, x] = np.minimum(out[:, x], out[:, x + 1] + 1)
    return out


def paint(number, floor, room_id):
    room = floor["rooms"][room_id]
    w, h = gen.mine.size_of(room)
    shape = (h * T, w * T)
    seed = sum(ord(ch) * (i + 3) * 131 for i, ch in enumerate(room_id))
    rng = random.Random("trees:" + room_id)
    grid = open_grid(floor, room_id)
    tiles = np.array([[ch == "#" for ch in row] for row in grid])
    wall = soft(np.kron(tiles, np.ones((T, T), dtype=bool)).astype(bool), seed)
    c = Canvas(w * T, h * T, BLACK, room_id)
    base = ground(room["floor"], shape, seed, number)
    for i, (kind, *desc) in enumerate(room["mats"]):
        built = kind in ("cobble", "path", "boards")
        mask = mine_paint.patch_mask(desc, shape, True, seed + 40 + i)
        base[mask] = ground(kind, shape, seed + 60 + i, number)[mask]
        if kind == "boards":
            rim = mask & ~np.roll(mask, -3, axis=0)
            base[rim] = 18
        elif not built:
            edge = mask & ~np.roll(mask, 1, axis=0)
            base[edge] = 16
    c.put(base)
    things.pits(c, room, number, gen.pit_rects(room))
    # Deep under the northern trees, thin along the others.
    field = np.zeros(shape, dtype=np.float32)
    down = np.zeros(shape[1], dtype=np.int32) + 99
    for y in range(shape[0]):
        down = np.where(wall[y], 0, down + 1)
        field[y] -= np.clip(1.5 - down / 11.0, 0, 1.5)
    near = distance(~wall, 40)
    field -= np.clip(0.9 - near / 9.0, 0, 0.9)
    # Dapples: what is left of the canopy moves over the ground.
    field -= np.clip((fbm(shape, 34, seed + 21) - 0.56) * {1: 2.0, 2: 2.0, 3: 3.5, 4: 3.5}[number], 0, 0.9)
    field[wall] = 0
    c.shade_field(field)
    things.floor_decor(c, room, number)

    # The thicket: undergrowth, then trunks from the back to the front.
    deep = distance(wall)
    a = c.array()
    under = ramp_pick(fbm(shape, 14, seed + 3) * 0.9 - np.clip(deep / 80.0, 0, 0.6) + 0.1, WOODS[number]["deep"], 0.8)
    a[wall] = under[wall]
    c.put(a)
    keep = [(at * T, side) for side, at, _k in gen.mine.doors_of(floor, room_id)]
    land = room["land"]
    lx0, lx1 = (land[1] - 1) * T, (land[1] + land[3] + 1) * T
    ly1 = (land[2] + land[4]) * T
    plants = []
    for ty in range(h + 1):
        for tx in range(-1, w + 1):
            x = tx * T + rng.randrange(T)
            y = ty * T + rng.randrange(T)
            if not (0 <= x < shape[1] and 0 <= y < shape[0]) or not wall[y, x]:
                continue
            if not room.get("land_pit") and lx0 < x < lx1 and ly1 - 14 < y < ly1 + 4:
                continue
            free_below = next((k for k in range(1, 70) if y + k < shape[0] and not wall[y + k, x]), 99)
            free_above = next((k for k in range(1, 50) if y - k >= 0 and not wall[y - k, x]), 99)
            plants.append((y, x, free_below, free_above, int(deep[y, x])))
    for y, x, below, above, d in sorted(plants):
        roll = rng.random()
        if above < 34:
            # South of the clearing: only low brush, never over the floor by more than a few pixels.
            if roll < 0.75:
                r = min(5 + rng.random() * 7, above * 0.8 + 3)
                bush(c, x, y + 4, r, number, rng, dim=0 if above < 16 else 1)
            continue
        dim = 0 if below < 26 or d < 14 else 1
        if roll < (0.62 if dim == 0 else 0.5):
            tall = (46 + rng.random() * 34) * (1.0 if number != 4 else 1.15)
            wide = {1: 7, 2: 6, 3: 11, 4: 12}[number] + rng.random() * 5
            if above < 99:
                tall = min(tall, above + 2)
            if tall > 20:
                tree(c, x, y, tall, wide, number, rng, dim=dim)
        elif roll < 0.9:
            bush(c, x, y, 6 + rng.random() * 6, number, rng, dim=dim)
    # Tufts along the foot of the trees, so ground and thicket grow into each other.
    a = c.array()
    if number >= 3:
        # Leaves on moss: a dark line under the thicket keeps the trail's edge readable (D2.1).
        a[wall & (deep <= 3)] = BLACK
    edge = ~wall & (near < 5)
    ys, xs = np.nonzero(edge)
    for i in rng.sample(range(len(ys)), min(len(ys) // 12, 420)):
        n = rng.randrange(2, 6)
        ramp = WOODS[number]["brush"]
        for k in range(n):
            if ys[i] - k >= 0:
                a[ys[i] - k, min(xs[i] + (k * (1 if i % 2 else -1)) // 3, shape[1] - 1)] = ramp[min(k, 2)]
    c.put(a)
    if not room.get("land_pit"):
        things.landmark(c, land, number)
    things.wall_decor(c, room, number)
    things.doors(c, number, gen.mine.doors_of(floor, room_id))
    light_up(c, room, wall, {1: 0.8, 2: 1.4, 3: 1.2, 4: 0.55}[number])
    return c, things.foreground(room, number, c.w, c.h, keep, wall)


def light_up(c, room, wall, power):
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    near = np.full((c.h, c.w), 9.0)
    for x, y, _kind, radius in room["lights"]:
        near = np.minimum(near, np.hypot(xx - x * T - 8, (yy - y * T - 8) * 1.2) / radius)
    field = np.where(near < 0.8, (0.8 - near) * power, 0.0) - np.clip((near - 1.6) * 0.5, 0, 0.9)
    c.shade_field(np.where(wall, field * 0.6, field))


def main():
    asked = sys.argv[1:]
    for sub in ("rooms", "solids"):
        os.makedirs(os.path.join(ROOT, sub), exist_ok=True)
    kinds = set()
    for number, floor in gen.FLOORS.items():
        for room_id, room in floor["rooms"].items():
            kinds.update((k, w, h, number) for k, _x, _y, w, h in room["solid"])
            if asked and room_id not in asked:
                continue
            canvas, front = paint(number, floor, room_id)
            name = "env_forest_room_%s" % room_id.replace("-", "_").lower()
            canvas.rgba().convert("RGB").save(os.path.join(ROOT, "rooms", name + ".png"))
            front.save(os.path.join(ROOT, "rooms", name + "_front.png"))
    if not asked or "solids" in asked:
        for kind, w, h, number in sorted(kinds):
            things.solid(kind, w, h, number).save(os.path.join(ROOT, "solids", "env_forest_solid_%s_%dx%d_%d.png" % (kind, w, h, number)))
        things.dead_tree().save(os.path.join(ROOT, "env_forest_dead_tree.png"))
        things.root_shutter().save(os.path.join(ROOT, "env_root_shutter.png"))
        things.root_shutter(side=True).save(os.path.join(ROOT, "env_root_shutter_side.png"))


if __name__ == "__main__":
    main()
