#!/usr/bin/env python3
"""Writes the two fixed floors of the Cellar (D4, docs/redesign/CELLAR_ROOMS.md).

Reads tools/cellar/rooms.py and uses the writers of tools/gen_mine_floors.py, like the Ruins. The
painted rooms come from tools/pixel_art/paint_cellar_rooms.py.

Run from the repo root:  python3 tools/gen_cellar_floors.py [floor...]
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


cellar = _load("cellar_rooms", "cellar", "rooms.py")
gen = _load("cellar_writers", "gen_mine_floors.py")
gen.mine = cellar
gen.FLOORS = cellar.FLOORS
gen.AREA = "cellar"
gen.NODE_NAME = "CellarRoom"
gen.TILESET = "res://resources/tilesets/ruins_placeholder_tileset.tres"
gen.ITEMS = {"G": "res://data/items/glow_moss.tres"}
CELLAR = "res://scenes/enemies/cellar/%s.tscn"
gen.ENTITY_SCENES = {
    "W": ("GuestTraveler", CELLAR % "ash_guest_traveler"),
    "O": ("GuestMiner", CELLAR % "ash_guest_miner"),
    "J": ("GuestHunter", CELLAR % "ash_guest_hunter"),
    "K": ("GuestCourier", CELLAR % "ash_guest_courier"),
    "E": ("GreyEmber", CELLAR % "grey_ember"),
    "Z": ("Breath", CELLAR % "the_breath"),
    "M": ("Miner", "res://scenes/enemies/hollow_miner.tscn"),
    "B": ("Beetle", "res://scenes/enemies/coal_beetle.tscn"),
    "F": ("Burner", "res://scenes/enemies/hollow_burner.tscn"),
    "R": ("Root", "res://scenes/enemies/hollow_root.tscn"),
    "I": ("Wisp", "res://scenes/enemies/ash_wisp.tscn"),
    "X": ("Pages", "res://scenes/enemies/ruins/living_pages.tscn"),
    "Q": ("Townsman", "res://scenes/enemies/ruins/hollow_townsfolk.tscn"),
    "V": ("Vein", "res://scenes/dungeon/ore_vein.tscn"),
    "G": ("Moss", "res://scenes/items/pickup.tscn"),
}
gen.PROP_SCRIPTS = dict(gen.PROP_SCRIPTS, hint=gen.WORLD + "wall_reading.gd", board=gen.WORLD + "lamp_board.gd", bowl=gen.WORLD + "cold_bowl.gd", echo=gen.WORLD + "echo_altar.gd", table=gen.WORLD + "supper_table.gd")
gen.PROP_NODE_TYPES = dict(gen.PROP_NODE_TYPES, hint="StaticBody2D", board="StaticBody2D", echo="StaticBody2D", table="StaticBody2D", bowl="StaticBody2D")
_plain_value = gen.prop_value


def prop_value(key, value, ext):
    if key == "symbol_keys":
        return "PackedStringArray(%s)" % ", ".join('"%s"' % v for v in value), None
    return _plain_value(key, value, ext)


gen.prop_value = prop_value

INTRO = ["# Phòng Tầng Hầm (Lô D4)", "", "> Sinh tự động bởi `tools/gen_cellar_floors.py` từ `tools/cellar/rooms.py`. Đừng sửa tay.", "",
         "- 16 phòng, 2 tầng, mỗi phòng 40 × 22 ô, vừa một màn hình. Thiết kế chung ở `CELLAR_DESIGN.md`.",
         "- Tầng 1 là nhà mình: đồ quen bản cũ hơn. Tầng 2 là Đường Than Gốc: ba khu cũ lộ qua kẽ nứt.",
         "- Ánh sáng: H1-01 sáng nhất, H2-06 chỉ còn đèn hông Maren, H2-07 sáng lại quanh bàn ăn. Phòng nào nền, chân tường và viền quái cũng qua ngưỡng của `tests/test_cellar_light.gd`.",
         "- Bản tro của khách quen (W Lữ Khách, O Thợ Mỏ Già, J Thợ Săn, K Người Đưa Thư) không đánh trước, không giữ cửa. Bấm E đưa món họ thích (lấy từ hộp cơm hoặc kho quán), hoặc Nứt rồi Thắp Lại. Cách nào họ cũng kể lại ngọn đèn mình nhớ (câu đố H1-07).",
         "- E Đốm Xám: uống ánh sáng. Dụ chúng lao qua chậu lửa nguội (`bowl`) thì chúng rơi vào, lửa sáng lại.",
         "- `echo` Hồi Âm: cứ 3 người đã cứu đang ở quán thì được nghe quán vọng xuống một lần mỗi tầng: đầy máu và Hơi Ấm.",
         "- `table` bàn ăn hai người: nghỉ một lần, và là chỗ tỉnh lại khi gục trước Hơi Thở.",
         "- M thợ rỗng, B bọ giáp, F người đốt rừng, R gốc rễ, I đốm tro, X trang sống, Q một người dân, V vỉa than, G rêu, Z Hơi Thở.", ""]

if __name__ == "__main__":
    gen.main()
    gen.write_doc("CELLAR_ROOMS.md", INTRO)
