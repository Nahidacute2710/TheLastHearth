extends "res://tests/test_case.gd"
## C6.1, rebuilt in D3: the fixed Vael Ruins (docs/redesign/RUINS_DESIGN.md §1-4): how they open, five hand-made
## floors, gates and keys, the statue / name / mirror / rhyme puzzles, Procession Lamps, run memory.

const RuinsScript: GDScript = preload("res://scenes/dungeon/ruins.gd")
const RUINS: String = "res://data/areas/ashen_ruins.tres"
const SKILL_IDS: Array[StringName] = [&"coal_blast", &"ash_step", &"fire_eye", &"chain_hook", &"coal_bridge", &"root_torch"]


func _state() -> Node:
	return tree.root.get_node("GameState")


func _world() -> WorldFlags:
	return _state().get("world") as WorldFlags


func _toasts() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _enter(number: int, clear: bool = true, spawn: StringName = &"entrance") -> VaelRuins:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ashen_ruins", false)
	MineTravel.next_ruins_floor = number
	router().call("go_to", &"ruins", spawn)
	await wait(0.8)
	if clear:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy.has_meta(&"mini_boss") or enemy.is_in_group(&"bosses"):
				continue
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	await wait_physics(2)
	return level() as VaelRuins


func _entity(ruins: VaelRuins, script_class: String, room_id: StringName) -> Node2D:
	var index: int = ruins.room_index_of(room_id)
	for node: Node in ruins.find_children("*", script_class, true, false):
		if int(ruins.room_index_at((node as Node2D).global_position)) == index:
			return node as Node2D
	return null


func _gate(ruins: VaelRuins, a: StringName, b: StringName) -> Node2D:
	return ruins.doorway_nodes.get(ruins.floor_data.link_between(a, b)) as Node2D


func _alt(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.alt_pressed = true
	event.pressed = true
	main.find_child("RuinsDebugTools", true, false).call("_unhandled_key_input", event)


# --- opening ---------------------------------------------------------------------------------------

func test_ruins_open_after_the_antler_and_hearth_seven_only() -> void:
	await start_main()
	var area: AreaData = load(RUINS)
	_state().call("unlock_area", &"ash_forest", false)
	while int(_state().get("hearth_level")) < 7:
		_state().call("kindle_hearth", true)
	check(not _state().call("is_area_unlocked", area), "hearth 7 alone does not open them")
	check(not (_state().get("hearth_letters") as Array).has(&"LETTER_RUINS_OPEN"), "no letter yet")
	_state().call("record_antler_kill", &"")
	check(_state().call("is_area_unlocked", area), "the Ash Antler falls too: open")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_RUINS_OPEN"), "the unsigned letter fell out of the hearth")
	check(_toasts()[_toasts().size() - 1].contains(tr(&"AREA_ASHEN_RUINS")), "a toast names the new place")
	player().global_position = Vector2(480, 440)
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	var panel: Node = main.find_child("MapPanel", true, false)
	check_eq(panel.call("get_row_count"), 3, "mine, forest and ruins on the board")
	check(panel.call("is_button_enabled", 2), "the Ruins can be chosen")
	panel.call("press_button", 2)
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"ruins", "the board leads there")
	check(main.find_child("HUD", true, false).visible, "HUD shown in the Ruins")
	check(router().call("in_expedition"), "the usual expedition rules hold")


func test_the_other_order_and_old_saves_open_them_too() -> void:
	await start_main()
	_state().call("unlock_area", &"ash_forest", false)
	_state().call("record_antler_kill", &"")
	check(not _state().call("is_area_id_unlocked", &"ashen_ruins"), "the Antler alone does not open them")
	while int(_state().get("hearth_level")) < 7:
		_state().call("kindle_hearth", true)
	check(_state().call("is_area_id_unlocked", &"ashen_ruins"), "then hearth 7: open")
	var saved: Dictionary = GameStateCodec.encode(_state())
	(saved["unlocked_areas"] as Array).erase("ashen_ruins")
	(saved["hearth_letters"] as Array).erase("LETTER_RUINS_OPEN")
	_state().call("start_new_game")
	GameStateCodec.decode(_state(), saved)
	check(_state().call("is_area_id_unlocked", &"ashen_ruins"), "a save from before C6 with both done opens them on load")


