extends "res://tests/test_case.gd"
## R1 (Lô Rừng Tro), C5.1: the Ash Forest's four fixed floors are walkable, the same day gives the
## same forest, Ash Fog lies over what is far from Maren except in lit rooms and while an enemy
## telegraphs, and a lantern lit with 1 Ember Coal lights its room.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const FOREST_SCENE: String = "res://scenes/dungeon/ash_forest.tscn"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const COAL: String = "res://data/items/ember_coal.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _build(seed_value: int, floor_index: int = 1) -> Node2D:
	AshForestScript.set("next_seed", seed_value)
	MineTravel.next_forest_floor = floor_index
	var forest: Node2D = (load(FOREST_SCENE) as PackedScene).instantiate() as Node2D
	tree.root.add_child(forest)
	return forest


func _free(forest: Node2D) -> void:
	forest.queue_free()
	await tree.process_frame


func _reachable(forest: Node2D, start: Vector2i) -> Dictionary:
	var floor: TileMapLayer = forest.get_node("Floor") as TileMapLayer
	var walls: TileMapLayer = forest.get_node("Walls") as TileMapLayer
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if not seen.has(next) and floor.get_cell_source_id(next) != -1 and walls.get_cell_source_id(next) == -1:
				seen[next] = true
				queue.append(next)
	return seen


func _cell(forest: Node2D, at: Vector2) -> Vector2i:
	return (forest.get_node("Floor") as TileMapLayer).local_to_map(at)


func _go_to_forest(seed_value: int) -> void:
	AshForestScript.set("next_seed", seed_value)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)


func test_every_forest_is_walkable_from_the_road_and_back() -> void:
	for floor_index: int in [1, 2, 3, 4]:
		var seed_value: int = floor_index
		var forest: Node2D = _build(seed_value, floor_index)
		var spawn: Vector2i = _cell(forest, (forest.get_node("Spawns/entrance") as Node2D).position)
		var from_road: Dictionary = _reachable(forest, spawn)
		var floor: TileMapLayer = forest.get_node("Floor") as TileMapLayer
		var walls: TileMapLayer = forest.get_node("Walls") as TileMapLayer
		var unreachable: int = 0
		for cell: Vector2i in floor.get_used_cells():
			if walls.get_cell_source_id(cell) == -1 and not from_road.has(cell):
				unreachable += 1
		check_eq(unreachable, 0, "seed %d: every ground tile can be reached from the road" % seed_value)
		var layout: MineLayout = forest.get("layout")
		check(layout.room_count() == 15, "floor %d: 15 rooms" % floor_index)
		check((layout.boss_room >= 0) == (floor_index == 4), "floor %d: the boss clearing only on floor 4" % floor_index)
		for child: Node in forest.get_node("Entities").get_children():
			if child is Node2D and child.name != "Player" and not child.name.begins_with("Solid"):
				check(from_road.has(_cell(forest, (child as Node2D).position)), "seed %d: %s can be reached" % [seed_value, child.name])
		await _free(forest)


func test_same_seed_same_forest_and_trees_block() -> void:
	var first: Node2D = _build(777)
	var ids: Array = (first.get("rooms") as Array).map(func(r: Dictionary) -> StringName: return r["id"])
	check_eq(AshForestScript.get("last_seed"), 777, "the forest keeps its variant seed")
	check_eq(AshForestScript.get("next_seed"), 0, "the seed is used once")
	var walls: TileMapLayer = first.get_node("Walls") as TileMapLayer
	var tree_cells: int = 0
	for room: Dictionary in first.get("rooms"):
		var rect: Rect2 = room["rect"]
		for cell: Vector2i in walls.get_used_cells():
			if rect.grow(-16.0).has_point((Vector2(cell) + Vector2(0.5, 0.5)) * 16.0):
				tree_cells += 1
	check(tree_cells > 20, "rooms have trees inside, not just a border (%d)" % tree_cells)
	check_eq(walls.tile_set.resource_path, "res://resources/tilesets/forest_placeholder_tileset.tres", "forest tileset")
	await _free(first)
	var second: Node2D = _build(777)
	check_eq((second.get("rooms") as Array).map(func(r: Dictionary) -> StringName: return r["id"]), ids, "same rooms")
	await _free(second)


func test_board_sends_to_the_forest_with_coal_and_return_stores_the_bag() -> void:
	await start_main()
	_state().call("unlock_area", &"ash_forest", false)
	var coal: ItemData = load(COAL)
	(_state().get("stash") as Inventory).add(coal, 5)
	player().global_position = Vector2(480, 440)
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	var panel: Node = main.find_child("MapPanel", true, false)
	check(panel.call("is_button_enabled", 1), "the forest can be chosen once unlocked")
	AshForestScript.set("next_seed", 5)
	panel.call("press_button", 1)
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"forest", "the board leads to the forest")
	check_eq((_state().get("bag") as Inventory).count_of(coal), 3, "3 Ember Coal packed in the bag")
	check_eq((_state().get("stash") as Inventory).count_of(coal), 2, "taken from the stash")
	await tap(&"inventory")
	var inventory: Node = main.find_child("InventoryPanel", true, false)
	check(inventory.visible, "the bag panel opens in the forest")
	check_eq(inventory.call("get_slot_texts", &"bag"), PackedStringArray(["3"]), "the bag panel shows the 3 coal")
	await tap(&"inventory")
	var day: int = _state().get("day")
	router().call("go_to", &"tavern", &"front_door")
	await wait(0.8)
	check_eq(_state().get("day"), day + 1, "coming back from the forest starts a new day")
	check_eq((_state().get("stash") as Inventory).count_of(coal), 5, "unused coal goes back to the stash")
	check(player().global_position.distance_to(Vector2(480, 424)) < 2.0, "back at the front door")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_day_text"), "Day %d" % (day + 1), "HUD shows the new day")


