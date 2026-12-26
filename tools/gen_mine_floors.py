#!/usr/bin/env python3
"""Writes the three fixed floors of the Abandoned Mine (D1, docs/redesign/MINE_ROOMS.md).

Reads tools/mine/rooms.py (every room: shape, solids with their reason, traps, landmark, intent) and
writes, for every room, scenes/dungeon/mine/floor_N/room_N_XX.tscn (Floor, Walls, Entities), for
every floor data/floors/mine_floor_N.tres (rooms on the grid, doorways), and the design table
docs/redesign/MINE_ROOMS.md. The painted backgrounds come from tools/pixel_art/paint_mine_rooms.py.

Run from the repo root:  python3 tools/gen_mine_floors.py [floor...]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "mine"))
import rooms as mine  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth")
FLOORS = mine.FLOORS
T = 16
# What gen_forest_floors.py changes to write another area with the same writers.
AREA = "mine"
NODE_NAME = "MineRoom"
TILESET = "res://resources/tilesets/mine_placeholder_tileset.tres"

ENTITY_SCENES = {
    "M": ("Mushroom", "res://scenes/items/pickup.tscn"),
    "G": ("Moss", "res://scenes/items/pickup.tscn"),
    "V": ("Vein", "res://scenes/dungeon/ore_vein.tscn"),
    "E": ("Miner", "res://scenes/enemies/hollow_miner.tscn"),
    "B": ("Bats", "res://scenes/enemies/ash_bat_flock.tscn"),
    "T": ("Thrower", "res://scenes/enemies/hollow_thrower.tscn"),
    "C": ("Beetle", "res://scenes/enemies/coal_beetle.tscn"),
    "F": ("Foreman", "res://scenes/enemies/hollow_foreman.tscn"),
}
ITEMS = {"M": "res://data/items/cave_mushroom.tres", "G": "res://data/items/glow_moss.tres"}
ITEM_COUNTS = {}  # pickups lying in clusters (the forest: mushrooms by twos)
WORLD = "res://scenes/dungeon/world/"
PROP_SCRIPTS = {
    "chest": WORLD + "chest.gd", "note": WORLD + "story_note.gd", "altar": WORLD + "silent_altar.gd",
    "lift": WORLD + "lift_station.gd", "stairs": WORLD + "stairs.gd", "lamps": WORLD + "sequence_puzzle.gd",
    "plates": WORLD + "sequence_puzzle.gd", "valves": WORLD + "valve_puzzle.gd", "cart": WORLD + "cart_puzzle.gd",
    "miniboss": WORLD + "mini_boss_spawn.gd", "carving": WORLD + "guild_carving.gd",
    "warmth": WORLD + "warm_spot.gd",
}
PROP_NODE_TYPES = {"chest": "StaticBody2D", "note": "StaticBody2D", "altar": "StaticBody2D", "lift": "StaticBody2D",
                   "stairs": "StaticBody2D", "carving": "StaticBody2D"}
TRAPS = "res://scenes/dungeon/traps/"
TRAP_SCRIPTS = {"cart": TRAPS + "push_cart.gd", "prop": TRAPS + "roof_prop.gd", "gas": TRAPS + "gas_vein.gd",
                "steam": TRAPS + "steam_pipe.gd", "pool": TRAPS + "shallow_pool.gd",
                "keg": "res://scenes/enemies/minibosses/powder_keg.gd"}
TRAP_NAMES = {"cart": "Xe goòng", "prop": "Giàn chống sập", "gas": "Túi khí", "steam": "Ống hơi", "pool": "Vũng nước", "keg": "Thùng thuốc"}


# --- shape ------------------------------------------------------------------------------------------

def inside(shape, x, y):
    if shape[0] == "rect":
        return shape[1] <= x <= shape[3] and shape[2] <= y <= shape[4]
    _, cx, cy, rx, ry = shape
    return ((x + 0.5 - cx - 0.5) / rx) ** 2 + ((y + 0.5 - cy - 0.5) / ry) ** 2 <= 1.0


def door_tiles(floor, room_id, depth=12):
    """Tiles each doorway of the room is cut through, border first (as RoomDungeon._open_door)."""
    w, h = mine.size_of(floor["rooms"][room_id])
    lanes = []
    for side, at, _kind in mine.doors_of(floor, room_id):
        lane = []
        for d in range(depth):
            for i in range(-2, 2):
                lane.append({"W": (d, at + i), "E": (w - 1 - d, at + i), "N": (at + i, d), "S": (at + i, h - 1 - d)}[side])
        lanes.append(lane)
    return lanes


def solid_rects(room):
    """(kind, x, y, w, h) of everything drawn as a thing but solid like a wall."""
    found = [tuple(s) for s in room.get("solid", [])]
    kind, x, y, w, h = room["land"]
    if not room.get("land_pit") and not room.get("land_open"):
        found.append((kind, x, y, w, h))
    return found


def pit_rects(room):
    found = list(room.get("pits", []))
    if room.get("land_pit"):
        found.append(tuple(room["land"][1:]))
    return found


def natural(floor, room_id):
    """Rock (True) / floor (False) grid before things are put in: carved shape with ragged edges."""
    room = floor["rooms"][room_id]
    w, h = mine.size_of(room)
    rng = random.Random("rock:" + room_id)
    rock = [[not any(inside(s, x, y) for s in room["carve"]) for x in range(w)] for y in range(h)]
    for shape in room.get("rock", []):
        for y in range(h):
            for x in range(w):
                rock[y][x] = rock[y][x] or inside(shape, x, y)
    rough = room.get("rough", 0)
    keep = set()
    for lane in door_tiles(floor, room_id):
        keep.update(lane)
    for _, x, y in room["marks"]:
        keep.update((x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
    for _, (x, y), _v in room["props"]:
        keep.update((x + dx, y + dy) for dx in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1, 2))
    for _, x, y, _v in room["traps"]:
        keep.update((x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
    for _pass in range(rough):
        edge = [(x, y) for y in range(1, h - 1) for x in range(1, w - 1) if not rock[y][x] and (x, y) not in keep
                and (rock[y - 1][x] or rock[y + 1][x] or rock[y][x - 1] or rock[y][x + 1])]
        # Ragged in runs of two or three tiles, never single teeth.
        phase = rng.random() * 9
        for x, y in edge:
            calm = 0.7 if y > h - 6 else 0.0
            if math.sin(x * 0.47 + phase) + math.sin(x * 0.23 + y * 0.9 + phase * 2) + rng.random() * 0.4 > 0.75 + calm:
                rock[y][x] = True
    # Smooth: a floor tile walled in on three sides fills up; a lone tooth goes.
    for _ in range(3):
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                around = sum(rock[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if not rock[y][x] and around >= 3 and (x, y) not in keep:
                    rock[y][x] = True
                if rock[y][x] and around <= 1:
                    rock[y][x] = False
    # A wall front needs two tiles of height: thin roofs over a floor row are taken away.
    return rock


def build(floor, room_id):
    """Grid of ' ' floor, '#' rock, 'o' solid thing, '~' pit. Checked: everything can be reached."""
    room = floor["rooms"][room_id]
    w, h = mine.size_of(room)
    rock = natural(floor, room_id)
    grid = [["#" if rock[y][x] else " " for x in range(w)] for y in range(h)]
    for x in range(w):
        grid[0][x] = grid[h - 1][x] = "#"
    for y in range(h):
        grid[y][0] = grid[y][w - 1] = "#"
    for kind, x0, y0, sw, sh in solid_rects(room):
        for y in range(y0, y0 + sh):
            for x in range(x0, x0 + sw):
                grid[y][x] = "o"
    for x0, y0, sw, sh in pit_rects(room):
        for y in range(y0, y0 + sh):
            for x in range(x0, x0 + sw):
                grid[y][x] = "~"
    lanes = door_tiles(floor, room_id)
    opened = [row[:] for row in grid]
    for lane in lanes:
        for d in range(0, len(lane), 4):
            tiles = lane[d:d + 4]
            if d > 0 and all(opened[y][x] == " " for x, y in tiles):
                break
            for x, y in tiles:
                assert opened[y][x] not in "o~", (room_id, "a door opens onto a thing", x, y)
                opened[y][x] = " "
    things = [(m[0], m[1], m[2]) for m in room["marks"]] + [(p[0], p[1][0], p[1][1]) for p in room["props"]] \
        + [(t[0], t[1], t[2]) for t in room["traps"]]
    for name, x, y in things:
        assert opened[y][x] == " ", (room_id, "stands in a wall", name, x, y)
    start = lanes[0][0]
    seen, queue = {start}, [start]
    while queue:
        x, y = queue.pop()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and opened[ny][nx] == " ":
                seen.add((nx, ny))
                queue.append((nx, ny))
    for name, x, y in things:
        assert (x, y) in seen, (room_id, "cannot be reached", name, x, y)
    for lane in lanes:
        assert lane[0] in seen, (room_id, "door cannot be reached", lane[0])
    # Floor nobody can reach is rock.
    for y in range(h):
        for x in range(w):
            if grid[y][x] == " " and (x, y) not in seen:
                grid[y][x] = "#"
    return grid


# --- writing ---------------------------------------------------------------------------------------


def gd(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, tuple):
        return "Vector2(%s, %s)" % value
    if isinstance(value, str):
        return '&"%s"' % value
    raise TypeError(value)


def tile_bytes(cells):
    data = [0, 0]
    for (x, y, ax) in cells:
        for v in (x, y):
            v &= 0xFFFF
            data += [v & 0xFF, v >> 8]
        data += [0, 0, ax, 0, 0, 0, 0, 0]
    return ", ".join(str(b) for b in data)


class Ext:
    def __init__(self):
        self.ids = {}

    def ref(self, path):
        if path not in self.ids:
            stem = os.path.splitext(os.path.basename(path))[0]
            self.ids[path] = "%d_%s" % (len(self.ids) + 1, stem)
        return 'ExtResource("%s")' % self.ids[path]

    def header(self):
        out = []
        for path, rid in self.ids.items():
            if path.endswith(".gd"):
                kind = "Script"
            elif "tileset" in path:
                kind = "TileSet"
            elif path.endswith(".tscn"):
                kind = "PackedScene"
            else:
                kind = "Resource"
            out.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid))
        return out


def prop_value(key, value, ext):
    if key in ("items",):
        return "[%s]" % ", ".join(ext.ref(p) for p in value), "Array[Resource]"
    if key == "counts":
        return "PackedInt32Array(%s)" % ", ".join(str(v) for v in value), None
    if key in ("part_symbols", "solution") and value and isinstance(value[0], int):
        return "PackedInt32Array(%s)" % ", ".join(str(v) for v in value), None
    if key in ("part_offsets", "lever_offsets", "valve_offsets"):
        return "PackedVector2Array(%s)" % ", ".join("%s, %s" % p for p in value), None
    if key in ("grants", "notes"):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % v for v in value), None
    if key in ("trap_scene", "enemy_scene"):
        return ext.ref(value), None
    return gd(value), None


def write_room(floor_number, floor, room_id):
    room = floor["rooms"][room_id]
    w, h = mine.size_of(room)
    grid = build(floor, room_id)
    ext = Ext()
    script = ext.ref("res://scenes/dungeon/mine_room.gd")
    tiles = ext.ref(TILESET)
    floor_cells = [(x, y, 0) for y in range(h) for x in range(w) if grid[y][x] in " ~"]
    walls = [(x, y, 1) for y in range(h) for x in range(w) if grid[y][x] in "#o"]
    body = ['[node name="%s_%s" type="Node2D"]' % (NODE_NAME, room_id), 'script = %s' % script,
            'room_id = &"%s"' % room_id, 'size_tiles = Vector2i(%d, %d)' % (w, h),
            'lights = PackedStringArray(%s)' % ', '.join('"%s %d %d %d"' % (k, x, y, r) for x, y, k, r in room["lights"]),
            'solids = PackedStringArray(%s)' % ', '.join('"%s %d %d %d %d"' % tuple(s) for s in room.get("solid", [])),
            'landmark = "%s %d %d %d %d"' % tuple(room["land"]), '',
            '[node name="Floor" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(floor_cells),
            'tile_set = %s' % tiles, '',
            '[node name="Walls" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(walls),
            'tile_set = %s' % tiles, '',
            '[node name="Entities" type="Node2D" parent="."]', '']
    if room.get("bridges"):
        body.insert(body.index('landmark = "%s %d %d %d %d"' % tuple(room["land"])) + 1, 'bridges = PackedStringArray(%s)' % ', '.join('"%d %d %d %d"' % tuple(b) for b in room["bridges"]))
    counts = {}
    for x0, y0, pw, ph in pit_rects(room):
        counts["pit"] = counts.get("pit", 0) + 1
        body += ['[node name="Pit%d" type="StaticBody2D" parent="Entities"]' % counts["pit"],
                 'position = Vector2(%g, %g)' % ((x0 + pw / 2) * T, (y0 + ph / 2) * T),
                 'script = %s' % ext.ref(TRAPS + "pit.gd"), 'size = Vector2(%d, %d)' % (pw * T, ph * T), '']
    for ch, x, y in room["marks"]:
        counts[ch] = counts.get(ch, 0) + 1
        name, scene = ENTITY_SCENES[ch]
        px, py = x * T + 8, y * T + (8 if ch in ITEMS else 12)
        body.append('[node name="%s%d" parent="Entities" instance=%s]' % (name, counts[ch], ext.ref(scene)))
        body.append('position = Vector2(%d, %d)' % (px, py))
        if ch in ITEMS:
            body.append('item = %s' % ext.ref(ITEMS[ch]))
            if ch in ITEM_COUNTS:
                body.append('count = %d' % ITEM_COUNTS[ch])
        body.append('')
    for kind, (x, y), values in room["props"]:
        counts[kind] = counts.get(kind, 0) + 1
        node_type = PROP_NODE_TYPES.get(kind, "Node2D")
        name = "%s%d" % (kind.capitalize(), counts[kind])
        body.append('[node name="%s" type="%s" parent="Entities"]' % (name, node_type))
        body.append('position = Vector2(%d, %d)' % (x * T + 8, y * T + 12))
        body.append('script = %s' % ext.ref(PROP_SCRIPTS[kind]))
        if kind == "chest" and "flag_id" not in values:
            values = dict(values, flag_id="chest_%s_%d" % (room_id.replace("-", "_").lower(), counts[kind]))
        for key, value in values.items():
            text, _ = prop_value(key, value, ext)
            body.append('%s = %s' % (key, text))
        body.append('')
    for kind, x, y, values in room["traps"]:
        counts["trap"] = counts.get("trap", 0) + 1
        body.append('[node name="Trap%d_%s" type="Node2D" parent="Entities"]' % (counts["trap"], kind))
        body.append('position = Vector2(%d, %d)' % (x * T + 8, y * T + 12))
        body.append('script = %s' % ext.ref(TRAP_SCRIPTS[kind]))
        for key, value in values.items():
            body.append('%s = %s' % (key, gd(value * T) if key == "run" else gd(value)))
        body.append('')
    lines = ['[gd_scene format=3]', ''] + ext.header() + [''] + body
    out_dir = os.path.join(ROOT, "scenes", "dungeon", AREA, "floor_%d" % floor_number)
    os.makedirs(out_dir, exist_ok=True)
    path = "room_%s.tscn" % room_id.replace("-", "_").lower()
    with open(os.path.join(out_dir, path), "w", newline="\n") as f:
        f.write("\n".join(lines))
    return "res://scenes/dungeon/%s/floor_%d/%s" % (AREA, floor_number, path)


def write_floor(number, data):
    ext = Ext()
    ext.ref("res://scripts/data/floor_data.gd")
    ext.ref("res://scripts/data/room_data.gd")
    ext.ref("res://scripts/data/floor_link.gd")
    cells = {}
    subs, room_refs, link_refs = [], [], []
    for room_id, room in data["rooms"].items():
        cell = room["cell"]
        assert cell not in cells, (room_id, "cell taken by", cells.get(cell))
        cells[cell] = room_id
        scene = write_room(number, data, room_id)
        sid = "Room_%s" % room_id.replace("-", "_")
        subs += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = %s' % ext.ref("res://scripts/data/room_data.gd"),
                 'id = &"%s"' % room_id, 'cell = Vector2i(%d, %d)' % cell, 'shift = Vector2i(%d, %d)' % room.get("shift", (0, 0)), 'scene = %s' % ext.ref(scene),
                 'is_boss = %s' % gd(bool(room.get("boss"))), 'is_secret = %s' % gd(bool(room.get("secret"))), '']
        room_refs.append('SubResource("%s")' % sid)
    kinds = {"OPEN": 0, "ONE_WAY": 1, "KEY_GATE": 2, "FLAG_GATE": 3, "SKILL": 4}
    for i, (a, b, kind, key, main) in enumerate(data["links"]):
        ca, cb = data["rooms"][a]["cell"], data["rooms"][b]["cell"]
        assert abs(ca[0] - cb[0]) + abs(ca[1] - cb[1]) == 1, (a, b, "rooms are not neighbours")
        sid = "Link_%d" % i
        subs += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = %s' % ext.ref("res://scripts/data/floor_link.gd"),
                 'a = &"%s"' % a, 'b = &"%s"' % b, 'kind = %d' % kinds[kind]]
        if kind == "SKILL":
            subs.append('obstacle = &"%s"' % key)
        elif key:
            subs.append('key = &"%s"' % key)
        subs += ['main = %s' % gd(main), '']
        link_refs.append('SubResource("%s")' % sid)
    lines = ['[gd_resource type="Resource" script_class="FloorData" format=3]', ''] + ext.header() + [''] + subs
    sources = ", ".join('&"%s": &"%s"' % (k, v) for k, v in data["key_sources"].items())
    lines += ['[resource]', 'script = %s' % ext.ref("res://scripts/data/floor_data.gd"), 'number = %d' % number, 'cell_size = Vector2i(%d, %d)' % (mine.W, mine.H),
              'rooms = Array[ExtResource("2_room_data")]([%s])' % ", ".join(room_refs),
              'links = Array[ExtResource("3_floor_link")]([%s])' % ", ".join(link_refs),
              'entrance = &"%s"' % data["entrance"], 'stairs_down = &"%s"' % data["stairs_down"], "stairs_hearth = %d" % data.get("stairs_hearth", 0),
              'variants = PackedStringArray(%s)' % ", ".join('"%s"' % v for v in data["variants"]),
              'key_sources = Dictionary[StringName, StringName]({%s})' % sources, '']
    # The header must list the scripts first (ids 1-3 are referenced by name above).
    header = ext.header()
    lines = ['[gd_resource type="Resource" script_class="FloorData" format=3]', ''] + header + [''] + subs + lines[len(header) + 3:]
    out_dir = os.path.join(ROOT, "data", "floors")
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "%s_floor_%d.tres" % (AREA, number)), "w", newline="\n") as f:
        f.write("\n".join(lines))
    return cells


def ascii_map(number, data):
    """Grid map of a floor for the report: rooms in cells, = open, | open, : gate/obstacle."""
    cells = {v["cell"]: k for k, v in data["rooms"].items()}
    xs = [c[0] for c in cells]
    ys = [c[1] for c in cells]
    link_at = {}
    for a, b, kind, key, main in data["links"]:
        ca, cb = data["rooms"][a]["cell"], data["rooms"][b]["cell"]
        sym = {"OPEN": None, "ONE_WAY": ">", "KEY_GATE": "X", "FLAG_GATE": "#", "SKILL": "~"}[kind]
        link_at[(min(ca, cb), max(ca, cb))] = (sym, a, b)
    out = []
    for y in range(min(ys), max(ys) + 1):
        line, below = "", ""
        for x in range(min(xs), max(xs) + 1):
            rid = cells.get((x, y))
            line += ("[%-4s]" % rid) if rid else "      "
            right = link_at.get(((x, y), (x + 1, y)))
            line += ("==" if right and right[0] is None else ("%s%s" % (right[0], right[0]) if right else "  "))
            down = link_at.get(((x, y), (x, y + 1)))
            below += ("  ||    " if down and down[0] is None else ("  %s%s    " % (down[0], down[0]) if down else "        "))
        out.append(line.rstrip())
        out.append(below.rstrip())
    return "\n".join(out)


MINE_HEAD = ["# Phòng Mỏ (Lô D1)", "", "> Sinh tự động bởi `tools/gen_mine_floors.py` từ `tools/mine/rooms.py`. Đừng sửa tay.", "",
           "- Mỗi phòng 40 × 22 ô, vừa một màn hình. Phòng Quản Đốc 56 × 32 ô.",
           "- `#` đá, `o` vật cản có lý do, `~` hố (chân không qua, dơi và đá ném qua được), chữ thường là bẫy, chữ hoa là quái và nguyên liệu.",
           "- Chữ cái: E thợ, T kẻ ném đá, C bọ giáp, B bầy dơi, F Quản Đốc, V vỉa than, M nấm, G rêu; `*` đồ vật dùng được (rương, đèn, thang, bàn thờ).", ""]


def write_doc(name="MINE_ROOMS.md", head=None):
    """docs/redesign/<name>: map and intent of every room (generated, do not edit by hand)."""
    solids = {k: v for k, v in mine.SOLID_NAMES.items()}
    out = list(head or MINE_HEAD)
    for number, data in FLOORS.items():
        out += ["## Tầng %d — %s" % (number, data["title"]), "", "```", ascii_map(number, data), "```", "",
                "| Phòng | Tên | Ý đồ | Điểm nhấn | Vật cản | Bẫy dùng được | Vì sao |", "|---|---|---|---|---|---|---|"]
        for room_id, room in data["rooms"].items():
            things = ", ".join(sorted({solids[s[0]] for s in room.get("solid", [])})) or "không"
            traps = ", ".join(sorted({TRAP_NAMES[t[0]] for t in room["traps"]})) or "không"
            out.append("| %s | %s | %s | %s | %s | %s | %s |" % (room_id, room["name"], room["intent"], mine.LAND_NAMES[room["land"][0]], things, traps, room["why"]))
        out.append("")
        for room_id, room in data["rooms"].items():
            grid = build(data, room_id)
            for kind, x, y, _v in room["traps"]:
                grid[y][x] = kind[0]
            for kind, (x, y), _v in room["props"]:
                grid[y][x] = "*"
            for ch, x, y in room["marks"]:
                grid[y][x] = ch
            for lane in door_tiles(data, room_id):
                for x, y in lane[:4]:
                    grid[y][x] = "+"
            out += ["**%s %s**" % (room_id, room["name"]), "```"] + ["".join(row).rstrip() for row in grid] + ["```", ""]
    with open(os.path.join(ROOT, "docs", "redesign", name), "w", newline="\n") as f:
        f.write("\n".join(out))


def main():
    only = [int(a) for a in sys.argv[1:]]
    for number, data in FLOORS.items():
        if only and number not in only:
            continue
        write_floor(number, data)
        print("floor %d: %d rooms" % (number, len(data["rooms"])))
        # No more than two rooms of the same intent in a row on the way (Thanh, D1).
        for a, b, _k, _key, _m in data["links"]:
            for c in [x for l in data["links"] if b in l[:2] for x in l[:2] if x not in (a, b)]:
                kinds = [data["rooms"][r]["intent"] for r in (a, b, c)]
                if len(set(kinds)) == 1:
                    print("  same intent three times: %s-%s-%s %s" % (a, b, c, kinds[0]))


if __name__ == "__main__":
    main()
    write_doc()
