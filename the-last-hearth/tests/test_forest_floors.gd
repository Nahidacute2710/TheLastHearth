extends "res://tests/test_case.gd"
## C5.1: the fixed Ash Forest (docs/redesign/MINE_LEVEL_DESIGN.md §7): four hand-made floors,
## gates, keys and shortcuts, the lantern / sap / moonlight puzzles, campfires, fog, run memory.

const ForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const MineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SKILL_IDS: Array[StringName] = [&"coal_blast", &"ash_step", &"fire_eye", &"chain_hook", &"coal_bridge", &"root_torch"]


func _state() -> Node:
	return tree.root.get_node("GameState")


func _world() -> WorldFlags:
	return _state().get("world") as WorldFlags


func _floors() -> Array:
	return ForestScript.get("FLOORS") as Array


## Enters forest floor `number` (no variant: fixed seed on day 1) and clears its enemies when asked.
func _enter(number: int, clear: bool = true, spawn: StringName = &"entrance") -> AshForest:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ash_forest", false)
	MineTravel.next_forest_floor = number
	router().call("go_to", &"forest", spawn)
	await wait(0.8)
	if clear:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy.has_meta(&"mini_boss") or enemy.is_in_group(&"bosses"):
				continue
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	await wait_physics(2)
	return level() as AshForest


func _entity(forest: AshForest, script_class: String, room_id: StringName) -> Node2D:
	var index: int = forest.room_index_of(room_id)
	for node: Node in forest.find_children("*", script_class, true, false):
		if int(forest.room_index_at((node as Node2D).global_position)) == index:
			return node as Node2D
	return null


func _gate(forest: AshForest, a: StringName, b: StringName) -> Node2D:
	return forest.doorway_nodes.get(forest.floor_data.link_between(a, b)) as Node2D


# --- data and graph ------------------------------------------------------------------------------

func test_forest_floor_data_is_consistent() -> void:
	var expected_rooms: Array[int] = [15, 15, 15, 15]
	for i: int in 4:
		var data: FloorData = _floors()[i]
		check_eq(data.number, i + 1, "floor number")
		check_eq(data.rooms.size(), expected_rooms[i], "forest floor %d room count (D2: 15)" % (i + 1))
		var secrets: int = 0
		for room: RoomData in data.rooms:
			check(String(room.id).begins_with("R%d-" % (i + 1)), "%s: forest room id" % room.id)
			check(room.scene != null, "%s: has a scene" % room.id)
			secrets += 1 if room.is_secret else 0
		check_eq(secrets, [2, 1, 2, 1][i], "floor %d: its secret room (+ one behind an awakened skill, C6.5)" % (i + 1))
		var one_way: int = 0
		for link: FloorLink in data.links:
			one_way += 1 if link.kind == FloorLink.Kind.ONE_WAY else 0
		check(one_way >= 1, "floor %d: a one-way shortcut (rope bridge / ladder)" % (i + 1))
	check_eq((_floors()[3] as FloorData).boss_room(), &"R4-12", "the Antler waits in R4-12")
	for scene: PackedScene in ForestScript.call("all_room_scenes"):
		check(not (scene.resource_path in MineScript.call("all_room_scenes").map(func(s: PackedScene) -> String: return s.resource_path)), "forest rooms are their own scenes")


