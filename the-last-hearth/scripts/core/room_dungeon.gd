class_name RoomDungeon
extends Level
## An expedition level assembled from hand-made rooms (L1 for the mine, reused by the Ash Forest in
## R1). By default each run joins the fixed start room (exit) and min_rooms..max_rooms room templates
## on a grid, chosen from a seed printed to the log, so a layout can be replayed. C2: a sub-class may
## give a fixed layout instead (_make_layout + _room_scene; the mine reads FloorData). Rooms touching on the grid get
## a door only when the layout links them. Tiles are copied into this level's Floor/Walls, the rooms'
## entities into Entities, then navigation is baked for the whole layout.
## The boss room hangs behind the deepest room; a BossGate warns at its door and the boss (an Enemy
## with an `arena` property) only fights inside its room.
## Sub-classes give the seed (_take_seed), choose resource spots (_choose_resources) and may add
## navigation obstacles (_nav_obstacles) and extra set-up (_after_build).

## Room kept between a placed thing and the edge of a pit (px).
const PIT_MARGIN: float = 14.0
const TILE_SIZE: int = 16
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const WALL_ATLAS: Vector2i = Vector2i(1, 0)
const DOOR_WIDTH: int = 4
## Deepest rock a doorway is cut through on each side (tiles).
const MAX_DOOR_DEPTH: int = 10
const BOSS_GATE: PackedScene = preload("res://scenes/dungeon/boss_gate.tscn")
## The boss room minus its 1-tile border wall: every floor tile of the room counts (BUG-003).
const ARENA_MARGIN: float = 16.0
## Where the debug "boss door" key puts the player: this far before the boss door (px).
const GATE_APPROACH: float = 112.0

## SceneRouter id of this level: quests place their item only in their own area (QuestData.area_level_id).
@export var area_level_id: StringName = &"dungeon"
@export var start_room: PackedScene
@export var boss_room_scene: PackedScene
@export var room_pool: Array[PackedScene] = []
@export var min_rooms: int = 4
@export var max_rooms: int = 6
## Clearance kept from walls when baking navigation (px): the widest walkers are 8 (D7, was 6).
@export var nav_agent_radius: float = 9.0

## Counts navigation bakes: an older one that ends late is dropped.
var _nav_bake: int = 0
var _wall_runs: Array[PackedVector2Array] = []
var _wall_count: int = -1
var layout: MineLayout = null
## Per room: {"id": StringName, "rect": Rect2 (px), "coal_rich": bool, "depth": int}.
var rooms: Array[Dictionary] = []
var boss: Enemy = null
var boss_gate: BossGate = null

@onready var _walls: TileMapLayer = %Walls
@onready var _navigation: NavigationRegion2D = %Navigation


func _ready() -> void:
	var seed_value: int = _take_seed()
	if seed_value == 0:
		seed_value = randi_range(1, 2147483646)
	build(seed_value)
	super._ready()
	_add_ambient()


## VFX batch V7: drifting ash layers (and Mine drips / Forest mist) over the whole level.
func _add_ambient() -> void:
	var ambient: AmbientFx = AmbientFx.new()
	ambient.place = _ambient_place()
	add_child(ambient)


func _ambient_place() -> AmbientFx.Place:
	return AmbientFx.Place.MINE


func get_walls() -> TileMapLayer:
	return _walls


## Seed for this run, 0 = random. Sub-classes read (and clear) their own static next_seed.
func _take_seed() -> int:
	return 0


## Layout of this run. Default: random from the template pool (forest; the mine until C2).
func _make_layout(seed_value: int) -> MineLayout:
	return MineLayout.generate(seed_value, room_pool.size(), min_rooms, max_rooms)


## Scene of room `index` of the layout.
func _room_scene(index: int) -> PackedScene:
	if layout.templates[index] == MineLayout.BOSS_TEMPLATE:
		return boss_room_scene
	return start_room if index == 0 else room_pool[layout.templates[index]]


## C2: false for rooms Maren cannot get into right now (locked gates; bot goals). Default: all.
func is_room_reachable(_index: int) -> bool:
	return true


## Called with the seed actually used (sub-classes keep it for the "same layout again" debug key).
func _remember_seed(_seed_value: int) -> void:
	pass


## Which resource spots (OreVein children of each room, by room index) stay. Default: all.
func _choose_resources(_spots: Dictionary[int, Array], _seed_value: int) -> void:
	pass


## Extra navigation obstacles, as polygons in level coordinates. Default: none.
func _nav_obstacles() -> Array[PackedVector2Array]:
	return []


## After the layout, resources and quest items are placed, before navigation is baked.
func _after_build(_seed_value: int) -> void:
	pass