# --- data and graph ------------------------------------------------------------------------------

func test_ruins_floor_data_is_consistent() -> void:
	var expected: Array[int] = [16, 15, 16, 16, 15]
	var lamps: Array = []
	for i: int in 5:
		var data: FloorData = VaelRuins.FLOORS[i]
		check_eq(data.number, i + 1, "floor number")
		check_eq(data.rooms.size(), expected[i], "ruins floor %d rooms" % (i + 1))
		var secrets: int = 0
		for room: RoomData in data.rooms:
			check(String(room.id).begins_with("V%d-" % (i + 1)), "%s: ruins room id" % room.id)
			secrets += 1 if room.is_secret else 0
			var scene: Node = room.scene.instantiate()
			for child: Node in scene.get_node("Entities").get_children():
				if child is ProcessionLamp:
					lamps.append([(child as ProcessionLamp).flag_id, (child as ProcessionLamp).floor_number, room.id])
			scene.free()
		check_eq(secrets, 1, "floor %d: one secret room" % (i + 1))
		check_eq(data.links.filter(func(l: FloorLink) -> bool: return l.kind == FloorLink.Kind.ONE_WAY).size(), [1, 1, 1, 2, 1][i], "floor %d: its shortcuts" % (i + 1))
	check_eq(lamps, ProcessionLamp.ROAD as Array, "the gate lamp knows where every lamp stands")
	check_eq(VaelRuins.FLOORS[4].boss_room(), &"V5-13", "the Celebrant's circle")


func test_ruins_main_path_needs_no_skill_and_secrets_need_one() -> void:
	var none: Array[StringName] = []
	var secret_skill: Array[StringName] = [&"chain_hook", &"fire_eye", &"fire_eye", &"coal_bridge", &"coal_bridge"]
	for data: FloorData in VaelRuins.FLOORS:
		var above: Callable = FloorGraph.held_from_above(data)
		var seen: Array[StringName] = FloorGraph.reachable(data, above, none)
		for id: StringName in FloorGraph.essential_rooms(data):
			check(seen.has(id), "ruins floor %d: %s reachable with no skill" % [data.number, id])
		check_eq(FloorGraph.reachable(data, above, SKILL_IDS).size(), data.rooms.size(), "ruins floor %d: every room with every skill" % data.number)
		for link: FloorLink in data.links:
			if link.kind == FloorLink.Kind.SKILL:
				check_eq(FloorGraph.skill_for(link.obstacle), secret_skill[data.number - 1], "floor %d secret: the planned skill" % data.number)
		for text: String in data.variants:
			var parts: PackedStringArray = text.split(" ")
			check(parts[0] == "collapse" or VaelRuins.VARIANT_SCENES.has(parts[0]), "known variant '%s'" % text)
			if parts[0] == "collapse":
				var ends: PackedStringArray = parts[1].split(">")
				var link: FloorLink = data.link_between(StringName(ends[0]), StringName(ends[1]))
				check(link != null and FloorGraph.is_safe_to_block(data, link), "'%s' is allowed" % text)
			else:
				check(data.room(StringName(parts[1])) != null, "variant room %s exists" % parts[1])
	var nothing: Callable = func(_flag: StringName) -> bool: return false
	check(not FloorGraph.reachable(VaelRuins.FLOORS[0], nothing, none, [], false).has(&"V1-15"), "the inner gate needs the Seal")
	check(not FloorGraph.reachable(VaelRuins.FLOORS[1], nothing, none, [], false).has(&"V2-14"), "the street gate needs its key")
	check(not FloorGraph.reachable(VaelRuins.FLOORS[2], nothing, none, [], false).has(&"V3-13"), "the mirror door is shut")
	check(not FloorGraph.reachable(VaelRuins.FLOORS[3], nothing, none, [], false).has(&"V4-14"), "the Vault needs its key")
	check(not FloorGraph.reachable(VaelRuins.FLOORS[4], nothing, none, [], false).has(&"V5-13"), "the circle needs the Temple Key")
	var key_only: Callable = func(flag: StringName) -> bool: return flag == &"key_temple"
	check(not FloorGraph.reachable(VaelRuins.FLOORS[4], key_only, none, [], false).has(&"V5-14"), "the Root Coal Road waits for the Celebrant's fall")


