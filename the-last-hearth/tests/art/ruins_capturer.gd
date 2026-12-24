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
	# Fights: the last word is the move to catch.
	"captain_charge": [1, &"T1-12", "boss charge"],
	"captain_stuck": [1, &"T1-12", "boss stuck"],
	"scribe_letters": [2, &"T2-12", "boss letters"],
	"scribe_reading": [2, &"T2-12", "boss reading"],
	"scribe_copies": [2, &"T2-12", "boss copies"],
	"torch_sweep": [3, &"T3-06", "boss sweep"],
	"torch_planted": [3, &"T3-06", "boss planted"],
	# The Celebrant: one shot per phase, in the middle of its loop.
	"celebrant_1": [3, &"T3-11", "celebrant 1"],
	"celebrant_2": [3, &"T3-11", "celebrant 2"],
	"celebrant_3": [3, &"T3-11", "celebrant 3"],
	"celebrant_kneel": [3, &"T3-11", "celebrant 4"],
	# C6.5: what the Ruins open in the old places (floor, doorway between two rooms).
	"r_seal_door": [3, &"3-05", "door dungeon 3-V"],
	"r_stuck_cart": [3, &"3-10", "door dungeon 3-C"],
	"r_wide_chasm": [1, &"R1-08", "door forest R1-G"],
	"r_wide_pit": [2, &"R2-09", "door forest R2-W"],
	"r_cellar": [0, &"", "cellar"],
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
		if str(entry[2]).begins_with("celebrant "):
			await _shoot_celebrant(router, int(str(entry[2]).trim_prefix("celebrant ")), shot)
			floor_now = 0
			continue
		if str(entry[2]).begins_with("door ") or str(entry[2]) == "cellar":
			await _shoot_reward(router, entry, shot)
			floor_now = 0
			continue
		if floor_now != int(entry[0]):
			floor_now = int(entry[0])
			MineTravel.next_ruins_floor = floor_now
			router.call(&"go_to", &"ruins", &"entrance")
			await _wait(1.5)
		if str(entry[2]).begins_with("boss "):
			await _shoot_boss(router.call(&"get_current_level") as Node2D, entry[1] as StringName, str(entry[2]).trim_prefix("boss "), shot)
			continue
		await _shoot_ruins_room(router.call(&"get_current_level") as Node2D, entry[1] as StringName, str(entry[2]), shot)
	print("ART_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


func _shoot_reward(router: Node, entry: Array, shot: String) -> void:
	var state: Node = get_tree().root.get_node("GameState")
	(state.get(&"world") as WorldFlags).set_flag(&"seen_warm_wall")
	var words: PackedStringArray = str(entry[2]).split(" ")
	if words[0] == "cellar":
		router.call(&"go_to", &"tavern")
		await _wait(1.5)
		var player: Node2D = (router.call(&"get_current_level") as Node2D).find_child("Player", true, false) as Node2D
		player.global_position = (get_tree().root.find_child("CellarCrack", true, false) as Node2D).global_position + Vector2(-26, 6)
		await _wait(0.6)
		await _shoot(shot, true, 2)
		return
	state.call(&"unlock_area", &"ash_forest", false)
	MineTravel.next_floor = entry[0]
	MineTravel.next_forest_floor = entry[0]
	router.call(&"go_to", StringName(words[1]), &"entrance")
	await _wait(1.5)
	var level: FixedDungeon = router.call(&"get_current_level") as FixedDungeon
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	var door: Node2D = level.doorway_nodes[level.floor_data.link_between(entry[1], StringName(words[2]))] as Node2D
	player.call(&"set_god_mode", true)
	var room: Vector2 = level.get_room_rect_global(level.room_index_of(entry[1])).get_center()
	player.global_position = door.global_position + door.global_position.direction_to(Vector2(room.x, door.global_position.y)) * 80.0
	player.reset_physics_interpolation()
	await _wait(1.0)
	await _shoot(shot, true, 2)


func _shoot_ruins_room(level: Node2D, room: StringName, kind: String, shot: String) -> void:
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	player.call(&"set_god_mode", true)
	player.global_position = rect.get_center() + (Vector2(24, 28) if kind == "puzzle" else Vector2.ZERO)
	player.reset_physics_interpolation()
	await _wait(1.0 if kind == "puzzle" else 1.4)
	await _shoot(shot, true, 2)


## Runs the real fight (Maren in god mode, standing still) until the wanted moment, then shoots.
func _shoot_boss(level: Node2D, room: StringName, moment: String, shot: String) -> void:
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	var boss: RuinsMiniBoss = null
	for node: Node in level.find_children("*", "Enemy", true, false):
		if node is RuinsMiniBoss:
			boss = node as RuinsMiniBoss
	if boss == null:
		push_warning("No boss in %s." % room)
		return
	player.call(&"set_god_mode", true)
	player.global_position = boss.global_position + (Vector2(-64, 30) if rect.has_point(boss.global_position) else Vector2.ZERO)
	player.reset_physics_interpolation()
	await _wait(0.8)
	if moment == "copies":
		var health: HealthComponent = boss.get_health()
		health.take_damage(health.current_health - health.max_health / 2)
		await _wait(1.2)
	boss.set(&"_loop_left", 0.0 if moment in ["charge", "stuck", "reading", "planted"] else 99.0)
	for i: int in 900:
		if _is_moment(boss, moment):
			break
		await get_tree().physics_frame
	await _wait({"charge": 0.7, "stuck": 0.5, "letters": 0.55, "reading": 1.4, "copies": 0.7, "sweep": 0.12, "planted": 0.9}[moment])
	await _shoot(shot, true, 2)


func _is_moment(boss: RuinsMiniBoss, moment: String) -> bool:
	match moment:
		"charge":
			return boss.get_move() == &"charge" and boss.state == Enemy.State.WINDUP
		"letters":
			return not get_tree().get_nodes_in_group(&"ash_glyphs").is_empty()
		"copies":
			return not get_tree().get_nodes_in_group(&"scribe_copies").is_empty()
		"sweep":
			return boss.get_move() == &"sweep" and boss.state == Enemy.State.ATTACK
	return boss.is_window_open()


## The final boss in each phase: 1 reading at a furnace, 2 warming himself with ash about, 3 the
## pillars waiting for their answer, 4 on his knees.
func _shoot_celebrant(router: Node, moment: int, shot: String) -> void:
	(load("res://scenes/dungeon/ruins.gd") as GDScript).set(&"start_at_boss_gate", true)
	router.call(&"go_to", &"ruins", &"entrance")
	await _wait(1.5)
	var level: Node2D = router.call(&"get_current_level") as Node2D
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	var boss: HollowCelebrant = level.get(&"boss") as HollowCelebrant
	player.call(&"set_god_mode", true)
	player.global_position = boss.arena.get_center() + Vector2(-30, 52)
	player.reset_physics_interpolation()
	await _wait(1.0)
	for phase: int in range(2, mini(moment, 3) + 1):
		boss.get_health().take_damage(boss.get_health().current_health - int(340 * (0.7 if phase == 2 else 0.35)))
		await _wait(2.6)
	player.global_position = boss.arena.get_center() + Vector2(-30, 52)
	player.reset_physics_interpolation()
	boss.loop.time = boss.loop.window_at
	for i: int in 900:
		if boss.is_reading() or boss.is_warming() or boss.is_answer_time():
			break
		await get_tree().physics_frame
	if moment == 4:
		boss.call(&"_on_answered", true)
	elif moment == 3:
		boss.chant.next_pillar().get_hurtbox().receive_hit(1, Vector2.ZERO, player)
	elif moment == 2:
		boss.call(&"_send_wave", 0, 45.0)
	await _wait(0.9)
	for i: int in 60:  # on a visible blink of the prompt
		var shown: bool = false
		for node: Node in level.find_children("*", "WorldText", true, false):
			var words: WorldText = node as WorldText
			shown = shown or (words.blink and int((words.life - float(words.get(&"_left"))) / WorldText.BLINK) % 2 == 0)
		if shown:
			break
		await get_tree().process_frame
	await _shoot(shot, true, 2)