## Puts the player a few tiles before the boss door (debug).
func move_player_to_boss_gate() -> void:
	if boss_gate == null:
		return
	_player.global_position = get_boss_gate_approach()
	# Debug shortcut to practise the boss: the room before it is quiet (its door would shut on her).
	var here: int = room_index_at(_player.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if is_ancestor_of(node) and room_index_at((node as Node2D).global_position) == here:
			node.remove_from_group(&"enemies")
			node.queue_free()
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


## Room rectangle in global coordinates.
func get_room_rect_global(index: int) -> Rect2:
	var rect: Rect2 = rooms[index]["rect"]
	return Rect2(to_global(rect.position), rect.size)


## Bounds of the whole layout in level coordinates (px).
func get_layout_rect() -> Rect2:
	var bounds: Rect2 = Rect2()
	for room: Dictionary in rooms:
		bounds = room["rect"] if bounds.size == Vector2.ZERO else bounds.merge(room["rect"])
	return bounds


func build(seed_value: int) -> void:
	_remember_seed(seed_value)
	layout = _make_layout(seed_value)
	rooms.clear()
	var spots: Dictionary[int, Array] = {}
	for i: int in layout.room_count():
		var room: MineRoom = _room_scene(i).instantiate() as MineRoom
		var origin: Vector2i = layout.origin_of(i)
		rooms.append({
			"id": room.room_id,
			"rect": Rect2(Vector2(origin * TILE_SIZE), Vector2(room.size_tiles * TILE_SIZE)),
			"coal_rich": room.coal_rich,
			"depth": layout.depths[i],
			"lights": room.lights,
			"solids": room.solids,
			"landmark": room.landmark,
			"bridges": room.bridges,
		})
		rooms[i]["inner"] = _inner_rect(room, rooms[i]["rect"] as Rect2)
		_copy_tiles(room.get_floor(), _floor, origin)
		_copy_tiles(room.get_walls(), _walls, origin)
		# Floor under the walls too, so the floor covers the whole room (camera limits).
		for cell: Vector2i in room.get_walls().get_used_cells():
			_floor.set_cell(cell + origin, 0, FLOOR_ATLAS)
		spots[i] = _move_entities(room, i, Vector2(origin * TILE_SIZE))
		room.free()
	for link: Vector2i in layout.links:
		_open_door(link)
	_fill_empty_cells()
	# Phong cách v2 S2 (A4): the layers hold copied room tiles, so the art swapper is told which
	# rooms they came from (ArtStyle.TILESETS_BY_SCENE_V2 gives Mine floor 2 its own tiles).
	if layout.room_count() > 0:
		var rooms_dir: String = _room_scene(0).resource_path.get_base_dir() + "/"
		_floor.set_meta(&"art_scene", rooms_dir)
		_walls.set_meta(&"art_scene", rooms_dir)
	_setup_boss()
	_choose_resources(spots, seed_value)
	_place_quest_items(seed_value)
	_after_build(seed_value)
	_bake_navigation()
	print("%s layout seed %d: %s" % [name, seed_value, ", ".join(rooms.map(func(r: Dictionary) -> String: return String(r["id"])))])


## The room without the rock around it (level px): the bounding box of its own floor.
func _inner_rect(room: MineRoom, rect: Rect2) -> Rect2:
	var low: Vector2i = room.size_tiles
	var high: Vector2i = Vector2i.ZERO
	for y: int in room.size_tiles.y:
		for x: int in room.size_tiles.x:
			if room.get_walls().get_cell_source_id(Vector2i(x, y)) == -1:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x + 1, y + 1))
	return Rect2(rect.position + Vector2(low * TILE_SIZE), Vector2((high - low) * TILE_SIZE))


func _copy_tiles(from: TileMapLayer, to: TileMapLayer, origin: Vector2i) -> void:
	for cell: Vector2i in from.get_used_cells():
		to.set_cell(cell + origin, from.get_cell_source_id(cell), from.get_cell_atlas_coords(cell))


## Moves the room's entities into this level, offset to the room. Returns the room's resource spots.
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
		if child is Enemy and &"arena" in child and int(child.get_meta(&"room_index", -1)) == layout.boss_room:
			boss = child as Enemy
	var inner: Rect2 = rooms[layout.boss_room]["inner"]
	if boss != null:
		boss.set(&"arena", Rect2(to_global(inner.position), inner.size).grow(TILE_SIZE - ARENA_MARGIN))
	for link: Vector2i in layout.links:
		if link.y != layout.boss_room:
			continue
		var spot: Array = door_between(link.x, link.y)
		var direction: Vector2i = spot[1]
		boss_gate = BOSS_GATE.instantiate() as BossGate
		boss_gate.position = (spot[0] as Vector2) - Vector2(direction) * TILE_SIZE * 0.5
		boss_gate.rotation = Vector2(direction).angle()
		_entities.add_child(boss_gate)
		# C6: only the way in (the first link) warns; the Ruins go on behind their boss.
		break


