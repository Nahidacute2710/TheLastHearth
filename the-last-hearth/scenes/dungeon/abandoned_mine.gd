extends Level
## Abandoned Mine (L1, VS-C). Each run joins the fixed start room (ladder) and min_rooms..max_rooms
## hand-made room templates on a grid, chosen from a seed that is printed to the log, so a layout can
## be replayed (set AbandonedMine.next_seed, or the debug key). Rooms touching on the grid get a
## door only when the layout links them. Tiles are copied into this level's Floor/Walls, the rooms'
## entities into Entities, then navigation is baked for the whole layout.
## Veins: min_veins..max_veins normal rooms keep one of their vein spots (different rooms);
## a coal-rich room keeps coal_rich_veins of its spots.
## L4: the boss room (Hollow Foreman) hangs behind the deepest room; a BossGate warns at its door
## and the boss only fights inside its room (arena).

const TILE_SIZE: int = 16
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const WALL_ATLAS: Vector2i = Vector2i(1, 0)
const DOOR_WIDTH: int = 4
const START_ROOM: PackedScene = preload("res://scenes/dungeon/rooms/mine_room_start.tscn")
const BOSS_ROOM: PackedScene = preload("res://scenes/dungeon/rooms/mine_room_boss.tscn")
const BOSS_GATE: PackedScene = preload("res://scenes/dungeon/boss_gate.tscn")
## The boss fights only this far inside its room's outer edge (px): standing in the doorway is safe.
## The boss room minus its 1-tile border wall: every floor tile of the room counts (BUG-003).
const ARENA_MARGIN: float = 16.0
## Where Ctrl+F3 puts the player: this far before the boss door (px).
const GATE_APPROACH: float = 112.0
const ROOM_POOL: Array[PackedScene] = [
	preload("res://scenes/dungeon/rooms/mine_room_hall.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_pillars.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_crossroads.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_cavern.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_split.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_ring.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_nooks.tscn"),
	preload("res://scenes/dungeon/rooms/mine_room_coal_seam.tscn"),
]

## Seed of the next mine (0 = random). Read and cleared when a mine is built (tests, debug key).
static var next_seed: int = 0
## Seed of the last mine built (debug key Ctrl+F2 replays it).
static var last_seed: int = 0
## Debug (Ctrl+F3): the next mine places the player at the boss door instead of the ladder.
static var start_at_boss_gate: bool = false

@export var min_rooms: int = 4
@export var max_rooms: int = 6
@export var min_veins: int = 3
@export var max_veins: int = 3
@export var coal_rich_veins: int = 3
## Clearance kept from walls when baking navigation (px), about an enemy's feet radius.
@export var nav_agent_radius: float = 6.0

var layout: MineLayout = null
## Per room: {"id": StringName, "rect": Rect2 (px), "coal_rich": bool, "depth": int}.
var rooms: Array[Dictionary] = []
var boss: HollowForeman = null
var boss_gate: BossGate = null

@onready var _walls: TileMapLayer = %Walls
@onready var _navigation: NavigationRegion2D = %Navigation


func _ready() -> void:
	var seed_value: int = next_seed
	next_seed = 0
	if seed_value == 0:
		seed_value = randi_range(1, 2147483646)
	build(seed_value)
	super._ready()


func get_veins() -> Array[OreVein]:
	var veins: Array[OreVein] = []
	for child: Node in _entities.get_children():
		var vein: OreVein = child as OreVein
		if vein != null and not vein.is_queued_for_deletion():
			veins.append(vein)
	return veins


func get_walls() -> TileMapLayer:
	return _walls


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	if start_at_boss_gate:
		start_at_boss_gate = false
		move_player_to_boss_gate()


## Puts the player a few tiles before the boss door (debug).
func move_player_to_boss_gate() -> void:
	if boss_gate == null:
		return
	_player.global_position = get_boss_gate_approach()
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()


func get_boss_gate_approach() -> Vector2:
	return boss_gate.global_position - Vector2.RIGHT.rotated(boss_gate.global_rotation) * GATE_APPROACH


## Index of the room containing `at` (global px), or -1.
func room_index_at(at: Vector2) -> int:
	var local: Vector2 = to_local(at)
	for i: int in rooms.size():
		if (rooms[i]["rect"] as Rect2).has_point(local):
			return i
	return -1