# --- building and puzzles ---------------------------------------------------------------------------

func test_floor_one_builds_and_the_statue_puzzle_has_two_layers() -> void:
	var ruins: VaelRuins = await _enter(1)
	check_eq(ruins.rooms.size(), 16, "16 rooms")
	check(_entity(ruins, "MiniBossSpawn", &"V1-12") != null, "mini-boss in V1-12")
	check(_gate(ruins, &"V1-04", &"V1-S") is SkillObstacle, "chasm before the secret")
	var puzzle: StatuePuzzle = _entity(ruins, "StatuePuzzle", &"V1-04") as StatuePuzzle
	check(puzzle != null and not puzzle.is_solved(), "statues in V1-04")
	var chest: Chest = _entity(ruins, "Chest", &"V1-04") as Chest
	check(chest.is_locked(), "the stone box is shut")
	for i: int in 4:
		while puzzle.facings[i] != StatuePuzzle.INWARD[i]:
			puzzle.turn(i)
	check(puzzle.is_solved() and chest.open(), "all four face the fire: the box opens")
	check(_world().has(&"blueprint3_rusty_pickaxe"), "old forge plan inside")
	check(not _world().has(&"key_hearthkeepers"), "the second layer is still hidden")
	puzzle.turn(StatuePuzzle.ODD)
	puzzle.turn(StatuePuzzle.ODD)
	check(_world().has(&"key_hearthkeepers"), "the nameless one looks away: bronze key")
	check(_toasts()[_toasts().size() - 1].contains(tr(&"ITEM_KEY_HEARTHKEEPERS")), "and a toast says so")
	ruins = await _enter(1)
	puzzle = _entity(ruins, "StatuePuzzle", &"V1-04") as StatuePuzzle
	check_eq(puzzle.facings[StatuePuzzle.ODD], 0, "the statues stay as they were left")


func test_name_stele_rejects_wrong_letters_and_the_last_name_wants_the_badge() -> void:
	var ruins: VaelRuins = await _enter(3)
	var puzzle: NameStelePuzzle = _entity(ruins, "NameStelePuzzle", &"V3-04") as NameStelePuzzle
	puzzle.use_row(0)
	check_eq(_toasts()[_toasts().size() - 1], tr(&"TOAST_NEED_LETTER"), "empty hands: she needs a letter")
	puzzle.take(NameStelePuzzle.STONES.find("D"))
	puzzle.use_row(4)
	check_eq(puzzle.lit_count(), 0, "'Dale' sounds right, but the slate said Hale")
	check_eq(puzzle.carried, -1, "the stone drops back")
	for row: int in 5:
		puzzle.take(NameStelePuzzle.STONES.find(NameStelePuzzle.NAMES[row][0]))
		puzzle.use_row(row)
	check(puzzle.is_solved() and _world().has(&"doc_hearthkeeper_roster"), "five names: the roster")
	puzzle.use_row(NameStelePuzzle.LAST_ROW)
	check(not puzzle.is_row_lit(NameStelePuzzle.LAST_ROW), "no stone fits the last one")
	_world().set_flag(NameStelePuzzle.BADGE_FLAG)
	puzzle.use_row(NameStelePuzzle.LAST_ROW)
	check(puzzle.is_row_lit(NameStelePuzzle.LAST_ROW), "the badge lights it")
	for key: StringName in [&"RUINS_READ_PORTRAITS", &"RUINS_READ_ROLLCALL", &"RUINS_READ_SCHOOL"]:
		check(tr(key).length() > 20, "hint text %s" % key)
	var hints: String = tr(&"RUINS_READ_PORTRAITS") + tr(&"RUINS_READ_ROLLCALL") + tr(&"RUINS_READ_SCHOOL")
	for row: int in 5:
		check(hints.contains(NameStelePuzzle.NAMES[row]), "%s is named somewhere on the floor" % NameStelePuzzle.NAMES[row])