func test_forest_main_path_needs_no_skill_and_secrets_need_one() -> void:
	var none: Array[StringName] = []
	var expected_skill: Array[StringName] = [&"root_torch", &"coal_bridge", &"ash_step", &"chain_hook"]
	for data: FloorData in _floors():
		var above: Callable = FloorGraph.held_from_above(data)
		var seen: Array[StringName] = FloorGraph.reachable(data, above, none)
		for id: StringName in FloorGraph.essential_rooms(data):
			check(seen.has(id), "forest floor %d: %s reachable with no skill" % [data.number, id])
		check_eq(FloorGraph.reachable(data, FloorGraph.held_after_ruins(), SKILL_IDS).size(), data.rooms.size(), "forest floor %d: every room with every skill" % data.number)
		for link: FloorLink in data.links:
			if link.kind == FloorLink.Kind.SKILL:
				check_eq(FloorGraph.skill_for(link.obstacle), [&"ash_step", &"", &"coal_bridge", &""][data.number - 1] if FloorGraph.needs_awakened(link.obstacle) else expected_skill[data.number - 1], "floor %d secret: the planned skill" % data.number)
		for text: String in data.variants:
			var parts: PackedStringArray = text.split(" ")
			check(parts[0] in ["collapse", "wolves", "trunk", "wisp"], "known variant '%s'" % text)
			if parts[0] == "collapse":
				var ends: PackedStringArray = parts[1].split(">")
				var link: FloorLink = data.link_between(StringName(ends[0]), StringName(ends[1]))
				check(link != null and FloorGraph.is_safe_to_block(data, link), "'%s' is allowed" % text)
			else:
				check(data.room(StringName(parts[1])) != null, "variant room %s exists" % parts[1])
	var first: FloorData = _floors()[0]
	var no_flags: Callable = func(_flag: StringName) -> bool: return false
	check(not FloorGraph.reachable(first, no_flags, none, [], false).has(&"R1-12"), "the ash-bark gate holds without the key")
	var last: FloorData = _floors()[3]
	check(not FloorGraph.reachable(last, no_flags, none, [], false).has(&"R4-12"), "the boss door needs the Antler key")
	check(FloorGraph.reachable(last, func(flag: StringName) -> bool: return flag == &"key_antler", none, [], false).has(&"R4-12"), "the floor-3 key opens it")


# --- building --------------------------------------------------------------------------------------

func test_forest_floor_one_builds_with_fog_lanterns_and_props() -> void:
	var forest: AshForest = await _enter(1)
	check_eq(forest.floor_number, 1, "floor 1")
	check_eq(forest.rooms.size(), 15, "15 rooms")
	check(forest.find_child("ExitPath", true, false) != null and not forest.find_child("ExitPath", true, false) is CampfireStation, "floor 1 keeps the road home")
	check(forest.is_room_lit(forest.room_index_of(&"R1-01")), "the entrance room is lit")
	check(not forest.is_room_lit(forest.room_index_of(&"R1-02")), "the next room is dark")
	check(_entity(forest, "SequencePuzzle", &"R1-04") != null, "lantern puzzle in R1-04")
	check(_entity(forest, "MiniBossSpawn", &"R1-10") != null, "mini-boss in R1-10")
	check(_entity(forest, "CampfireStation", &"R1-01") != null, "campfire by the road home")
	check(_gate(forest, &"R1-11", &"R1-S") is SkillObstacle, "dry roots before the secret")
	check(_gate(forest, &"R1-11", &"R1-05") is FloorGate, "rope bridge one way")
	check(_gate(forest, &"R1-10", &"R1-12") is FloorGate, "ash-bark gate")
	var lantern: Lantern = _entity(forest, "Lantern", &"R1-02") as Lantern
	check(lantern != null, "a lantern in R1-02")
	lantern.light(true)
	await wait_physics(2)
	check(forest.is_room_lit(forest.room_index_of(&"R1-02")), "lighting it lights the room")
	check(_entity(forest, "Chest", &"R1-04") != null, "the axe chest waits in the puzzle room")
	var start: Vector2 = forest.get_room_rect_global(0).position + Vector2(64, 172)
	check(player().global_position.distance_to(start) < 6.0, "Maren starts by the road (%s, want %s)" % [player().global_position, start])


