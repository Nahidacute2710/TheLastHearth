extends "res://tests/test_case.gd"
## C2: the fixed Abandoned Mine (docs/redesign/MINE_LEVEL_DESIGN.md): three hand-made floors,
## gates and keys, chests, puzzles, stairs and lifts, run memory, daily variants.

const MineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const SKILL_IDS: Array[StringName] = [&"coal_blast", &"ash_step", &"fire_eye", &"chain_hook", &"coal_bridge", &"root_torch"]


func _state() -> Node:
	return tree.root.get_node("GameState")


func _world() -> WorldFlags:
	return _state().get("world") as WorldFlags


func _floors() -> Array:
	return MineScript.get("FLOORS") as Array


## Enters floor `number` (no variant: fixed seed on day 1) and clears its enemies when asked.
func _enter(number: int, clear: bool = true, spawn: StringName = &"entrance") -> AbandonedMine:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = number
	router().call("go_to", &"dungeon", spawn)
	await wait(0.8)
	if clear:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy.has_meta(&"mini_boss"):
				continue
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	await wait_physics(2)
	return level() as AbandonedMine


func _entity(mine: AbandonedMine, script_class: String, room_id: StringName) -> Node2D:
	var index: int = mine.room_index_of(room_id)
	for node: Node in mine.find_children("*", script_class, true, false):
		if int(mine.room_index_at((node as Node2D).global_position)) == index:
			return node as Node2D
	return null


func _gate(mine: AbandonedMine, a: StringName, b: StringName) -> Node2D:
	return mine.doorway_nodes.get(mine.floor_data.link_between(a, b)) as Node2D


func _no_flags() -> Callable:
	return func(_flag: StringName) -> bool: return false


# --- data and graph ------------------------------------------------------------------------------

func test_floor_data_is_consistent() -> void:
	var expected_rooms: Array[int] = [13, 14, 17]
	for i: int in 3:
		var data: FloorData = _floors()[i]
		check_eq(data.number, i + 1, "floor number")
		check_eq(data.rooms.size(), expected_rooms[i], "floor %d room count (12-13 + secret)" % (i + 1))
		var cells: Array[Vector2i] = []
		for room: RoomData in data.rooms:
			check(not cells.has(room.cell), "%s: own grid cell" % room.id)
			cells.append(room.cell)
			check(room.scene != null, "%s: has a scene" % room.id)
		for link: FloorLink in data.links:
			var a: RoomData = data.room(link.a)
			var b: RoomData = data.room(link.b)
			check(a != null and b != null, "link %s-%s: both rooms exist" % [link.a, link.b])
			if a != null and b != null:
				check_eq(absi(a.cell.x - b.cell.x) + absi(a.cell.y - b.cell.y), 1, "link %s-%s: neighbours" % [link.a, link.b])
		check(data.room(data.entrance) != null, "floor %d: entrance exists" % (i + 1))
	check_eq((_floors()[2] as FloorData).boss_room(), &"3-12", "the Foreman waits in 3-12")


func test_main_path_needs_no_skill_and_secrets_need_one() -> void:
	var none: Array[StringName] = []
	for data: FloorData in _floors():
		var above: Callable = MineScript.call("held_from_above", data)
		var seen: Array[StringName] = FloorGraph.reachable(data, above, none)
		for id: StringName in MineScript.call("essential_rooms", data):
			check(seen.has(id), "floor %d: %s reachable with no skill (keys found on the way)" % [data.number, id])
		var all_rooms: Array[StringName] = FloorGraph.reachable(data, FloorGraph.held_after_ruins(), SKILL_IDS)
		check_eq(all_rooms.size(), data.rooms.size(), "floor %d: every room with every skill" % data.number)
		for room: RoomData in data.rooms:
			if room.is_secret:
				check(not seen.has(room.id), "floor %d: secret %s needs a skill" % [data.number, room.id])
	var first: FloorData = _floors()[0]
	var without_keys: Array[StringName] = FloorGraph.reachable(first, _no_flags(), none, [], false)
	check(not without_keys.has(&"1-12"), "the copper gate holds without the key")
	check(FloorGraph.reachable(first, func(flag: StringName) -> bool: return flag == &"key_copper", none, [], false).has(&"1-12"), "the key opens it")