func test_mirror_rule_and_door() -> void:
	check(not MirrorPuzzle.reaches_eye(MirrorPuzzle.trace(MirrorPuzzle.START)), "starts unsolved")
	check(MirrorPuzzle.reaches_eye(MirrorPuzzle.trace(MirrorPuzzle.SOLUTION)), "the solution reaches the eye")
	var solutions: int = 0
	for value: int in 256:
		var state: Array[int] = [value & 3, (value >> 2) & 3, (value >> 4) & 3, (value >> 6) & 3]
		solutions += 1 if MirrorPuzzle.reaches_eye(MirrorPuzzle.trace(state)) else 0
	check_eq(solutions, 1, "exactly one way")
	var ruins: VaelRuins = await _enter(3)
	var puzzle: MirrorPuzzle = _entity(ruins, "MirrorPuzzle", &"V3-09") as MirrorPuzzle
	var door: FloorGate = _gate(ruins, &"V3-09", &"V3-13") as FloorGate
	check(not door.is_open(), "the stone door is shut")
	for i: int in 4:
		while puzzle.angles[i] != MirrorPuzzle.SOLUTION[i]:
			puzzle.turn(i)
	check(puzzle.is_solved() and door.is_open(), "firelight on the eye: the door opens")
	check((_entity(ruins, "Chest", &"V3-08") as Chest).open(), "the storeroom key fits V3-08")


func test_root_torch_is_a_second_source_for_the_mirrors() -> void:
	var ruins: VaelRuins = await _enter(3)
	var puzzle: MirrorPuzzle = _entity(ruins, "MirrorPuzzle", &"V3-09") as MirrorPuzzle
	for i: int in [2, 3]:
		while puzzle.angles[i] != MirrorPuzzle.SOLUTION[i]:
			puzzle.turn(i)
	check(not puzzle.is_solved(), "the first two mirrors are still wrong")
	var torch: RootTorch = RootTorch.new()
	puzzle.get_parent().add_child(torch)
	torch.global_position = puzzle.global_position + MirrorPuzzle.MIRRORS[2]
	torch.throw_to(torch.global_position)
	await wait(0.4)
	check(puzzle.is_solved(), "a torch at the third mirror starts the beam there")


func test_rhyme_puzzle_order_and_reward() -> void:
	var ruins: VaelRuins = await _enter(5)
	var puzzle: ChantPuzzle = _entity(ruins, "ChantPuzzle", &"V5-04") as ChantPuzzle
	var note: StoryNote = _entity(ruins, "StoryNote", &"V5-04") as StoryNote
	check(not note.visible, "the memory is not there yet")
	puzzle.pillars[NamePillar.Symbol.COAL].get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	check_eq(puzzle.progress, 1, "coal first (a real hit)")
	puzzle.pillars[NamePillar.Symbol.FLAME].get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	check_eq(puzzle.progress, 0, "flame second: wrong, all go out")
	for symbol: int in ChantPuzzle.ORDER:
		puzzle.strike(symbol)
	check(puzzle.is_solved() and _world().has(&"key_temple_store"), "coal, leaf, sap, flame")
	check(note.visible, "the memory lies by the cradle")


# --- travelling ------------------------------------------------------------------------------------

## D3: the road home of the first floor was left behind the wall once, and nobody could walk out.
func test_maren_can_walk_to_the_way_home() -> void:
	await start_main()
	for area: StringName in [&"dungeon", &"forest", &"ruins"]:
		_state().call("unlock_area", {&"dungeon": &"abandoned_mine", &"forest": &"ash_forest", &"ruins": &"ashen_ruins"}[area], false)
		router().call("go_to", area, &"entrance")
		await wait(0.8)
		var door: Node2D = level().find_child("ExitPath", true, false) as Node2D
		if door == null:
			door = level().find_child("ExitLadder", true, false) as Node2D
		var thing: Interactable = door.find_child("Interactable", true, false) as Interactable
		var map: RID = level().get_world_2d().navigation_map
		var path: PackedVector2Array = NavigationServer2D.map_get_path(map, player().global_position, door.global_position, true)
		check(path.size() > 0, "%s: a way to the door" % area)
		if path.is_empty():
			continue
		player().global_position = path[path.size() - 1]
		player().reset_physics_interpolation()
		await wait_physics(8)
		check(thing.overlaps_body(player()), "%s: the way home is within reach" % area)


