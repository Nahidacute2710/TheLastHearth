#!/usr/bin/env python3
"""Writes the hand-designed Ash Forest room templates (R1, Lô Rừng Tro) as Godot scenes.

Same grid and door rules as the mine (tools/gen_mine_rooms.py): each room is 24 x 16 tiles (16 px),
door zones stay open on the inside (row 1 and row 14 at columns 10-13, column 1 and column 22 at
rows 6-9). Rooms use scenes/dungeon/mine_room.gd and the forest tileset (tile 0 ground, tile 1 tree).
Legend:
  #  tree (blocks walking, sight and charges)   .  ground
  L  lantern (light it with 1 Ember Coal: the whole room stays lit for the run)
  W  Ash Wolf pack (R2)   O  Hollow Root (R2)   S  Ash Wisp (R2)
  K  fallen trunk, Ash Wood (R3)   Y  Night Berry bush (R3)
  A  Ash Antler (boss, only in the "boss" room, R4)
Letters whose scene does not exist yet are skipped, so the generator can run at every step.

Run from the repo root:  python3 tools/gen_forest_rooms.py
The .tscn files it writes are the source of truth afterwards. Only the standard library is used.
"""
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth")
OUT_DIR = os.path.join(ROOT, "scenes", "dungeon", "forest_rooms")
W, H = 24, 16

ROOMS = {
    "start": [
        "########################",
        "#......................#",
        "#......................#",
        "#......##.........##...#",
        "#......##.........##...#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#.....##.......Y.......#",
        "#.....##...............#",
        "#..................##..#",
        "#..................##..#",
        "#......................#",
        "########################",
    ],
    "glade": [
        "########################",
        "#.##...............###.#",
        "#.#.....................",
        "#.......#.......#......#",
        "#...........L..........#",
        "#....#...........#.....#",
        "#.........W............#",
        "#......................#",
        "#.....Y................#",
        "#..............K.......#",
        "#....#...........#.....#",
        "#.......#.......#......#",
        "#..........S...........#",
        "#.#..................#.#",
        "#.##................##.#",
        "########################",
    ],
    "thicket": [
        "########################",
        "#..##.#..........#.##..#",
        "#..##.#....L.....#.##..#",
        "#.....#..........#.....#",
        "#.#####..####..#####.#.#",
        "#.#.................##.#",
        "#.......W..............#",
        "#..#####..######..###..#",
        "#..#....................",
        "#......................#",
        "#..#...#..........#....#",
        "#.#...........O......#.#",
        "#.#..####..........###.#",
        "#..Y..#..........#.....#",
        "#.....#..........#..K..#",
        "########################",
    ],
    "deadfall": [
        "########################",
        "#.......#..........#...#",
        "#..K....#....K.....#...#",
        "#.......#..........#.L.#",
        "#..###..##.......###...#",
        "#..###.................#",
        "#......................#",
        "#.........W....S.......#",
        "#......................#",
        "#......................#",
        "#...###.........###....#",
        "#...###..Y......###....#",
        "#.......#........#.....#",
        "#.......#........#..K..#",
        "#.......#........#.....#",
        "########################",
    ],
    "berry_hollow": [
        "########################",
        "####.....#.......#######",
        "###..Y...#........######",
        "##.......#.........#####",
        "#.....####..L.......####",
        "#......................#",
        "#...........S..........#",
        "#......................#",
        "#.....O................#",
        "#......................#",
        "#.....####..........Y..#",
        "##......#..........#####",
        "###..K..#.........######",
        "####....#........#######",
        "#####...#.......########",
        "########################",
    ],
    "twin_paths": [
        "########################",
        "#......................#",
        "#.L..#..#......#..#....#",
        "#....#..#......#..#.Y..#",
        "#....####......####....#",
        "#......................#",
        "#....W.................#",
        "#.......#......#.......#",
        "#.......#..O...#.......#",
        "#.......#......#.......#",
        "#....####......####....#",
        "#....#..#......#..#....#",
        "#..K.#..#...S..#..#....#",
        "#....#..#......#..#....#",
        "#......................#",
        "########################",
    ],
    "stump_ring": [
        "########################",
        "#......................#",
        "#..Y...........K.......#",
        "#.......###..###.......#",
        "#......#.........#.....#",
        "#.....#....L......#....#",
        "#.....#...........#....#",
        "#.........O.............",
        "#.....#...........#....#",
        "#.....#...........#....#",
        "#......#.........#.....#",
        "#.......###..###.......#",
        "#..S...................#",
        "#................W.....#",
        "#......................#",
        "########################",
    ],
    "burnt_grove": [
        "########################",
        "#..#...#..........#....#",
        "#......................#",
        "#....#....#.....#..L...#",
        "#.#........K...........#",
        "#......#.....#......#..#",
        "#..S...................#",
        "#.........#.....W......#",
        "#....#.................#",
        "#.............#.....#..#",
        "#.#.....#..............#",
        "#.....Y.....#.....S....#",
        "#..#...............#...#",
        "#......#.....#.........#",
        "#...#.............#....#",
        "########################",
    ],
    "root_den": [
        "########################",
        "##..#..............#..##",
        "#.......####.####......#",
        "#..L...#.........#.....#",
        "#.....#...........#..K.#",
        "#....#.............#...#",
        "#....#.......O.....#...#",
        "#......................#",
        "#....#.............#...#",
        "#....#.....O.......#...#",
        "#.....#...........#....#",
        "#..Y...#.........#..W..#",
        "#.......####.####......#",
        "##..#..............#..##",
        "#......................#",
        "########################",
    ],
}