func test_every_daily_variant_keeps_the_way_open() -> void:
	var none: Array[StringName] = []
	for data: FloorData in _floors():
		check(not data.variants.is_empty(), "floor %d offers variants" % data.number)
		for text: String in data.variants:
			var parts: PackedStringArray = text.split(" ")
			check(parts[0] in ["collapse", "bats", "vein"], "known variant '%s'" % text)
			if parts[0] != "collapse":
				check(data.room(StringName(parts[1])) != null, "variant room %s exists" % parts[1])
				continue
			var ends: PackedStringArray = parts[1].split(">")
			var link: FloorLink = data.link_between(StringName(ends[0]), StringName(ends[1]))
			check(link != null, "collapse '%s' names a doorway" % text)
			if link == null:
				continue
			check(bool(MineScript.call("is_safe_to_block", data, link)), "'%s' is allowed" % text)
			var blocked: Array[FloorLink] = [link]
			var seen: Array[StringName] = FloorGraph.reachable(data, MineScript.call("held_from_above", data), none, blocked)
			for id: StringName in MineScript.call("essential_rooms", data):
				check(seen.has(id), "'%s': %s still reachable" % [text, id])
		for link: FloorLink in data.links:
			if link.main:
				check(not bool(MineScript.call("is_safe_to_block", data, link)), "a main doorway is never blocked")


func test_world_flags_round_trip_and_reset() -> void:
	var flags: WorldFlags = WorldFlags.new()
	check(flags.set_flag(&"chest_a"), "set")
	check(not flags.set_flag(&"chest_a"), "same value: no change")
	flags.set_flag(&"count", 3)
	var copy: WorldFlags = WorldFlags.new()
	copy.from_save(flags.to_save())
	check(copy.has(&"chest_a") and copy.get_value(&"count") == 3, "saved and loaded")
	copy.from_save("junk")
	check(copy.ids().is_empty(), "bad data: empty")


# --- the built floors -----------------------------------------------------------------------------

func test_floor_one_builds_with_its_rooms_gates_and_props() -> void:
	var mine: AbandonedMine = await _enter(1)
	check_eq(mine.floor_number, 1, "floor 1")
	check_eq(mine.rooms.size(), 13, "13 rooms")
	check(mine.find_child("ExitLadder", true, false) != null, "floor 1 keeps the ladder home")
	var gate: FloorGate = _gate(mine, &"1-10", &"1-12") as FloorGate
	check(gate != null and gate.kind == FloorGate.Kind.KEY_GATE and not gate.is_open(), "copper gate shut")
	check(_gate(mine, &"1-08", &"1-02") is FloorGate, "one-way door placed")
	check(_gate(mine, &"1-09", &"1-11") is SkillObstacle, "ash veil in its doorway")
	check(_gate(mine, &"1-05", &"1-S") is SkillObstacle, "cracked wall in its doorway")
	check(_entity(mine, "Chest", &"1-03") != null, "chest in 1-03")
	check(_entity(mine, "SequencePuzzle", &"1-04") != null, "lamp puzzle in 1-04")
	check(_entity(mine, "MiniBossSpawn", &"1-10") != null, "mini-boss in 1-10")
	check(_entity(mine, "MineStairs", &"1-12") != null, "stairs in 1-12")
	check(player().global_position.distance_to(mine.get_room_rect_global(mine.room_index_of(&"1-01")).position + AbandonedMine.LADDER_SPOT) < 2.0, "Maren starts by the ladder")
	check(not mine.is_room_reachable(mine.room_index_of(&"1-12")), "1-12 out of reach before the key")
	check(mine.is_room_reachable(mine.room_index_of(&"1-10")), "1-10 in reach")