## Centre (level px) of the doorway between two touching rooms and the direction from a to b. The
## door sits in the middle of the wall they share.
func door_between(a: int, b: int) -> Array:
	var from: Rect2 = rooms[a]["rect"]
	var to: Rect2 = rooms[b]["rect"]
	var direction: Vector2i = layout.cells[b] - layout.cells[a]
	var centre: Vector2 = Vector2.ZERO
	if direction.x != 0:
		var top: float = maxf(from.position.y, to.position.y)
		var bottom: float = minf(from.end.y, to.end.y)
		centre = Vector2(from.end.x if direction.x > 0 else from.position.x, snappedf((top + bottom) * 0.5, TILE_SIZE))
	else:
		var left: float = maxf(from.position.x, to.position.x)
		var right: float = minf(from.end.x, to.end.x)
		centre = Vector2(snappedf((left + right) * 0.5, TILE_SIZE), from.end.y if direction.y > 0 else from.position.y)
	return [centre, direction]


## Opens the walls between two linked rooms: DOOR_WIDTH tiles wide, from each side's border inwards
## until the room's own floor begins (rooms may have thick rock around them).
func _open_door(link: Vector2i) -> void:
	var spot: Array = door_between(link.x, link.y)
	var middle: Vector2i = Vector2i((spot[0] as Vector2) / TILE_SIZE)
	var direction: Vector2i = spot[1]
	var across: Vector2i = Vector2i(absi(direction.y), absi(direction.x))
	for side: int in [-1, 1]:
		for depth: int in MAX_DOOR_DEPTH:
			var open: int = 0
			for i: int in DOOR_WIDTH:
				# The tile on the far side of the border line starts at the line itself.
				var step: int = depth if side > 0 else -depth - 1
				if direction.x + direction.y < 0:
					step = -depth - 1 if side > 0 else depth
				var cell: Vector2i = middle + across * (i - DOOR_WIDTH / 2) + Vector2i(absi(direction.x), absi(direction.y)) * step
				if _walls.get_cell_source_id(cell) == -1:
					open += 1
				_walls.erase_cell(cell)
				_floor.set_cell(cell, 0, FLOOR_ATLAS)
			if open == DOOR_WIDTH:
				break


## What lies between and around the rooms becomes solid wall (no grey void on screen).
func _fill_empty_cells() -> void:
	var bounds: Rect2 = get_layout_rect()
	var used: Array[Rect2i] = []
	for room: Dictionary in rooms:
		var rect: Rect2 = room["rect"]
		used.append(Rect2i(Vector2i(rect.position / TILE_SIZE), Vector2i(rect.size / TILE_SIZE)))
	var first: Vector2i = Vector2i(bounds.position / TILE_SIZE)
	var last: Vector2i = Vector2i(bounds.end / TILE_SIZE)
	for y: int in range(first.y, last.y):
		var x: int = first.x
		while x < last.x:
			var cell: Vector2i = Vector2i(x, y)
			var inside: bool = false
			for rect: Rect2i in used:
				if rect.has_point(cell):
					x = rect.end.x
					inside = true
					break
			if not inside:
				_walls.set_cell(cell, 0, WALL_ATLAS)
				x += 1


## S3: for every active quest whose item the player does not have and that belongs to this area,
## drops the item in a random room (never the start room or the boss room) on a free floor spot.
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
		if quest.item == null or GameState.has_quest_item(quest) or quest.area_level_id != area_level_id:
			continue
		var index: int = candidates[rng.randi_range(0, candidates.size() - 1)]
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = quest.item
		pickup.count = 1
		pickup.position = free_spot(rooms[index]["rect"] as Rect2)
		pickup.set_meta(&"room_index", index)
		pickup.set_meta(&"quest_id", quest.id)
		_entities.add_child(pickup)


## Centre of the floor cell nearest the centre of `rect` whose 3x3 block has no wall and which, moved
## by `shift`, lies in no pit or pond. The caller adds `shift` itself.
func free_spot(rect: Rect2, shift: Vector2 = Vector2.ZERO) -> Vector2:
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
			if free and distance < best_distance and not _over_pit((Vector2(cell) + Vector2(0.5, 0.5)) * TILE_SIZE + shift):
				best = cell
				best_distance = distance
	return (Vector2(best) + Vector2(0.5, 0.5)) * TILE_SIZE


