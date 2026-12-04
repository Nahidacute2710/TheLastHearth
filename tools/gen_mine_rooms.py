#!/usr/bin/env python3
"""Writes the hand-designed mine room templates (L1, VS-C) as Godot scenes.

Each room is 24 x 16 tiles (16 px). Legend:
  #  wall            .  floor
  M  Cave Mushroom   V  coal vein spot   G  Glowing Moss (L5)
  E  Hollow Miner    B  Ash Bat (one flock of 3)   T  Hollow Thrower   C  Coal Beetle
  F  Hollow Foreman (boss, only in the "boss" room, which the game adds behind the deepest room)
Door zones must stay floor on the inside: row 1 and row 14 at columns 10-13, column 1 and
column 22 at rows 6-9. The generator in the game opens the border wall there when a neighbour
room is connected.

Run from the repo root:  python3 tools/gen_mine_rooms.py
The .tscn files it writes are the source of truth afterwards: running it again overwrites edits
made in the Godot editor. Only the Python standard library is used.
"""
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth")
OUT_DIR = os.path.join(ROOT, "scenes", "dungeon", "rooms")
W, H = 24, 16

# id: (coal_rich, rows)
ROOMS = {
    "start": (False, [
        "########################",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..........M...........#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "########################",
    ]),
    "hall": (False, [
        "########################",
        "#......................#",
        "#......................#",
        "#....##..........##....#",
        "#....##....T.....##....#",
        "#......................#",
        "#..........M...........#",
        "#......................#",
        "#.....B................#",
        "#......................#",
        "#..............V.......#",
        "#....##..........##....#",
        "#....##....E.....##....#",
        "#......................#",
        "#......................#",
        "########################",
    ]),
    "pillars": (False, [
        "########################",
        "#......................#",
        "#......................#",
        "#...#...#......#...#...#",
        "#......................#",
        "#........T.........M...#",
        "#......................#",
        "#...#...#......#...#...#",
        "#......................#",
        "#......E...............#",
        "#......................#",
        "#...#...#......#...#...#",
        "#.........V............#",
        "#.................T....#",
        "#......................#",
        "########################",
    ]),
    "crossroads": (False, [
        "########################",
        "#######..........#######",
        "#######..........#######",
        "#######..........#######",
        "#######....M.....#######",
        "#......................#",
        "#..........B...........#",
        "#......................#",
        "#....E.................#",
        "#......................#",
        "#......................#",
        "#######..........#######",
        "#######....V.....#######",
        "#######.......C..#######",
        "#######..........#######",
        "########################",
    ]),
    "cavern": (False, [
        "########################",
        "###..................###",
        "##...................###",
        "#.....###.........M...##",
        "#....#####.............#",
        "#.....###.....B........#",
        "#......................#",
        "#..........##..........#",
        "#.........####....C....#",
        "#..E.......##..........#",
        "#......................#",
        "##.....V..........###..#",
        "###..............#####.#",
        "####........E.....###..#",
        "#####..................#",
        "########################",
    ]),
    "split": (False, [
        "########################",
        "#......................#",
        "#......................#",
        "#...####......####.....#",
        "#...#..M.......T.#.....#",
        "#...#............#.....#",
        "#......................#",
        "#...........C..........#",
        "#......................#",
        "#......................#",
        "#...#............#.....#",
        "#...#....V.......#.....#",
        "#...####......####.....#",
        "#......B...............#",
        "#......................#",
        "########################",
    ]),
    "ring": (False, [
        "########################",
        "#......................#",
        "#......................#",
        "#..T.................M.#",
        "#.......####..####.....#",
        "#.......#........#.....#",
        "#.......#...C....#.....#",
        "#.......#........#.....#",
        "#.......#....V...#.....#",
        "#.......#........#.....#",
        "#.......####..####.....#",
        "#......................#",
        "#.................E....#",
        "#......................#",
        "#......................#",
        "########################",
    ]),
    "nooks": (False, [
        "########################",
        "#.....#..........#.....#",
        "#.....#..........#.....#",
        "#..V..#....T.....#..V..#",
        "#.....#..........#.....#",
        "#.....###......###.....#",
        "#......................#",
        "#......................#",
        "#..........M...........#",
        "#......................#",
        "#.....###......###.....#",
        "#.....#..........#.....#",
        "#..B..#..........#.....#",
        "#.....#.....T....#..V..#",
        "#.....#..........#.....#",
        "########################",
    ]),
    "coal_seam": (True, [
        "########################",
        "#......................#",
        "#..V..............V....#",
        "#......................#",
        "#....C.........T.......#",
        "#.......##....##.......#",
        "#......................#",
        "#.......M..............#",
        "#..........E...........#",
        "#......................#",
        "#.......##....##.......#",
        "#....C.........B.......#",
        "#......................#",
        "#..V..............V....#",
        "#......................#",
        "########################",
    ]),
}

ROOMS["boss"] = (False, [
    "########################",
    "#......................#",
    "#......................#",
    "#...##............##...#",
    "#...##............##...#",
    "#......................#",
    "#......................#",
    "#..........F...........#",
    "#......................#",
    "#......................#",
    "#......................#",
    "#...##............##...#",
    "#...##............##...#",
    "#......................#",
    "#......................#",
    "########################",
])

# L5: Glowing Moss grows in some rooms (one clump each). Kept apart from the ASCII so the room
# shapes stay easy to read; each spot must be floor.
MOSS_SPOTS = {"hall": (20, 13), "cavern": (2, 6), "ring": (3, 13), "nooks": (2, 2)}

