class_name AbandonedMine
extends RoomDungeon
## Abandoned Mine (C2, docs/redesign/MINE_LEVEL_DESIGN.md): three fixed, hand-made floors read from
## FloorData (rooms written by tools/gen_mine_floors.py). One floor is built per visit; stairs and
## lifts load another floor (next_floor). Doorways that are not open get a FloorGate or a skill
## obstacle; their opened state lives in GameState.world. Enemies and resources come back every
## day; within one day what was killed, mined or picked up stays gone (run memory), also across
## floor changes. Each day from day 2 may bring one small variant per floor (rubble, a bat nest, an
## extra vein) that never blocks the way to the stairs, the boss or a mini-boss.

const FLOORS: Array[FloorData] = [
	preload("res://data/floors/mine_floor_1.tres"),
	preload("res://data/floors/mine_floor_2.tres"),
	preload("res://data/floors/mine_floor_3.tres"),
]
const SPAWN_ENTRANCE: StringName = &"entrance"
const SPAWN_LIFT: StringName = &"lift"
const SPAWN_FROM_BELOW: StringName = &"from_below"
const OBSTACLE_DIR: String = "res://scenes/dungeon/obstacles/%s.tscn"
const HOOK_RING_SCENE: PackedScene = preload("res://scenes/dungeon/obstacles/hook_ring.tscn")
const BAT_FLOCK_SCENE: PackedScene = preload("res://scenes/enemies/ash_bat_flock.tscn")
const VEIN_SCENE: PackedScene = preload("res://scenes/dungeon/ore_vein.tscn")
## Doorway size along / across the shared wall (px): 4 tiles wide, the two border walls deep.
const DOORWAY: Vector2 = Vector2(32, 64)
## Hook rings sit this far into each room from the doorway (Móc Xích range is 112).
const HOOK_RING_DEPTH: float = 40.0
## Chance of one variant per floor and day (MINE_LEVEL_DESIGN.md §1.5) 🧪.
const VARIANT_CHANCE: float = 0.4
## Where Maren appears in the entrance room, in room pixels (the ladder of floor 1 is at (64, 32)).
const ENTRANCE_SPOT: Vector2 = Vector2(64, 72)
const LIFT_SPOT: Vector2 = Vector2(200, 76)

## Variant seed of the next mine (0 = from the day). Read and cleared when a mine is built.
static var next_seed: int = 0
## Variant seed of the last mine built.
static var last_seed: int = 0
## Debug (Ctrl+F3): the next mine is floor 3 with Maren before the boss door.
static var start_at_boss_gate: bool = false
## Run memory: game + day it belongs to ("serial:day"), and the spawn keys gone today.
static var _memory_day: String = ""
static var _gone: Dictionary[String, bool] = {}

var floor_number: int = 1
var floor_data: FloorData = null
## Today's variant ("" = none) and the link it shut, if any.
var variant: String = ""
var variant_link: FloorLink = null
## Gate (FloorGate) or obstacle (SkillObstacle) node in each non-open doorway.
var doorway_nodes: Dictionary[FloorLink, Node2D] = {}
var _tracked: Dictionary[String, Node] = {}


func _init() -> void:
	area_level_id = SceneRouter.DUNGEON
	tree_exiting.connect(_remember_gone)


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	if start_at_boss_gate:
		start_at_boss_gate = false
		move_player_to_boss_gate()


func _take_seed() -> int:
	floor_number = clampi(MineTravel.next_floor if MineTravel.next_floor > 0 else 1, 1, FLOORS.size())
	if start_at_boss_gate:
		floor_number = FLOORS.size()
	MineTravel.next_floor = 0
	floor_data = FLOORS[floor_number - 1]
	var seed_value: int = next_seed
	next_seed = 0
	if seed_value == 0:
		seed_value = day_seed(GameState.day, floor_number)
	return seed_value


## Same day and floor, same variant (reloading never changes it).
static func day_seed(day: int, floor_index: int) -> int:
	return absi(hash("mine:%d:%d" % [day, floor_index])) % 2147483646 + 1


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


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
	_choose_variant(seed_value)
	# Before the doorways are filled: a gate reads its flag once, when it enters the tree.
	if start_at_boss_gate:
		var gate: FloorLink = _boss_link()
		if gate != null:
			GameState.world.set_flag(gate.open_flag())
	for link: FloorLink in floor_data.links:
		if link.kind != FloorLink.Kind.OPEN:
			_fill_doorway(link)
	if variant_link != null:
		_fill_doorway(variant_link, true)
	if floor_number != 1:
		var ladder: Node = find_child("ExitLadder", true, false)
		if ladder != null:
			ladder.free()
		for child: Node in _entities.get_children():
			if child is LiftStation:
				child.name = "ExitPath"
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
	for slot: SkillData.Slot in GameState.skills.equipped:
		skills.append(GameState.skills.equipped[slot])
	var blocked: Array[FloorLink] = []
	if variant_link != null:
		blocked.append(variant_link)
	return FloorGraph.reachable(floor_data, GameState.world.has, skills, blocked, false)


func is_secret_room(index: int) -> bool:
	return floor_data.rooms[index].is_secret