## True in a pit or pond, or so near its edge that a body would hang over it.
func _over_pit(at: Vector2) -> bool:
	for child: Node in _entities.get_children():
		var pit: RoomPit = child as RoomPit
		if pit != null and Rect2(pit.position - pit.size * 0.5, pit.size).grow(PIT_MARGIN).has_point(at):
			return true
	return false


## The quest item pickups lying in this level (tests, debug).
func get_quest_pickups() -> Array[Pickup]:
	var found: Array[Pickup] = []
	for child: Node in _entities.get_children():
		if child is Pickup and child.has_meta(&"quest_id") and not child.is_queued_for_deletion():
			found.append(child as Pickup)
	return found


func get_veins() -> Array[OreVein]:
	var veins: Array[OreVein] = []
	for child: Node in _entities.get_children():
		var vein: OreVein = child as OreVein
		if vein != null and not vein.is_queued_for_deletion():
			veins.append(vein)
	return veins


static func shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = values[i]
		values[i] = values[j]
		values[j] = swap


## Runs of wall tiles as outlines; the same until the number of walls changes.
func _wall_outlines() -> Array[PackedVector2Array]:
	var walls: Array[Vector2i] = _walls.get_used_cells()
	if walls.size() == _wall_count:
		return _wall_runs
	_wall_count = walls.size()
	_wall_runs.clear()
	walls.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var run_start: int = 0
	for i: int in walls.size() + 1:
		var ends: bool = i == walls.size() or walls[i].y != walls[run_start].y or walls[i].x != walls[i - 1].x + 1
		if i > run_start and ends:
			var from: Vector2 = Vector2(walls[run_start] * TILE_SIZE)
			var to: Vector2 = Vector2((walls[i - 1] + Vector2i.ONE) * TILE_SIZE)
			_wall_runs.append(PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]))
			run_start = i
		elif i < walls.size() and ends:
			run_start = i
	return _wall_runs


## Navigation for enemies: every room is walkable, walls (merged per row) and resource spots are obstacles.
func _bake_navigation() -> void:
	var source: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	for room: Dictionary in rooms:
		var rect: Rect2 = room["rect"]
		source.add_traversable_outline(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]))
	for outline: PackedVector2Array in _wall_outlines():
		source.add_obstruction_outline(outline)
	for vein: OreVein in get_veins():
		var at: Vector2 = vein.position + Vector2(0, -5)
		source.add_obstruction_outline(PackedVector2Array([at + Vector2(-12, -5), at + Vector2(12, -5), at + Vector2(12, 5), at + Vector2(-12, 5)]))
	for outline: PackedVector2Array in _nav_obstacles():
		source.add_obstruction_outline(outline)
	for outline: PackedVector2Array in _furniture_outlines():
		source.add_obstruction_outline(outline)
	var polygon: NavigationPolygon = NavigationPolygon.new()
	polygon.agent_radius = nav_agent_radius
	_nav_bake += 1
	if _navigation.navigation_polygon == null:
		NavigationServer2D.bake_from_source_geometry_data(polygon, source)
		_navigation.navigation_polygon = polygon
		return
	# D2: a gate opening in play: the whole floor takes about 50 ms, so it bakes beside the game.
	NavigationServer2D.bake_from_source_geometry_data_async(polygon, source, _on_nav_baked.bind(polygon, _nav_bake))


## D7 (BUG-037): chests, lamps, tables... whatever stands on the floor as a body of its own. Walkers
## used to run into them and stay there.
func _furniture_outlines() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for node: Node in find_children("*", "StaticBody2D", true, false):
		var body: StaticBody2D = node as StaticBody2D
		if body.collision_layer & Enemy.WORLD_MASK == 0 or _comes_and_goes(body) or _comes_and_goes(body.get_parent()):
			continue
		for child: Node in body.get_children():
			var shape: CollisionShape2D = child as CollisionShape2D
			if shape == null or shape.disabled or shape.shape == null:
				continue
			var box: Rect2 = shape.shape.get_rect()
			var to_level: Transform2D = global_transform.affine_inverse() * shape.global_transform
			outlines.append(to_level * PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]))
	return outlines


## Doors, gates and what breaks: _nav_obstacles() knows the closed ones, the veins have their own.
func _comes_and_goes(node: Node) -> bool:
	return node is DoorShutter or node is FloorGate or node is BossGate or node is OreVein or node is SkillObstacle or node is DeadTree


func _on_nav_baked(polygon: NavigationPolygon, bake: int) -> void:
	if bake == _nav_bake and is_inside_tree():
		_navigation.navigation_polygon = polygon