DOOR_CELLS = [(x, 1) for x in range(10, 14)] + [(x, H - 2) for x in range(10, 14)] \
    + [(1, y) for y in range(6, 10)] + [(W - 2, y) for y in range(6, 10)]

ENTITY_SCENES = {
    "M": ("pickup", "res://scenes/items/pickup.tscn"),
    "G": ("pickup", "res://scenes/items/pickup.tscn"),
    "V": ("vein", "res://scenes/dungeon/ore_vein.tscn"),
    "E": ("miner", "res://scenes/enemies/hollow_miner.tscn"),
    "B": ("bats", "res://scenes/enemies/ash_bat_flock.tscn"),
    "T": ("thrower", "res://scenes/enemies/hollow_thrower.tscn"),
    "C": ("beetle", "res://scenes/enemies/coal_beetle.tscn"),
    "F": ("foreman", "res://scenes/enemies/hollow_foreman.tscn"),
}
# Moss clumps hold 1 (about 2.5 moss per run with 4 of 8 rooms growing it) 🧪.
ITEM_COUNTS = {"G": 1}
ITEMS = {"M": "res://data/items/cave_mushroom.tres", "G": "res://data/items/glow_moss.tres"}
NAMES = {"M": "Mushroom", "G": "Moss", "V": "Vein", "E": "Miner", "B": "Bats", "T": "Thrower", "C": "Beetle", "F": "Foreman"}


def tile_bytes(cells):
    data = [0, 0]
    for (x, y, ax) in cells:
        for v in (x, y):
            v &= 0xFFFF
            data += [v & 0xFF, v >> 8]
        data += [0, 0, ax, 0, 0, 0, 0, 0]
    return ", ".join(str(b) for b in data)


def check(room_id, rows):
    assert len(rows) == H, room_id
    for y, row in enumerate(rows):
        assert len(row) == W, (room_id, y, len(row))
        assert row[0] == "#" and row[-1] == "#", (room_id, y)
    assert rows[0] == "#" * W and rows[-1] == "#" * W, room_id
    for (x, y) in DOOR_CELLS:
        assert rows[y][x] != "#", (room_id, "door zone blocked", x, y)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "V":
                for (dx, dy) in [(-1, 0), (-2, 0), (0, -1)]:
                    assert rows[y + dy][x + dx] != "#", (room_id, "vein needs room to mine", x, y)


def write_room(room_id, coal_rich, rows):
    check(room_id, rows)
    if room_id in MOSS_SPOTS:
        mx, my = MOSS_SPOTS[room_id]
        assert rows[my][mx] == ".", (room_id, "moss spot is not floor", mx, my)
        rows = rows[:my] + [rows[my][:mx] + "G" + rows[my][mx + 1:]] + rows[my + 1:]
    floor, walls, entities = [], [], []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "#":
                walls.append((x, y, 1))
            else:
                floor.append((x, y, 0))
            if ch in ENTITY_SCENES:
                entities.append((ch, x, y))
    used = sorted({ENTITY_SCENES[ch][1] for ch, _, _ in entities} | {ITEMS[ch] for ch, _, _ in entities if ch in ITEMS})
    ext = {"res://scenes/dungeon/mine_room.gd": "1_script", "res://resources/tilesets/mine_placeholder_tileset.tres": "2_tiles"}
    for i, path in enumerate(used):
        ext[path] = "%d_%s" % (i + 3, os.path.splitext(os.path.basename(path))[0])
    lines = ['[gd_scene format=3]', '']
    for path, rid in ext.items():
        kind = "Script" if path.endswith(".gd") else ("TileSet" if "tileset" in path else ("PackedScene" if path.endswith(".tscn") else "Resource"))
        lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid))
    lines += ['', '[node name="MineRoom_%s" type="Node2D"]' % room_id, 'script = ExtResource("1_script")',
              'room_id = &"%s"' % room_id, 'coal_rich = %s' % ("true" if coal_rich else "false"), '',
              '[node name="Floor" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(floor),
              'tile_set = ExtResource("2_tiles")', '',
              '[node name="Walls" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(walls),
              'tile_set = ExtResource("2_tiles")', '',
              '[node name="Entities" type="Node2D" parent="."]', '']
    counts = {}
    for ch, x, y in entities:
        counts[ch] = counts.get(ch, 0) + 1
        name = "%s%d" % (NAMES[ch], counts[ch])
        # Pickups and veins sit on the tile centre; bodies stand with their feet low in the tile.
        px, py = x * 16 + 8, y * 16 + (8 if ch in ITEMS else 12)
        lines.append('[node name="%s" parent="Entities" instance=ExtResource("%s")]' % (name, ext[ENTITY_SCENES[ch][1]]))
        lines.append('position = Vector2(%d, %d)' % (px, py))
        if ch in ITEMS:
            lines.append('item = ExtResource("%s")' % ext[ITEMS[ch]])
            if ch in ITEM_COUNTS:
                lines.append('count = %d' % ITEM_COUNTS[ch])
        lines.append('')
    os.makedirs(OUT_DIR, exist_ok=True)
    with open(os.path.join(OUT_DIR, "mine_room_%s.tscn" % room_id), "w", newline="\n") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    for room_id, (coal_rich, rows) in ROOMS.items():
        write_room(room_id, coal_rich, rows)
    print("wrote %d rooms to %s" % (len(ROOMS), OUT_DIR))
