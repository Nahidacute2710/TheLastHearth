extends "res://tests/test_case.gd"
## Art S3: the tavern's set dressing is decoration only. It must never block Maren, the customers
## or the staff, and it follows the Mới / Tạm switch.

## Standing pieces keep at least this far from any spot people walk to (interaction areas,
## spawns, customers' places).
const CLEARANCE: float = 28.0


func _decor() -> Array[TavernDecor]:
	var out: Array[TavernDecor] = []
	for node: Node in level().find_children("*", "TavernDecor", true, false):
		out.append(node as TavernDecor)
	return out


func test_decor_is_placed_and_follows_the_switch() -> void:
	await start_main()
	await wait(0.3)
	var decor: Array[TavernDecor] = _decor()
	check_eq(decor.size(), 2, "flat and standing decor layers")
	var pieces: int = 0
	for layer: TavernDecor in decor:
		pieces += layer.get_pieces().size()
		check(layer.visible, "Mới: decor shown")
		for sprite: Sprite2D in layer.get_pieces():
			check(sprite.texture != null, "%s has its art" % sprite.name)
	check(pieces >= 30, "the tavern is dressed (%d pieces)" % pieces)
	SaveManager.set_new_art(false)
	await tree.process_frame
	for layer: TavernDecor in decor:
		check(not layer.visible, "Tạm: no decor over the placeholders")
	SaveManager.set_new_art(true)
	await tree.process_frame
	for layer: TavernDecor in decor:
		check(layer.visible, "Mới again: decor shown")


func test_decor_never_blocks_anyone() -> void:
	await start_main()
	await wait(0.3)
	var hall: Node2D = level()
	for layer: TavernDecor in _decor():
		check(layer.find_children("*", "CollisionObject2D", true, false).is_empty(), "decor has no collision")
	var spots: Array[Vector2] = []
	for node: Node in hall.find_children("*", "Interactable", true, false):
		spots.append((node as Node2D).global_position)
	for node: Node in hall.get_node("Spawns").get_children():
		spots.append((node as Node2D).global_position)
	for node: Node in tree.get_nodes_in_group(&"tavern_customers"):
		spots.append((node as Node2D).global_position)
	check(spots.size() >= 10, "found the places people go (%d)" % spots.size())
	var standing: TavernDecor = null
	for layer: TavernDecor in _decor():
		if layer.layer == TavernDecor.Layer.STANDING:
			standing = layer
	for sprite: Sprite2D in standing.get_pieces():
		var id: String = sprite.texture.resource_path.get_file().trim_prefix("env_decor_").trim_suffix(".png")
		if id in ["bar_counter", "candle", "tablecloth", "flowers"]:
			continue  # drawn on the Counter / on a table, where nobody walks anyway
		if id in ["stool", "bench"]:
			continue  # D7: what the guest sits on
		for spot: Vector2 in spots:
			check(sprite.global_position.distance_to(spot) >= CLEARANCE,
				"%s at %s keeps clear of %s" % [sprite.name, sprite.global_position, spot])
	# Maren still walks from the middle of the hall to the hearth, the stove, the map board and
	# the cellar hatch with nothing new in the way.
	var maren: CharacterBody2D = hall.find_child("Player", true, false) as CharacterBody2D
	var space: PhysicsDirectSpaceState2D = maren.get_world_2d().direct_space_state
	for target: String in ["HearthFlame", "CookingStation", "MapBoard", "CellarHatch"]:
		var goal: Node2D = hall.find_child(target, true, false) as Node2D
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(Vector2(384, 240), goal.global_position + Vector2(0, 24))
		query.exclude = [maren.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		check(hit.is_empty() or not (hit["collider"] as Node).get_parent() is TavernDecor, "nothing decorative between Maren and %s" % target)


## Every place of the hall reached on foot from the middle, on a grid of 8 px, by somebody as wide
## as Maren (what the painted hall and its new tables block is what physics says).
func _reachable(hall: Node2D, from: Vector2) -> Dictionary:
	const STEP: int = 8
	var space: PhysicsDirectSpaceState2D = hall.get_world_2d().direct_space_state
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 6.0
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var seen: Dictionary = {}
	var queue: Array[Vector2i] = [Vector2i(from / STEP)]
	seen[queue[0]] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + side
			if seen.has(next) or next.x < 0 or next.y < 0 or next.x >= 96 or next.y >= 60:
				continue
			query.transform = Transform2D(0.0, Vector2(next * STEP))
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = true
				queue.append(next)
	return seen


func test_painted_hall_leaves_every_path_open() -> void:
	await start_main()
	await wait(0.3)
	var hall: Node2D = level()
	check(not (hall.get_node("Floor") as CanvasItem).visible, "Mới: the picture stands in for the tiles")
	var seen: Dictionary = _reachable(hall, Vector2(384, 280))
	check(seen.size() > 2500, "most of the hall is floor to walk on (%d of 5760 cells)" % seen.size())
	var goals: Array[Node] = hall.find_children("*", "Interactable", true, false)
	goals.append_array(hall.get_node("Spawns").get_children())
	goals.append_array(tree.get_nodes_in_group(&"tavern_customers"))
	for path: String in ["Entities/StaffServer", "Entities/StaffPorter", "Entities/StaffCook"]:
		goals.append(hall.get_node(path))
	for goal: Node in goals:
		var at: Vector2 = (goal as Node2D).global_position
		var near: bool = false
		for cell: Vector2i in seen:
			if Vector2(cell * 8).distance_to(at) <= 26.0:
				near = true
				break
		check(near, "%s at %s can be walked to" % [goal.get_path(), at])
	# In "Tạm" the painted things are not there, and neither are their bodies.
	SaveManager.set_new_art(false)
	await wait_physics(3)
	check((hall.get_node("Floor") as CanvasItem).visible, "Tạm: the tiles are back")
	for shape: Node in hall.get_node("HallArt/PaintedSolids").get_children():
		check((shape as CollisionShape2D).disabled, "Tạm: nothing invisible in the way")
	SaveManager.set_new_art(true)
	await wait_physics(3)
