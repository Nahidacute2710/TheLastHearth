extends "res://tests/test_case.gd"
## D7 (BUG-037): nothing Maren has to beat may stand where neither can reach the other. Every room of
## every floor: a creature walks to far corners of the room on the real floor, by its real navigation,
## and one caught behind a falling grate steps in.

const MINER: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const BEETLE: PackedScene = preload("res://scenes/enemies/coal_beetle.tscn")
## Area, travel variable, floors.
const AREAS: Array[Array] = [[&"dungeon", &"next_floor", 3], [&"forest", &"next_forest_floor", 4], [&"ruins", &"next_ruins_floor", 5], [&"cellar", &"next_cellar_floor", 2]]
const GRID: float = 8.0
## Alcoves one tile wide only show on a finer one.
const FINE: float = 4.0
const CORNERS: int = 9
## A road from the middle that ends farther away than this is an alcove (px); a body's circle stands FEET above its origin.
const ALCOVE: float = 11.0
const FEET: Vector2 = Vector2(0, 5)
const SPEED: float = 160.0
const LEVEL_MASK: int = 1 | 64


class Walk:
	var enemy: Enemy
	var room: StringName
	var goals: PackedVector2Array
	var step: int = 0
	var left: float = 0.0


func _enter(area: StringName, travel: StringName, number: int) -> FixedDungeon:
	if main == null:
		await start_main()
	var state: Node = tree.root.get_node("GameState")
	for id: StringName in [&"ash_forest", &"ashen_ruins"]:
		state.call("unlock_area", id, false)
	(load("res://scripts/world/mine_travel.gd") as GDScript).set(travel, number)
	router().call("go_to", area, &"entrance")
	await wait(0.8)
	no_room_lock()
	(player() as Player).set_god_mode(true)
	return level() as FixedDungeon


func _clear() -> void:
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	await wait_physics(2)


func _is_open(space: PhysicsDirectSpaceState2D, at: Vector2, radius: float) -> bool:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = LEVEL_MASK
	return space.intersect_shape(query, 1).is_empty()


## Floor of the room a body of `radius` can walk to from a doorway, on a grid from `_origin`; the first
## cell is the one by the door.
func _floor_of(dungeon: FixedDungeon, index: int, radius: float, grid: float = GRID) -> Dictionary[Vector2i, bool]:
	var rect: Rect2 = dungeon.get_room_rect_global(index).grow(-20.0)
	var space: PhysicsDirectSpaceState2D = dungeon.get_world_2d().direct_space_state
	var open: Dictionary[Vector2i, bool] = {}
	var size: Vector2i = Vector2i(rect.size / grid)
	for y: int in size.y:
		for x: int in size.x:
			if _is_open(space, rect.position + Vector2(x, y) * grid, radius):
				open[Vector2i(x, y)] = true
	var start: Vector2i = Vector2i(-1, -1)
	var doors: Array[Array] = dungeon.open_doorways(index)
	var from: Vector2 = dungeon.to_global(doors[0][0] as Vector2) if not doors.is_empty() else rect.get_center()
	for cell: Vector2i in open:
		if start.x < 0 or (rect.position + Vector2(cell) * grid).distance_squared_to(from) < (rect.position + Vector2(start) * grid).distance_squared_to(from):
			start = cell
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if open.has(cell + side) and not reached.has(cell + side):
				reached[cell + side] = true
				queue.append(cell + side)
	return reached


func _origin(dungeon: FixedDungeon, index: int) -> Vector2:
	return dungeon.get_room_rect_global(index).grow(-20.0).position


## The corners of that floor farthest from each other.
func _corners(dungeon: FixedDungeon, index: int, radius: float) -> PackedVector2Array:
	var reached: Dictionary[Vector2i, bool] = _floor_of(dungeon, index, radius)
	var origin: Vector2 = _origin(dungeon, index)
	var picked: PackedVector2Array = [origin + Vector2(reached.keys()[0] as Vector2i) * GRID]
	while picked.size() < CORNERS:
		var best: Vector2 = picked[0]
		var far: float = -1.0
		for cell: Vector2i in reached:
			var at: Vector2 = origin + Vector2(cell) * GRID
			var near: float = INF
			for other: Vector2 in picked:
				near = minf(near, at.distance_squared_to(other))
			if near > far:
				far = near
				best = at
		picked.append(best)
	return picked


