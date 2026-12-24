#!/usr/bin/env python3
"""Writes the three fixed floors of the Abandoned Mine (C2, docs/redesign/MINE_LEVEL_DESIGN.md).

For every room: a scene scenes/dungeon/mine/floor_N/room_N_XX.tscn (24 x 16 tiles, 16 px, like the
old templates: Floor, Walls, Entities), and for every floor a FloorData resource
data/floors/mine_floor_N.tres listing the rooms (grid cell, scene) and the doorways between them.

A room = one base shape (walls only) + enemies/resources by tile + props (chests, puzzles...).
Door zones stay floor on the inside (row 1 and 14 at columns 10-13, column 1 and 22 at rows 6-9);
the game opens the border wall only where the floor links two rooms.

Run from the repo root:  python3 tools/gen_mine_floors.py
The scenes are the source of truth afterwards (hand-tuning in the editor is fine, but running this
again overwrites it). Only the Python standard library is used.
"""
import sys
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth")
W, H = 24, 16
T = 16

BASES = {
    "open": [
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
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    "pillars": [
        "########################",
        "#......................#",
        "#......................#",
        "#....##..........##....#",
        "#....##..........##....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#....##..........##....#",
        "#....##..........##....#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    "nooks": [
        "########################",
        "#....#..........#......#",
        "#....#..........#......#",
        "#....#..........#......#",
        "###..#..........#..#####",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#####..#........#..#####",
        "#......#........#......#",
        "#......#........#......#",
        "#......#........#......#",
        "########################",
    ],
    "cavern": [
        "########################",
        "#####..............#####",
        "###..................###",
        "##....................##",
        "#.......###...........##",
        "#.......###............#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..............###.....#",
        "##.............###....##",
        "##....................##",
        "###..................###",
        "#####..............#####",
        "########################",
    ],
    "hall": [
        "########################",
        "#......................#",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    "cross": [
        "########################",
        "#......................#",
        "#.###..............###.#",
        "#.###..............###.#",
        "#......................#",
        "#......................#",
        "#.........####.........#",
        "#.........####.........#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#.###..............###.#",
        "#.###..............###.#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    "boss": [
        "########################",
        "#......................#",
        "#......................#",
        "#...##............##...#",
        "#...##............##...#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#...##............##...#",
        "#...##............##...#",
        "#......................#",
        "#......................#",
        "########################",
    ],
}

DOOR_CELLS = [(x, 1) for x in range(10, 14)] + [(x, H - 2) for x in range(10, 14)] \
    + [(1, y) for y in range(6, 10)] + [(W - 2, y) for y in range(6, 10)]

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
ITEM_IDS = {"ember": "res://data/items/ember_coal.tres", "mushroom": "res://data/items/cave_mushroom.tres",
            "moss": "res://data/items/glow_moss.tres", "wing": "res://data/items/bat_wing.tres"}
PROP_SCRIPTS = {
    "chest": "res://scenes/dungeon/world/chest.gd",
    "note": "res://scenes/dungeon/world/story_note.gd",
    "altar": "res://scenes/dungeon/world/silent_altar.gd",
    "lift": "res://scenes/dungeon/world/lift_station.gd",
    "stairs": "res://scenes/dungeon/world/stairs.gd",
    "lamps": "res://scenes/dungeon/world/sequence_puzzle.gd",
    "plates": "res://scenes/dungeon/world/sequence_puzzle.gd",
    "valves": "res://scenes/dungeon/world/valve_puzzle.gd",
    "cart": "res://scenes/dungeon/world/cart_puzzle.gd",
    "miniboss": "res://scenes/dungeon/world/mini_boss_spawn.gd",
    "carving": "res://scenes/dungeon/world/guild_carving.gd",
}
PROP_NODE_TYPES = {"chest": "StaticBody2D", "note": "StaticBody2D", "altar": "StaticBody2D", "lift": "StaticBody2D",
                   "stairs": "StaticBody2D", "carving": "StaticBody2D"}

# --- the floors -----------------------------------------------------------------------------------
# room id: (cell, base, [(char, x, y)...], [props...], flags)
# prop: (kind, (x, y), {property: value}) — values are written as GDScript literals by gd().

def items(*pairs):
    return {"items": [ITEM_IDS[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


FLOORS = {
    1: {
        "entrance": "1-01", "stairs_down": "1-12",
        "rooms": {
            "1-01": ((0, 0), "open", [("M", 11, 10)], [("lift", (12, 2), {"floor_number": 1})], {}),
            "1-02": ((1, 0), "pillars", [("V", 8, 7), ("V", 17, 9), ("E", 12, 4), ("E", 8, 13), ("E", 20, 13)], [], {}),
            "1-03": ((0, 1), "nooks", [("E", 9, 7), ("E", 16, 8), ("V", 20, 13)], [("chest", (3, 2), dict(items(("ember", 3))))], {}),
            "1-04": ((2, 1), "open", [], [("lamps", (12, 8), {
                "flag_id": "puzzle_1_04", "reward_flag": "key_small_copper",
                "part_offsets": [(0, -64), (96, 0), (0, 64), (-96, 0)], "part_symbols": [2, 0, 3, 1],
                "solution": [0, 1, 2, 3], "fail_spawns_trap": True, "trap_scene": "res://scenes/enemies/hollow_miner.tscn"})], {}),
            "1-05": ((2, 0), "cavern", [("M", 5, 6), ("M", 6, 9), ("M", 18, 7), ("M", 15, 12), ("E", 12, 9)],
                     [("chest", (19, 4), {"grants": ["recipe_bat_skewer"], "notes": ["ITEM_RECIPE_BAT_SKEWER"]})], {}),
            "1-06": ((3, 0), "pillars", [("B", 12, 8), ("B", 8, 6), ("V", 19, 13), ("G", 3, 13)], [], {}),
            "1-07": ((3, 1), "nooks", [("E", 12, 8)], [("chest", (19, 2), {"key": "key_small_copper",
                     "grants": ["blueprint_kitchen_cleaver"], "notes": ["ITEM_BLUEPRINT_CLEAVER"]})], {}),
            "1-08": ((1, 1), "hall", [("T", 5, 2), ("T", 18, 13), ("E", 9, 8), ("E", 15, 8)],
                     [("note", (12, 12), {"flag_id": "doc_shift_log_1", "title_key": "DOC_SHIFT_LOG_1"})], {"quest": True}),
            "1-09": ((1, 2), "cross", [("E", 6, 9), ("G", 20, 13), ("V", 18, 9)], [("altar", (12, 4), {})], {}),
            "1-10": ((2, 2), "boss", [], [("miniboss", (12, 8), {
                "enemy_scene": "res://scenes/enemies/minibosses/chain_overseer.tscn", "flag_id": "miniboss_1_10", "health_factor": 1.0, "size_factor": 1.25,
                "name_key": "MINIBOSS_CHAIN_OVERSEER", "grants": ["key_copper", "skill:ash_step", "doc_shift_log_2"],
                "notes": ["ITEM_KEY_COPPER", "SKILL_ASH_STEP", "DOC_SHIFT_LOG_2"]})], {}),
            "1-11": ((0, 2), "nooks", [], [("chest", (12, 8), dict(items(("ember", 5), ("wing", 2))))], {"secret": False}),
            "1-12": ((3, 2), "open", [("E", 6, 4), ("V", 20, 12)], [("stairs", (18, 8), {"target_floor": 2, "target_spawn": "entrance", "going_down": True})], {}),
            "1-S": ((2, -1), "open", [], [("note", (12, 7), {"flag_id": "doc_vael_carving_1", "title_key": "DOC_VAEL_CARVING_1",
                    "grants": ["skill:fire_eye"]})], {"secret": True}),
        },
        # (a, b, kind, key/obstacle, main)
        "links": [
            ("1-01", "1-02", "OPEN", "", True), ("1-02", "1-05", "OPEN", "", True), ("1-05", "1-06", "OPEN", "", False),
            ("1-06", "1-07", "OPEN", "", False), ("1-05", "1-04", "OPEN", "", True), ("1-04", "1-08", "OPEN", "", True),
            ("1-08", "1-02", "ONE_WAY", "", False), ("1-01", "1-03", "OPEN", "", False), ("1-08", "1-09", "OPEN", "", True),
            ("1-09", "1-10", "OPEN", "", True), ("1-10", "1-12", "KEY_GATE", "key_copper", True),
            ("1-09", "1-11", "SKILL", "ash_veil", False), ("1-05", "1-S", "SKILL", "cracked_wall", False),
        ],
        "key_sources": {"key_copper": "1-10", "key_small_copper": "1-04"},
        "variants": ["collapse 1-05>1-06", "bats 1-03", "vein 1-11", "bats 1-12"],
    },
    2: {
        "entrance": "2-01", "stairs_down": "2-13",
        "rooms": {
            "2-01": ((0, 1), "open", [], [("lift", (12, 2), {"floor_number": 2, "flag_id": "lift_2"}),
                                          ("stairs", (4, 12), {"target_floor": 1, "target_spawn": "from_below", "going_down": False})], {}),
            "2-02": ((1, 0), "pillars", [("V", 8, 7), ("V", 17, 9), ("C", 12, 12)], [], {}),
            "2-03": ((2, 0), "nooks", [("E", 9, 8), ("T", 18, 3)], [("chest", (3, 2), {"grants": ["recipe_moss_tea"], "notes": ["ITEM_RECIPE_MOSS_TEA"]})], {}),
            "2-04": ((3, 0), "hall", [("T", 4, 2), ("T", 19, 2), ("T", 12, 13)], [], {}),
            "2-05": ((1, 1), "open", [("E", 18, 4)], [("cart", (8, 6), {"flag_id": "fence_2_05",
                     "lever_offsets": [(-48, 40), (32, 40)], "fence_offset": (64, 96), "dead_end_offset": (160, 0)})], {}),
            "2-06": ((2, 1), "cross", [("E", 6, 9)], [("altar", (12, 4), {})], {}),
            "2-07": ((3, 1), "cavern", [("V", 6, 7), ("V", 17, 8), ("G", 12, 12), ("E", 12, 5)], [], {}),
            "2-08": ((1, 2), "nooks", [], [("chest", (12, 8), {"key": "key_valve", "grants": ["recipe_moss_cake"],
                     "notes": ["ITEM_RECIPE_MOSS_CAKE"], **items(("ember", 10))})], {}),
            "2-09": ((3, 2), "pillars", [("C", 8, 8), ("C", 16, 8)], [("note", (12, 3), {"flag_id": "doc_shift_log_3", "title_key": "DOC_SHIFT_LOG_3"})], {}),
            "2-10": ((1, 3), "open", [("E", 4, 12)], [("valves", (12, 9), {"flag_id": "puzzle_2_10", "reward_flag": "key_valve"})], {}),
            "2-11": ((2, 3), "boss", [], [("miniboss", (12, 8), {
                "enemy_scene": "res://scenes/enemies/minibosses/hollow_demolisher.tscn", "flag_id": "miniboss_2_11", "health_factor": 1.0, "size_factor": 1.25,
                "name_key": "MINIBOSS_DEMOLITION", "grants": ["key_iron", "blueprint_smith_hammer"],
                "notes": ["ITEM_KEY_IRON", "ITEM_BLUEPRINT_HAMMER"]})], {}),
            "2-12": ((3, 3), "nooks", [("E", 9, 7)], [("chest", (19, 2), dict(items(("mushroom", 4), ("wing", 3))))], {}),
            "2-13": ((3, 4), "open", [], [("stairs", (12, 10), {"target_floor": 3, "target_spawn": "entrance", "going_down": True})], {}),
            "2-S": ((2, 2), "open", [], [("note", (12, 7), {"flag_id": "doc_vael_decree", "title_key": "DOC_VAEL_DECREE",
                    "grants": ["skill:chain_hook"]})], {"secret": True}),
        },
        "links": [
            ("2-01", "2-05", "OPEN", "", True), ("2-05", "2-02", "OPEN", "", True), ("2-02", "2-03", "OPEN", "", True),
            ("2-03", "2-04", "OPEN", "", True), ("2-03", "2-06", "OPEN", "", False), ("2-04", "2-07", "OPEN", "", True),
            ("2-06", "2-07", "OPEN", "", False), ("2-07", "2-09", "OPEN", "", True), ("2-09", "2-12", "OPEN", "", True),
            ("2-12", "2-11", "OPEN", "", True), ("2-11", "2-10", "OPEN", "", False), ("2-12", "2-13", "OPEN", "", True),
            ("2-05", "2-08", "FLAG_GATE", "fence_2_05", False), ("2-10", "2-08", "ONE_WAY", "", False),
            ("2-06", "2-S", "SKILL", "illusory_wall", False),
        ],
        "key_sources": {"fence_2_05": "2-05", "key_valve": "2-10", "key_iron": "2-11"},
        "variants": ["collapse 2-03>2-06", "bats 2-07", "vein 2-12", "collapse 2-06>2-07"],
    },
    3: {
        "entrance": "3-01", "stairs_down": "",
        "rooms": {
            "3-01": ((0, 0), "open", [], [("lift", (12, 2), {"floor_number": 3, "flag_id": "lift_3"}),
                                          ("stairs", (4, 12), {"target_floor": 2, "target_spawn": "from_below", "going_down": False})], {}),
            "3-02": ((1, 0), "pillars", [("V", 8, 7), ("V", 17, 9), ("V", 12, 13), ("C", 12, 4)], [], {}),
            "3-03": ((2, 0), "nooks", [("E", 9, 8), ("E", 16, 8)], [("chest", (3, 2), dict(items(("ember", 6), ("moss", 3))))], {}),
            "3-04": ((3, 0), "hall", [("T", 4, 2), ("B", 12, 8)], [], {}),
            "3-05": ((0, 1), "cavern", [("G", 5, 7), ("M", 18, 7), ("V", 12, 12), ("E", 12, 5)], [], {}),
            "3-06": ((2, 1), "boss", [], [("miniboss", (12, 8), {
                "enemy_scene": "res://scenes/enemies/minibosses/brood_mother.tscn", "flag_id": "miniboss_3_06", "health_factor": 1.0, "size_factor": 1.25,
                "name_key": "MINIBOSS_BROOD_MOTHER", "grants": ["mem_mine_2"], "notes": ["MEM_MINE_2"],
                **items(("ember", 8))})], {}),
            "3-07": ((1, 1), "cross", [("E", 6, 9)], [("altar", (12, 4), {}),
                     ("note", (17, 12), {"flag_id": "doc_vael_carving_2", "title_key": "DOC_VAEL_CARVING_2"}),
                     ("carving", (6, 1), {"flag_id": "doc_hearthkeeper_carving_1", "text_key": "DOC_HEARTHKEEPER_CARVING_1"})], {}),
            "3-08": ((2, 2), "open", [("E", 4, 3)], [("plates", (12, 8), {
                "mode": 1, "flag_id": "puzzle_3_08", "reward_flag": "key_stone",
                "part_offsets": [(-96, -40), (-48, 40), (0, -40), (48, 40), (96, -40)], "part_symbols": [0, 1, 2, 3, 4],
                "solution": [2, 0, 1, 4], "trap_symbol": 3, "trap_count": 2, "trap_scene": "res://scenes/enemies/ash_bat.tscn"})], {}),
            "3-09": ((0, 2), "nooks", [], [("chest", (12, 8), {"key": "key_stone", "grants": ["charm_reroll"],
                     "notes": ["ITEM_CHARM_REROLL"], **items(("ember", 12))})], {}),
            "3-10": ((2, 3), "pillars", [("E", 8, 7), ("E", 16, 7), ("E", 12, 12), ("T", 19, 2), ("B", 12, 4)], [], {}),
            "3-11": ((1, 2), "nooks", [("E", 9, 8)], [("note", (12, 3), {"flag_id": "mem_mine_1", "title_key": "MEM_MINE_1"})], {}),
            "3-12": ((1, 3), "boss", [("F", 11, 7)], [], {"boss": True}),
            "3-S": ((3, 1), "open", [], [("note", (12, 7), {"flag_id": "relic_ysolde_hook", "title_key": "RELIC_YSOLDE_HOOK"})], {"secret": True}),
            # C5.3: places to come back to once the forest skills are known (MINE_LEVEL_DESIGN §5b).
            "3-P": ((0, 3), "nooks", [], [("chest", (12, 8), dict(items(("ember", 15), ("moss", 4))))], {"secret": True}),
            "3-R": ((3, 2), "open", [], [("note", (12, 7), {"flag_id": "relic_ysolde_note", "title_key": "RELIC_YSOLDE_NOTE"})], {"secret": True}),
            # C6.5: behind the Guild Seal door (key_guild_seal, Ruins T1-12) and an awakened Chain Hook.
            "3-V": ((-1, 1), "open", [], [("note", (12, 6), {"flag_id": "doc_root_coal_shipment", "title_key": "DOC_ROOT_COAL_SHIPMENT"}),
                    ("chest", (6, 8), dict(items(("ember", 10))))], {}),
            "3-C": ((3, 3), "nooks", [], [("chest", (12, 8), dict(items(("ember", 12))))], {"secret": True}),
        },
        "links": [
            ("3-01", "3-02", "OPEN", "", True), ("3-02", "3-03", "OPEN", "", True), ("3-03", "3-04", "OPEN", "", False),
            ("3-04", "3-S", "SKILL", "hook_chasm", False), ("3-01", "3-05", "OPEN", "", False), ("3-05", "3-07", "OPEN", "", False),
            ("3-07", "3-02", "OPEN", "", False), ("3-03", "3-06", "OPEN", "", True), ("3-06", "3-08", "OPEN", "", True),
            ("3-08", "3-10", "OPEN", "", False), ("3-08", "3-11", "OPEN", "", True), ("3-07", "3-11", "OPEN", "", False),
            ("3-05", "3-09", "OPEN", "", False), ("3-09", "3-11", "SKILL", "ash_veil", False),
            ("3-11", "3-12", "KEY_GATE", "key_iron", True),
            ("3-09", "3-P", "SKILL", "ash_pit", False), ("3-08", "3-R", "SKILL", "dry_roots", False),
            ("3-05", "3-V", "KEY_GATE", "key_guild_seal", False), ("3-10", "3-C", "SKILL", "stuck_cart", False),
        ],
        "key_sources": {"key_stone": "3-08"},
        "variants": ["collapse 3-08>3-10", "bats 3-05", "vein 3-03", "collapse 3-05>3-07"],
    },
}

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


def room_rows(room_id, base, marks, props):
    rows = [list(r) for r in BASES[base]]
    for ch, x, y in marks:
        assert rows[y][x] == ".", (room_id, "mark on a wall", ch, x, y)
        rows[y][x] = ch
    for kind, (x, y), _ in props:
        assert rows[y][x] == ".", (room_id, "prop on a wall", kind, x, y)
    for (x, y) in DOOR_CELLS:
        assert rows[y][x] != "#", (room_id, "door zone blocked", x, y)
    return ["".join(r) for r in rows]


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
    if key in ("part_offsets", "lever_offsets"):
        return "PackedVector2Array(%s)" % ", ".join("%s, %s" % p for p in value), None
    if key in ("grants", "notes"):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % v for v in value), None
    if key in ("trap_scene", "enemy_scene"):
        return ext.ref(value), None
    return gd(value), None


def write_room(floor, room_id, cell, base, marks, props, flags):
    rows = room_rows(room_id, base, marks, props)
    ext = Ext()
    ext.ref("res://scenes/dungeon/mine_room.gd")
    ext.ref("res://resources/tilesets/mine_placeholder_tileset.tres")
    floor_cells, walls, entities = [], [], []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            (walls if ch == "#" else floor_cells).append((x, y, 1 if ch == "#" else 0))
            if ch in ENTITY_SCENES:
                entities.append((ch, x, y))
    body = ['[node name="MineRoom_%s" type="Node2D"]' % room_id, 'script = %s' % ext.ref("res://scenes/dungeon/mine_room.gd"),
            'room_id = &"%s"' % room_id, '',
            '[node name="Floor" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(floor_cells),
            'tile_set = %s' % ext.ref("res://resources/tilesets/mine_placeholder_tileset.tres"), '',
            '[node name="Walls" type="TileMapLayer" parent="."]', 'tile_map_data = PackedByteArray(%s)' % tile_bytes(walls),
            'tile_set = %s' % ext.ref("res://resources/tilesets/mine_placeholder_tileset.tres"), '',
            '[node name="Entities" type="Node2D" parent="."]', '']
    counts = {}
    for ch, x, y in entities:
        counts[ch] = counts.get(ch, 0) + 1
        name, scene = ENTITY_SCENES[ch]
        px, py = x * T + 8, y * T + (8 if ch in ITEMS else 12)
        body.append('[node name="%s%d" parent="Entities" instance=%s]' % (name, counts[ch], ext.ref(scene)))
        body.append('position = Vector2(%d, %d)' % (px, py))
        if ch in ITEMS:
            body.append('item = %s' % ext.ref(ITEMS[ch]))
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
            text, _ = prop_value(key, value, ext)
            body.append('%s = %s' % (key, text))
        body.append('')
    lines = ['[gd_scene format=3]', ''] + ext.header() + [''] + body
    out_dir = os.path.join(ROOT, "scenes", "dungeon", "mine", "floor_%d" % floor)
    os.makedirs(out_dir, exist_ok=True)
    path = "room_%s.tscn" % room_id.replace("-", "_").lower()
    with open(os.path.join(out_dir, path), "w", newline="\n") as f:
        f.write("\n".join(lines))
    return "res://scenes/dungeon/mine/floor_%d/%s" % (floor, path)


def write_floor(number, data):
    ext = Ext()
    ext.ref("res://scripts/data/floor_data.gd")
    ext.ref("res://scripts/data/room_data.gd")
    ext.ref("res://scripts/data/floor_link.gd")
    cells = {}
    subs, room_refs, link_refs = [], [], []
    for room_id, (cell, base, marks, props, flags) in data["rooms"].items():
        assert cell not in cells, (room_id, "cell taken by", cells.get(cell))
        cells[cell] = room_id
        scene = write_room(number, room_id, cell, base, marks, props, flags)
        sid = "Room_%s" % room_id.replace("-", "_")
        subs += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = %s' % ext.ref("res://scripts/data/room_data.gd"),
                 'id = &"%s"' % room_id, 'cell = Vector2i(%d, %d)' % cell, 'scene = %s' % ext.ref(scene),
                 'is_boss = %s' % gd(bool(flags.get("boss"))), 'is_secret = %s' % gd(bool(flags.get("secret"))), '']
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
        subs += ['main = %s' % gd(main), '']
        link_refs.append('SubResource("%s")' % sid)
    lines = ['[gd_resource type="Resource" script_class="FloorData" format=3]', ''] + ext.header() + [''] + subs
    sources = ", ".join('&"%s": &"%s"' % (k, v) for k, v in data["key_sources"].items())
    lines += ['[resource]', 'script = %s' % ext.ref("res://scripts/data/floor_data.gd"), 'number = %d' % number,
              'rooms = Array[ExtResource("2_room_data")]([%s])' % ", ".join(room_refs),
              'links = Array[ExtResource("3_floor_link")]([%s])' % ", ".join(link_refs),
              'entrance = &"%s"' % data["entrance"], 'stairs_down = &"%s"' % data["stairs_down"],
              'variants = PackedStringArray(%s)' % ", ".join('"%s"' % v for v in data["variants"]),
              'key_sources = Dictionary[StringName, StringName]({%s})' % sources, '']
    # The header must list the scripts first (ids 1-3 are referenced by name above).
    header = ext.header()
    lines = ['[gd_resource type="Resource" script_class="FloorData" format=3]', ''] + header + [''] + subs + lines[len(header) + 3:]
    out_dir = os.path.join(ROOT, "data", "floors")
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "mine_floor_%d.tres" % number), "w", newline="\n") as f:
        f.write("\n".join(lines))
    return cells


def ascii_map(number, data):
    """Grid map of a floor for the report: rooms in cells, = open, | open, : gate/obstacle."""
    cells = {v[0]: k for k, v in data["rooms"].items()}
    xs = [c[0] for c in cells]
    ys = [c[1] for c in cells]
    link_at = {}
    for a, b, kind, key, main in data["links"]:
        ca, cb = data["rooms"][a][0], data["rooms"][b][0]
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


if __name__ == "__main__":
    # C5.3: `gen_mine_floors.py 3` rewrites floor 3 only (floors 1–2 are the demo and stay as they are).
    only = [int(a) for a in sys.argv[1:]]
    for number, data in FLOORS.items():
        if only and number not in only:
            continue
        write_floor(number, data)
        print("floor %d: %d rooms" % (number, len(data["rooms"])))
        print(ascii_map(number, data))