func test_chest_opens_once_and_stays_open() -> void:
	var mine: AbandonedMine = await _enter(1)
	var chest: Chest = _entity(mine, "Chest", &"1-03") as Chest
	var before: int = mine.find_children("*", "Pickup", true, false).size()
	check(chest.open(), "opens")
	await wait_physics(2)
	check_eq(mine.find_children("*", "Pickup", true, false).size(), before + 1, "its coal drops as a pickup")
	check(not chest.interactable.enabled, "no prompt on an open chest")
	check(not chest.open(), "only once")
	check_eq(chest.flag_id, &"chest_1_03_1", "chest id from its room")
	check(_world().has(chest.flag_id), "kept in the world flags")
	mine = await _enter(1)
	chest = _entity(mine, "Chest", &"1-03") as Chest
	check(chest.is_done() and not chest.interactable.enabled, "still open on the next visit")


func test_locked_chest_needs_its_key() -> void:
	var mine: AbandonedMine = await _enter(1)
	var chest: Chest = _entity(mine, "Chest", &"1-07") as Chest
	check(chest.is_locked() and not chest.open(), "locked without the small copper key")
	_world().set_flag(&"key_small_copper")
	check(chest.open(), "opens with it")
	check(_world().has(&"blueprint_kitchen_cleaver"), "the blueprint is noted")


func test_key_gate_and_one_way_door() -> void:
	var mine: AbandonedMine = await _enter(1)
	var gate: FloorGate = _gate(mine, &"1-10", &"1-12") as FloorGate
	check(not gate.try_open(player()), "no key, no way")
	_world().set_flag(&"key_copper")
	check(gate.try_open(player()), "the key opens it")
	await wait_physics(2)
	check(gate.is_open() and _world().has(gate.flag_id), "open for good")
	var door: FloorGate = _gate(mine, &"1-08", &"1-02") as FloorGate
	var room_b: Rect2 = mine.get_room_rect_global(mine.room_index_of(&"1-02"))
	player().global_position = room_b.get_center()
	check(not door.try_open(player()), "bolted from 1-02's side")
	player().global_position = mine.get_room_rect_global(mine.room_index_of(&"1-08")).get_center()
	check(door.try_open(player()), "unbolted from 1-08")
	mine = await _enter(1)
	check((_gate(mine, &"1-08", &"1-02") as FloorGate).is_open(), "stays open next visit")
	check(mine.is_room_reachable(mine.room_index_of(&"1-12")), "1-12 in reach now")


func test_lamp_puzzle_resets_on_a_wrong_lamp_and_gives_the_key() -> void:
	var mine: AbandonedMine = await _enter(1)
	var puzzle: SequencePuzzle = _entity(mine, "SequencePuzzle", &"1-04") as SequencePuzzle
	var enemies: int = tree.get_nodes_in_group(&"enemies").size()
	var order: Array[int] = []
	for symbol: int in puzzle.solution:
		order.append(puzzle.part_symbols.find(symbol))
	puzzle.use_part(order[1])
	await wait_physics(3)
	check_eq(puzzle.progress, 0, "wrong first lamp: all go out")
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies + 1, "a miner climbs out of the wall")
	for index: int in order:
		puzzle.use_part(index)
	check(puzzle.is_solved() and _world().has(&"key_small_copper"), "right order: small copper key")
	check_eq(SequencePuzzle.judge(PackedInt32Array([2, 0, 1, 4]), 0, 3, 3), -2, "the eye plate is the trap")


func test_valve_rule_and_solution() -> void:
	var gauges: Array[int] = [4, 2, 4]
	for valve: int in [1, 0, 2, 1]:
		gauges = ValvePuzzle.apply_turn(gauges, valve)
		check(not ValvePuzzle.is_out_of_range(gauges), "II, I, III, II stays in range")
	check(ValvePuzzle.is_green(gauges), "II, I, III, II solves it")
	check(ValvePuzzle.is_out_of_range(ValvePuzzle.apply_turn([4, 2, 4] as Array[int], 0)), "valve I first overflows")
	var mine: AbandonedMine = await _enter(2)
	var puzzle: ValvePuzzle = _entity(mine, "ValvePuzzle", &"2-10") as ValvePuzzle
	puzzle.turn(0)
	check(puzzle.is_venting(), "steam warning first")
	await wait(1.0)
	check(not puzzle.is_venting() and puzzle.gauges == ([4, 2, 4] as Array[int]), "vented and reset")
	for valve: int in [1, 0, 2, 1]:
		puzzle.turn(valve)
	check(puzzle.is_solved() and _world().has(&"key_valve"), "valve key given")