## Quest items lie in a fixed room (MINE_LEVEL_DESIGN.md §1.4: the mail bag in 1-08).
func _place_quest_items(_seed_value: int) -> void:
	if floor_number != 1:
		return
	var index: int = room_index_of(&"1-08")
	for quest: QuestData in GameState.get_quests(QuestData.State.ACTIVE):
		if quest.item == null or GameState.has_quest_item(quest) or quest.area_level_id != area_level_id:
			continue
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = quest.item
		pickup.count = 1
		pickup.position = free_spot(rooms[index]["rect"] as Rect2)
		pickup.set_meta(&"room_index", index)
		pickup.set_meta(&"quest_id", quest.id)
		_entities.add_child(pickup)


func _boss_link() -> FloorLink:
	var boss_id: StringName = floor_data.boss_room()
	for link: FloorLink in floor_data.links:
		if boss_id != &"" and link.joins(boss_id):
			return link
	return null


# --- doorways ------------------------------------------------------------------------------------

## Centre of the doorway of `link` (level px) and the direction from room a to room b.
func doorway_of(link: FloorLink) -> Array:
	var a: int = room_index_of(link.a)
	var b: int = room_index_of(link.b)
	var direction: Vector2i = layout.cells[b] - layout.cells[a]
	var rect: Rect2 = rooms[a]["rect"]
	var centre: Vector2 = rect.get_center() + Vector2(direction) * rect.size * 0.5
	return [centre, direction]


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
			push_error("AbandonedMine: no obstacle scene '%s'." % link.obstacle)
			return
		var obstacle: SkillObstacle = scene.instantiate() as SkillObstacle
		obstacle.name = "Obstacle_%s_%s" % [link.a, link.b]
		obstacle.size = DOORWAY if direction.x != 0 else Vector2(DOORWAY.y, DOORWAY.x)
		obstacle.position = centre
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
	_set_spawn(SPAWN_LIFT, entrance.position + LIFT_SPOT)
	var below: Vector2 = entrance.position + ENTRANCE_SPOT
	for child: Node in _entities.get_children():
		if child is MineStairs and (child as MineStairs).going_down:
			below = (child as Node2D).position + Vector2(-28, 0)
	_set_spawn(SPAWN_FROM_BELOW, below)


func _set_spawn(id: StringName, at: Vector2) -> void:
	var marker: Marker2D = _spawns.get_node_or_null(NodePath(id)) as Marker2D
	if marker == null:
		marker = Marker2D.new()
		marker.name = id
		_spawns.add_child(marker)
	marker.position = at


# --- daily variants -------------------------------------------------------------------------------

func _choose_variant(seed_value: int) -> void:
	variant = ""
	variant_link = null
	if GameState.day <= 1 and seed_value == day_seed(GameState.day, floor_number) or floor_data.variants.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	if rng.randf() >= VARIANT_CHANCE:
		return
	var choice: String = floor_data.variants[rng.randi_range(0, floor_data.variants.size() - 1)]
	var parts: PackedStringArray = choice.split(" ")
	match parts[0]:
		"collapse":
			var ends: PackedStringArray = parts[1].split(">")
			var link: FloorLink = floor_data.link_between(StringName(ends[0]), StringName(ends[1]))
			if link == null or not is_safe_to_block(floor_data, link):
				return
			variant_link = link
		"bats":
			var index: int = room_index_of(StringName(parts[1]))
			var flock: Node2D = BAT_FLOCK_SCENE.instantiate() as Node2D
			flock.position = free_spot(rooms[index]["rect"] as Rect2) + Vector2(0, -32)
			flock.set_meta(&"room_index", index)
			_entities.add_child(flock)
		"vein":
			var vein_room: int = room_index_of(StringName(parts[1]))
			var vein: OreVein = VEIN_SCENE.instantiate() as OreVein
			vein.position = free_spot(rooms[vein_room]["rect"] as Rect2) + Vector2(24, 0)
			vein.room = StringName("%d_variant" % vein_room)
			vein.set_meta(&"room_index", vein_room)
			vein.set_meta(&"spawn_key", "%d:%s:VariantVein" % [floor_number, parts[1]])
			_entities.add_child(vein)
	variant = choice


## Safety rule (§1.5): with `link` shut, the stairs, the boss room and every mini-boss room stay
## reachable without any skill (keys earned on the way count).
static func is_safe_to_block(data: FloorData, link: FloorLink) -> bool:
	if link.main:
		return false
	var none: Array[StringName] = []
	var blocked: Array[FloorLink] = [link]
	var seen: Array[StringName] = FloorGraph.reachable(data, held_from_above(data), none, blocked, true)
	for id: StringName in essential_rooms(data):
		if not seen.has(id):
			return false
	return true


## Keys earned on an upper floor count as held on this one (Maren needs them to get here anyway).
static func held_from_above(data: FloorData) -> Callable:
	return func(flag: StringName) -> bool: return flag.begins_with("key_") and not data.key_sources.has(flag)


## Rooms a variant must never cut off: stairs down, boss, and rooms whose key opens the way on.
static func essential_rooms(data: FloorData) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in [data.stairs_down, data.boss_room()]:
		if id != &"":
			result.append(id)
	for flag: StringName in data.key_sources:
		if not result.has(data.key_sources[flag]):
			result.append(data.key_sources[flag])
	return result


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


## Every room scene of every floor (tests, economy sim).
static func all_room_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: FloorData in FLOORS:
		for room: RoomData in data.rooms:
			scenes.append(room.scene)
	return scenes


## Spawn keys gone today (tests, debug).
static func gone_keys() -> Array[String]:
	var result: Array[String] = []
	result.assign(_gone.keys())
	return result
