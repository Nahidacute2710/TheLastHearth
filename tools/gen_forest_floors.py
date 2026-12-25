#!/usr/bin/env python3
"""Writes the four fixed floors of the Ash Forest (D2, docs/redesign/FOREST_ROOMS.md).

Reads tools/forest/rooms.py and uses the writers of tools/gen_mine_floors.py: every room becomes
scenes/dungeon/forest/floor_N/room_rN_XX.tscn, every floor data/floors/forest_floor_N.tres, and
FOREST_ROOMS.md = FOREST_ROOMS_INTRO.md + the generated maps. The painted rooms come from
tools/pixel_art/paint_forest_rooms.py.

Run from the repo root:  python3 tools/gen_forest_floors.py [floor...]
(gen_ruins_floors.py still expects the C5 version of this file: D3 rebuilds the Ruins.)
"""
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, *path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, *path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


forest = _load("forest_rooms", "forest", "rooms.py")
gen = _load("forest_writers", "gen_mine_floors.py")
gen.mine = forest
gen.FLOORS = forest.FLOORS
gen.AREA = "forest"
gen.NODE_NAME = "ForestRoom"
gen.TILESET = "res://resources/tilesets/forest_placeholder_tileset.tres"
gen.ITEMS = {"M": "res://data/items/cave_mushroom.tres"}
gen.ITEM_COUNTS = {"M": 2}
gen.ENTITY_SCENES = {
    "W": ("Wolves", "res://scenes/enemies/ash_wolf_pack.tscn"),
    "w": ("Wolf", "res://scenes/enemies/ash_wolf.tscn"),
    "O": ("Root", "res://scenes/enemies/hollow_root.tscn"),
    "S": ("Wisp", "res://scenes/enemies/ash_wisp.tscn"),
    "B": ("Burner", "res://scenes/enemies/hollow_burner.tscn"),
    "K": ("Trunk", "res://scenes/dungeon/ash_trunk.tscn"),
    "Y": ("Bush", "res://scenes/dungeon/berry_bush.tscn"),
    "M": ("Mushroom", "res://scenes/items/pickup.tscn"),
    "L": ("Lantern", "res://scenes/dungeon/lantern.tscn"),
    "A": ("Antler", "res://scenes/enemies/ash_antler.tscn"),
}
gen.PROP_SCRIPTS = dict(gen.PROP_SCRIPTS, camp=gen.WORLD + "campfire_station.gd", lanterns=gen.WORLD + "sequence_puzzle.gd",
                        sap=gen.WORLD + "sap_flow_puzzle.gd", moon=gen.WORLD + "moonlight_puzzle.gd")
gen.PROP_NODE_TYPES = dict(gen.PROP_NODE_TYPES, camp="StaticBody2D")
gen.TRAP_NAMES = {"prop": "Cây khô sắp đổ", "gas": "Túi bào tử", "pool": "Vũng nhựa", "keg": "Thùng dầu"}

LEGEND = ["", "- `#` cây và bụi, `o` vật cản, `~` suối nhựa / khe / hồ, chữ thường là bẫy, chữ hoa là quái và nguyên liệu.",
          "- Chữ cái: W bầy sói, w một con sói, O rễ, S đốm, B người đốt rừng (ở R1-11 là Runa, R2-05 là Osk), K gỗ, Y quả mọng, M nấm gốc cây, L cột đèn, A Lão Gạc; `*` đồ vật dùng được.", ""]

if __name__ == "__main__":
    gen.main()
    with open(os.path.join(gen.ROOT, "docs", "redesign", "FOREST_ROOMS_INTRO.md"), encoding="utf-8") as f:
        gen.write_doc("FOREST_ROOMS.md", f.read().rstrip().split("\n") + LEGEND)