func test_lantern_marks_puzzle_wolves_on_the_cross_and_axe_blueprint() -> void:
	var forest: AshForest = await _enter(1)
	var puzzle: SequencePuzzle = _entity(forest, "SequencePuzzle", &"R1-04") as SequencePuzzle
	check_eq(puzzle.mode, SequencePuzzle.Mode.LANTERNS, "drawn as Ysolde's lanterns")
	var enemies: int = tree.get_nodes_in_group(&"enemies").size()
	puzzle.use_part(puzzle.part_symbols.find(puzzle.trap_symbol))
	await wait_physics(3)
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies + 2, "the crossed lantern lets two wolves out")
	puzzle.use_part(puzzle.part_symbols.find(2))
	check_eq(puzzle.progress, 0, "two notches first: wrong, all go out")
	for symbol: int in puzzle.solution:
		puzzle.use_part(puzzle.part_symbols.find(symbol))
	check(puzzle.is_solved() and _world().has(&"key_lantern_mark"), "one to four notches: solved")
	await wait_physics(2)
	check(forest.is_room_lit(forest.room_index_of(&"R1-04")), "the solved lanterns light the clearing")
	var chest: Chest = _entity(forest, "Chest", &"R1-04") as Chest
	check(chest.open(), "the chest opens with the lantern mark")
	check(_world().has(&"blueprint_woodcutter_axe"), "Woodcutter Axe blueprint")
	var axe: WeaponData = load("res://data/items/woodcutter_axe.tres")
	check(Unlocks.is_blueprint_known(axe), "the Forge knows the axe now")


func test_sap_flow_rule_and_puzzle() -> void:
	var shut: Array[bool] = [false, false, false, false]
	check(SapFlowPuzzle.reached(shut).is_empty(), "all roots shut: the sap stays in the tree")
	var state: Array[bool] = SapFlowPuzzle.flipped(shut, SapFlowPuzzle.Root.A)
	check_eq(SapFlowPuzzle.reached(state), ["fire"] as Array[String], "root A drags root B: sap into the fire")
	state = SapFlowPuzzle.flipped(state, SapFlowPuzzle.Root.B)
	state = SapFlowPuzzle.flipped(state, SapFlowPuzzle.Root.C)
	check(SapFlowPuzzle.reached(state).has("pit"), "root C drags root D: sap into the pit")
	state = SapFlowPuzzle.flipped(state, SapFlowPuzzle.Root.D)
	check(SapFlowPuzzle.fills(state), "A, B, C, D: only the mould")
	var forest: AshForest = await _enter(3)
	var puzzle: SapFlowPuzzle = _entity(forest, "SapFlowPuzzle", &"R3-04") as SapFlowPuzzle
	check(puzzle != null, "sap puzzle in R3-04")
	var enemies: int = tree.get_nodes_in_group(&"enemies").size()
	puzzle.turn(SapFlowPuzzle.Root.A)
	await wait_physics(4)
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies + 1, "sap in the fire lets a wisp out")
	for root: int in [SapFlowPuzzle.Root.B, SapFlowPuzzle.Root.C, SapFlowPuzzle.Root.D]:
		puzzle.turn(root)
	check(not puzzle.is_solved(), "the mould takes a moment to fill")
	await wait(SapFlowPuzzle.FILL_TIME + 0.3)
	check(puzzle.is_solved() and _world().has(&"key_sap_mold"), "filled: the mould gives its key")
	check((_entity(forest, "Chest", &"R3-04") as Chest).open(), "the chest opens")
	check(_world().has(&"recipe_sap_glazed"), "Sap-Glazed Meat recipe")


func test_moonlight_rule_and_puzzle() -> void:
	var on_stones: int = 0
	for i: int in MoonlightPuzzle.BRANCH_XS.size():
		on_stones += 1 if MoonlightPuzzle.stone_of(i) >= 0 else 0
	check_eq(on_stones, 3, "three branches hide a stone, two hide nothing")
	var forest: AshForest = await _enter(4)
	var puzzle: MoonlightPuzzle = _entity(forest, "MoonlightPuzzle", &"R4-04") as MoonlightPuzzle
	check(puzzle != null, "moonlight puzzle in R4-04")
	puzzle.cut_branch(0)
	check_eq(puzzle.lit_stones(), 1, "the left branch lights the left stone")
	var enemies: int = tree.get_nodes_in_group(&"enemies").size()
	puzzle.cut_branch(2)
	await wait_physics(3)
	check_eq(puzzle.lit_stones(), 0, "a beam on bare ground: the branches grow back")
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies + 1, "and a wisp wakes")
	for i: int in [0, 1, 3]:
		puzzle.cut_branch(i)
	check(puzzle.is_solved() and _world().has(&"key_moonstone"), "three stones lit: solved")