func _walk_everywhere(dungeon: FixedDungeon, scene: PackedScene, tag: String) -> void:
	var walks: Array[Walk] = []
	for index: int in dungeon.rooms.size():
		var walk: Walk = Walk.new()
		walk.enemy = scene.instantiate() as Enemy
		walk.room = dungeon.get_room_id(index)
		walk.goals = _corners(dungeon, index, walk.enemy.get_node("%BodyShape").shape.radius + 1.0)
		dungeon.add_enemy(walk.enemy, walk.goals[0])
		walk.enemy.set_physics_process(false)
		walk.enemy.collision_mask = LEVEL_MASK  # the lit keepers of a boss room stand where they stand
		walks.append(walk)
	await wait_physics(3)
	var stuck: PackedStringArray = []
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	var busy: bool = true
	while busy:
		await tree.physics_frame
		busy = false
		for walk: Walk in walks:
			if walk.step >= walk.goals.size():
				continue
			busy = true
			if walk.left <= 0.0:
				walk.step += 1
				if walk.step >= walk.goals.size():
					continue
				walk.left = walk.enemy.global_position.distance_to(walk.goals[walk.step]) * 3.0 / SPEED + 2.0
			if walk.enemy.walk_to(walk.goals[walk.step], SPEED):
				walk.left = 0.0
				continue
			walk.enemy.move_and_slide()
			walk.left -= delta
			if walk.left <= 0.0:
				stuck.append("%s %s: at %s, wanted %s" % [tag, walk.room, walk.enemy.global_position.round(), walk.goals[walk.step]])
				walk.enemy.global_position = walk.goals[walk.step]
	check_eq(stuck, PackedStringArray(), "%s: nobody gets stuck" % tag)
	for walk: Walk in walks:
		walk.enemy.queue_free()
	await wait_physics(2)


## Knocked into an alcove too narrow for the roads, it comes out again by itself.
func _walk_out_of_alcoves(dungeon: FixedDungeon, tag: String) -> void:
	var map: RID = dungeon.get_world_2d().navigation_map
	var walks: Array[Walk] = []
	for index: int in dungeon.rooms.size():
		var floor_cells: Dictionary[Vector2i, bool] = _floor_of(dungeon, index, 6.0, FINE)
		var taken: PackedVector2Array = []
		var middle: Vector2 = NavigationServer2D.map_get_closest_point(map, dungeon.get_room_rect_global(index).get_center())
		for cell: Vector2i in floor_cells:
			var at: Vector2 = _origin(dungeon, index) + Vector2(cell) * FINE
			var apart: bool = true
			for other: Vector2 in taken:
				apart = apart and other.distance_to(at) > 40.0
			if not apart:
				continue
			var way: PackedVector2Array = NavigationServer2D.map_get_path(map, middle, at + FEET, true)
			if way.is_empty() or way[way.size() - 1].distance_to(at + FEET) > ALCOVE:
				taken.append(at)
				var walk: Walk = Walk.new()
				walk.enemy = MINER.instantiate() as Enemy
				walk.room = dungeon.get_room_id(index)
				walk.goals = [middle]
				walk.left = at.distance_to(middle) * 3.0 / SPEED + 2.0
				dungeon.add_enemy(walk.enemy, at + FEET)
				walk.enemy.set_physics_process(false)
				walk.enemy.collision_mask = LEVEL_MASK
				walks.append(walk)
	await wait_physics(3)
	var stuck: PackedStringArray = []
	var home: Array[Vector2] = []
	for walk: Walk in walks:
		home.append(walk.enemy.global_position)
	while walks.any(func(walk: Walk) -> bool: return walk.step == 0):
		await tree.physics_frame
		for i: int in walks.size():
			var walk: Walk = walks[i]
			if walk.step > 0:
				continue
			walk.left -= 1.0 / Engine.physics_ticks_per_second
			if walk.enemy.walk_to(walk.goals[0], SPEED):
				walk.step = 1
				continue
			walk.enemy.move_and_slide()
			if walk.left <= 0.0:
				walk.step = 1
				stuck.append("%s %s: from %s only to %s" % [tag, walk.room, home[i].round(), walk.enemy.global_position.round()])
	check_eq(stuck, PackedStringArray(), "%s: out of every alcove (%d)" % [tag, walks.size()])
	print("%s: %d alcoves" % [tag, walks.size()])
	for walk: Walk in walks:
		walk.enemy.queue_free()
	await wait_physics(2)