## D3: a gate that opened while the doors of the fight were down left those doors shut in the paths for
## the rest of the visit: creatures (and the bot) could no longer find the way through.
func test_a_gate_opening_during_a_fight_leaves_no_wall_in_the_paths() -> void:
	var ruins: VaelRuins = await _enter(3, false)
	player().call("set_god_mode", true)
	var here: Vector2 = ruins.get_room_rect_global(ruins.room_index_of(&"V3-14")).get_center() + Vector2(0, 40)
	var next: Vector2 = ruins.get_room_rect_global(ruins.room_index_of(&"V3-13")).get_center() + Vector2(0, 40)
	player().global_position = here
	await wait(0.6)
	check(ruins.room_lock.is_locked(), "the doors are down")
	_world().set_flag(&"miniboss_t2_12")
	await wait(0.6)
	var path: PackedVector2Array = NavigationServer2D.map_get_path(ruins.get_world_2d().navigation_map, here, next, true)
	check(path.size() > 0 and path[path.size() - 1].distance_to(next) < 20.0, "the way back is still a way")


func test_lamps_stairs_gate_and_boss_door() -> void:
	var ruins: VaelRuins = await _enter(1)
	(_entity(ruins, "ProcessionLamp", &"V1-01") as ProcessionLamp).call("_use", player())
	await wait(0.3)
	check_eq(_toasts()[_toasts().size() - 1], tr(&"TOAST_LAMP_NONE"), "no lamp further in yet")
	var gate: FloorGate = _gate(ruins, &"V1-14", &"V1-15") as FloorGate
	check(not gate.try_open(player()), "no Seal, no way")
	_world().set_flag(&"key_guild_seal")
	check(gate.try_open(player()), "the Seal opens the inner gate")
	(_entity(ruins, "MineStairs", &"V1-15") as MineStairs).call("_use", player())
	await wait(0.8)
	ruins = level() as VaelRuins
	check(ruins != null and ruins.floor_number == 2, "down to Ash Street")
	check(ruins.find_child("ExitPath", true, false) is ProcessionLamp, "below floor 1 the lamp is the way home")
	(_entity(ruins, "ProcessionLamp", &"V2-01") as ProcessionLamp).call("_use", player())
	check(_world().has(&"lamp_v2_01"), "first use lights it")
	_world().set_flag(&"lamp_t3_10")
	ruins = await _enter(1)
	(_entity(ruins, "ProcessionLamp", &"V1-01") as ProcessionLamp).call("_use", player())
	await wait(0.8)
	ruins = level() as VaelRuins
	check_eq(ruins.floor_number, 5, "the gate lamp leads to the deepest lamp")
	check_eq(ruins.get_room_id(ruins.room_index_at(player().global_position)), &"V5-12", "right before the circle")
	check(ruins.boss_gate != null, "a warning gate stands at the circle's door")
	(_entity(ruins, "ProcessionLamp", &"V5-12") as ProcessionLamp).call("_use", player())
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"tavern", "a lit lamp takes her home")
	check_eq(MineTravel.next_floor + MineTravel.next_forest_floor, 0, "the other areas' travel is untouched")


func test_root_coal_road_opens_when_the_celebrant_falls() -> void:
	var ruins: VaelRuins = await _enter(5)
	var gate: FloorGate = _gate(ruins, &"V5-13", &"V5-14") as FloorGate
	check(not gate.is_open(), "shut before the fight")
	_state().call("record_celebrant_kill")
	check(gate.is_open(), "open after it")
	var wall: WallReading = _entity(ruins, "WallReading", &"V5-14") as WallReading
	wall.call("_use", player())
	check(_world().has(&"seen_warm_wall"), "Maren saw the warm wall")