func test_campfires_stairs_and_gates_between_floors() -> void:
	var forest: AshForest = await _enter(1)
	(_entity(forest, "CampfireStation", &"R1-01") as CampfireStation).call("_use", player())
	await wait(0.3)
	check_eq((level() as AshForest).floor_number, 1, "no campfire below yet: stay")
	var gate: FloorGate = _gate(forest, &"R1-10", &"R1-12") as FloorGate
	check(not gate.try_open(player()), "no ash-bark key, no way")
	_world().set_flag(&"key_ash_bark")
	check(gate.try_open(player()), "the key opens it")
	(_entity(forest, "MineStairs", &"R1-12") as MineStairs).call("_use", player())
	await wait(0.8)
	forest = level() as AshForest
	check(forest != null and forest.floor_number == 2, "down to forest floor 2")
	check_eq(forest.room_index_at(player().global_position), forest.room_index_of(&"R2-01"), "arrives in R2-01")
	check(forest.find_child("ExitPath", true, false) is CampfireStation, "below floor 1 the campfire is the way home")
	(_entity(forest, "CampfireStation", &"R2-01") as CampfireStation).call("_use", player())
	check(_world().has(&"camp_2"), "first use lights the campfire")
	for stairs: Node in forest.find_children("*", "MineStairs", true, false):
		if not (stairs as MineStairs).going_down:
			stairs.call("_use", player())
	await wait(0.8)
	forest = level() as AshForest
	check_eq(forest.floor_number, 1, "back up")
	check_eq(forest.room_index_at(player().global_position), forest.room_index_of(&"R1-12"), "arrives by the stairs in R1-12")
	check_eq(CampfireStation.deepest_camp(), 2, "deepest campfire: 2")
	(_entity(forest, "CampfireStation", &"R1-01") as CampfireStation).call("_use", player())
	await wait(0.8)
	check_eq((level() as AshForest).floor_number, 2, "the floor-1 campfire goes to floor 2")
	check_eq(MineTravel.next_floor, 0, "the mine's travel is untouched")


func test_forest_mini_boss_gives_its_key_and_run_memory_holds() -> void:
	var forest: AshForest = await _enter(1, false)
	var spawn: MiniBossSpawn = _entity(forest, "MiniBossSpawn", &"R1-10") as MiniBossSpawn
	await wait_physics(2)
	check(spawn != null and spawn.enemy != null, "an alpha waits in R1-10")
	spawn.enemy.get_health().take_damage(9999)
	await wait_physics(3)
	check(_world().has(&"key_ash_bark"), "ash-bark key")
	var trunk: Node2D = null
	for node: Node in forest.find_children("*", "OreVein", true, false):
		if str(node.get_meta(&"spawn_key", "")) == "1:R1-02:Trunk1":
			trunk = node as Node2D
	check(trunk != null, "a fallen trunk keyed by its forest room")
	var keys_before: Array[String] = FixedDungeon.memory_keys()
	check(keys_before.all(func(k: String) -> bool: return not k.contains(":R1-02:")), "nothing in R1-02 gone yet")
	forest = await _enter(2)
	check(FixedDungeon.memory_keys().any(func(k: String) -> bool: return k.contains("R1-10")), "the alpha is remembered when leaving the floor")


func test_alt_debug_keys_reach_the_fixed_forest() -> void:
	await _enter(1)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_F2
	event.alt_pressed = true
	event.pressed = true
	main.find_child("ForestDebugTools", true, false).call("_unhandled_key_input", event)
	await wait(0.8)
	check_eq((level() as AshForest).floor_number, 2, "Alt+F2: next forest floor")
	event.physical_keycode = KEY_F3
	main.find_child("ForestDebugTools", true, false).call("_unhandled_key_input", event)
	await wait(0.8)
	var forest: AshForest = level() as AshForest
	check_eq(forest.floor_number, 4, "Alt+F3: floor 4")
	check(forest.boss_gate != null or forest.floor_data.boss_room() == &"R4-12", "boss room on this floor")
	check(player().global_position.distance_to(forest.get_room_rect_global(forest.room_index_of(&"R4-12")).get_center()) < 520.0, "Maren waits near the boss door")