## From one doorway of a room to every other one there is room to pass for the widest walker but one.
func _doors_are_joined(dungeon: FixedDungeon, tag: String) -> void:
	var cut: PackedStringArray = []
	for index: int in dungeon.rooms.size():
		var floor_cells: Dictionary[Vector2i, bool] = _floor_of(dungeon, index, 6.0)
		for spot: Array in dungeon.open_doorways(index):
			var inside: Vector2 = dungeon.to_global((spot[0] as Vector2) - Vector2(spot[1]) * 24.0)
			var cell: Vector2i = Vector2i(((inside - _origin(dungeon, index)) / GRID).round())
			if not (floor_cells.has(cell) or floor_cells.has(cell + Vector2i.ONE) or floor_cells.has(cell - Vector2i.ONE)):
				cut.append("%s: doorway %s" % [dungeon.get_room_id(index), spot])
	check_eq(cut, PackedStringArray(), "%s: every doorway joins the same floor" % tag)


## Whoever lives here stands on floor that Maren can walk to.
func _everyone_can_be_reached(dungeon: FixedDungeon, tag: String) -> void:
	var lost: PackedStringArray = []
	var floors: Dictionary[int, Dictionary] = {}
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		var index: int = dungeon.room_index_at(enemy.global_position) if enemy != null else -1
		if index < 0 or enemy.flies():
			continue
		if not floors.has(index):
			floors[index] = _floor_of(dungeon, index, 6.0)
		var home: Vector2i = Vector2i(((enemy.global_position - _origin(dungeon, index)) / GRID).round())
		var near: bool = false
		for y: int in range(-2, 3):
			for x: int in range(-2, 3):
				near = near or floors[index].has(home + Vector2i(x, y))
		if not near:
			lost.append("%s %s at %s" % [dungeon.get_room_id(index), enemy.name, enemy.global_position.round()])
	check_eq(lost, PackedStringArray(), "%s: Maren can walk up to everyone" % tag)


func _every_floor(which: int) -> void:
	var area: Array = AREAS[which]
	for number: int in range(1, int(area[2]) + 1):
		var dungeon: FixedDungeon = await _enter(area[0], area[1], number)
		check(dungeon != null, "%s %d opens" % [area[0], number])
		_doors_are_joined(dungeon, "%s %d" % [area[0], number])
		_everyone_can_be_reached(dungeon, "%s %d" % [area[0], number])
		await _clear()
		await _walk_out_of_alcoves(dungeon, "%s %d" % [area[0], number])
		await _walk_everywhere(dungeon, MINER, "%s %d miner" % [area[0], number])
		await _walk_everywhere(dungeon, BEETLE, "%s %d beetle" % [area[0], number])


func test_mine_rooms_have_no_traps_for_walkers() -> void:
	await _every_floor(0)


func test_forest_rooms_have_no_traps_for_walkers() -> void:
	await _every_floor(1)


func test_ruins_rooms_have_no_traps_for_walkers() -> void:
	await _every_floor(2)


func test_cellar_rooms_have_no_traps_for_walkers() -> void:
	await _every_floor(3)


## BUG-037: one of them stands in the doorway when the grate falls: it slips in and fights; the grate
## still holds Maren.
func test_one_behind_the_grate_steps_in() -> void:
	var dungeon: FixedDungeon = await _enter(&"ruins", &"next_ruins_floor", 2)
	dungeon.room_lock.process_mode = Node.PROCESS_MODE_INHERIT
	await _clear()
	var index: int = dungeon.room_index_of(&"V2-11")
	var rect: Rect2 = dungeon.get_room_rect_global(index)
	for spot: Array in dungeon.open_doorways(index):
		var out: Vector2 = Vector2(spot[1])
		var door_at: Vector2 = dungeon.to_global(spot[0] as Vector2)
		var late: Enemy = MINER.instantiate() as Enemy
		dungeon.add_enemy(late, door_at - out * 6.0)
		await wait_physics(2)
		player().global_position = rect.get_center() + Vector2(0, 40)
		player().reset_physics_interpolation()
		await wait_physics(4)
		check(dungeon.room_lock.is_locked(), "shut")
		await wait(1.2)
		var grates: Array[Node] = tree.get_nodes_in_group(&"door_shutters").filter(func(d: Node) -> bool: return not (d as DoorShutter).is_open())
		check(not grates.is_empty(), "grates down %s: foes %s, him %s %s, room %s, hp %d" % [spot, dungeon.room_lock.foes_in(index), late.global_position, late.state, rect, late.get_health().current_health])
		for grate: Node in grates:
			check(not (grate as DoorShutter).shuts_out(late), "%s: it is inside, at %s" % [spot[1], late.global_position.round()])
		var kin: KinematicCollision2D = player().move_and_collide(Vector2.ZERO, true)
		check(kin == null, "Maren stands free")
		late.get_health().take_damage(999)
		await wait(0.9)
		check(not dungeon.room_lock.is_locked(), "over")
		player().global_position = dungeon.get_room_rect_global(dungeon.room_index_of(&"V2-01")).get_center()
		await wait(0.5)
