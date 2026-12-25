class_name FixedDungeon
extends RoomDungeon
## A dungeon area made of fixed, hand-made floors (C2 for the Mine, C5 for the Ash Forest; see
## docs/redesign/MINE_LEVEL_DESIGN.md). Each floor is a FloorData (rooms on a grid, doorways); one
## floor is built per visit and stairs / stations load another. Doorways that are not open get a
## FloorGate or a skill obstacle; their opened state lives in GameState.world. Enemies and
## resources come back every day; within one day what was killed, mined or picked up stays gone
## (run memory), also across floor changes and areas. Each day from day 2 may bring one small
## variant per floor that never blocks the way to the stairs, the boss or a mini-boss.
## Sub-classes give the floors, the travel / seed / debug statics and the area's own variants.

const SPAWN_ENTRANCE: StringName = &"entrance"
const SPAWN_LIFT: StringName = &"lift"
const SPAWN_FROM_BELOW: StringName = &"from_below"
const OBSTACLE_DIR: String = "res://scenes/dungeon/obstacles/%s.tscn"
const HOOK_RING_SCENE: PackedScene = preload("res://scenes/dungeon/obstacles/hook_ring.tscn")
## Doorway size along / across the shared wall (px): 4 tiles wide, the two border walls deep.
const DOORWAY: Vector2 = Vector2(32, 64)
## C6.5: depth (px) of the obstacles that need an awakened skill (one Ash Step is 56, one Coal Bridge 64).
const WIDE_DEPTH: Dictionary[StringName, float] = {&"wide_chasm": 88.0, &"wide_pit": 80.0}
## Hook rings sit this far into each room from the doorway (Móc Xích range is 112).
const HOOK_RING_DEPTH: float = 40.0
## Chance of one variant per floor and day (MINE_LEVEL_DESIGN.md §1.5) 🧪.
const VARIANT_CHANCE: float = 0.4
## Where Maren appears in the entrance room, in room pixels (the ladder of floor 1 is at (64, 32)).
const ENTRANCE_SPOT: Vector2 = Vector2(64, 72)
## Maren stands this far from a station she starts beside.
const STATION_STEP: Vector2 = Vector2(0, 26)
const LIFT_SPOT: Vector2 = Vector2(200, 76)

## Run memory: game + day it belongs to ("serial:day"), and the spawn keys gone today (all areas:
## room ids differ between areas, so the keys never clash).
static var _memory_day: String = ""
static var _gone: Dictionary[String, bool] = {}

var floor_number: int = 1
var floor_data: FloorData = null
## Today's variant ("" = none) and the link it shut, if any.
var variant: String = ""
var variant_link: FloorLink = null
## Gate (FloorGate) or obstacle (SkillObstacle) node in each non-open doorway.
var doorway_nodes: Dictionary[FloorLink, Node2D] = {}
## Debug: this visit starts on the last floor before the boss door.
var _to_boss_gate: bool = false
## D1 (floors made of one-screen rooms): camera on the room, doors that shut during a fight.
var room_view: RoomCamera = null
var room_lock: RoomLock = null
## The "lift" spawn was asked for beside another station than the entrance's.
var _asked_station: bool = false
var _tracked: Dictionary[String, Node] = {}


func _init() -> void:
	if not tree_exiting.is_connected(_remember_gone):
		tree_exiting.connect(_remember_gone)


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	if _to_boss_gate:
		_to_boss_gate = false
		_clear_boss_gate_request()
		move_player_to_boss_gate()


# --- what a sub-class gives ------------------------------------------------------------------------

## The area's floors, top first.
func _floors() -> Array[FloorData]:
	return []


## Floor asked for by stairs / stations / debug (0 = floor 1); reading it clears it.
func _pop_travel_floor() -> int:
	return 0


## Variant seed asked for by tests / debug (0 = from the day); reading it clears it.
func _pop_seed() -> int:
	return 0


func _boss_gate_requested() -> bool:
	return false


func _clear_boss_gate_request() -> void:
	pass


## Variant seed of a day and floor (same day and floor, same variant).
func day_seed_for(_day: int, _floor_index: int) -> int:
	return 1


## Places a variant other than "collapse" ("bats 1-03"...); false = unknown kind.
func _spawn_variant(_kind: String, _index: int) -> bool:
	return false


## Leaves one way home: on deeper floors the floor-1 exit goes and the station takes its name.
func _arrange_exit() -> void:
	pass


# --- building --------------------------------------------------------------------------------------

