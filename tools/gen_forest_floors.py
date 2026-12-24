#!/usr/bin/env python3
"""Writes the three fixed floors of the Ash Forest (C5.1, docs/redesign/MINE_LEVEL_DESIGN.md §7).

Same grid, door zones and FloorData format as the mine (tools/gen_mine_floors.py, whose writing
helpers this reuses): every room becomes scenes/dungeon/forest/floor_N/room_rN_XX.tscn (24 x 16
tiles of the forest tileset: tile 0 ground, tile 1 tree) and every floor data/floors/forest_floor_N.tres.
Room ids start with "R" (R1-04) so run-memory keys never clash with the mine's.

Legend in the marks: W Ash Wolf pack, O Hollow Root, S Ash Wisp, K fallen trunk (Ash Wood),
Y Night Berry bush, L lantern (1 Ember Coal lights the room through the fog), A Ash Antler (boss).

Run from the repo root:  python3 tools/gen_forest_floors.py
The scenes are the source of truth afterwards. Only the Python standard library is used.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_mine_floors as mine  # noqa: E402  (gd, tile_bytes, Ext, prop_value)

ROOT = mine.ROOT
W, H, T = mine.W, mine.H, mine.T
TILESET = "res://resources/tilesets/forest_placeholder_tileset.tres"
# Folder / file / node prefix of the area (tools/gen_ruins_floors.py reuses the writers below).
AREA = "forest"

BASES = {
    "trail": [
        "########################",
        "#......................#",
        "#..##..............##..#",
        "#..##......##......##..#",
        "#..........##..........#",
        "#......................#",
        "#......................#",
        "#.....#..........#.....#",
        "#.....#..........#.....#",
        "#......................#",
        "#......................#",
        "#..........##..........#",
        "#..##......##......##..#",
        "#..##..............##..#",
        "#......................#",
        "########################",
    ],
    "grove": [
        "########################",
        "#......................#",
        "#.###..............###.#",
        "#.#.................##.#",
        "#......##......##......#",
        "#......##......##......#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......##......##......#",
        "#......##......##......#",
        "#.#.................##.#",
        "#.###..............###.#",
        "#......................#",
        "########################",
    ],
    "thicket": [
        "########################",
        "#....#..........#......#",
        "#.##.#..........#.###..#",
        "#.##.............###...#",
        "#........##............#",
        "#####....##.......######",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "######.......##...######",
        "#............##........#",
        "#..###..............##.#",
        "#..###...#......#...##.#",
        "#........#......#......#",
        "########################",
    ],
    "clearing": [
        "########################",
        "####................####",
        "##....................##",
        "#..#................#..#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..#................#..#",
        "##....................##",
        "####................####",
        "########################",
    ],
    "marsh": [
        "########################",
        "#......................#",
        "#.##....##......##..##.#",
        "#.##....##......##..##.#",
        "#......................#",
        "#...##...........##....#",
        "#...##.................#",
        "#......................#",
        "#......................#",
        "#..............##......#",
        "#......##......##......#",
        "#......##..............#",
        "#.##...........##...##.#",
        "#.##...........##...##.#",
        "#......................#",
        "########################",
    ],
    "core": [
        "########################",
        "#......................#",
        "#..####..........####..#",
        "#..####..........####..#",
        "#..####..........####..#",
        "#......................#",
        "#......................#",
        "#.........####.........#",
        "#.........####.........#",
        "#......................#",
        "#......................#",
        "#..####..........####..#",
        "#..####..........####..#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    "arena": [
        "########################",
        "#......................#",
        "#.##................##.#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#.##................##.#",
        "#......................#",
        "########################",
    ],
}

ENTITY_SCENES = {
    "W": ("Wolves", "res://scenes/enemies/ash_wolf_pack.tscn"),
    "O": ("Root", "res://scenes/enemies/hollow_root.tscn"),
    "S": ("Wisp", "res://scenes/enemies/ash_wisp.tscn"),
    "K": ("Trunk", "res://scenes/dungeon/ash_trunk.tscn"),
    "Y": ("Bush", "res://scenes/dungeon/berry_bush.tscn"),
    "L": ("Lantern", "res://scenes/dungeon/lantern.tscn"),
    "A": ("Antler", "res://scenes/enemies/ash_antler.tscn"),
}
# Bodies stand with their feet low in the tile; props sit on the tile centre.
FEET = {"W", "O", "S", "A", "L"}
ITEM_IDS = {"ember": "res://data/items/ember_coal.tres", "berry": "res://data/items/night_berry.tres",
            "wood": "res://data/items/ash_wood.tres", "sap": "res://data/items/tree_sap.tres",
            "meat": "res://data/items/ash_wolf_meat.tres"}
PROP_SCRIPTS = {
    "chest": "res://scenes/dungeon/world/chest.gd",
    "note": "res://scenes/dungeon/world/story_note.gd",
    "altar": "res://scenes/dungeon/world/silent_altar.gd",
    "camp": "res://scenes/dungeon/world/campfire_station.gd",
    "stairs": "res://scenes/dungeon/world/stairs.gd",
    "lanterns": "res://scenes/dungeon/world/sequence_puzzle.gd",
    "sap": "res://scenes/dungeon/world/sap_flow_puzzle.gd",
    "moon": "res://scenes/dungeon/world/moonlight_puzzle.gd",
    "miniboss": "res://scenes/dungeon/world/mini_boss_spawn.gd",
    "carving": "res://scenes/dungeon/world/guild_carving.gd",
}
PROP_NODE_TYPES = {"chest": "StaticBody2D", "note": "StaticBody2D", "altar": "StaticBody2D", "camp": "StaticBody2D",
                   "stairs": "StaticBody2D", "carving": "StaticBody2D"}
# Mini-boss scene and health factor (stand-ins with a factor until each has its own scene, C5.2).
MINIBOSS_SCENES = {
    "alpha": ("res://scenes/enemies/minibosses/ash_alpha.tscn", 1.0),
    "elder_root": ("res://scenes/enemies/minibosses/elder_root.tscn", 1.0),
    "mother_wisp": ("res://scenes/enemies/minibosses/mother_wisp.tscn", 1.0),
}


def items(*pairs):
    return {"items": [ITEM_IDS[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


def stairs(target, going_down):
    return ("stairs", (7, 12) if not going_down else (18, 8), {"level_id": "forest", "target_floor": target,
            "target_spawn": "entrance" if going_down else "from_below", "going_down": going_down})


def miniboss(kind, flag, name_key, grants, notes, **extra):
    scene, factor = MINIBOSS_SCENES[kind]
    values = {"enemy_scene": scene, "flag_id": flag, "health_factor": factor, "size_factor": 1.25,
              "name_key": name_key, "grants": grants, "notes": notes}
    values.update(extra)
    return ("miniboss", (12, 8), values)


# room id: (cell, base, [(char, x, y)...], [props...], flags)
FLOORS = {
    1: {
        "entrance": "R1-01", "stairs_down": "R1-12",
        "rooms": {
            "R1-01": ((0, 0), "trail", [("Y", 16, 10)], [("camp", (12, 6), {"floor_number": 1})], {}),
            "R1-02": ((1, 0), "grove", [("W", 12, 8), ("K", 5, 10), ("L", 20, 5)], [], {}),
            "R1-03": ((2, 0), "trail", [("S", 8, 6), ("Y", 16, 9), ("K", 6, 13), ("L", 21, 10)], [], {"quest": True}),
            "R1-04": ((3, 0), "clearing", [], [("lanterns", (12, 8), {
                "mode": 2, "flag_id": "puzzle_r1_04", "reward_flag": "key_lantern_mark",
                "part_offsets": [(-96, -40), (-48, 48), (0, -56), (48, 48), (96, -40)], "part_symbols": [2, 0, 4, 3, 1],
                "solution": [1, 2, 3, 4], "trap_symbol": 0, "trap_count": 2, "trap_scene": "res://scenes/enemies/ash_wolf.tscn"}),
                ("chest", (12, 3), {"key": "key_lantern_mark", "grants": ["blueprint_woodcutter_axe"],
                                    "notes": ["ITEM_BLUEPRINT_AXE"], **items(("ember", 4))})], {}),
            "R1-05": ((0, 1), "thicket", [("O", 12, 8), ("Y", 4, 11), ("L", 20, 8)],
                     [("chest", (4, 3), dict(items(("ember", 3), ("berry", 2))))], {}),
            "R1-06": ((1, 1), "grove", [("W", 9, 8), ("O", 16, 7), ("L", 12, 2)], [], {}),
            "R1-07": ((2, 1), "core", [("S", 6, 6), ("K", 18, 13), ("L", 6, 13)], [("altar", (12, 5), {})], {}),
            "R1-08": ((3, 1), "thicket", [("W", 12, 8), ("Y", 20, 3), ("L", 3, 11)],
                     [("chest", (12, 12), dict(items(("wood", 3), ("ember", 2))))], {}),
            "R1-09": ((2, 2), "marsh", [("O", 10, 8), ("K", 18, 7), ("S", 5, 4), ("L", 20, 10)], [], {}),
            "R1-10": ((1, 2), "arena", [("L", 5, 4)], [miniboss("alpha", "miniboss_r1_10", "MINIBOSS_ASH_ALPHA",
                     ["key_ash_bark", "skill:orbit_lantern"], ["ITEM_KEY_ASH_BARK", "SKILL_ORBIT_LANTERN"], **items(("meat", 2)))], {}),
            "R1-11": ((0, 2), "trail", [("W", 12, 8), ("Y", 5, 9), ("L", 19, 5)], [], {}),
            "R1-12": ((1, 3), "trail", [("K", 6, 9), ("L", 6, 5)], [stairs(2, True)], {}),
            "R1-S": ((0, 3), "clearing", [], [("note", (12, 7), {"flag_id": "doc_forest_burning", "title_key": "DOC_FOREST_BURNING"}),
                    ("chest", (17, 10), dict(items(("ember", 6))))], {"secret": True}),
            # C6.5: across the wide chasm (awakened Ash Step).
            "R1-G": ((4, 1), "clearing", [], [("chest", (17, 8), dict(items(("ember", 8), ("wood", 8), ("berry", 3))))], {"secret": True}),
        },
        # (a, b, kind, key/obstacle, main); ONE_WAY: a rope bridge only crossed from a to b.
        "links": [
            ("R1-01", "R1-02", "OPEN", "", True), ("R1-02", "R1-03", "OPEN", "", False), ("R1-03", "R1-04", "OPEN", "", False),
            ("R1-04", "R1-08", "OPEN", "", False), ("R1-08", "R1-07", "OPEN", "", False), ("R1-01", "R1-05", "OPEN", "", False),
            ("R1-02", "R1-06", "OPEN", "", True), ("R1-06", "R1-07", "OPEN", "", True), ("R1-07", "R1-09", "OPEN", "", True),
            ("R1-09", "R1-10", "OPEN", "", True), ("R1-10", "R1-11", "OPEN", "", False), ("R1-11", "R1-05", "ONE_WAY", "", False),
            ("R1-10", "R1-12", "KEY_GATE", "key_ash_bark", True), ("R1-11", "R1-S", "SKILL", "dry_roots", False),
            ("R1-08", "R1-G", "SKILL", "wide_chasm", False),
        ],
        "key_sources": {"key_lantern_mark": "R1-04", "key_ash_bark": "R1-10"},
        "variants": ["collapse R1-04>R1-08", "wolves R1-05", "trunk R1-11", "wisp R1-08"],
    },
    2: {
        "entrance": "R2-01", "stairs_down": "R2-12",
        "rooms": {
            "R2-01": ((0, 0), "trail", [], [("camp", (12, 6), {"floor_number": 2, "flag_id": "camp_2"}), stairs(1, False)], {}),
            "R2-02": ((1, 0), "marsh", [("O", 12, 8), ("K", 5, 9), ("L", 20, 8)],
                     [("carving", (12, 4), {"flag_id": "doc_hearthkeeper_carving_2", "text_key": "DOC_HEARTHKEEPER_CARVING_2"})], {}),
            "R2-03": ((2, 0), "grove", [("W", 12, 8), ("Y", 4, 9), ("L", 20, 9)], [], {}),
            "R2-04": ((0, 1), "clearing", [], [("sap", (12, 8), {"flag_id": "puzzle_r2_04", "reward_flag": "key_sap_mold"}),
                     ("chest", (12, 2), {"key": "key_sap_mold", "grants": ["recipe_sap_glazed"],
                                         "notes": ["ITEM_RECIPE_SAP_GLAZED"], **items(("ember", 6), ("sap", 2))})], {}),
            "R2-05": ((1, 1), "core", [("S", 6, 6), ("S", 17, 13), ("L", 6, 13)], [("altar", (12, 5), {})], {}),
            "R2-06": ((2, 1), "marsh", [("O", 10, 8), ("K", 18, 7), ("L", 20, 4)], [], {}),
            "R2-07": ((1, 2), "thicket", [("W", 12, 8), ("Y", 4, 11), ("L", 20, 8)], [], {}),
            "R2-08": ((2, 2), "grove", [("W", 9, 8), ("O", 16, 7), ("L", 12, 2)], [], {}),
            "R2-09": ((3, 2), "trail", [("S", 8, 6), ("Y", 16, 9), ("L", 21, 10)],
                     [("chest", (8, 13), dict(items(("wood", 4), ("berry", 3))))], {}),
            "R2-10": ((2, 3), "arena", [("L", 5, 4)], [miniboss("elder_root", "miniboss_r2_10", "MINIBOSS_ELDER_ROOT",
                     ["key_antler"], ["ITEM_KEY_ANTLER"], **items(("sap", 3)))], {}),
            "R2-11": ((0, 2), "trail", [("O", 12, 8), ("K", 6, 13), ("L", 19, 5)], [], {}),
            "R2-12": ((3, 3), "trail", [("L", 6, 5)], [stairs(3, True)], {}),
            "R2-S": ((3, 1), "clearing", [], [("note", (12, 7), {"flag_id": "relic_ysolde_lantern", "title_key": "RELIC_YSOLDE_LANTERN"}),
                    ("chest", (17, 10), dict(items(("ember", 8))))], {"secret": True}),
            # C6.5: behind the Guild Seal door, and across the wide sap pit (awakened Coal Bridge).
            "R2-V": ((1, 3), "clearing", [], [("note", (12, 7), {"flag_id": "doc_forest_order", "title_key": "DOC_FOREST_ORDER"}),
                    ("chest", (17, 10), dict(items(("wood", 6))))], {}),
            "R2-W": ((4, 2), "clearing", [], [("chest", (17, 8), dict(items(("ember", 10), ("sap", 4), ("berry", 4))))], {"secret": True}),
        },
        "links": [
            ("R2-01", "R2-02", "OPEN", "", True), ("R2-02", "R2-03", "OPEN", "", True), ("R2-03", "R2-06", "OPEN", "", True),
            ("R2-06", "R2-08", "OPEN", "", True), ("R2-08", "R2-10", "OPEN", "", True), ("R2-10", "R2-12", "OPEN", "", True),
            ("R2-02", "R2-05", "OPEN", "", False), ("R2-05", "R2-06", "OPEN", "", False), ("R2-05", "R2-07", "OPEN", "", False),
            ("R2-07", "R2-11", "OPEN", "", False), ("R2-11", "R2-04", "ONE_WAY", "", False), ("R2-04", "R2-01", "OPEN", "", False),
            ("R2-08", "R2-09", "OPEN", "", False), ("R2-06", "R2-S", "SKILL", "ash_pit", False),
            ("R2-07", "R2-V", "KEY_GATE", "key_guild_seal", False), ("R2-09", "R2-W", "SKILL", "wide_pit", False),
        ],
        "key_sources": {"key_sap_mold": "R2-04", "key_antler": "R2-10"},
        "variants": ["collapse R2-05>R2-06", "wolves R2-07", "trunk R2-09", "collapse R2-05>R2-07"],
    },
    3: {
        "entrance": "R3-01", "stairs_down": "",
        "rooms": {
            "R3-01": ((0, 0), "trail", [], [("camp", (12, 6), {"floor_number": 3, "flag_id": "camp_3"}), stairs(2, False)], {}),
            "R3-02": ((1, 0), "grove", [("W", 12, 8), ("S", 5, 4), ("K", 18, 13), ("L", 20, 5)], [], {}),
            "R3-03": ((2, 0), "core", [("O", 6, 6), ("L", 6, 13)],
                     [("note", (12, 5), {"flag_id": "mem_forest_1", "title_key": "MEM_FOREST_1"})], {}),
            "R3-04": ((0, 1), "clearing", [], [("moon", (12, 8), {"flag_id": "puzzle_r3_04", "reward_flag": "key_moonstone"}),
                     ("chest", (12, 13), {"key": "key_moonstone", "grants": ["mem_forest_3"], "notes": ["MEM_FOREST_3"],
                                          **items(("ember", 8))})], {}),
            "R3-05": ((1, 1), "core", [("S", 6, 6), ("S", 17, 13), ("L", 6, 13)], [("altar", (12, 5), {})], {}),
            "R3-06": ((2, 1), "arena", [("L", 5, 4)], [miniboss("mother_wisp", "miniboss_r3_06", "MINIBOSS_MOTHER_WISP",
                     ["mem_forest_2"], ["MEM_FOREST_2"], **items(("ember", 8)))], {}),
            "R3-08": ((2, 2), "thicket", [("W", 12, 8), ("O", 7, 12), ("L", 20, 8)], [], {}),
            "R3-09": ((1, 2), "marsh", [("K", 18, 7), ("Y", 5, 9), ("L", 20, 10)],
                     [("chest", (12, 12), dict(items(("wood", 4), ("ember", 4))))], {}),
            "R3-10": ((0, 2), "grove", [("W", 9, 8), ("S", 16, 7), ("L", 12, 2)], [], {}),
            "R3-11": ((2, 3), "trail", [("O", 8, 9), ("S", 18, 4), ("L", 6, 5)], [], {}),
            "R3-12": ((2, 4), "arena", [("A", 12, 7)], [], {"boss": True}),
            "R3-S": ((3, 0), "clearing", [], [("note", (12, 7), {"flag_id": "doc_ranger_oath", "title_key": "DOC_RANGER_OATH"}),
                    ("chest", (17, 10), dict(items(("ember", 10))))], {"secret": True}),
            # C6.5: a second campfire near the boss, behind the Guild Seal door.
            "R3-V": ((1, 3), "clearing", [], [("camp", (12, 7), {"floor_number": 3, "flag_id": "camp_seal", "room_id": "R3-V"})], {}),
        },
        "links": [
            ("R3-01", "R3-02", "OPEN", "", True), ("R3-02", "R3-03", "OPEN", "", True), ("R3-03", "R3-06", "OPEN", "", True),
            ("R3-06", "R3-08", "OPEN", "", True), ("R3-08", "R3-11", "OPEN", "", True), ("R3-11", "R3-12", "KEY_GATE", "key_antler", True),
            ("R3-01", "R3-04", "OPEN", "", False), ("R3-02", "R3-05", "OPEN", "", False), ("R3-05", "R3-09", "OPEN", "", False),
            ("R3-09", "R3-10", "OPEN", "", False), ("R3-10", "R3-04", "ONE_WAY", "", False), ("R3-09", "R3-08", "OPEN", "", False),
            ("R3-03", "R3-S", "SKILL", "hook_chasm", False), ("R3-09", "R3-V", "KEY_GATE", "key_guild_seal", False),
        ],
        "key_sources": {"key_moonstone": "R3-04"},
        "variants": ["collapse R3-05>R3-09", "wolves R3-10", "trunk R3-02", "wisp R3-08"],
    },
}


# --- writing ---------------------------------------------------------------------------------------

def room_rows(room_id, base, marks, props):
    rows = [list(r) for r in BASES[base]]
    assert len(rows) == H and all(len(r) == W for r in rows), (room_id, base, "base size")
    for ch, x, y in marks:
        assert rows[y][x] == ".", (room_id, "mark on a tree", ch, x, y)
        rows[y][x] = ch
    for kind, (x, y), _ in props:
        assert rows[y][x] == ".", (room_id, "prop on a tree", kind, x, y)
    for (x, y) in mine.DOOR_CELLS:
        assert rows[y][x] != "#", (room_id, "door zone blocked", x, y)
    check_connected(room_id, rows)
    return ["".join(r) for r in rows]


def check_connected(room_id, rows):
    """Every ground tile can be reached from the top door zone (doors open only where linked)."""
    solid = [[ch == "#" for ch in row] for row in rows]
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


def write_room(floor, room_id, base, marks, props):
    rows = room_rows(room_id, base, marks, props)
    ext = mine.Ext()
    ext.ref("res://scenes/dungeon/mine_room.gd")
    ext.ref(TILESET)
    floor_cells, walls, entities = [], [], []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            (walls if ch == "#" else floor_cells).append((x, y, 1 if ch == "#" else 0))
            if ch in ENTITY_SCENES:
                entities.append((ch, x, y))
    body = ['[node name="%sRoom_%s" type="Node2D"]' % (AREA.capitalize(), room_id.replace("-", "_")),
            'script = %s' % ext.ref("res://scenes/dungeon/mine_room.gd"), 'room_id = &"%s"' % room_id, '',
            '[node name="Floor" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % mine.tile_bytes(floor_cells),
            'tile_set = %s' % ext.ref(TILESET), '',
            '[node name="Walls" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % mine.tile_bytes(walls),
            'tile_set = %s' % ext.ref(TILESET), '',
            '[node name="Entities" type="Node2D" parent="."]', '']
    counts = {}
    for ch, x, y in entities:
        counts[ch] = counts.get(ch, 0) + 1
        name, scene = ENTITY_SCENES[ch]
        px, py = x * T + 8, y * T + (12 if ch in FEET else 8)
        body.append('[node name="%s%d" parent="Entities" instance=%s]' % (name, counts[ch], ext.ref(scene)))
        body.append('position = Vector2(%d, %d)' % (px, py))
        body.append('')
    for kind, (x, y), values in props:
        counts[kind] = counts.get(kind, 0) + 1
        node_type = PROP_NODE_TYPES.get(kind, "Node2D")
        name = "%s%d" % (kind.capitalize(), counts[kind])
        body.append('[node name="%s" type="%s" parent="Entities"]' % (name, node_type))
        body.append('position = Vector2(%d, %d)' % (x * T + 8, y * T + 12))
        body.append('script = %s' % ext.ref(PROP_SCRIPTS[kind]))
        if kind == "chest" and "flag_id" not in values:
            values = dict(values, flag_id="chest_%s_%d" % (room_id.replace("-", "_").lower(), counts[kind]))
        for key, value in values.items():
            text, _ = mine.prop_value(key, value, ext)
            body.append('%s = %s' % (key, text))
        body.append('')
    lines = ['[gd_scene format=3]', ''] + ext.header() + [''] + body
    out_dir = os.path.join(ROOT, "scenes", "dungeon", AREA, "floor_%d" % floor)
    os.makedirs(out_dir, exist_ok=True)
    path = "room_%s.tscn" % room_id.replace("-", "_").lower()
    with open(os.path.join(out_dir, path), "w", newline="\n") as f:
        f.write("\n".join(lines))
    return "res://scenes/dungeon/%s/floor_%d/%s" % (AREA, floor, path)


def write_floor(number, data):
    ext = mine.Ext()
    ext.ref("res://scripts/data/floor_data.gd")
    ext.ref("res://scripts/data/room_data.gd")
    ext.ref("res://scripts/data/floor_link.gd")
    cells = {}
    subs, room_refs, link_refs = [], [], []
    for room_id, (cell, base, marks, props, flags) in data["rooms"].items():
        assert cell not in cells, (room_id, "cell taken by", cells.get(cell))
        cells[cell] = room_id
        scene = write_room(number, room_id, base, marks, props)
        sid = "Room_%s" % room_id.replace("-", "_")
        subs += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = %s' % ext.ref("res://scripts/data/room_data.gd"),
                 'id = &"%s"' % room_id, 'cell = Vector2i(%d, %d)' % cell, 'scene = %s' % ext.ref(scene),
                 'is_boss = %s' % mine.gd(bool(flags.get("boss"))), 'is_secret = %s' % mine.gd(bool(flags.get("secret"))), '']
        room_refs.append('SubResource("%s")' % sid)
    kinds = {"OPEN": 0, "ONE_WAY": 1, "KEY_GATE": 2, "FLAG_GATE": 3, "SKILL": 4}
    for i, (a, b, kind, key, main) in enumerate(data["links"]):
        ca, cb = data["rooms"][a][0], data["rooms"][b][0]
        assert abs(ca[0] - cb[0]) + abs(ca[1] - cb[1]) == 1, (a, b, "rooms are not neighbours")
        sid = "Link_%d" % i
        subs += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = %s' % ext.ref("res://scripts/data/floor_link.gd"),
                 'a = &"%s"' % a, 'b = &"%s"' % b, 'kind = %d' % kinds[kind]]
        if kind == "SKILL":
            subs.append('obstacle = &"%s"' % key)
        elif key:
            subs.append('key = &"%s"' % key)
        subs += ['main = %s' % mine.gd(main), '']
        link_refs.append('SubResource("%s")' % sid)
    sources = ", ".join('&"%s": &"%s"' % (k, v) for k, v in data["key_sources"].items())
    tail = ['[resource]', 'script = %s' % ext.ref("res://scripts/data/floor_data.gd"), 'number = %d' % number,
            'rooms = Array[ExtResource("2_room_data")]([%s])' % ", ".join(room_refs),
            'links = Array[ExtResource("3_floor_link")]([%s])' % ", ".join(link_refs),
            'entrance = &"%s"' % data["entrance"], 'stairs_down = &"%s"' % data["stairs_down"],
            'variants = PackedStringArray(%s)' % ", ".join('"%s"' % v for v in data["variants"]),
            'key_sources = Dictionary[StringName, StringName]({%s})' % sources, '']
    lines = ['[gd_resource type="Resource" script_class="FloorData" format=3]', ''] + ext.header() + [''] + subs + tail
    out_dir = os.path.join(ROOT, "data", "floors")
    with open(os.path.join(out_dir, "%s_floor_%d.tres" % (AREA, number)), "w", newline="\n") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    for number, data in FLOORS.items():
        write_floor(number, data)
        print("forest floor %d: %d rooms" % (number, len(data["rooms"])))
        print(mine.ascii_map(number, data))
