extends "res://tests/art/a9_capturer.gd"
## Drives tests/art/capture_a10.gd.

## Shot -> [level, floor, room id, kind]. Kinds: "dark" / "lit" (Maren in a room before / after its
## lantern), "behind <scene>" (a creature standing right in front of her), "hud <weapon>".
const A10_SHOTS: Dictionary[String, Array] = {
	"f1_dark": [&"forest", 1, &"R1-05", "dark"],
	"f1_lit": [&"forest", 1, &"R1-05", "lit"],
	"f2_dark": [&"forest", 2, &"R2-05", "dark"],
	"f2_lit": [&"forest", 2, &"R2-05", "lit"],
	"f3_dark": [&"forest", 3, &"R3-05", "dark"],
	"f3_lit": [&"forest", 3, &"R3-05", "lit"],
	"behind_foreman": [&"dungeon", 3, &"3-04", "behind hollow_foreman"],
	"behind_antler": [&"forest", 3, &"R3-02", "behind ash_antler"],
	"behind_wolf": [&"forest", 1, &"R1-03", "behind ash_wolf"],
	"hud_pickaxe": [&"dungeon", 1, &"1-02", "hud rusty_pickaxe"],
	"hud_cleaver": [&"dungeon", 1, &"1-02", "hud kitchen_cleaver"],
	"hud_hammer": [&"dungeon", 1, &"1-02", "hud smith_hammer"],
	"hud_axe": [&"dungeon", 1, &"1-02", "hud woodcutter_axe"],
}


func _shots() -> Dictionary[String, Array]:
	return A10_SHOTS


func _stage_shot(level: Node2D, player: Node2D, entry: Array, words: PackedStringArray) -> void:
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", entry[2]))
	_move(player, rect.get_center())
	match words[0]:
		"lit":
			(level.call(&"get_fog") as AshFog).light_room(rect)
		"behind":
			var creature: Node2D = (load("res://scenes/enemies/%s.tscn" % words[1]) as PackedScene).instantiate() as Node2D
			level.find_child("Entities").add_child(creature)
			_move(creature, rect.get_center() + Vector2(0, 14))
			await _wait(0.1)
			creature.process_mode = Node.PROCESS_MODE_DISABLED
		"hud":
			var weapon: WeaponData = load("res://data/items/%s.tres" % words[1]) as WeaponData
			_state.call(&"craft_weapon", weapon, true)
			_state.call(&"equip_weapon", weapon)
	await _wait(1.2)