func _take_seed() -> int:
	var floors: Array[FloorData] = _floors()
	_to_boss_gate = _boss_gate_requested()
	var wanted: int = _pop_travel_floor()
	floor_number = clampi(wanted if wanted > 0 else 1, 1, floors.size())
	if _to_boss_gate:
		floor_number = floors.size()
	floor_data = floors[floor_number - 1]
	var seed_value: int = _pop_seed()
	if seed_value == 0:
		seed_value = day_seed_for(GameState.day, floor_number)
	return seed_value


func _make_layout(_seed_value: int) -> MineLayout:
	return MineLayout.from_floor(floor_data)


func _room_scene(index: int) -> PackedScene:
	return floor_data.rooms[index].scene


func _move_entities(room: MineRoom, index: int, offset: Vector2) -> Array[OreVein]:
	for child: Node in room.get_entities().get_children():
		child.set_meta(&"spawn_key", "%d:%s:%s" % [floor_number, room.room_id, child.name])
	return super._move_entities(room, index, offset)


func _after_build(seed_value: int) -> void:
	var today: String = "%d:%d" % [GameState.session_serial, GameState.day]
	if today != _memory_day:
		_memory_day = today
		_gone.clear()
	_forget_gone()
	_place_spawns()
	_place_workers()
	_choose_variant(seed_value)
	# Before the doorways are filled: a gate reads its flag once, when it enters the tree.
	if _to_boss_gate:
		var gate: FloorLink = _boss_link()
		if gate != null:
			GameState.world.set_flag(gate.open_flag())
	for link: FloorLink in floor_data.links:
		if link.kind != FloorLink.Kind.OPEN:
			_fill_doorway(link)
	if variant_link != null:
		_fill_doorway(variant_link, true)
	_arrange_exit()
	_track_entities()


## Room index (in rooms / floor_data.rooms) of a room id, -1 if not on this floor.
func room_index_of(id: StringName) -> int:
	return floor_data.room_index(id)


func get_room_id(index: int) -> StringName:
	return floor_data.rooms[index].id if index >= 0 and index < floor_data.rooms.size() else &""


func is_room_reachable(index: int) -> bool:
	return reachable_rooms().has(get_room_id(index))


## Room ids Maren can walk into now (world flags, skills in her slots, today's rubble).
func reachable_rooms() -> Array[StringName]:
	var skills: Array[StringName] = []
	for skill: SkillData in GameState.skills.equipped_skills():
		skills.append(skill.id)
	var blocked: Array[FloorLink] = []
	if variant_link != null:
		blocked.append(variant_link)
	return FloorGraph.reachable(floor_data, GameState.world.has, skills, blocked, false)


func is_secret_room(index: int) -> bool:
	return floor_data.rooms[index].is_secret


func _boss_link() -> FloorLink:
	var boss_id: StringName = floor_data.boss_room()
	for link: FloorLink in floor_data.links:
		if boss_id != &"" and link.joins(boss_id):
			return link
	return null


## D1: floors whose rooms are one screen each get the room camera, shutting doors and the small map.
func _add_room_view() -> void:
	room_view = RoomCamera.new()
	room_view.setup(self)
	add_child(room_view)
	room_lock = RoomLock.new()
	room_lock.setup(self)
	add_child(room_lock)


## Pictures of what shuts its doorways: [front, side], empty = the usual ones.
func shutter_art() -> PackedStringArray:
	return []


func has_room_view() -> bool:
	return room_view != null


## Secret room marked on the small map before it was found (-1 = none).
func revealed_room() -> int:
	return -1


## Nothing stands in the doorway of `link` now.
func is_link_open(link: FloorLink) -> bool:
	if not doorway_nodes.has(link):
		return true
	var node: Node2D = doorway_nodes[link] if is_instance_valid(doorway_nodes[link]) else null
	if node is FloorGate:
		return (node as FloorGate).is_open()
	if node is SkillObstacle:
		return not (node as SkillObstacle).is_blocking()
	return true


## Doorways of room `index` one can walk through now: [centre (level px), direction out of the room].
func open_doorways(index: int) -> Array[Array]:
	var spots: Array[Array] = []
	var id: StringName = get_room_id(index)
	for link: FloorLink in floor_data.links:
		if link.joins(id) and is_link_open(link):
			var other: StringName = link.b if link.a == id else link.a
			spots.append(door_between(index, room_index_of(other)))
	return spots


# --- doorways ------------------------------------------------------------------------------------

## Centre of the doorway of `link` (level px) and the direction from room a to room b.
func doorway_of(link: FloorLink) -> Array:
	return door_between(room_index_of(link.a), room_index_of(link.b))


