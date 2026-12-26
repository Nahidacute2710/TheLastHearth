extends "res://tests/art/art_capturer.gd"
## Drives tests/art/capture_a9.gd.

## Shot -> [level, floor, room id, kind]. Kinds: "room", "mini" (the room's mini-boss fights Maren
## for a moment), "mini2" (the same in its phase 2), "boss <phase>", "tavern <x> <y>".
const SHOTS: Dictionary[String, Array] = {
	"mine3_room": [&"dungeon", 3, &"3-04", "room"],
	"mine3_room_b": [&"dungeon", 3, &"3-08", "room"],
	"brood": [&"dungeon", 3, &"3-06", "mini"],
	"brood_2": [&"dungeon", 3, &"3-06", "mini2"],
	"foreman_1": [&"dungeon", 3, &"", "boss 1"],
	"foreman_2": [&"dungeon", 3, &"", "boss 2"],
	"foreman_3": [&"dungeon", 3, &"", "boss 3"],
	"forest1_room": [&"forest", 1, &"R1-03", "room"],
	"forest1_camp": [&"forest", 1, &"R1-01", "room"],
	"forest2_room": [&"forest", 2, &"R2-03", "room"],
	"forest2_sap": [&"forest", 3, &"R3-04", "room"],
	"forest3_room": [&"forest", 3, &"R3-02", "room"],
	"forest3_moon": [&"forest", 4, &"R4-04", "room"],
	"alpha": [&"forest", 1, &"R1-10", "mini"],
	"elder": [&"forest", 3, &"R3-10", "mini"],
	"mother": [&"forest", 4, &"R4-06", "mini"],
	"antler_1": [&"forest", 4, &"", "boss 1"],
	"antler_2": [&"forest", 4, &"", "boss 2"],
	"antler_3": [&"forest", 4, &"", "boss 3"],
	"staff_a": [&"tavern", 0, &"", "tavern 330 170"],
	"staff_b": [&"tavern", 0, &"", "tavern 470 330"],
	"altar": [&"dungeon", 1, &"1-09", "prop SilentAltar"],
	"note": [&"dungeon", 3, &"", "prop StoryNote"],
	"lift": [&"dungeon", 1, &"", "prop LiftStation"],
	"dead_trees": [&"forest", 4, &"", "prop DeadTree"],
}

var _state: Node = null


func _run() -> void:
	# Software rendering is slow: draw only the frames of the shot itself.
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.0)
	var router: Node = get_tree().root.get_node("SceneRouter")
	_state = get_tree().root.get_node("GameState")
	get_tree().root.get_node("SaveManager").call(&"set_show_hints", false)
	_state.call(&"equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	_state.call(&"unlock_area", &"ash_forest", false)
	_state.set(&"day", 2)
	var only: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	var shots: Dictionary[String, Array] = _shots()
	for shot: String in shots:
		if only.is_empty() or shot in only:
			await _take(router, shots[shot], shot)
	print("ART_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


func _shots() -> Dictionary[String, Array]:
	return SHOTS


## Later batches stage their own kinds of shot here.
func _stage_shot(_level: Node2D, _player: Node2D, _entry: Array, _words: PackedStringArray) -> void:
	pass


func _take(router: Node, entry: Array, shot: String) -> void:
	var words: PackedStringArray = str(entry[3]).split(" ")
	MineTravel.next_floor = entry[1]
	MineTravel.next_forest_floor = entry[1]
	MineTravel.next_ruins_floor = entry[1]
	MineTravel.next_cellar_floor = entry[1]
	if words[0] == "boss":
		var script: String = "abandoned_mine" if entry[0] == &"dungeon" else "ash_forest"
		(load("res://scenes/dungeon/%s.gd" % script) as GDScript).set(&"start_at_boss_gate", true)
	if words[0] == "tavern":
		_state.call(&"add_gold", 500)
		var staff: Object = _state.get(&"staff")
		for id: StringName in [&"cook", &"server", &"porter"]:
			staff.call(&"hire", id)
	router.call(&"go_to", entry[0], &"entrance" if entry[0] != &"tavern" else &"")
	await _wait(1.5)
	var level: Node2D = router.call(&"get_current_level") as Node2D
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	player.call(&"set_god_mode", true)
	match words[0]:
		"tavern":
			_move(player, Vector2(float(words[1]), float(words[2])))
			await _wait(0.8)
		"room":
			_move(player, (level.call(&"get_room_rect_global", level.call(&"room_index_of", entry[2])) as Rect2).get_center())
			await _wait(1.2)
		"prop":
			for node: Node in level.find_children("*", "Node2D", true, false):
				var script: Script = node.get_script() as Script
				if script != null and script.get_global_name() == words[1] and (node as Node2D).visible:
					_move(player, (node as Node2D).global_position + Vector2(26, 14))
					break
			await _wait(0.8)
		"mini", "mini2":
			await _fight_mini(level, player, entry[2], words[0] == "mini2")
		"boss":
			await _fight_boss(level, player, int(words[1]))
		_:
			await _stage_shot(level, player, entry, words)
	RenderingServer.render_loop_enabled = true
	await _shoot(shot, true, 2)
	RenderingServer.render_loop_enabled = false


func _move(player: Node2D, at: Vector2) -> void:
	player.global_position = at
	player.reset_physics_interpolation()


func _fight_mini(level: Node2D, player: Node2D, room: StringName, second: bool) -> void:
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	var boss: Enemy = null
	for node: Node in level.find_children("*", "Enemy", true, false):
		if rect.has_point((node as Node2D).global_position) and node.has_meta(&"mini_boss"):
			boss = node as Enemy
	_move(player, boss.global_position + Vector2(-64, 24))
	await _wait(0.8)
	if second:
		boss.get_health().take_damage(boss.get_health().current_health - boss.get_health().max_health / 2)
		await _wait(2.0)
	await _until_state(boss, [Enemy.State.WINDUP, Enemy.State.ATTACK])
	await _wait(0.25)


## Drives the real boss into `phase`, then shoots during a wind-up.
func _fight_boss(level: Node2D, player: Node2D, phase: int) -> void:
	var boss: BossEnemy = null
	for node: Node in level.find_children("*", "Enemy", true, false):
		if node is BossEnemy:
			boss = node as BossEnemy
	_move(player, boss.arena.get_center() + Vector2(-60, 40))
	await _wait(1.2)
	var health: HealthComponent = boss.get_health()
	for next: int in range(2, phase + 1):
		var share: float = (boss.data as BossData).phases[next - 1].from_ratio
		health.take_damage(health.current_health - int(health.max_health * (share - 0.01)))
		await _wait(2.8)
	_move(player, boss.global_position + Vector2(-70, 34))
	await _wait(1.0)
	await _until_state(boss, [Enemy.State.WINDUP])
	await _wait(0.3)


func _until_state(enemy: Enemy, states: Array) -> void:
	for i: int in 400:
		if enemy.state in states:
			return
		await get_tree().physics_frame