func test_cart_breaks_the_fence_only_on_the_right_track() -> void:
	var mine: AbandonedMine = await _enter(2)
	var cart: CartPuzzle = _entity(mine, "CartPuzzle", &"2-05") as CartPuzzle
	var fence: FloorGate = _gate(mine, &"2-05", &"2-08") as FloorGate
	check(cart.push(), "rolls")
	await wait(1.0)
	check(not cart.is_solved() and not fence.is_open(), "dead end: fence holds")
	await wait(4.2)
	cart.levers = [false, true]
	check(cart.push(), "rolls again once back")
	await wait(1.0)
	check(cart.is_solved(), "fence flag set")
	await wait_physics(2)
	check(fence.is_open(), "the fence gate opens by itself")


func test_badge_plates_eye_lets_bats_out() -> void:
	var mine: AbandonedMine = await _enter(3)
	var puzzle: SequencePuzzle = _entity(mine, "SequencePuzzle", &"3-08") as SequencePuzzle
	var enemies: int = tree.get_nodes_in_group(&"enemies").size()
	puzzle.use_part(puzzle.part_symbols.find(3))
	await wait_physics(3)
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies + 2, "two Ash Bats fly out")
	for symbol: int in puzzle.solution:
		puzzle.use_part(puzzle.part_symbols.find(symbol))
	check(_world().has(&"key_stone"), "crown, flame, hammer, key: stone key")


func test_mini_boss_gives_key_and_skill_then_comes_back_weaker() -> void:
	var mine: AbandonedMine = await _enter(1)
	var spawn: MiniBossSpawn = _entity(mine, "MiniBossSpawn", &"1-10") as MiniBossSpawn
	var boss: Enemy = spawn.enemy
	check(boss != null and boss.has_meta(&"mini_boss"), "an elite stands in 1-10")
	var full: int = boss.get_health().max_health
	check_eq(full, boss.data.max_health, "C3: its own health the first time")
	await finish(boss)
	await wait_physics(3)
	check(_world().has(&"key_copper"), "copper key")
	check((_state().get("skills") as SkillLoadout).is_unlocked(&"ash_step"), "Ash Step unlocked")
	_state().call("advance_day")
	mine = await _enter(1, false)
	spawn = _entity(mine, "MiniBossSpawn", &"1-10") as MiniBossSpawn
	await wait_physics(2)
	check(not spawn.is_first_fight(), "a rematch")
	check_eq(spawn.enemy.get_health().max_health, roundi(spawn.enemy.data.max_health * 0.7), "70 % health")


func test_stairs_and_lift_between_floors() -> void:
	var mine: AbandonedMine = await _enter(1)
	_state().set("hearth_level", 3)
	(_entity(mine, "MineStairs", &"1-12") as MineStairs).call("_use", player())
	await wait(0.8)
	mine = level() as AbandonedMine
	check_eq(mine.floor_number, 2, "down to floor 2")
	check(mine.room_index_at(player().global_position) == mine.room_index_of(&"2-01"), "arrives in 2-01")
	check(mine.find_child("ExitLadder", true, false) == null, "no ladder home below floor 1")
	var lift: LiftStation = _entity(mine, "LiftStation", &"2-01") as LiftStation
	lift.call("_use", player())
	check(_world().has(&"lift_2"), "first use turns the station on")
	for stairs: Node in mine.find_children("*", "MineStairs", true, false):
		if not (stairs as MineStairs).going_down:
			stairs.call("_use", player())
	await wait(0.8)
	mine = level() as AbandonedMine
	check_eq(mine.floor_number, 1, "back up")
	check(mine.room_index_at(player().global_position) == mine.room_index_of(&"1-12"), "arrives by the stairs in 1-12")
	check_eq(LiftStation.deepest_station(), 2, "deepest station: 2")
	(_entity(mine, "LiftStation", &"1-01") as LiftStation).call("_use", player())
	await wait(0.8)
	check_eq((level() as AbandonedMine).floor_number, 2, "the floor 1 lift goes to floor 2")