func build(seed_value: int) -> void:
	last_seed = seed_value
	layout = MineLayout.generate(seed_value, ROOM_POOL.size(), min_rooms, max_rooms)
	rooms.clear()
	var spots: Dictionary[int, Array] = {}
	for i: int in layout.room_count():
		var scene: PackedScene = START_ROOM
		if layout.templates[i] == MineLayout.BOSS_TEMPLATE:
			scene = BOSS_ROOM
		elif i > 0:
			scene = ROOM_POOL[layout.templates[i]]
		var room: MineRoom = scene.instantiate() as MineRoom
		var origin: Vector2i = layout.cells[i] * MineRoom.ROOM_SIZE
		rooms.append({
			"id": room.room_id,
			"rect": Rect2(Vector2(origin * TILE_SIZE), Vector2(MineRoom.ROOM_SIZE * TILE_SIZE)),
			"coal_rich": room.coal_rich,
			"depth": layout.depths[i],
		})
		_copy_tiles(room.get_floor(), _floor, origin)
		_copy_tiles(room.get_walls(), _walls, origin)
		# Floor under the walls too, so the floor covers the whole room (camera limits).
		for cell: Vector2i in room.get_walls().get_used_cells():
			_floor.set_cell(cell + origin, 0, FLOOR_ATLAS)
		spots[i] = _move_entities(room, i, Vector2(origin * TILE_SIZE))
		room.free()
	for link: Vector2i in layout.links:
		_open_door(link.x, layout.cells[link.y] - layout.cells[link.x])
		_open_door(link.y, layout.cells[link.x] - layout.cells[link.y])
	_fill_empty_cells()
	_setup_boss()
	_choose_veins(spots, seed_value)
	_place_quest_items(seed_value)
	_bake_navigation()
	print("Mine layout seed %d: %s" % [seed_value, ", ".join(rooms.map(func(r: Dictionary) -> String: return String(r["id"])))])


func _copy_tiles(from: TileMapLayer, to: TileMapLayer, origin: Vector2i) -> void:
	for cell: Vector2i in from.get_used_cells():
		to.set_cell(cell + origin, from.get_cell_source_id(cell), from.get_cell_atlas_coords(cell))


## Moves the room's entities into this level, offset to the room. Returns the room's vein spots.
func _move_entities(room: MineRoom, index: int, offset: Vector2) -> Array[OreVein]:
	var veins: Array[OreVein] = []
	for child: Node in room.get_entities().get_children():
		room.get_entities().remove_child(child)
		child.owner = null
		var body: Node2D = child as Node2D
		body.position += offset
		body.set_meta(&"room_index", index)
		if child is OreVein:
			(child as OreVein).room = StringName("%d_%s" % [index, room.room_id])
			veins.append(child as OreVein)
		_entities.add_child(child)
	return veins


## Gives the boss its arena and puts the warning gate at the boss room's door.
func _setup_boss() -> void:
	boss = null
	boss_gate = null
	if layout.boss_room < 0:
		return
	for child: Node in _entities.get_children():
		if child is HollowForeman and int(child.get_meta(&"room_index", -1)) == layout.boss_room:
			boss = child as HollowForeman
	var rect: Rect2 = rooms[layout.boss_room]["rect"]
	if boss != null:
		boss.arena = Rect2(to_global(rect.position), rect.size).grow(-ARENA_MARGIN)
	for link: Vector2i in layout.links:
		if link.y != layout.boss_room:
			continue
		var direction: Vector2i = layout.cells[link.y] - layout.cells[link.x]
		var room_rect: Rect2 = rooms[link.x]["rect"]
		var half: Vector2 = room_rect.size * 0.5
		var centre: Vector2 = room_rect.position + half
		boss_gate = BOSS_GATE.instantiate() as BossGate
		boss_gate.position = centre + Vector2(direction) * (half - Vector2(TILE_SIZE, TILE_SIZE) * 0.5)
		boss_gate.rotation = Vector2(direction).angle()
		_entities.add_child(boss_gate)


## Opens the border wall of room `index` on side `direction` (a door 4 tiles wide, centred).
func _open_door(index: int, direction: Vector2i) -> void:
	var origin: Vector2i = layout.cells[index] * MineRoom.ROOM_SIZE
	var size: Vector2i = MineRoom.ROOM_SIZE
	var cells: Array[Vector2i] = []
	for i: int in DOOR_WIDTH:
		match direction:
			Vector2i.RIGHT:
				cells.append(Vector2i(size.x - 1, size.y / 2 - DOOR_WIDTH / 2 + i))
			Vector2i.LEFT:
				cells.append(Vector2i(0, size.y / 2 - DOOR_WIDTH / 2 + i))
			Vector2i.DOWN:
				cells.append(Vector2i(size.x / 2 - DOOR_WIDTH / 2 + i, size.y - 1))
			Vector2i.UP:
				cells.append(Vector2i(size.x / 2 - DOOR_WIDTH / 2 + i, 0))
	for cell: Vector2i in cells:
		_walls.erase_cell(origin + cell)
		_floor.set_cell(origin + cell, 0, FLOOR_ATLAS)


