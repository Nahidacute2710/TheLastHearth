class_name MineLayout
extends RefCounted
## Layout of one mine run (L1, VS-C): which room template sits in which grid cell and which rooms
## are joined by a door. Pure data, no nodes, so it can be tested over many seeds.
## Room 0 is the fixed start room (with the ladder) at cell (0, 0). The others grow one at a
## time from a random placed room, so the rooms form a tree: exactly one way between two rooms.
## The same seed always gives the same layout.

const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const MAX_ATTEMPTS: int = 400
## Template value of the boss room (L4), attached last to the deepest room it fits next to.
const BOSS_TEMPLATE: int = -2

var seed_value: int = 0
## Grid cell of each room. Index 0 is the start room.
var cells: Array[Vector2i] = []
## D1: tiles per grid cell, and how far each room is moved from its cell's corner (empty = not).
var cell_size: Vector2i = Vector2i(24, 16)
var shifts: Array[Vector2i] = []
## Index in the template pool of each room; -1 for the start room.
var templates: Array[int] = []
## Pairs of room indices joined by a door (x = the older room, y = the newer one).
var links: Array[Vector2i] = []
## Number of doors between each room and the start room.
var depths: Array[int] = []
## Index of the boss room, -1 when there is none.
var boss_room: int = -1


## `pool_size` templates, of which min_rooms..max_rooms are used once each (not counting the start).
## With `with_boss`, a boss room (BOSS_TEMPLATE) is then added behind the deepest room, so it is
## always the deepest room and has a single door.
static func generate(seed_value: int, pool_size: int, min_rooms: int, max_rooms: int, with_boss: bool = true) -> MineLayout:
	var layout: MineLayout = MineLayout.new()
	layout.seed_value = seed_value
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var wanted: int = mini(rng.randi_range(min_rooms, max_rooms), pool_size)
	var pool: Array[int] = []
	for i: int in pool_size:
		pool.append(i)
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	layout._add_room(Vector2i.ZERO, -1, -1)
	var attempts: int = 0
	while layout.cells.size() < wanted + 1 and attempts < MAX_ATTEMPTS:
		attempts += 1
		var from: int = rng.randi_range(0, layout.cells.size() - 1)
		var direction: Vector2i = DIRECTIONS[rng.randi_range(0, DIRECTIONS.size() - 1)]
		# The ladder hangs on the start room's top wall: nothing above it.
		if from == 0 and direction == Vector2i.UP:
			continue
		var cell: Vector2i = layout.cells[from] + direction
		if layout.cells.has(cell):
			continue
		layout._add_room(cell, pool[layout.cells.size() - 1], from)
	if with_boss:
		layout._attach_boss_room()
	return layout


## C2: the fixed layout of a hand-made floor. Room i = floor_data.rooms[i] (template = i); links
## follow floor_data.links with the boss room always second; depths count doors from the entrance.
static func from_floor(floor_data: FloorData) -> MineLayout:
	var layout: MineLayout = MineLayout.new()
	layout.cell_size = floor_data.cell_size
	for i: int in floor_data.rooms.size():
		layout.cells.append(floor_data.rooms[i].cell)
		layout.shifts.append(floor_data.rooms[i].shift)
		layout.templates.append(i)
		layout.depths.append(-1)
		if floor_data.rooms[i].is_boss:
			layout.boss_room = i
	for link: FloorLink in floor_data.links:
		var a: int = floor_data.room_index(link.a)
		var b: int = floor_data.room_index(link.b)
		layout.links.append(Vector2i(b, a) if a == layout.boss_room else Vector2i(a, b))
	var start: int = floor_data.room_index(floor_data.entrance)
	layout.depths[start] = 0
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var room: int = queue.pop_front()
		for link: Vector2i in layout.links:
			var other: int = link.y if link.x == room else (link.x if link.y == room else -1)
			if other >= 0 and layout.depths[other] < 0:
				layout.depths[other] = layout.depths[room] + 1
				queue.append(other)
	return layout


func room_count() -> int:
	return cells.size()


## Room with the most doors from the start (the first one found on a tie). L4: boss room.
func deepest_room() -> int:
	var best: int = 0
	for i: int in depths.size():
		if depths[i] > depths[best]:
			best = i
	return best


## Directions (DIRECTIONS) in which `room` has a door.
func door_directions(room: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for link: Vector2i in links:
		if link.x == room:
			result.append(cells[link.y] - cells[link.x])
		elif link.y == room:
			result.append(cells[link.x] - cells[link.y])
	return result


## Top-left tile of a room.
func origin_of(room: int) -> Vector2i:
	return cells[room] * cell_size + (shifts[room] if room < shifts.size() else Vector2i.ZERO)


func room_at_cell(cell: Vector2i) -> int:
	return cells.find(cell)


## Tries the rooms from the deepest down; the first free neighbour cell (never above the start
## room) becomes the boss room. Deterministic: same layout, same boss room.
func _attach_boss_room() -> void:
	var order: Array[int] = []
	for i: int in cells.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return depths[a] > depths[b] or (depths[a] == depths[b] and a > b))
	for room: int in order:
		for direction: Vector2i in DIRECTIONS:
			if room == 0 and direction == Vector2i.UP:
				continue
			var cell: Vector2i = cells[room] + direction
			if not cells.has(cell):
				_add_room(cell, BOSS_TEMPLATE, room)
				boss_room = cells.size() - 1
				return
	push_error("MineLayout: no free cell for the boss room (seed %d)." % seed_value)


func _add_room(cell: Vector2i, template: int, from: int) -> void:
	cells.append(cell)
	templates.append(template)
	if from < 0:
		depths.append(0)
	else:
		links.append(Vector2i(from, cells.size() - 1))
		depths.append(depths[from] + 1)