# --- D2 --------------------------------------------------------------------------------------------

func test_the_road_lamps_are_counted() -> void:
	var forest: AshForest = await _enter(2)
	var puzzle: SequencePuzzle = _entity(forest, "SequencePuzzle", &"R2-04") as SequencePuzzle
	check(puzzle != null and puzzle.mode == SequencePuzzle.Mode.COUNT, "a counting puzzle on the road")
	puzzle.use_part(puzzle.part_symbols.find(puzzle.solution[1]))
	check_eq(puzzle.progress, 0, "the second lamp first: nothing holds")
	for symbol: int in puzzle.solution:
		puzzle.use_part(puzzle.part_symbols.find(symbol))
	check(puzzle.is_solved(), "one, two, three, four")
	await wait_physics(2)
	check((_entity(forest, "Chest", &"R2-04") as Chest).open(), "the chest by the bell opens")


func test_every_room_is_one_painted_screen_and_shuts_in_a_fight() -> void:
	for data: FloorData in _floors():
		for room: RoomData in data.rooms:
			var picture: String = "res://assets/environments/forest/rooms/env_forest_room_%s.png" % String(room.id).to_lower().replace("-", "_")
			check(ResourceLoader.exists(picture), "%s is painted" % room.id)
			var links: int = data.links.filter(func(l: FloorLink) -> bool: return l.a == room.id or l.b == room.id).size()
			check(links >= 1 and links <= 4, "%s has at most four ways out (%d)" % [room.id, links])
			var node: Node = room.scene.instantiate()
			var size: Vector2i = (node.get_node("Walls") as TileMapLayer).get_used_rect().size
			check(room.id == &"R4-12" or (size.x <= 40 and size.y <= 22), "%s fits one screen (%s)" % [room.id, size])
			node.free()


## Saves from before D2: three floors became four. Campfires move down with their rooms.
func test_old_saves_keep_their_campfires() -> void:
	await start_main()
	var old: WorldFlags = WorldFlags.new()
	old.from_save({"miniboss_r1_10": 1, "camp_2": 1, "camp_3": 1, "key_ash_bark": 1})
	check(old.has(&"camp_2"), "past the Alpha: the new second floor's camp is lit")
	check(old.has(&"camp_3") and old.has(&"camp_4"), "the old floors 2 and 3 are floors 3 and 4 now")
	var twice: WorldFlags = WorldFlags.new()
	twice.from_save(old.to_save())
	check_eq(twice.to_save(), old.to_save(), "moved once only")
	var fresh: WorldFlags = WorldFlags.new()
	fresh.from_save({})
	check(not fresh.has(&"camp_2"), "a new game starts with nothing")


## D2: bots (and players) were shut in with a root they could not see in a dark corner.
func test_whoever_is_shut_in_with_maren_is_dimly_seen() -> void:
	var forest: AshForest = await _enter(2, false)
	var index: int = forest.room_index_of(&"R2-05")
	var rect: Rect2 = forest.get_room_rect_global(index)
	player().call("set_god_mode", true)
	player().global_position = rect.position + Vector2(200, 200)
	player().reset_physics_interpolation()
	await wait(0.6)
	check(forest.room_lock.is_locked(), "the room shuts")
	var foes: Array[Enemy] = forest.room_lock.foes_in(index)
	check(foes.size() >= 2, "somebody is in here (%d)" % foes.size())
	for foe: Enemy in foes:
		foe.set_physics_process(false)
		foe.moves.cancel()
		foe.call("_change_state", Enemy.State.CHASE)
	foes[0].global_position = rect.position + Vector2(560, 180)
	await wait_physics(3)
	await tree.process_frame
	await tree.process_frame
	check(not forest.get_fog().is_point_lit(foes[0].global_position), "it stands in the dark")
	check(foes[0].visible and foes[0].modulate.a < 0.6, "yet its shape shows")
	for foe: Enemy in foes:
		foe.global_position = forest.get_room_rect_global(0).get_center() + Vector2(0, 2000)
	await wait(0.8)
	check(not foes[0].visible, "outside a shut room the fog hides as before")