func test_death_in_the_forest_loses_the_bag() -> void:
	await start_main()
	(_state().get("stash") as Inventory).add(load(COAL), 3)
	_state().call("pack_for_area", load("res://data/areas/ash_forest.tres"))
	await _go_to_forest(9)
	player().call("get_health").call("take_damage", 99)
	await wait(2.5)
	check_eq(router().get("current_level_id"), &"tavern", "death in the forest wakes up in the tavern")
	check((_state().get("bag") as Inventory).is_empty(), "the bag is lost")
	check_eq((_state().get("stash") as Inventory).count_of(load(COAL)), 0, "the packed coal is gone")


func test_fog_rims_far_enemies_and_telegraphs_stand_above_it() -> void:
	await start_main()
	await _go_to_forest(11)
	var forest: Node2D = level()
	var fog: AshFog = forest.call("get_fog")
	var me: Vector2 = player().global_position
	check(fog.is_point_lit(me + Vector2(40, 0)), "near Maren is clear")
	check(fog.is_room_lit(forest.call("get_room_rect_global", 0)), "the road (start room) is lit")
	var far_room: int = 1
	var far: Vector2 = (forest.call("get_room_rect_global", far_room) as Rect2).get_center()
	check(not fog.is_point_lit(far), "a far room is dark")
	var miner: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	forest.call("add_enemy", miner, far)
	await wait_physics(3)
	# The fog decides in _process, and a loaded machine can run several physics frames per drawn one.
	await tree.process_frame
	await tree.process_frame
	check(miner.visible and miner.z_index == 0 and EnemyRim.of(miner).look == EnemyRim.Look.DARK, "an enemy in the dark shows by its rim")
	miner.moves.start(miner.moves.moves[0])
	await tree.process_frame
	await tree.process_frame
	check(miner.visible, "an enemy winding up shows through the fog")
	check(miner.z_index > AshFog.FOG_Z, "drawn above the fog")
	miner.moves.cancel()
	miner.call("_change_state", Enemy.State.CHASE)
	miner.velocity = Vector2.ZERO
	fog.light_room(forest.call("get_room_rect_global", far_room))
	await tree.process_frame
	await tree.process_frame
	check(miner.visible and miner.z_index == 0 and EnemyRim.of(miner).look == EnemyRim.Look.LIT, "in a lit room it is seen normally")
	check(fog.get_vision_radius() > 48.0 and fog.get_vision_radius() < 160.0, "vision radius in a sane range (%.0f)" % fog.get_vision_radius())


func test_lantern_needs_coal_and_lights_its_room() -> void:
	await start_main()
	await _go_to_forest(13)
	var forest: Node2D = level()
	var lanterns: Array = forest.call("get_lanterns")
	check(lanterns.size() >= 4, "every room but the start and the boss has a lantern (%d)" % lanterns.size())
	var lantern: Lantern = lanterns[0]
	var room: int = int(lantern.get_meta(&"room_index"))
	check(not forest.call("is_room_lit", room), "dark before lighting")
	player().global_position = lantern.global_position + Vector2(0, 12)
	player().reset_physics_interpolation()
	await wait_physics(5)
	check(str(main.find_child("InteractionPrompt", true, false).get("text")).ends_with(tr(&"PROMPT_LIGHT_LANTERN")), "the prompt offers to light it")
	await tap(&"interact")
	await wait_physics(2)
	check(not lantern.is_lit, "no coal: stays dark")
	var toasts: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check(toasts.has(tr(&"TOAST_LANTERN_NEED_COAL")), "a toast says coal is needed")
	(_state().get("bag") as Inventory).add(load(COAL), 2)
	await tap(&"interact")
	await wait_physics(2)
	check(lantern.is_lit, "lit with coal from the bag")
	check(forest.call("is_room_lit", room), "the whole room is lit")
	check_eq((_state().get("bag") as Inventory).count_of(load(COAL)), 1, "1 Ember Coal used")
	check(main.find_child("Toast", true, false).call("get_messages").has(tr(&"TOAST_LANTERN_LIT")), "a toast confirms")
	await tap(&"interact")
	await wait_physics(2)
	check_eq((_state().get("bag") as Inventory).count_of(load(COAL)), 1, "lighting again costs nothing")
	check(lantern.z_index > AshFog.FOG_Z, "lanterns show above the fog")


func _press_alt(keycode: Key) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = keycode
	key.keycode = keycode
	key.alt_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await tree.process_frame
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await tree.process_frame


func test_debug_alt_keys_open_the_forest_and_its_boss_door() -> void:
	await start_main()
	await _press_alt(KEY_F1)
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"forest", "Alt+F1 goes to the forest")
	check(_state().call("is_area_unlocked", load("res://data/areas/ash_forest.tres")), "Alt+F1 unlocks it")
	await _press_alt(KEY_F2)
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"forest", "Alt+F2 stays in the forest (not the mine)")
	check_eq(int(level().get("floor_number")), 2, "Alt+F2 goes one forest floor down")
	await _press_alt(KEY_F3)
	await wait(0.8)
	var gate: Node2D = level().get("boss_gate")
	check(gate != null and player().global_position.distance_to(gate.global_position) < 130.0, "Alt+F3 goes to the boss door")
	await _press_alt(KEY_F5)
	check_eq((_state().get("bag") as Inventory).count_of(load(COAL)), 3, "Alt+F5 puts 3 coal in the bag")
