#!/usr/bin/env python3
"""D1 (F3): paints every room of the Abandoned Mine from tools/mine/rooms.py.

Per room: assets/environments/mine/rooms/env_mine_room_<id>.png (floor, tall walls, landmark) and
..._front.png (dark things close to the eye). Per free-standing thing that is solid (crates, beds,
ore heaps...): assets/environments/mine/solids/env_mine_solid_<kind>_<w>x<h>.png, sorted with Maren.
ART_BIBLE "Phòng Mỏ (D1)", ASSET-157..159.

Run from the repo root:  python3 tools/pixel_art/paint_mine_rooms.py [room ids... | solids]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
import gen_mine_floors as gen  # noqa: E402
import mine_things as things  # noqa: E402
from mine_canvas import BLACK, CLEAR, Canvas, bayer, fbm, noise, ramp_pick  # noqa: E402

ROOT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "environments", "mine")
T = 16

# Rock of each floor: (cap, face dark to light, lip, front height)
ROCK = {
    1: dict(cap=(18, 18, 18, 18, 17), face=(18, 8, 7, 6, 5), lip=(6, 5), high=44),
    2: dict(cap=(18, 18, 18, 18, 16), face=(18, 16, 15, 33, 13), lip=(13, 11), high=46),
    3: dict(cap=(18, 18, 18), face=(18, 18, 17, 16, 15), lip=(15, 13), high=48),
}


# --- floors -----------------------------------------------------------------------------------------

def floor_picture(kind, shape, seed, number):
    """Index picture of one ground material over the whole room."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    big = fbm(shape, 40, seed)
    fine = fbm(shape, 8, seed + 9)
    rng = np.random.default_rng(seed)
    if kind in ("gravel", "mud", "rock", "ash", "coal", "wetrock"):
        ramp = {"gravel": (8, 8, 7, 7, 6), "mud": (8, 8, 8, 7, 7), "rock": (17, 17, 15, 15, 33), "ash": (17, 17, 16, 15, 15),
                "coal": (18, 18, 17, 17, 16), "wetrock": (16, 16, 15, 15, 33)}[kind]
        if kind == "gravel" and number > 1:
            ramp = (17, 17, 16, 15, 15)
        value = 0.26 + big * 0.42 + fine * 0.22
        a = ramp_pick(value, ramp, 1.0)
        # Pebbles: small lit stones, denser where the ground is rough.
        count = {"gravel": 520, "mud": 90, "rock": 200, "ash": 260, "coal": 420, "wetrock": 240}[kind]
        light, dark = {"gravel": (5, 18), "mud": (6, 18), "rock": (13, 18), "ash": (13, 18), "coal": (15, 18), "wetrock": (13, 18)}[kind]
        if kind == "gravel" and number > 1:
            light = 33
        for _ in range(count * w * h // (640 * 352)):
            px, py = int(rng.integers(3, w - 4)), int(rng.integers(3, h - 4))
            size = int(rng.integers(1, 4))
            if big[py, px] < 0.42 and size > 1:
                continue
            a[py + size - 1, px:px + size + 1] = dark
            a[py:py + size - 1 if size > 1 else py + 1, px:px + size] = light if size < 3 else ramp[-1]
            if size == 3:
                a[py, px:px + 2] = light
        if kind == "wetrock":
            wet = noise(shape, 56, seed + 3) > 0.66
            a[wet] = ramp_pick(value, (16, 16, 23, 15), 0.5)[wet]
            glint = wet & ((yy + (fine * 7).astype(int)) % 9 == 0) & (fine > 0.56)
            a[glint] = 34
        if kind == "ash":
            for _ in range(26):
                px, py = int(rng.integers(4, w - 4)), int(rng.integers(4, h - 4))
                a[py, px] = 2
                a[py, px - 1] = 3
        if kind == "coal":
            for _ in range(70):
                px, py = int(rng.integers(4, w - 4)), int(rng.integers(4, h - 4))
                a[py, px] = 32
        if kind == "mud":
            for _ in range(24):
                px, py = int(rng.integers(8, w - 12)), int(rng.integers(8, h - 8))
                a[py:py + 2, px:px + 5] = 18
                a[py + 2, px + 1:px + 5] = 6
        return a
    if kind == "planks":
        row = yy // 9
        shift = (row * 37) % 71
        board = (xx + shift) // 72
        tone = ((row * 7 + board * 13) % 5) / 5.0
        a = ramp_pick(tone * 0.55 + fine * 0.3 + big * 0.15, {1: (8, 7, 7, 6, 6), 2: (18, 8, 8, 7, 7), 3: (18, 18, 8, 8, 7)}[number], 0.35)
        a[(yy % 9) == 8] = 18
        a[(yy % 9) == 0] = {1: 5, 2: 6, 3: 7}[number]
        a[((xx + shift) % 72 == 0) & (yy % 9 != 8)] = 18
        nails = (((xx + shift) % 72 == 3) | ((xx + shift) % 72 == 69)) & ((yy % 9) == 4)
        a[nails] = 13
        gone = (fbm(shape, 12, seed + 5) > 0.79)
        a[gone & (yy % 9 < 7)] = 18
        return a
    if kind in ("slab", "tile", "emblem"):
        sw, sh = (34, 22) if kind != "tile" else (16, 16)
        row = yy // sh
        shift = (row % 2) * (sw // 2) if kind != "tile" else 0
        col = (xx + shift) // sw
        tone = ((row * 5 + col * 11 + (row * col) % 3) % 7) / 7.0
        warm = number == 1
        ramp = {"slab": (8, 7, 7, 6) if warm else ((16, 15, 15, 33) if number == 2 else (17, 16, 16, 15)), "tile": (17, 16, 15, 15), "emblem": (16, 15, 33)}[kind]
        if kind == "tile":
            tone = np.where((row + col) % 2 == 0, 0.15, 0.7)
        a = ramp_pick(tone * 0.55 + big * 0.3 + fine * 0.2, ramp, 0.35)
        inside_x, inside_y = (xx + shift) % sw, yy % sh
        light = {1: 5, 2: 13, 3: 15}[number]
        a[(inside_y == 1) & (inside_x > 1)] = light
        a[(inside_x == 1) & (inside_y > 1)] = light
        a[(inside_y == 0) | (inside_x == 0)] = 18
        crack = (np.abs(noise(shape, 30, seed + 4) - 0.5) < 0.012) & (big > 0.5)
        a[crack] = 18
        return a
    if kind == "metal":
        px, py = xx % 40, yy % 24
        a = ramp_pick(big * 0.5 + fine * 0.3 + 0.1, (16, 16, 15, 15), 0.4)
        grate = ((xx // 40 + yy // 24) % 3) == 0
        a[grate & ((xx + yy) % 5 == 0)] = 18
        a[grate & ((xx - yy) % 5 == 0)] = 18
        a[(py == 0) | (px == 0)] = 18
        a[(py == 1) | (px == 1)] = 13
        a[((px == 4) | (px == 36)) & ((py == 4) | (py == 20))] = 11
        rust = fbm(shape, 14, seed + 6) > 0.66
        a[rust & (a == 15)] = 6
        a[rust & (a == 16)] = 7
        return a
    if kind == "rug":
        a = np.full(shape, 21, dtype=np.uint8)
        a[(xx + yy) % 16 == 0] = 3
        a[(xx - yy) % 16 == 0] = 3
        return a
    if kind == "moss":
        return ramp_pick(big * 0.5 + fine * 0.6, (22, 22, 22, 22, 26, 14), 0.6)
    raise ValueError(kind)


def patch_mask(shape_desc, shape, ragged, seed):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w]
    if shape_desc[0] == "rect":
        _, x0, y0, x1, y1 = shape_desc
        d = np.minimum(np.minimum(xx - x0 * T, (x1 + 1) * T - 1 - xx), np.minimum(yy - y0 * T, (y1 + 1) * T - 1 - yy)).astype(np.float32)
    else:
        _, cx, cy, rx, ry = shape_desc
        d = (1 - np.sqrt(((xx - (cx + 0.5) * T) / (rx * T)) ** 2 + ((yy - (cy + 0.5) * T) / (ry * T)) ** 2)) * min(rx, ry) * T
    if ragged:
        d = d - (fbm(shape, 14, seed) - 0.35) * 16
    return d >= 0


# --- walls ------------------------------------------------------------------------------------------

def smooth(mask, seed):
    """Tile mask to a softer edge: rounded corners and a slight wobble, never more than 4 px."""
    m = mask.astype(np.float32)
    for _ in range(3):
        p = np.pad(m, 2, mode="edge")
        m = (p[2:-2, 2:-2] + p[:-4, 2:-2] + p[4:, 2:-2] + p[2:-2, :-4] + p[2:-2, 4:]) / 5
    return m > 0.5 + (fbm(mask.shape, 10, seed) - 0.5) * 0.35


def run_to_floor(wall, limit):
    """For wall pixels: how many pixels up from the floor right below them (0 = not within limit)."""
    h, w = wall.shape
    out = np.zeros((h, w), dtype=np.int16)
    count = np.full(w, 9999, dtype=np.int32)
    for y in range(h - 1, -1, -1):
        count = np.where(wall[y], count + 1, 0)
        out[y] = np.where(wall[y] & (count <= limit), count, 0)
    return out


def facets(shape, seed, size=13):
    """Voronoi cells for broken rock: (tone per pixel, is an edge)."""
    h, w = shape
    rng = np.random.default_rng(seed)
    gh, gw = h // size + 3, w // (size + 5) + 3
    jx = (rng.random((gh, gw)) - 0.5) * 0.9
    jy = (rng.random((gh, gw)) - 0.5) * 0.9
    tone = rng.random((gh, gw))
    yy, xx = np.mgrid[0:h, 0:w]
    gx, gy = xx / (size + 5) + 1, yy / size + 1
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    best = np.full(shape, 9.0)
    second = np.full(shape, 9.0)
    pick = np.zeros(shape)
    slope = np.zeros(shape)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = np.clip(ix + dx, 0, gw - 1), np.clip(iy + dy, 0, gh - 1)
            ox, oy = cx + 0.5 + jx[cy, cx] - gx, cy + 0.5 + jy[cy, cx] - gy
            d = np.hypot(ox, oy)
            closer = d < best
            second = np.where(closer, best, np.minimum(second, d))
            pick = np.where(closer, tone[cy, cx], pick)
            slope = np.where(closer, ox + oy, slope)
            best = np.where(closer, d, best)
    return pick, (second - best) < 0.07, slope


def paint_base(number, floor, room_id):
    room = floor["rooms"][room_id]
    w, h = gen.mine.size_of(room)
    seed = sum(ord(c) * (i + 3) * 131 for i, c in enumerate(room_id))
    shape = (h * T, w * T)
    grid = gen.build(floor, room_id)
    for lane in gen.door_tiles(floor, room_id):
        for d in range(0, len(lane), 4):
            tiles = lane[d:d + 4]
            if d > 0 and all(grid[y][x] == " " for x, y in tiles):
                break
            for x, y in tiles:
                grid[y][x] = " "
    tile_wall = np.array([[c == "#" for c in row] for row in grid])
    hard = np.kron(tile_wall, np.ones((T, T), dtype=bool)).astype(bool)
    rough = room.get("rough", 0)
    wall = smooth(hard, seed) if rough else hard.copy()
    if rough == 0:
        wall = smooth(hard, seed) if number != 0 else hard

    canvas = Canvas(w * T, h * T, 18, room_id)
    ground = floor_picture(room["floor"], shape, seed, number)
    for i, (kind, *desc) in enumerate(room["mats"]):
        natural = kind in ("moss", "gravel", "wetrock", "coal", "ash")
        mask = patch_mask(desc, shape, natural, seed + 40 + i)
        picture = floor_picture(kind, shape, seed + 60 + i, number)
        ground[mask] = picture[mask]
        if not natural:
            inner = np.zeros_like(mask)
            inner[2:-2, 2:-2] = mask[2:-2, 2:-2] & mask[:-4, 2:-2] & mask[4:, 2:-2] & mask[2:-2, :-4] & mask[2:-2, 4:]
            ground[mask & ~inner] = 18 if kind != "rug" else 1
    canvas.put(ground)
    if any(m[0] == "emblem" for m in room["mats"]):
        for m in room["mats"]:
            if m[0] == "emblem":
                things.emblem(canvas, m[1:], number)
    things.floor_decor(canvas, room, number)
    for rect in gen.pit_rects(room):
        kind = room["land"][0] if room.get("land_pit") and tuple(room["land"][1:]) == tuple(rect) else "pit"
        things.pit(canvas, kind, *[v * T for v in rect], number)

    # Shade on the floor under the walls: deep under the tall northern face, thin at the sides.
    a = canvas.array()
    field = np.zeros(shape, dtype=np.float32)
    down = np.zeros(shape[1], dtype=np.int32) + 99
    for y in range(shape[0]):
        down = np.where(wall[y], 0, down + 1)
        field[y] -= np.clip(1.9 - down / 9.0, 0, 1.9)
    for direction in (1, -1):
        run = np.zeros(shape[0], dtype=np.int32) + 99
        for x in (range(shape[1]) if direction == 1 else range(shape[1] - 1, -1, -1)):
            run = np.where(wall[:, x], 0, run + 1)
            field[:, x] -= np.clip(0.9 - run / 8.0, 0, 0.9)
    up = np.zeros(shape[1], dtype=np.int32) + 99
    for y in range(shape[0] - 1, -1, -1):
        up = np.where(wall[y], 0, up + 1)
        field[y] -= np.clip(0.6 - up / 6.0, 0, 0.6)
    field[wall] = 0
    canvas.shade_field(field)

    # Rock.
    rock = ROCK[number]
    a = canvas.array()
    high = rock["high"]
    face = run_to_floor(wall, high)
    tone, edge, slope = facets(shape, seed + 7)
    up_ratio = face / high
    value = 0.12 + 0.5 * tone + 0.3 * up_ratio + 0.16 * slope
    face_ramp = rock["face"]
    built = room["floor"] in ("slab", "tile", "planks") and rough == 0
    if built:
        # Dressed stone in courses instead of raw rock.
        yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
        course = np.where(face > 0, face, 0) // 11
        shift = (course % 2) * 13
        cell = (xx + shift) // 26
        value = 0.25 + 0.4 * (((course * 5 + cell * 7) % 6) / 6.0) + 0.25 * up_ratio + 0.12 * fbm(shape, 8, seed)
        edge = (np.where(face > 0, face, 0) % 11 == 0) | ((xx + shift) % 26 == 0)
    painted = ramp_pick(value, face_ramp, 0.4)
    painted[edge] = face_ramp[0]
    is_face = face > 0
    a[wall] = ramp_pick(fbm(shape, 18, seed + 11), rock["cap"], 0.5)[wall]
    a[is_face] = painted[is_face]
    # Foot of the face lies in shadow, its top catches the light.
    a[is_face & (face <= 2)] = 18
    canvas.put(a)
    canvas.shade_field(np.where(is_face, -np.clip(1.4 - face / 7.0, 0, 1.4), 0))
    a = canvas.array()
    top = np.zeros_like(wall)
    top[1:] = is_face[1:] & ~is_face[:-1]
    for k, colour in enumerate(rock["lip"][::-1]):
        rolled = np.zeros_like(top)
        rolled[k:] = top[:top.shape[0] - k]
        a[rolled & wall] = colour
    above = np.zeros_like(top)
    above[:-1] = top[1:]
    a[above & wall] = 18
    # The other sides: a thin lit rim where rock meets floor from the south, east and west.
    south = np.zeros_like(wall)
    south[1:] = wall[1:] & ~wall[:-1]
    a[south] = rock["lip"][0]
    s2 = np.zeros_like(wall)
    s2[1:] = south[:-1] & wall[1:]
    a[s2] = face_ramp[2]
    s3 = np.zeros_like(wall)
    s3[1:] = s2[:-1] & wall[1:]
    a[s3] = face_ramp[1]
    side = np.zeros_like(wall)
    side[:, 1:] |= wall[:, 1:] & ~wall[:, :-1]
    side[:, :-1] |= wall[:, :-1] & ~wall[:, 1:]
    a[side & ~is_face & ~south] = face_ramp[2]
    canvas.put(a)
    return canvas, wall, face, grid


def light_up(canvas, room, number):
    """Baked part of the light: brighter ground near the lights, darker away from all of them."""
    yy, xx = np.mgrid[0:canvas.h, 0:canvas.w]
    near = np.full((canvas.h, canvas.w), 9.0)
    for x, y, _kind, radius in room["lights"]:
        d = np.hypot(xx - x * T - 8, (yy - y * T - 8) * 1.2) / radius
        near = np.minimum(near, d)
    field = np.where(near < 0.75, (0.75 - near) * 1.7, 0.0) - np.clip((near - 1.5) * 0.55, 0, 1.1)
    canvas.shade_field(field)


def paint(number, floor, room_id):
    room = floor["rooms"][room_id]
    canvas, wall, face, grid = paint_base(number, floor, room_id)
    doors = gen.mine.doors_of(floor, room_id)
    things.wall_dressing(canvas, room, number, wall, face, doors)
    if not room.get("land_pit"):
        things.landmark(canvas, room["land"], number)
    things.wall_decor(canvas, room, number)
    things.doors(canvas, number, doors)
    light_up(canvas, room, number)
    front = things.foreground(room, number, canvas.w, canvas.h, doors)
    return canvas, front


def main():
    asked = sys.argv[1:]
    os.makedirs(os.path.join(ROOT, "rooms"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "solids"), exist_ok=True)
    kinds = set()
    for number, floor in gen.FLOORS.items():
        for room_id, room in floor["rooms"].items():
            for kind, _x, _y, w, h in room.get("solid", []):
                kinds.add((kind, w, h, number))
            if asked and room_id not in asked:
                continue
            canvas, front = paint(number, floor, room_id)
            name = "env_mine_room_%s" % room_id.replace("-", "_").lower()
            canvas.rgba().convert("RGB").save(os.path.join(ROOT, "rooms", name + ".png"))
            front.save(os.path.join(ROOT, "rooms", name + "_front.png"))
    if not asked or "solids" in asked:
        things.push_cart().save(os.path.join(ROOT, "env_push_cart.png"))
        things.roof_prop().save(os.path.join(ROOT, "env_roof_prop.png"))
        things.shutter().save(os.path.join(ROOT, "env_door_shutter.png"))
        things.shutter(side=True).save(os.path.join(ROOT, "env_door_shutter_side.png"))
        frames = things.waterwheel_frames()
        strip = Image.new("RGBA", (frames[0].w * len(frames), frames[0].h))
        for i, frame in enumerate(frames):
            strip.paste(frame.rgba(), (i * frame.w, 0))
        strip.save(os.path.join(ROOT, "solids", "env_mine_waterwheel.png"))
        for kind, w, h, number in sorted(kinds):
            things.solid(kind, w, h, number).save(os.path.join(ROOT, "solids", "env_mine_solid_%s_%dx%d_%d.png" % (kind, w, h, number)))


if __name__ == "__main__":
    main()
