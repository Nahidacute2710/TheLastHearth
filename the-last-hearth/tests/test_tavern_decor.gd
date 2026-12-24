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
		if sprite.name.begins_with("BarCounter") or sprite.name.begins_with("Candle"):
			continue  # drawn on the Counter / on a table, where nobody walks anyway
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