func _fill_doorway(link: FloorLink, rubble: bool = false) -> void:
	var spot: Array = doorway_of(link)
	var centre: Vector2 = spot[0]
	var direction: Vector2i = spot[1]
	var node: Node2D = null
	if rubble or link.kind != FloorLink.Kind.SKILL:
		var gate: FloorGate = FloorGate.new()
		gate.name = "Gate_%s_%s" % [link.a, link.b]
		gate.kind = FloorGate.Kind.RUBBLE if rubble else ([FloorGate.Kind.ONE_WAY, FloorGate.Kind.KEY_GATE, FloorGate.Kind.FLAG_GATE][link.kind - 1] as FloorGate.Kind)
		gate.key = link.key
		gate.flag_id = &"" if rubble else link.open_flag()
		gate.position = centre
		gate.rotation = Vector2(direction).angle()
		gate.opened.connect(_bake_navigation)
		node = gate
	else:
		if GameState.world.has(link.open_flag()):
			return
		var scene: PackedScene = load(OBSTACLE_DIR % link.obstacle) as PackedScene
		if scene == null:
			push_error("FixedDungeon: no obstacle scene '%s'." % link.obstacle)
			return
		var obstacle: SkillObstacle = scene.instantiate() as SkillObstacle
		obstacle.name = "Obstacle_%s_%s" % [link.a, link.b]
		obstacle.size = DOORWAY if direction.x != 0 else Vector2(DOORWAY.y, DOORWAY.x)
		obstacle.position = centre
		if WIDE_DEPTH.has(link.obstacle):
			# Reaches into the far room, too deep for the plain skill.
			var depth: float = WIDE_DEPTH[link.obstacle]
			obstacle.size = Vector2(depth, DOORWAY.y) if direction.x != 0 else Vector2(DOORWAY.y, depth)
			obstacle.position += Vector2(direction) * (depth - DOORWAY.x) * 0.5
		var flag: StringName = link.open_flag()
		obstacle.cleared.connect(func() -> void:
			GameState.world.set_flag(flag)
			_bake_navigation())
		node = obstacle
		if link.obstacle == &"hook_chasm":
			for side: int in [-1, 1]:
				var ring: Node2D = HOOK_RING_SCENE.instantiate() as Node2D
				ring.position = centre + Vector2(direction) * (DOORWAY.x * 0.5 + HOOK_RING_DEPTH) * side
				_entities.add_child(ring)
	_entities.add_child(node)
	doorway_nodes[link] = node


func _nav_obstacles() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for link: FloorLink in doorway_nodes:
		var node: Node2D = doorway_nodes[link]
		if not is_instance_valid(node):
			continue
		var half: Vector2 = Vector2.ZERO
		if node is FloorGate and not (node as FloorGate).is_open():
			half = (DOORWAY if absf(cos(node.rotation)) > 0.5 else Vector2(DOORWAY.y, DOORWAY.x)) * 0.5
		elif node is SkillObstacle and (node as SkillObstacle).is_blocking():
			half = (node as SkillObstacle).size * 0.5
		if half == Vector2.ZERO:
			continue
		var at: Vector2 = node.position
		outlines.append(PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]))
	return outlines


# --- spawns --------------------------------------------------------------------------------------

func _place_spawns() -> void:
	var entrance: Rect2 = rooms[room_index_of(floor_data.entrance)]["rect"]
	_set_spawn(SPAWN_ENTRANCE, entrance.position + ENTRANCE_SPOT)
	_set_spawn(DEFAULT_SPAWN, entrance.position + ENTRANCE_SPOT)
	_set_spawn(SPAWN_LIFT, _station_spot(entrance.position + LIFT_SPOT))
	var below: Vector2 = entrance.position + ENTRANCE_SPOT
	for child: Node in _entities.get_children():
		if child is MineStairs and (child as MineStairs).going_down:
			below = (child as Node2D).position + Vector2(-28, 0)
			(child as MineStairs).hearth_needed = floor_data.stairs_hearth
	_set_spawn(SPAWN_FROM_BELOW, below)


## C6: beside the station of the room asked for (MineTravel.next_room), else `fallback`.
func _station_spot(fallback: Vector2) -> Vector2:
	var index: int = room_index_of(MineTravel.next_room) if MineTravel.next_room != &"" else -1
	_asked_station = index >= 0
	MineTravel.next_room = &""
	if index < 0:
		return fallback
	for child: Node in _entities.get_children():
		if (child is ProcessionLamp or child is CampfireStation) and int(child.get_meta(&"room_index", -1)) == index:
			return (child as Node2D).position + STATION_STEP
	return fallback


