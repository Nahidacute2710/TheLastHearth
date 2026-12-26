#!/usr/bin/env python3
"""Writes the five fixed floors of the Vael Ruins (D3, docs/redesign/RUINS_ROOMS.md).

Reads tools/ruins/rooms.py and uses the writers of tools/gen_mine_floors.py: every room becomes
scenes/dungeon/ruins/floor_N/room_vN_XX.tscn, every floor data/floors/ruins_floor_N.tres, and
RUINS_ROOMS.md = RUINS_ROOMS_INTRO.md + the generated maps. The painted rooms come from
tools/pixel_art/paint_ruins_rooms.py.

Run from the repo root:  python3 tools/gen_ruins_floors.py [floor...]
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


ruins = _load("ruins_rooms", "ruins", "rooms.py")
gen = _load("ruins_writers", "gen_mine_floors.py")
gen.mine = ruins
gen.FLOORS = ruins.FLOORS
gen.AREA = "ruins"
gen.NODE_NAME = "RuinsRoom"
gen.TILESET = "res://resources/tilesets/ruins_placeholder_tileset.tres"
gen.ITEMS = {"R": "res://data/items/ash_rye.tres", "Y": "res://data/items/temple_honey.tres"}
gen.ITEM_COUNTS = {"Y": 2}
ENEMY = "res://scenes/enemies/ruins/%s.tscn"
gen.ENTITY_SCENES = {
    "P": ("Procession", ENEMY % "hollow_procession"),
    "Q": ("Townsman", ENEMY % "hollow_townsfolk"),
    "G": ("Guard", ENEMY % "shield_guard"),
    "D": ("Lantern", ENEMY % "drift_lantern"),
    "C": ("Scribe", ENEMY % "lesser_scribe"),
    "U": ("Statue", ENEMY % "watching_statue"),
    "N": ("Watchman", ENEMY % "hollow_watchman"),
    "X": ("Pages", ENEMY % "living_pages"),
    "H": ("Keeper", ENEMY % "hollow_keeper"),
    "B": ("Celebrant", "res://scenes/enemies/celebrant/hollow_celebrant.tscn"),
    "V": ("Brazier", "res://scenes/dungeon/ore_vein.tscn"),
    # D5: burnt timber of the city, the same thing as the fallen trunks of the forest: a little Ash Wood.
    "K": ("Timber", "res://scenes/dungeon/ash_trunk.tscn"),
    "L": ("StreetLamp", "res://scenes/dungeon/street_lamp.tscn"),
    "R": ("Rye", "res://scenes/items/pickup.tscn"),
    "Y": ("Honey", "res://scenes/items/pickup.tscn"),
}
gen.PROP_SCRIPTS = dict(gen.PROP_SCRIPTS, lamp=gen.WORLD + "procession_lamp.gd", statues=gen.WORLD + "statue_puzzle.gd", names=gen.WORLD + "name_stele_puzzle.gd",
                        hint=gen.WORLD + "wall_reading.gd", mirrors=gen.WORLD + "mirror_puzzle.gd", chant=gen.WORLD + "chant_puzzle.gd",
                        windows=gen.WORLD + "sequence_puzzle.gd", books=gen.WORLD + "sequence_puzzle.gd")
gen.PROP_NODE_TYPES = dict(gen.PROP_NODE_TYPES, lamp="StaticBody2D", hint="StaticBody2D")
gen.TRAP_NAMES = {"prop": "Cột nứt / kệ nghiêng", "gas": "Bụi bột / hương", "pool": "Vũng sáp, hồ dán", "keg": "Bình dầu đèn", "steam": "Miệng bễ lò"}
_plain_value = gen.prop_value


def prop_value(key, value, ext):
    if key == "symbol_keys":
        return "PackedStringArray(%s)" % ", ".join('"%s"' % v for v in value), None
    return _plain_value(key, value, ext)


gen.prop_value = prop_value

LEGEND = ["", "- `#` nhà và tường, `o` vật cản, `~` giếng sách (chân không qua, giấy và đèn bay qua được), chữ thường là bẫy, chữ hoa là quái và nguyên liệu.",
          "- Chữ cái: P đoàn rước, Q một người dân, G lính khiên, D Đèn Rước Bay, C kẻ chép nhỏ, U Tượng Canh, N Phu Canh Rỗng, X Trang Sống, H Người Giữ Lửa Rỗng, L cột đèn đường, V chậu than, R lúa mạch, Y mật ong đền, B Chủ Lễ Rỗng; `*` đồ vật dùng được.", ""]

if __name__ == "__main__":
    gen.main()
    with open(os.path.join(gen.ROOT, "docs", "redesign", "RUINS_ROOMS_INTRO.md"), encoding="utf-8") as f:
        gen.write_doc("RUINS_ROOMS.md", f.read().rstrip().split("\n") + LEGEND)