func test_killed_enemies_stay_gone_today_and_return_tomorrow() -> void:
	var mine: AbandonedMine = await _enter(1, false)
	var miner: Enemy = null
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if mine.room_index_at((enemy as Node2D).global_position) == mine.room_index_of(&"1-02"):
			miner = enemy as Enemy
	check(miner != null and miner.has_meta(&"spawn_key"), "a miner in 1-02")
	var key: String = str(miner.get_meta(&"spawn_key"))
	miner.get_health().take_damage(99)
	await wait(1.0)
	mine = await _enter(2, false)
	check(MineScript.call("gone_keys").has(key), "remembered when leaving the floor")
	mine = await _enter(1, false)
	var back: bool = false
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		back = back or str(enemy.get_meta(&"spawn_key", "")) == key
	check(not back, "still gone the same day")
	_state().call("advance_day")
	mine = await _enter(1, false)
	back = false
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		back = back or str(enemy.get_meta(&"spawn_key", "")) == key
	check(back, "back the next day")


func test_world_flags_survive_save_load_and_new_game_clears_them() -> void:
	await start_main()
	_world().set_flag(&"chest_test")
	var data: Dictionary = _state().call("to_dict")
	_state().call("start_new_game")
	check(not _world().has(&"chest_test"), "new game: empty")
	_state().call("from_dict", data)
	check(_world().has(&"chest_test"), "loaded back")
	await wait_physics(2)
	var label: Label = main.find_child("DayLabel", true, false) as Label
	check(label == null or label.text != "", "HUD still shows the day")


## D1: the way down is thick with cold until the tavern's hearth is strong enough.
func test_cold_stairs_wait_for_the_hearth() -> void:
	var mine: AbandonedMine = await _enter(1)
	var stairs: MineStairs = _entity(mine, "MineStairs", &"1-12") as MineStairs
	check_eq(stairs.hearth_needed, 3, "floor 1 asks for hearth 3")
	check(stairs.is_cold(), "cold at hearth 1")
	stairs.call("_use", player())
	await wait(0.2)
	check_eq(int(MineTravel.next_floor), 0, "nobody goes down")
	check(router().call("get_current_level") == mine, "still on floor 1")
	_state().set("hearth_level", 3)
	check(not stairs.is_cold(), "hearth 3 opens the way")
	_state().set("hearth_level", 1)
	_world().set_flag(&"lift_2")
	check(not stairs.is_cold(), "an old save that has been below keeps its way")


## D2: opening a gate baked the whole floor's navigation inside one frame (about 50 ms, a visible
## hitch). It bakes beside the game now, and enemies still learn of the new way.
func test_a_gate_opens_without_a_hitch_and_navigation_follows() -> void:
	await start_main()
	no_room_lock()
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.9)
	var region: NavigationRegion2D = level().get_node("%Navigation") as NavigationRegion2D
	var before: NavigationPolygon = region.navigation_polygon
	check(before != null and before.get_polygon_count() > 0, "baked with the floor")
	var began: int = Time.get_ticks_usec()
	level().call("_bake_navigation")
	var took: float = (Time.get_ticks_usec() - began) / 1000.0
	check(took < 25.0, "the frame goes on (%.1f ms)" % took)
	level().call("_bake_navigation")
	await wait(1.0)
	check(region.navigation_polygon != before, "the new navigation is in place")
	check(region.navigation_polygon.get_polygon_count() > 0, "and holds the floor")
