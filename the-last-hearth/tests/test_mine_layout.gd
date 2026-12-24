extends "res://tests/test_case.gd"
## L1 (VS-C): random mine layouts from hand-made rooms. Every layout must be walkable from the ladder
## to every room and back, the same seed must give the same mine, and the camera covers the layout.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINE_SCENE: String = "res://scenes/dungeon/abandoned_mine.tscn"
const SEEDS: int = 40


func _build(seed_value: int) -> Node2D:
	AbandonedMineScript.set("next_seed", seed_value)
	var mine: Node2D = (load(MINE_SCENE) as PackedScene).instantiate() as Node2D
	tree.root.add_child(mine)
	return mine


func _free(mine: Node2D) -> void:
	mine.queue_free()
	await tree.process_frame


## Floor cells reachable on foot from `start` (4 directions, walls block).
func _reachable(mine: Node2D, start: Vector2i) -> Dictionary:
	var floor: TileMapLayer = mine.get_node("Floor") as TileMapLayer
	var walls: TileMapLayer = mine.get_node("Walls") as TileMapLayer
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


func _cell(mine: Node2D, at: Vector2) -> Vector2i:
	return (mine.get_node("Floor") as TileMapLayer).local_to_map(at)


func test_layout_is_deterministic_and_well_formed() -> void:
	for seed_value: int in range(1, 200):
		var a: MineLayout = MineLayout.generate(seed_value, 8, 4, 6)
		var b: MineLayout = MineLayout.generate(seed_value, 8, 4, 6)
		check_eq(a.cells, b.cells, "seed %d: same cells" % seed_value)
		check_eq(a.templates, b.templates, "seed %d: same rooms" % seed_value)
		check(a.room_count() >= 6 and a.room_count() <= 8, "seed %d: start + 4–6 rooms + boss (%d)" % [seed_value, a.room_count()])
		check_eq(a.links.size(), a.room_count() - 1, "seed %d: rooms form a tree" % seed_value)
		var used: Array[int] = a.templates.slice(1)
		for template: int in used:
			check_eq(used.count(template), 1, "seed %d: a template is used once" % seed_value)
		check(not a.door_directions(0).has(Vector2i.UP), "seed %d: no door in the ladder wall" % seed_value)
		check(a.depths[a.deepest_room()] >= 1, "seed %d: the deepest room is not the start" % seed_value)
	var different: bool = false
	for seed_value: int in range(2, 12):
		different = different or MineLayout.generate(seed_value, 8, 4, 6).cells != MineLayout.generate(1, 8, 4, 6).cells
	check(different, "different seeds give different layouts")


func test_every_layout_is_walkable_from_the_ladder_and_back() -> void:
	for seed_value: int in range(1, SEEDS + 1):
		var mine: Node2D = _build(seed_value)
		var spawn: Vector2i = _cell(mine, (mine.get_node("Spawns/entrance") as Node2D).position)
		var from_ladder: Dictionary = _reachable(mine, spawn)
		var floor: TileMapLayer = mine.get_node("Floor") as TileMapLayer
		var walls: TileMapLayer = mine.get_node("Walls") as TileMapLayer
		var unreachable: int = 0
		for cell: Vector2i in floor.get_used_cells():
			if walls.get_cell_source_id(cell) == -1 and not from_ladder.has(cell):
				unreachable += 1
		check_eq(unreachable, 0, "seed %d: every floor tile can be reached from the ladder" % seed_value)
		var rooms: Array = mine.get("rooms")
		for room: Dictionary in rooms:
			var centre: Vector2i = _cell(mine, (room["rect"] as Rect2).get_center())
			var nearest: Vector2i = centre
			for cell: Vector2i in from_ladder:
				if Vector2(cell).distance_to(Vector2(centre)) < Vector2(nearest).distance_to(Vector2(centre)) or not from_ladder.has(nearest):
					nearest = cell
			check(_reachable(mine, nearest).has(spawn), "seed %d: from room %s back to the ladder" % [seed_value, room["id"]])
		for child: Node in mine.get_node("Entities").get_children():
			if child is Node2D and child.name != "Player":
				var cell: Vector2i = _cell(mine, (child as Node2D).position)
				if child is OreVein:
					cell += Vector2i.LEFT
				check(from_ladder.has(cell), "seed %d: %s can be reached" % [seed_value, child.name])
		await _free(mine)


func test_navigation_reaches_every_room() -> void:
	await start_main()
	# C2: with every gate and obstacle of floor 1 opened for good.
	for link: FloorLink in (AbandonedMineScript.get("FLOORS")[0] as FloorData).links:
		(tree.root.get_node("GameState").get("world") as WorldFlags).set_flag(link.open_flag())
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	await wait_physics(3)
	var map: RID = level().get_world_2d().navigation_map
	var from: Vector2 = player().global_position
	for room: Dictionary in level().get("rooms"):
		var goal: Vector2 = (room["rect"] as Rect2).get_center()
		var closest: Vector2 = NavigationServer2D.map_get_closest_point(map, goal)
		var path: PackedVector2Array = NavigationServer2D.map_get_path(map, from, closest, true)
		check(not path.is_empty() and path[path.size() - 1].distance_to(closest) < 2.0, "a path leads to room %s" % room["id"])


func _fight_camera() -> FightCamera:
	return player().get_node("%Camera/FightCamera") as FightCamera


func test_camera_covers_the_whole_layout() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 9)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var camera: Camera2D = player().get_node("%Camera") as Camera2D
	var bounds: Rect2 = Rect2()
	for room: Dictionary in level().get("rooms"):
		bounds = room["rect"] if bounds.size == Vector2.ZERO else bounds.merge(room["rect"])
	# A9: while a bar or a hint covers an edge, the camera may look exactly that much past it.
	for i: int in 60:
		if is_equal_approx(float(_fight_camera().get("_extra_top")), ScreenInsets.top(tree)) and is_equal_approx(float(_fight_camera().get("_extra_bottom")), ScreenInsets.bottom(tree)):
			break
		await wait_physics(2)
	var over: Vector2 = Vector2(ScreenInsets.top(tree), ScreenInsets.bottom(tree))
	check(over.x < 80.0 and over.y < 80.0, "only the height of a bar (%s)" % over)
	check_eq(Vector2(camera.limit_left, camera.limit_top), bounds.position - Vector2(0, roundi(over.x)), "camera limit top-left = layout")
	check_eq(Vector2(camera.limit_right, camera.limit_bottom), bounds.end + Vector2(0, roundi(over.y)), "camera limit bottom-right = layout")


func test_doorway_passes_and_wall_blocks() -> void:
	# Find a seed whose first room is right of the start room: the door is at rows 6–9.
	var seed_value: int = 1
	while MineLayout.generate(seed_value, 8, 4, 6).room_at_cell(Vector2i(1, 0)) != 1:
		seed_value += 1
	await start_main()
	AbandonedMineScript.set("next_seed", seed_value)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	var body: CharacterBody2D = player()
	body.global_position = Vector2(340, 136)
	body.reset_physics_interpolation()
	await hold(&"movement_right", 1.0)
	check(body.global_position.x > 400.0, "walks through the door into the next room (x=%.1f)" % body.global_position.x)
	body.global_position = Vector2(340, 40)
	body.reset_physics_interpolation()
	await hold(&"movement_right", 1.0)
	check(body.global_position.x < 380.0, "the wall beside the door blocks (x=%.1f)" % body.global_position.x)
