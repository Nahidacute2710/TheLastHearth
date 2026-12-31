extends "res://tests/test_case.gd"
## Forest batch end: loot never lands inside a wall or tree (the bot stood stuck next to Ash Wood
## scattered into a tree it could not reach).

const SEEDS: Array[int] = [1497313467, 1982192526, 339292737]
const WOLF_PATH: String = "res://data/enemies/ash_wolf.tres"


func _in_wall(at: Vector2) -> bool:
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	return not level().get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _drops_in_walls() -> PackedStringArray:
	var bad: PackedStringArray = []
	for node: Node in level().find_children("*", "", true, false):
		var pickup: Pickup = node as Pickup
		if pickup != null and _in_wall(pickup.global_position):
			bad.append("%s at %s" % [pickup.item.id, pickup.global_position])
	return bad


func test_forest_drops_land_clear_of_trees() -> void:
	await start_main()
	var wolf: EnemyData = load(WOLF_PATH)
	for seed_value: int in SEEDS:
		AshForest.next_seed = seed_value
		router().call("go_to", &"forest", &"entrance")
		await wait(0.8)
		var spots: int = 0
		for node: Node in level().find_children("*", "", true, false):
			if node is BerryBush:
				(node as BerryBush).pick()
				spots += 1
			elif node is OreVein:
				node.call(&"_on_broken")
				spots += 1
		# Enemies dying right beside trees: from every free spot next to a wall along the player's row.
		var row: Vector2 = player().global_position
		for x: int in range(-400, 400, 4):
			var at: Vector2 = Vector2(row.x + x, row.y)
			if not _in_wall(at) and (_in_wall(at + Vector2(6, 0)) or _in_wall(at + Vector2(-6, 0))):
				for i: int in 3:
					level().call(&"_on_enemy_died", wolf, at)
		await wait(0.2)
		check(spots > 4, "seed %d: bushes and trunks to test (%d)" % [seed_value, spots])
		check_eq(_drops_in_walls(), PackedStringArray(), "seed %d: no drop inside a wall or tree" % seed_value)
		router().call("go_to", &"tavern", &"cellar_door")
		await wait(0.6)


func test_clear_spot_steps_back_toward_the_source() -> void:
	await start_main()
	AshForest.next_seed = SEEDS[0]
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	var space: PhysicsDirectSpaceState2D = level().get_world_2d().direct_space_state
	var from: Vector2 = player().global_position
	var inside: Vector2 = from
	while not _in_wall(inside):
		inside += Vector2(2, 0)
	inside += Vector2(3, 0)
	check(_in_wall(inside), "a spot inside a wall east of Maren")
	var spot: Vector2 = Pickup.clear_spot(space, from, inside)
	check(not _in_wall(spot), "moved out of the wall")
	check(spot.distance_to(from) < inside.distance_to(from), "toward the source")
	check_eq(Pickup.clear_spot(space, from, from), from, "a free spot is kept")


## BUG-024: a free pocket on the far side of a wall is no drop point: nobody can walk there.
func test_clear_spot_never_jumps_a_wall() -> void:
	await start_main()
	router().call("go_to", &"test_room")
	await wait(0.4)
	var from: Vector2 = player().global_position
	var wall: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(8, 60)
	shape.shape = box
	wall.add_child(shape)
	level().add_child(wall)
	wall.global_position = from + Vector2(24, 0)
	await wait_physics(2)
	var spot: Vector2 = Pickup.clear_spot(level().get_world_2d().direct_space_state, from, from + Vector2(48, 0), [player().get_rid()])
	check(spot.x < from.x + 20.0, "stays on this side (%.0f px out)" % (spot.x - from.x))


## BUG-043: a bat shot down over the bat well (1-06) left its wing in the pit, where nobody can walk.
func test_loot_of_a_flyer_over_a_pit_lands_on_the_edge() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var pit: Node2D = level().get_node("%Entities/Pit1") as Node2D
	player().global_position = pit.global_position + Vector2(-90, 0)
	player().reset_physics_interpolation()
	await wait_physics(2)
	var bat: EnemyData = EnemyData.new()
	var wing: LootEntry = LootEntry.new()
	wing.item = load("res://data/items/bat_wing.tres")
	bat.loot = [wing] as Array[LootEntry]
	for x: int in range(-70, 71, 10):
		level().call(&"_on_enemy_died", bat, pit.global_position + Vector2(x, 0))
	await wait(0.2)
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1 | 64
	var wings: int = 0
	var lost: PackedStringArray = []
	for node: Node in level().find_children("*", "", true, false):
		if node is Pickup and (node as Pickup).item == wing.item:
			wings += 1
			query.position = (node as Pickup).global_position
			if not level().get_world_2d().direct_space_state.intersect_point(query, 1).is_empty():
				lost.append(str(query.position))
	check(wings >= 13, "the wings lie there, a few already in the bag (%d)" % wings)
	check_eq(lost, PackedStringArray(), "none of them in the pit or in a wall")