# Boss clearing (R4): wide open ground with a few lone trees the Antler can charge into.
ROOMS["boss"] = [
    "########################",
    "#......................#",
    "#......................#",
    "#...#..............#...#",
    "#......................#",
    "#......................#",
    "#......................#",
    "#...........A..........#",
    "#......................#",
    "#......................#",
    "#......................#",
    "#...#..............#...#",
    "#......................#",
    "#......................#",
    "#......................#",
    "########################",
]

DOOR_CELLS = [(x, 1) for x in range(10, 14)] + [(x, H - 2) for x in range(10, 14)] \
    + [(1, y) for y in range(6, 10)] + [(W - 2, y) for y in range(6, 10)]

SCENES = {
    "L": ("lantern", "res://scenes/dungeon/lantern.tscn"),
    "W": ("wolves", "res://scenes/enemies/ash_wolf_pack.tscn"),
    "O": ("root", "res://scenes/enemies/hollow_root.tscn"),
    "S": ("wisp", "res://scenes/enemies/ash_wisp.tscn"),
    "K": ("trunk", "res://scenes/dungeon/ash_trunk.tscn"),
    "Y": ("bush", "res://scenes/dungeon/berry_bush.tscn"),
    "A": ("antler", "res://scenes/enemies/ash_antler.tscn"),
}
NAMES = {"L": "Lantern", "W": "Wolves", "O": "Root", "S": "Wisp", "K": "Trunk", "Y": "Bush", "A": "Antler"}
# Bodies stand with their feet low in the tile; props sit on the tile centre.
FEET = {"W", "O", "S", "A", "L"}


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
    assert rows[0] == "#" * W and rows[-1] == "#" * W, room_id
    for y, row in enumerate(rows):
        # Side walls; a "." in the border is a gap the generator closes again (kept for readability).
        assert row[0] == "#", (room_id, y)
    for (x, y) in DOOR_CELLS:
        assert rows[y][x] != "#", (room_id, "door zone blocked", x, y)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in "KYL":
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1)]:
                    assert rows[y + dy][x + dx] != "#", (room_id, "prop needs room around it", ch, x, y)


def check_connected(room_id, rows):
    """Every ground tile can be reached from the top door (the layout test checks whole runs too)."""
    solid = [[ch == "#" or x in (0, W - 1) or y in (0, H - 1) for x, ch in enumerate(row)] for y, row in enumerate(rows)]
    seen, todo = {(11, 1)}, [(11, 1)]
    while todo:
        x, y = todo.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if 0 <= n[0] < W and 0 <= n[1] < H and not solid[n[1]][n[0]] and n not in seen:
                seen.add(n)
                todo.append(n)
    ground = {(x, y) for y in range(H) for x in range(W) if not solid[y][x]}
    assert ground <= seen, (room_id, "unreachable ground", sorted(ground - seen)[:5])


def exists(res_path):
    return os.path.exists(os.path.join(ROOT, res_path[len("res://"):]))


def write_room(room_id, rows):
    check(room_id, rows)
    check_connected(room_id, rows)
    floor, walls, entities = [], [], []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            border = x in (0, W - 1) or y in (0, H - 1)
            if ch == "#" or border:
                walls.append((x, y, 1))
            else:
                floor.append((x, y, 0))
            if ch in SCENES and exists(SCENES[ch][1]):
                entities.append((ch, x, y))
    used = sorted({SCENES[ch][1] for ch, _, _ in entities})
    ext = {"res://scenes/dungeon/mine_room.gd": "1_script", "res://resources/tilesets/forest_placeholder_tileset.tres": "2_tiles"}
    for i, path in enumerate(used):
        ext[path] = "%d_%s" % (i + 3, os.path.splitext(os.path.basename(path))[0])
    lines = ['[gd_scene format=3]', '']
    for path, rid in ext.items():
        kind = "Script" if path.endswith(".gd") else ("TileSet" if "tileset" in path else "PackedScene")
        lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid))
    lines += ['', '[node name="ForestRoom_%s" type="Node2D"]' % room_id, 'script = ExtResource("1_script")',
              'room_id = &"%s"' % room_id, '',
              '[node name="Floor" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(floor),
              'tile_set = ExtResource("2_tiles")', '',
              '[node name="Walls" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(walls),
              'tile_set = ExtResource("2_tiles")', '',
              '[node name="Entities" type="Node2D" parent="."]', '']
    counts = {}
    for ch, x, y in entities:
        counts[ch] = counts.get(ch, 0) + 1
        px, py = x * 16 + 8, y * 16 + (12 if ch in FEET else 8)
        lines.append('[node name="%s%d" parent="Entities" instance=ExtResource("%s")]' % (NAMES[ch], counts[ch], ext[SCENES[ch][1]]))
        lines.append('position = Vector2(%d, %d)' % (px, py))
        lines.append('')
    os.makedirs(OUT_DIR, exist_ok=True)
    with open(os.path.join(OUT_DIR, "forest_room_%s.tscn" % room_id), "w", newline="\n") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    for room_id, rows in ROOMS.items():
        write_room(room_id, rows)
    print("wrote %d rooms to %s" % (len(ROOMS), OUT_DIR))
