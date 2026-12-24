extends "res://tests/art/art_capturer.gd"
## Drives tests/art/capture_ruins.gd (C6): rooms of the three floors and staged fights.

## Shot name -> [floor, room id, kind]. Kinds: "room" (Maren in the middle, creatures live for a
## moment), "fight" (Maren beside the room's creatures).
const ROOMS: Dictionary[String, Array] = {
	"t1_road": [1, &"T1-02", "room"],
	"t1_statues": [1, &"T1-04", "puzzle"],
	"t1_alley": [1, &"T1-07", "room"],
	"t2_dining": [2, &"T2-03", "room"],
	"t2_mirrors": [2, &"T2-07", "puzzle"],
	"t2_judgement": [2, &"T2-11", "room"],
	"t3_names": [3, &"T3-08", "room"],
	"t3_chant": [3, &"T3-04", "puzzle"],
}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.0)
	var router: Node = get_tree().root.get_node("SceneRouter")
	get_tree().root.get_node("SaveManager").call(&"set_show_hints", false)
	get_tree().root.get_node("GameState").call(&"equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	var only: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	var floor_now: int = 0
	for shot: String in ROOMS:
		if not only.is_empty() and not shot in only:
			continue
		var entry: Array = ROOMS[shot]
		if floor_now != int(entry[0]):
			floor_now = int(entry[0])
			MineTravel.next_ruins_floor = floor_now
			router.call(&"go_to", &"ruins", &"entrance")
			await _wait(1.5)
		await _shoot_ruins_room(router.call(&"get_current_level") as Node2D, entry[1] as StringName, str(entry[2]), shot)
	print("ART_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


func _shoot_ruins_room(level: Node2D, room: StringName, kind: String, shot: String) -> void:
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	player.call(&"set_god_mode", true)
	player.global_position = rect.get_center() + (Vector2(24, 28) if kind == "puzzle" else Vector2.ZERO)
	player.reset_physics_interpolation()
	await _wait(1.0 if kind == "puzzle" else 1.4)
	await _shoot(shot, true, 2)