## D1, one-screen rooms: at `door` (px of the entrance room), beside the stairs up, or beside the station.
func _place_screen_spawns(door: Vector2) -> void:
	var home: int = room_index_of(floor_data.entrance)
	var entrance: Vector2 = (rooms[home]["rect"] as Rect2).position + door
	for child: Node in _entities.get_children():
		if int(child.get_meta(&"room_index", -1)) != home:
			continue
		if child is MineStairs and not (child as MineStairs).going_down:
			entrance = (child as Node2D).position + Vector2(28, 0)
		elif (child is LiftStation or child is CampfireStation or child is ProcessionLamp) and not _asked_station:
			_set_spawn(SPAWN_LIFT, (child as Node2D).position + STATION_STEP)
	_set_spawn(SPAWN_ENTRANCE, entrance)
	_set_spawn(DEFAULT_SPAWN, entrance)


## Pits and room traps stand in the way of enemy paths.
func _trap_outlines() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for child: Node in _entities.get_children():
		var outline: PackedVector2Array = (child as RoomPit).outline() if child is RoomPit \
				else ((child as RoomTrap).nav_outline() if child is RoomTrap else PackedVector2Array())
		if not outline.is_empty():
			outlines.append(outline)
	return outlines


func _set_spawn(id: StringName, at: Vector2) -> void:
	var marker: Marker2D = _spawns.get_node_or_null(NodePath(id)) as Marker2D
	if marker == null:
		marker = Marker2D.new()
		marker.name = id
		_spawns.add_child(marker)
	marker.position = at


## Named workers whose room is on this floor.
func _workers() -> Array[WorkerData]:
	return []


## D1: a named worker not relit yet stands in the place of the first Hollow of their room. Killed
## today = gone until tomorrow (run memory), relit = home for good.
func _place_workers() -> void:
	for worker: WorkerData in _workers():
		var index: int = room_index_of(worker.room_id)
		if index < 0 or worker.scene == null or WorkerDb.is_saved(worker.id):
			continue
		var key: String = "%d:%s:worker" % [floor_number, worker.room_id]
		var rect: Rect2 = rooms[index]["rect"]
		var at: Vector2 = rect.get_center()
		for child: Node in _entities.get_children():
			if child is Enemy and (child as Enemy).data.hollow and rect.has_point((child as Node2D).position) and not child is MiniBossSpawn:
				at = (child as Node2D).position
				_entities.remove_child(child)
				child.free()
				break
		if _gone.has(key):
			continue
		var body: Enemy = NamedWorker.make(worker)
		body.set_meta(&"spawn_key", key)
		body.set_meta(&"room_index", index)
		body.position = at
		_entities.add_child(body)


# --- daily variants -------------------------------------------------------------------------------


func _choose_variant(seed_value: int) -> void:
	variant = ""
	variant_link = null
	if GameState.day <= 1 and seed_value == day_seed_for(GameState.day, floor_number) or floor_data.variants.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	if rng.randf() >= VARIANT_CHANCE:
		return
	var choice: String = floor_data.variants[rng.randi_range(0, floor_data.variants.size() - 1)]
	var parts: PackedStringArray = choice.split(" ")
	if parts[0] == "collapse":
		var ends: PackedStringArray = parts[1].split(">")
		var link: FloorLink = floor_data.link_between(StringName(ends[0]), StringName(ends[1]))
		if link == null or not FloorGraph.is_safe_to_block(floor_data, link):
			return
		variant_link = link
	elif not _spawn_variant(parts[0], room_index_of(StringName(parts[1]))):
		push_error("%s: unknown variant '%s'." % [name, choice])
		return
	variant = choice


# --- run memory ----------------------------------------------------------------------------------

func _forget_gone() -> void:
	for child: Node in _entities.get_children():
		var key: String = str(child.get_meta(&"spawn_key", ""))
		if key != "" and _gone.has(key):
			_entities.remove_child(child)
			child.free()


func _track_entities() -> void:
	_tracked.clear()
	for child: Node in _entities.get_children():
		var key: String = str(child.get_meta(&"spawn_key", ""))
		if key != "" and (child is Enemy or child is OreVein or child is Pickup or child is MiniBossSpawn or child.is_in_group(&"enemy_groups")):
			_tracked[key] = child
		if child is MiniBossSpawn:
			(child as MiniBossSpawn).defeated.connect(func(_first: bool) -> void: _gone[key] = true)


## Called when the floor is left: what is no longer there stays gone for the rest of the day.
func _remember_gone() -> void:
	for key: String in _tracked:
		var node: Node = _tracked[key]
		if not is_instance_valid(node):
			_gone[key] = true
		elif node.is_queued_for_deletion():
			if not node is MiniBossSpawn:
				_gone[key] = true
		elif node is Enemy and (node as Enemy).is_dead():
			_gone[key] = true
		elif node is OreVein and (node as OreVein).is_broken():
			_gone[key] = true




## Spawn keys gone today (tests, debug).
static func memory_keys() -> Array[String]:
	var result: Array[String] = []
	result.assign(_gone.keys())
	return result