func test_alt_digit_debug_keys_reach_the_ruins() -> void:
	await start_main()
	_alt(KEY_1)
	await wait(0.8)
	check_eq((level() as VaelRuins).floor_number, 1, "Alt+1: floor 1")
	_alt(KEY_2)
	await wait(0.8)
	check_eq((level() as VaelRuins).floor_number, 2, "Alt+2: next floor")
	_alt(KEY_3)
	await wait(0.8)
	var ruins: VaelRuins = level() as VaelRuins
	check_eq(ruins.get_room_id(ruins.room_index_at(player().global_position)), &"V5-12", "Alt+3: before the boss door")
	check((_gate(ruins, &"V5-12", &"V5-13") as FloorGate).is_open(), "and it is open")
	check(not (_gate(ruins, &"V5-13", &"V5-14") as FloorGate).is_open(), "but not the road behind it")
	_alt(KEY_9)
	check(_world().has(&"lamp_t2_01") and _world().has(&"key_guild_seal"), "Alt+9: lamps and keys")


## C6.6 (found by the bot): Maren stood inside a wall at the city gate. Every way into every floor of
## the Ruins must set her on free ground from which the next room can be walked to.
func test_every_arrival_stands_free_and_can_walk_on() -> void:
	for number: int in [1, 2, 3, 4, 5]:
		for spawn: StringName in [&"entrance", &"lift", &"from_below"]:
			var ruins: VaelRuins = await _enter(number, true, spawn)
			var body: CharacterBody2D = player() as CharacterBody2D
			check(not body.test_move(body.global_transform, Vector2.ZERO), "floor %d %s: not inside a wall" % [number, spawn])
			var map: RID = ruins.get_world_2d().navigation_map
			# From below she stands by the stairs, maybe behind a gate: the middle of that room will do.
			var room: int = ruins.room_index_of(ruins.floor_data.links[0].b) if spawn != &"from_below" else ruins.room_index_at(body.global_position)
			var goal: Vector2 = ruins.get_room_rect_global(room).get_center()
			var path: PackedVector2Array = NavigationServer2D.map_get_path(map, body.global_position, goal, true)
			check(not path.is_empty() and path[path.size() - 1].distance_to(goal) < 40.0 and path[0].distance_to(body.global_position) < 16.0, "floor %d %s: a way on" % [number, spawn])


## C6.6: a guard knocked behind a vein in a corner stood there for good. Wherever a body can stand
## in a room, a path must lead there from the middle of the same floor's open ground.
func test_no_pocket_a_body_can_be_knocked_into() -> void:
	for number: int in [1, 2, 3, 4, 5]:
		var ruins: VaelRuins = await _enter(number)
		var space: PhysicsDirectSpaceState2D = ruins.get_world_2d().direct_space_state
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 6.0
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		query.shape = circle
		query.collision_mask = 1 | 64  # walls and pits
		var pockets: PackedStringArray = []
		for room: RoomData in ruins.floor_data.rooms:
			var rect: Rect2 = ruins.get_room_rect_global(ruins.room_index_of(room.id))
			var stands: Array[Vector2] = []
			for y: int in range(20, int(rect.size.y) - 8, 8):
				for x: int in range(20, int(rect.size.x) - 8, 8):
					var at: Vector2 = rect.position + Vector2(x, y)
					query.transform = Transform2D(0.0, at + Vector2(0, -5))
					if space.intersect_shape(query, 1).is_empty():
						stands.append(at)
			if stands.is_empty():
				continue
			# D7: the floor itself, step by step from the middle (walkers keep 9 px off the walls, so the
			# navigation is narrower; that they come out of alcoves: test_no_stuck_enemies).
			var middle: Vector2 = stands[0]
			for at: Vector2 in stands:
				if at.distance_to(rect.get_center()) < middle.distance_to(rect.get_center()):
					middle = at
			var reached: Dictionary[Vector2, bool] = {middle: true}
			var queue: Array[Vector2] = [middle]
			while not queue.is_empty():
				var at: Vector2 = queue.pop_back()
				for side: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
					if not reached.has(at + side) and stands.has(at + side):
						reached[at + side] = true
						queue.append(at + side)
			for at: Vector2 in stands:
				if not reached.has(at):
					pockets.append("%s %s" % [room.id, at - rect.position])
		check(pockets.is_empty(), "floor %d: pockets %s" % [number, pockets])


