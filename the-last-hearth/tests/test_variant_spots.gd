extends "res://tests/test_case.gd"
## D4: whatever a daily variant (or a quest) puts in a room lies on floor Maren can walk to, never in
## a pond, a pit or a wall (the trunk of R4-02 once lay in the middle of the moon pool).

const MineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const ForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const RuinsScript: GDScript = preload("res://scenes/dungeon/ruins.gd")
## How near her feet must get to a thing to swing at it or touch it (px).
const NEAR: float = 26.0


func _check_area(script: GDScript, area: StringName, level_id: StringName, floor_property: StringName) -> void:
	await start_main()
	if area != &"":
		tree.root.get_node("GameState").call("unlock_area", area, false)
	var floors: Array = script.get("FLOORS") as Array
	for floor_index: int in floors.size():
		(MineTravel as GDScript).set(floor_property, floor_index + 1)
		router().call("go_to", level_id, &"entrance")
		await wait(0.8)
		no_room_lock()
		player().call("set_god_mode", true)
		var dungeon: FixedDungeon = level() as FixedDungeon
		var nav: RID = player().get_world_2d().navigation_map
		for variant: String in dungeon.floor_data.variants:
			var parts: PackedStringArray = variant.split(" ")
			if parts[0] == "collapse":
				continue
			var index: int = dungeon.room_index_of(StringName(parts[1]))
			var before: int = dungeon.get_node("Entities").get_child_count()
			check(bool(dungeon.call("_spawn_variant", parts[0], index)), "%s is placed" % variant)
			var thing: Node2D = dungeon.get_node("Entities").get_child(before) as Node2D
			var at: Vector2 = thing.global_position
			var near: Vector2 = NavigationServer2D.map_get_closest_point(nav, at)
			check(near.distance_to(at) < NEAR, "%s: Maren gets to it (nearest floor %.0f px away)" % [variant, near.distance_to(at)])
			check(not _in_a_pit(dungeon, at), "%s lies on the floor, not in a pit" % variant)
			await wait_physics(2)  # a pack lets its animals out and goes by itself
			if is_instance_valid(thing):
				thing.queue_free()
		for index: int in dungeon.rooms.size():
			var spot: Vector2 = dungeon.free_spot(dungeon.rooms[index]["rect"] as Rect2)
			check(not _in_a_pit(dungeon, dungeon.to_global(spot)), "%s: the free spot is not in a pit" % dungeon.get_room_id(index))


func _in_a_pit(dungeon: FixedDungeon, at: Vector2) -> bool:
	for child: Node in dungeon.get_node("Entities").get_children():
		if child is RoomPit and Geometry2D.is_point_in_polygon(at - dungeon.global_position, (child as RoomPit).outline()):
			return true
	return false


func test_mine_variants_lie_on_the_floor() -> void:
	await _check_area(MineScript, &"", &"dungeon", &"next_floor")


func test_forest_variants_lie_on_the_floor() -> void:
	await _check_area(ForestScript, &"ash_forest", &"forest", &"next_forest_floor")


func test_ruins_variants_lie_on_the_floor() -> void:
	await _check_area(RuinsScript, &"ashen_ruins", &"ruins", &"next_ruins_floor")
