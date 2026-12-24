#!/usr/bin/env python3
"""Writes the three fixed floors of the Vael Ruins (C6.1, docs/redesign/RUINS_DESIGN.md §2-4).

Same grid, door zones, FloorData format and writers as the Ash Forest (tools/gen_forest_floors.py);
only the rooms, the enemies and the props differ. Rooms: scenes/dungeon/ruins/floor_N/room_tN_XX.tscn,
floors: data/floors/ruins_floor_N.tres. Room ids start with "T" (T1-04, Tan Tich) so run-memory
keys never clash with the mine's or the forest's.

Legend in the marks: P Hollow Townsfolk procession, Q one townsman, G Shield Guard, D Drifting
Lantern, C Lesser Scribe, U Watching Statue, V dead brazier with embers left (Ember Coal), B Hollow
Celebrant (boss).

Run from the repo root:  python3 tools/gen_ruins_floors.py
The scenes are the source of truth afterwards. Only the Python standard library is used.
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_forest_floors as base  # noqa: E402
import gen_mine_floors as mine  # noqa: E402

base.AREA = "ruins"
base.TILESET = "res://resources/tilesets/ruins_placeholder_tileset.tres"

base.BASES = {
    # The procession road: roofless houses on both sides, the paved way in the middle.
    "avenue": [
        "########################",
        "#..###..........###....#",
        "#..#.#..........#.#....#",
        "#..#............#......#",
        "#..##...#....#..##.....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..##...#....#..##.....#",
        "#..#............#......#",
        "#..#.#..........#.#....#",
        "#..###..........###....#",
        "########################",
    ],
    # The city gate: the avenue with its north-west house gone, where the road home and Maren stand.
    "gate": [
        "########################",
        "#...............###....#",
        "#...............#.#....#",
        "#...............#......#",
        "#.......#....#..##.....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..##...#....#..##.....#",
        "#..#............#......#",
        "#..#.#..........#.#....#",
        "#..###..........###....#",
        "########################",
    ],
    # A square between columns.
    "plaza": [
        "########################",
        "##....................##",
        "#......................#",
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
        "#......................#",
        "##....................##",
        "########################",
    ],
    # A colonnade: two rows of columns, some fallen.
    "colonnade": [
        "########################",
        "#......................#",
        "#......................#",
        "#..#..#..#....#..#..#..#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..#..##......#.....#..#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    # Stalls and rubble.
    "market": [
        "########################",
        "#......................#",
        "#.###..............###.#",
        "#......................#",
        "#....##..........##....#",
        "#......................#",
        "#......................#",
        "#.........##...........#",
        "#.........##...........#",
        "#......................#",
        "#......................#",
        "#....##..........##....#",
        "#......................#",
        "#.###..............###.#",
        "#......................#",
        "########################",
    ],
    # Low walls of a barracks: lanes between bunks.
    "barracks": [
        "########################",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "#..####..........####..#",
        "#......................#",
        "########################",
    ],
    # A guild hall: pillars down the middle.
    "hall": [
        "########################",
        "#......................#",
        "#......................#",
        "#......................#",
        "#.....##........##.....#",
        "#.....##........##.....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#.....##........##.....#",
        "#.....##........##.....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "########################",
    ],
    # Fallen book shelves: a small maze.
    "library": [
        "########################",
        "#......................#",
        "#.#####..........#####.#",
        "#......................#",
        "#...#####......#####...#",
        "#......................#",
        "#......................#",
        "#.........####.........#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#...#####......#####...#",
        "#......................#",
        "#.#####..........#####.#",
        "#......................#",
        "########################",
    ],
    # The temple: a ring of burnt black stone.
    "temple": [
        "########################",
        "###..................###",
        "##....................##",
        "#.....#..........#.....#",
        "#......................#",
        "#...#..............#...#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#...#..............#...#",
        "#......................#",
        "#.....#..........#.....#",
        "##....................##",
        "###..................###",
        "########################",
    ],
    # Mini-boss room: free floor with four columns to run around (the shield charge sticks in them).
    "court": [
        "########################",
        "#......................#",
        "#......................#",
        "#......................#",
        "#....#............#....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#....#............#....#",
        "#......................#",
        "#......................#",
        "#......................#",
        "########################",
    ],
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
    # The Root Coal Road: a narrow warm tunnel going down.
    "tunnel": [
        "########################",
        "########........########",
        "########........########",
        "#######..........#######",
        "#######..........#######",
        "#####..............#####",
        "#......................#",
        "#......................#",
        "#......................#",
        "#......................#",
        "#####..............#####",
        "#######..........#######",
        "#######..........#######",
        "########........########",
        "########........########",
        "########################",
    ],
}

_ENEMY = "res://scenes/enemies/ruins/%s.tscn"
base.ENTITY_SCENES = {
    "P": ("Procession", _ENEMY % "hollow_procession"),
    "Q": ("Townsman", _ENEMY % "hollow_townsfolk"),
    "G": ("Guard", _ENEMY % "shield_guard"),
    "D": ("Lantern", _ENEMY % "drift_lantern"),
    "C": ("Scribe", _ENEMY % "lesser_scribe"),
    "U": ("Statue", _ENEMY % "watching_statue"),
    "B": ("Celebrant", "res://scenes/enemies/celebrant/hollow_celebrant.tscn"),
    "V": ("Brazier", "res://scenes/dungeon/ore_vein.tscn"),
}
base.FEET = {"P", "Q", "G", "D", "C", "U", "B"}
_WORLD = "res://scenes/dungeon/world/%s.gd"
base.PROP_SCRIPTS = {
    "chest": _WORLD % "chest",
    "note": _WORLD % "story_note",
    "altar": _WORLD % "silent_altar",
    "lamp": _WORLD % "procession_lamp",
    "stairs": _WORLD % "stairs",
    "statues": _WORLD % "statue_puzzle",
    "names": _WORLD % "name_stele_puzzle",
    "hint": _WORLD % "wall_reading",
    "mirrors": _WORLD % "mirror_puzzle",
    "chant": _WORLD % "chant_puzzle",
    "miniboss": _WORLD % "mini_boss_spawn",
}
base.PROP_NODE_TYPES = {k: "StaticBody2D" for k in ("chest", "note", "altar", "lamp", "stairs", "hint")}
base.MINIBOSS_SCENES = {
    "captain": (_ENEMY % "guard_captain", 1.0),
    "scribe": (_ENEMY % "name_scribe", 1.0),
    "torchbearer": (_ENEMY % "torchbearer", 1.0),
}
items = base.items


def stairs(target, going_down):
    kind, at, values = base.stairs(target, going_down)
    return (kind, at, dict(values, level_id="ruins"))


def miniboss(*args, **extra):
    """Ruins mini-bosses are drawn at their own size (64-80 px art), so they are not scaled up."""
    return base.miniboss(*args, size_factor=1.0, **extra)


def lamp(floor, room, order, at=(12, 5)):
    """A Procession Lamp: `order` is its depth along the road (1 = the way in)."""
    return ("lamp", at, {"floor_number": floor, "room_id": room, "order": order,
                         "flag_id": "" if order == 1 else "lamp_%s" % room.replace("-", "_").lower()})


base.FLOORS = {
    1: {
        "entrance": "T1-01", "stairs_down": "T1-13",
        "rooms": {
            "T1-01": ((0, 0), "gate", [], [lamp(1, "T1-01", 1),
                     ("hint", (15, 9), {"text_key": "RUINS_READ_GATE", "look": 1})], {}),
            # One line and then one guard: the first two rooms teach one enemy at a time (C6.6, bot data).
            "T1-02": ((1, 0), "avenue", [("P", 8, 7)], [], {}),
            "T1-03": ((2, 0), "market", [("D", 7, 6), ("D", 16, 5), ("D", 14, 11), ("V", 4, 12)],
                     [("chest", (12, 3), dict(items(("ember", 4))))], {}),
            "T1-04": ((3, 0), "plaza", [], [("statues", (12, 8), {"flag_id": "puzzle_t1_04", "reward_flag": "key_statue_box",
                     "second_flag": "key_hearthkeepers"}),
                     ("chest", (12, 3), {"key": "key_statue_box", "grants": ["blueprint3_rusty_pickaxe"],
                                         "notes": ["ITEM_BLUEPRINT3_PICKAXE"], **items(("ember", 4))})], {}),
            "T1-05": ((0, 1), "colonnade", [("Q", 8, 8), ("Q", 15, 8), ("V", 20, 13)],
                     [("chest", (12, 5), dict(items(("ember", 4), ("sap", 2))))], {}),
            "T1-06": ((1, 1), "avenue", [("G", 14, 8)], [("altar", (12, 5), {})], {}),
            "T1-07": ((2, 1), "avenue", [("P", 8, 7), ("U", 14, 9)], [], {}),
            "T1-08": ((3, 1), "hall", [("Q", 8, 7), ("V", 4, 3)],
                     [("note", (12, 5), {"flag_id": "doc_ruins_proclamation", "title_key": "DOC_RUINS_PROCLAMATION"})], {}),
            "T1-09": ((0, 2), "market", [("D", 15, 6), ("V", 19, 9)],
                     [("chest", (7, 6), {"key": "key_hearthkeepers", "grants": ["blueprint3_kitchen_cleaver"],
                                         "notes": ["ITEM_BLUEPRINT3_CLEAVER"], **items(("ember", 6))})], {}),
            "T1-10": ((1, 2), "barracks", [("G", 7, 7), ("G", 16, 7), ("G", 12, 10), ("U", 12, 5)], [], {}),
            "T1-11": ((2, 2), "colonnade", [("V", 4, 13)], [lamp(1, "T1-11", 2)], {}),
            "T1-12": ((3, 2), "court", [], [miniboss("captain", "miniboss_t1_12", "MINIBOSS_GUARD_CAPTAIN",
                     ["key_guild_seal", "awakening_1"], ["ITEM_KEY_GUILD_SEAL", "ITEM_AWAKENING"], **items(("ember", 6)))], {}),
            "T1-13": ((1, 3), "hall", [("V", 4, 3)], [stairs(2, True)], {}),
            "T1-S": ((4, 0), "market", [], [("note", (12, 6), {"flag_id": "relic_ruins_lamphook", "title_key": "RELIC_RUINS_LAMPHOOK"}),
                    ("chest", (17, 9), dict(items(("ember", 6))))], {"secret": True}),
        },
        "links": [
            ("T1-01", "T1-02", "OPEN", "", True), ("T1-02", "T1-03", "OPEN", "", False), ("T1-03", "T1-04", "OPEN", "", False),
            ("T1-04", "T1-08", "OPEN", "", False), ("T1-01", "T1-05", "OPEN", "", False), ("T1-02", "T1-06", "OPEN", "", True),
            ("T1-06", "T1-07", "OPEN", "", True), ("T1-07", "T1-08", "OPEN", "", True), ("T1-08", "T1-12", "OPEN", "", True),
            ("T1-12", "T1-11", "OPEN", "", True), ("T1-11", "T1-10", "OPEN", "", True), ("T1-10", "T1-09", "OPEN", "", False),
            ("T1-09", "T1-05", "ONE_WAY", "", False), ("T1-10", "T1-13", "KEY_GATE", "key_guild_seal", True),
            ("T1-04", "T1-S", "SKILL", "hook_chasm", False),
        ],
        "key_sources": {"key_statue_box": "T1-04", "key_hearthkeepers": "T1-04", "key_guild_seal": "T1-12"},
        "variants": ["collapse T1-03>T1-04", "procession T1-05", "lantern T1-09", "statue T1-08"],
    },
    2: {
        "entrance": "T2-01", "stairs_down": "T2-13",
        "rooms": {
            "T2-01": ((0, 0), "hall", [], [lamp(2, "T2-01", 3), stairs(1, False)], {}),
            "T2-02": ((1, 0), "colonnade", [("C", 5, 5), ("C", 18, 5), ("C", 12, 10)],
                     [("hint", (12, 3), {"text_key": "RUINS_READ_PORTRAITS", "look": 2, "needs_fire_eye": True})], {}),
            "T2-03": ((2, 0), "library", [("P", 8, 9), ("V", 21, 12)],
                     [("chest", (12, 3), dict(items(("ember", 5), ("wood", 3)))),
                      ("hint", (4, 6), {"text_key": "RUINS_READ_ROLLCALL", "look": 0})], {}),
            "T2-04": ((0, 1), "open", [], [("names", (12, 6), {"flag_id": "puzzle_t2_04", "reward_flag": "doc_hearthkeeper_roster"})], {}),
            "T2-05": ((1, 1), "library", [("U", 5, 9)], [("altar", (12, 5), {})], {}),
            "T2-06": ((2, 1), "barracks", [("D", 12, 10)],
                     [("note", (12, 5), {"flag_id": "mem_ruins_1", "title_key": "MEM_RUINS_1"}),
                      ("hint", (7, 7), {"text_key": "RUINS_READ_SCHOOL", "look": 0})], {}),
            "T2-07": ((3, 1), "open", [], [("mirrors", (12, 8), {"flag_id": "puzzle_t2_07", "reward_flag": "mirror_door",
                     "second_flag": "key_storeroom"})], {}),
            "T2-08": ((0, 2), "library", [("U", 6, 7), ("U", 17, 8)],
                     [("chest", (12, 5), {"key": "key_storeroom", "grants": ["blueprint3_smith_hammer"],
                                          "notes": ["ITEM_BLUEPRINT3_HAMMER"], **items(("ember", 6))})], {}),
            "T2-09": ((1, 2), "hall", [("C", 8, 8), ("V", 4, 13)], [], {}),
            "T2-10": ((2, 2), "colonnade", [("G", 8, 8), ("G", 15, 8), ("D", 6, 5), ("D", 17, 10)], [], {}),
            "T2-11": ((3, 2), "temple", [("C", 8, 5), ("C", 15, 5), ("C", 8, 10), ("C", 15, 10)], [], {}),
            "T2-12": ((2, 3), "court", [], [miniboss("scribe", "miniboss_t2_12", "MINIBOSS_NAME_SCRIBE",
                     ["key_temple", "doc_scribe_last_page", "awakening_2"], ["ITEM_KEY_TEMPLE", "DOC_SCRIBE_LAST_PAGE", "ITEM_AWAKENING"], **items(("ember", 6)))], {}),
            "T2-13": ((2, 4), "hall", [("V", 4, 3)], [stairs(3, True)], {}),
            "T2-S": ((1, 3), "barracks", [], [("note", (12, 7), {"flag_id": "relic_ruins_badge", "title_key": "RELIC_RUINS_BADGE"}),
                    ("chest", (17, 9), dict(items(("ember", 8))))], {"secret": True}),
        },
        "links": [
            ("T2-01", "T2-02", "OPEN", "", True), ("T2-02", "T2-03", "OPEN", "", True), ("T2-01", "T2-04", "OPEN", "", False),
            ("T2-02", "T2-05", "OPEN", "", False), ("T2-03", "T2-06", "OPEN", "", True), ("T2-05", "T2-06", "OPEN", "", False),
            ("T2-06", "T2-07", "OPEN", "", True), ("T2-07", "T2-11", "FLAG_GATE", "mirror_door", True),
            ("T2-08", "T2-04", "ONE_WAY", "", False), ("T2-05", "T2-09", "OPEN", "", False), ("T2-08", "T2-09", "OPEN", "", False),
            ("T2-11", "T2-10", "OPEN", "", True), ("T2-10", "T2-12", "OPEN", "", True), ("T2-12", "T2-13", "OPEN", "", True),
            ("T2-09", "T2-S", "SKILL", "illusory_wall", False),
        ],
        "key_sources": {"mirror_door": "T2-07", "key_storeroom": "T2-07", "key_temple": "T2-12"},
        "variants": ["collapse T2-05>T2-06", "statue T2-03", "lantern T2-09", "procession T2-05"],
    },
    3: {
        "entrance": "T3-01", "stairs_down": "",
        "rooms": {
            "T3-01": ((0, 0), "temple", [], [lamp(3, "T3-01", 4), stairs(2, False)], {}),
            "T3-02": ((1, 0), "colonnade", [("G", 8, 7), ("G", 15, 7), ("G", 12, 10), ("V", 21, 13)], [], {}),
            "T3-03": ((2, 0), "hall", [("C", 8, 8), ("Q", 14, 8)], [("chest", (12, 3), dict(items(("ember", 6), ("sap", 2))))], {}),
            "T3-04": ((0, 1), "open", [], [("chant", (12, 8), {"flag_id": "puzzle_t3_04", "reward_flag": "key_temple_store"}),
                     ("note", (12, 3), {"flag_id": "mem_ruins_2", "title_key": "MEM_RUINS_2", "needs_flag": "puzzle_t3_04"})], {}),
            "T3-05": ((1, 1), "temple", [("D", 7, 8), ("D", 16, 8)], [("altar", (12, 5), {}),
                     ("hint", (12, 10), {"text_key": "RUINS_READ_ROOT_COAL", "look": 3})], {}),
            "T3-06": ((2, 1), "court", [], [miniboss("torchbearer", "miniboss_t3_06", "MINIBOSS_TORCHBEARER",
                     ["doc_rite_order", "awakening_3"], ["DOC_RITE_ORDER", "ITEM_AWAKENING"], **items(("ember", 8)))], {}),
            "T3-07": ((2, 2), "barracks", [("U", 7, 7), ("U", 16, 9), ("C", 12, 5), ("C", 12, 10)], [], {}),
            "T3-08": ((1, 2), "colonnade", [("P", 8, 5), ("P", 8, 10)], [("hint", (12, 3), {"text_key": "RUINS_READ_SCRATCHED", "look": 2})], {}),
            "T3-09": ((0, 2), "plaza", [("D", 7, 6), ("G", 15, 9), ("V", 19, 12)],
                     [("chest", (12, 5), {"key": "key_temple_store", "grants": ["blueprint3_woodcutter_axe"],
                                          "notes": ["ITEM_BLUEPRINT3_AXE"], **items(("ember", 8))})], {}),
            "T3-10": ((1, 3), "hall", [], [lamp(3, "T3-10", 5)], {}),
            "T3-11": ((1, 4), "open", [("B", 12, 8)], [], {"boss": True}),
            "T3-12": ((1, 5), "tunnel", [], [("hint", (12, 12), {"text_key": "RUINS_READ_WARM_WALL", "look": 4,
                     "grants": ["seen_warm_wall"]})], {}),
            "T3-S": ((3, 0), "temple", [], [("note", (12, 7), {"flag_id": "doc_ruins_letter_y", "title_key": "DOC_RUINS_LETTER_Y"}),
                    ("chest", (17, 9), dict(items(("ember", 10))))], {"secret": True}),
        },
        "links": [
            ("T3-01", "T3-02", "OPEN", "", True), ("T3-02", "T3-03", "OPEN", "", True), ("T3-01", "T3-04", "OPEN", "", False),
            ("T3-02", "T3-05", "OPEN", "", False), ("T3-03", "T3-06", "OPEN", "", True), ("T3-05", "T3-08", "OPEN", "", False),
            ("T3-06", "T3-07", "OPEN", "", True), ("T3-07", "T3-08", "OPEN", "", True), ("T3-08", "T3-09", "OPEN", "", False),
            ("T3-09", "T3-04", "ONE_WAY", "", False), ("T3-08", "T3-10", "OPEN", "", True),
            ("T3-10", "T3-11", "KEY_GATE", "key_temple", True), ("T3-11", "T3-12", "FLAG_GATE", "celebrant_down", True),
            ("T3-03", "T3-S", "SKILL", "ash_pit", False),
        ],
        "key_sources": {"key_temple_store": "T3-04", "celebrant_down": "T3-11"},
        "variants": ["collapse T3-05>T3-08", "procession T3-05", "statue T3-09", "lantern T3-02"],
    },
}


if __name__ == "__main__":
    for number, data in base.FLOORS.items():
        base.write_floor(number, data)
        print("ruins floor %d: %d rooms" % (number, len(data["rooms"])))
        print(mine.ascii_map(number, data))