# --- D3: rooms, lamps, saves -----------------------------------------------------------------------

func test_every_room_is_one_painted_screen_with_at_most_four_doors() -> void:
	var total: int = 0
	for data: FloorData in VaelRuins.FLOORS:
		for room: RoomData in data.rooms:
			total += 1
			check(ResourceLoader.exists("res://assets/environments/ruins/rooms/env_ruins_room_%s.png" % String(room.id).to_lower().replace("-", "_")), "%s is painted" % room.id)
			var links: int = data.links.filter(func(l: FloorLink) -> bool: return l.a == room.id or l.b == room.id).size()
			check(links >= 1 and links <= 4, "%s has at most four ways out (%d)" % [room.id, links])
			var node: Node = room.scene.instantiate()
			var size: Vector2i = (node.get_node("Walls") as TileMapLayer).get_used_rect().size
			check(room.id == &"V5-13" or (size.x <= 40 and size.y <= 22), "%s fits one screen (%s)" % [room.id, size])
			node.free()
	check_eq(total, 78, "seventy-eight rooms")


func test_a_street_lamp_costs_nothing_and_stays_lit() -> void:
	var ruins: VaelRuins = await _enter(1)
	var lamp: StreetLamp = _entity(ruins, "StreetLamp", &"V1-02") as StreetLamp
	check(lamp != null and not lamp.is_lit, "a dark street lamp")
	var coal: int = GameState.bag.count_of(load("res://data/items/ember_coal.tres"))
	lamp.call("_on_interacted", player())
	check(lamp.is_lit, "it burns")
	check_eq(GameState.bag.count_of(load("res://data/items/ember_coal.tres")), coal, "for free")


## A save from the three old floors: keys, puzzles, mini-bosses and lamps are where they were.
func test_an_old_save_keeps_its_way_in() -> void:
	await start_main()
	for flag: StringName in [&"lamp_t1_11", &"lamp_t2_01", &"key_guild_seal", &"miniboss_t1_12", &"statues_done"]:
		_world().set_flag(flag)
	var saved: Dictionary = GameStateCodec.encode(_state())
	_state().call("start_new_game")
	GameStateCodec.decode(_state(), saved)
	check_eq(ProcessionLamp.deepest_lit()[1], 3, "the Hall's lamp still burns, on the third floor now")
	var ruins: VaelRuins = await _enter(1)
	check((_gate(ruins, &"V1-14", &"V1-15") as FloorGate).try_open(player()), "the Seal still opens the inner gate")
	var captain: Enemy = (_entity(ruins, "MiniBossSpawn", &"V1-12") as MiniBossSpawn).enemy
	check(captain != null and captain.get_health().max_health < captain.data.max_health, "the Captain is a rematch, not a first meeting")
	ruins = await _enter(3)
	check(ruins.floor_number == 3 and not player().call("is_dead"), "and the Hall can be walked into")


## D4: whoever goes home right after the Celebrant does not have to beat him again to see the wall.
func test_the_celebrant_stays_away_until_the_warm_wall_was_read() -> void:
	var ruins: VaelRuins = await _enter(5, false)
	check(ruins.boss is HollowCelebrant, "he waits in his circle")
	_state().call("record_celebrant_kill")
	router().call("go_to", &"tavern")
	await wait(0.8)
	ruins = await _enter(5, false)
	check(ruins.boss == null and tree.root.find_children("*", "HollowCelebrant", true, false).is_empty(), "the circle is empty")
	check((_gate(ruins, &"V5-13", &"V5-14") as FloorGate).is_open(), "the road is open")
	player().global_position = ruins.get_room_rect_global(ruins.room_index_of(&"V5-13")).get_center()
	player().call("reset_physics_interpolation")
	await wait(0.5)
	check(not (main.find_child("BossBar", true, false) as Control).visible, "no boss bar")
	_world().set_flag(&"seen_warm_wall")
	router().call("go_to", &"tavern")
	await wait(0.8)
	ruins = await _enter(5, false)
	check(ruins.boss is HollowCelebrant, "afterwards he can be fought again")
