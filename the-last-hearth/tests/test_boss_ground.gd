extends "res://tests/test_case.gd"
## D5: a boss never stays inside something solid (a pillar, a tree, a wall): it slides out at once.
## Every boss and mini-boss is put into the middle of a block and must stand free half a second later.

const BOSSES: Array[String] = [
	"res://scenes/enemies/minibosses/ash_alpha.tscn", "res://scenes/enemies/minibosses/mother_wisp.tscn",
	"res://scenes/enemies/minibosses/lamp_snuffer.tscn", "res://scenes/enemies/minibosses/elder_root.tscn",
	"res://scenes/enemies/minibosses/chain_overseer.tscn", "res://scenes/enemies/minibosses/hollow_demolisher.tscn",
	"res://scenes/enemies/minibosses/brood_mother.tscn", "res://scenes/enemies/ruins/guard_captain.tscn",
	"res://scenes/enemies/ruins/baker_couple.tscn", "res://scenes/enemies/ruins/baker_maeve.tscn",
	"res://scenes/enemies/ruins/name_scribe.tscn", "res://scenes/enemies/ruins/blind_librarian.tscn",
	"res://scenes/enemies/ruins/torchbearer.tscn", "res://scenes/enemies/hollow_foreman.tscn",
	"res://scenes/enemies/ash_antler.tscn", "res://scenes/enemies/celebrant/hollow_celebrant.tscn",
	"res://scenes/enemies/cellar/the_breath.tscn",
]


func _arena() -> Vector2:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var mine: AbandonedMine = level() as AbandonedMine
	var room: Rect2 = mine.rooms[mine.room_index_of(&"1-02")]["rect"]
	player().global_position = mine.to_global(room.get_center())
	player().reset_physics_interpolation()
	return player().global_position


func _block(at: Vector2) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(48, 32)
	shape.shape = box
	body.add_child(shape)
	level().add_child(body)
	body.global_position = at
	return body


func _overlaps(boss: Enemy) -> bool:
	var body: CollisionShape2D = boss.get_node("%BodyShape")
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 2.0
	query.shape = circle
	query.transform = Transform2D(0.0, body.global_position)
	query.collision_mask = 1
	query.exclude = [boss.get_rid()]
	return not boss.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func test_a_boss_put_into_a_block_slides_out() -> void:
	var middle: Vector2 = await _arena()
	var spot: Vector2 = middle + Vector2(70, 0)
	_block(spot)
	await wait_physics(2)
	for path: String in BOSSES:
		var boss: Enemy = (load(path) as PackedScene).instantiate() as Enemy
		(level() as Level).add_enemy(boss, middle + Vector2(-60, 0))
		await wait_physics(3)
		boss.set_physics_process(false)  # kneeling, roaring, dancing: frames in which it does not move itself
		boss.global_position = spot
		boss.reset_physics_interpolation()
		await wait_physics(1)
		check(not boss.is_queued_for_deletion(), "%s is there" % path.get_file())
		await wait_physics(30)
		check(not _overlaps(boss), "%s stands on open floor again (at %s)" % [path.get_file(), boss.global_position - spot])
		boss.remove_from_group(&"enemies")
		boss.queue_free()
		await wait_physics(2)


func test_a_small_enemy_is_left_alone() -> void:
	var middle: Vector2 = await _arena()
	var boss: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	(level() as Level).add_enemy(boss, middle + Vector2(60, 0))
	await wait_physics(3)
	check(not boss.is_big(), "only bosses carry this check")


## The lamp post beside the door of R4-10 stood where people walk in.
func test_no_lantern_stands_in_a_doorway_of_the_forest() -> void:
	await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ash_forest")
	for floor_number: int in [1, 2, 3, 4]:
		MineTravel.next_forest_floor = floor_number
		router().call("go_to", &"forest", &"entrance")
		await wait(0.8)
		var forest: FixedDungeon = level() as FixedDungeon
		for link: FloorLink in forest.floor_data.links:
			var door: Vector2 = forest.to_global(forest.doorway_of(link)[0])
			for lamp: Node in tree.get_nodes_in_group(&"lanterns"):
				check((lamp as Node2D).global_position.distance_to(door) > 40.0, "floor %d: a lamp %d px from the door %s-%s" % [floor_number, int((lamp as Node2D).global_position.distance_to(door)), link.a, link.b])


## The Antler steps back from her before he bows (found by the bots: he stepped into the tree line).
func test_the_antler_does_not_bow_inside_the_trees() -> void:
	var middle: Vector2 = await _arena()
	_block(middle + Vector2(66, -8))
	var boss: AshAntler = (load("res://scenes/enemies/ash_antler.tscn") as PackedScene).instantiate() as AshAntler
	(level() as Level).add_enemy(boss, middle + Vector2(18, 0))
	boss.set_target(player())
	await wait_physics(3)
	boss.set_physics_process(false)
	boss.global_position = middle + Vector2(18, 0)
	player().global_position = middle + Vector2(10, 0)
	await wait_physics(1)
	check(not _overlaps(boss), "free before")
	boss.begin_relight(1.0)
	var inside: int = 0
	for i: int in 45:
		await wait_physics(1)
		inside += 1 if _overlaps(boss) else 0
	check_eq(inside, 0, "frames inside the trees while he steps back")
	check(boss.global_position.x > middle.x + 20.0, "but he does step back")