## Grid cells inside the layout's bounds with no room become solid rock (no grey void on screen).
func _fill_empty_cells() -> void:
	var low: Vector2i = layout.cells[0]
	var high: Vector2i = layout.cells[0]
	for cell: Vector2i in layout.cells:
		low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
		high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	for gx: int in range(low.x, high.x + 1):
		for gy: int in range(low.y, high.y + 1):
			if layout.room_at_cell(Vector2i(gx, gy)) != -1:
				continue
			var origin: Vector2i = Vector2i(gx, gy) * MineRoom.ROOM_SIZE
			for x: int in MineRoom.ROOM_SIZE.x:
				for y: int in MineRoom.ROOM_SIZE.y:
					_walls.set_cell(origin + Vector2i(x, y), 0, WALL_ATLAS)


func _choose_veins(spots: Dictionary[int, Array], seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 7919
	var normal_rooms: Array[int] = []
	var keep: Array[OreVein] = []
	for index: int in spots:
		var room_spots: Array = spots[index]
		_shuffle(room_spots, rng)
		if rooms[index]["coal_rich"]:
			for i: int in mini(coal_rich_veins, room_spots.size()):
				keep.append(room_spots[i])
		elif not room_spots.is_empty():
			normal_rooms.append(index)
	_shuffle(normal_rooms, rng)
	var wanted: int = mini(rng.randi_range(min_veins, max_veins), normal_rooms.size())
	for i: int in wanted:
		keep.append(spots[normal_rooms[i]][0])
	for index: int in spots:
		for vein: OreVein in spots[index]:
			if not keep.has(vein):
				_entities.remove_child(vein)
				vein.queue_free()


## S3: for every active quest whose item the player does not have, drops the item in a random room
## (never the start room or the boss room) on a free floor spot near the room centre.
func _place_quest_items(seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 104729
	var candidates: Array[int] = []
	for i: int in range(1, rooms.size()):
		if i != layout.boss_room:
			candidates.append(i)
	if candidates.is_empty():
		return
	for quest: QuestData in GameState.get_quests(QuestData.State.ACTIVE):
		if quest.item == null or GameState.has_quest_item(quest):
			continue
		var index: int = candidates[rng.randi_range(0, candidates.size() - 1)]
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = quest.item
		pickup.count = 1
		pickup.position = _free_spot(rooms[index]["rect"] as Rect2)
		pickup.set_meta(&"room_index", index)
		pickup.set_meta(&"quest_id", quest.id)
		_entities.add_child(pickup)


## Centre of the floor cell nearest the centre of `rect` whose 3x3 block has no wall.
func _free_spot(rect: Rect2) -> Vector2:
	var first: Vector2i = Vector2i(rect.position / TILE_SIZE)
	var size: Vector2i = Vector2i(rect.size / TILE_SIZE)
	var centre: Vector2 = Vector2(size) * 0.5
	var best: Vector2i = first + size / 2
	var best_distance: float = INF
	for x: int in range(2, size.x - 2):
		for y: int in range(2, size.y - 2):
			var cell: Vector2i = first + Vector2i(x, y)
			var free: bool = true
			for dx: int in range(-1, 2):
				for dy: int in range(-1, 2):
					if _walls.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
						free = false
			var distance: float = Vector2(x, y).distance_squared_to(centre)
			if free and distance < best_distance:
				best = cell
				best_distance = distance
	return (Vector2(best) + Vector2(0.5, 0.5)) * TILE_SIZE


## The quest item pickups lying in this mine (tests, debug).
func get_quest_pickups() -> Array[Pickup]:
	var found: Array[Pickup] = []
	for child: Node in _entities.get_children():
		if child is Pickup and child.has_meta(&"quest_id") and not child.is_queued_for_deletion():
			found.append(child as Pickup)
	return found


func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = values[i]
		values[i] = values[j]
		values[j] = swap


## Navigation for enemies: every room is walkable, walls (merged per row) and veins are obstacles.
func _bake_navigation() -> void:
	var source: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	for room: Dictionary in rooms:
		var rect: Rect2 = room["rect"]
		source.add_traversable_outline(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]))
	var walls: Array[Vector2i] = _walls.get_used_cells()
	walls.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var run_start: int = 0
	for i: int in walls.size() + 1:
		var ends: bool = i == walls.size() or walls[i].y != walls[run_start].y or walls[i].x != walls[i - 1].x + 1
		if i > run_start and ends:
			var from: Vector2 = Vector2(walls[run_start] * TILE_SIZE)
			var to: Vector2 = Vector2((walls[i - 1] + Vector2i.ONE) * TILE_SIZE)
			source.add_obstruction_outline(PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]))
			run_start = i
		elif i < walls.size() and ends:
			run_start = i
	for vein: OreVein in get_veins():
		var at: Vector2 = vein.position + Vector2(0, -5)
		source.add_obstruction_outline(PackedVector2Array([at + Vector2(-12, -5), at + Vector2(12, -5), at + Vector2(12, 5), at + Vector2(-12, 5)]))
	var polygon: NavigationPolygon = NavigationPolygon.new()
	polygon.agent_radius = nav_agent_radius
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	_navigation.navigation_polygon = polygon
