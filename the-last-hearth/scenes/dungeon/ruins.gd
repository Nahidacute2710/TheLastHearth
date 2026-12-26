class_name VaelRuins
extends FixedDungeon
## Vael Ruins (D3, docs/redesign/RUINS_ROOMS.md): the old capital in five fixed floors of one-screen
## rooms read from FloorData (tools/ruins/rooms.py, tools/gen_ruins_floors.py), painted by
## tools/pixel_art/paint_ruins_rooms.py and built like the Mine and the Forest: the Procession Road,
## Ash Street, the Hall of the Hearthkeepers, the Store of Names, the Unfading Temple. Procession Lamps
## take the place of lifts. The Hollow Celebrant waits in V5-13; behind him the Root Coal Road ends at
## a warm wall. Full build only.

const FLOORS: Array[FloorData] = [
	preload("res://data/floors/ruins_floor_1.tres"),
	preload("res://data/floors/ruins_floor_2.tres"),
	preload("res://data/floors/ruins_floor_3.tres"),
	preload("res://data/floors/ruins_floor_4.tres"),
	preload("res://data/floors/ruins_floor_5.tres"),
]
const VARIANT_SCENES: Dictionary[String, String] = {
	"procession": "res://scenes/enemies/ruins/hollow_procession.tscn",
	"lantern": "res://scenes/enemies/ruins/drift_lantern.tscn",
	"statue": "res://scenes/enemies/ruins/watching_statue.tscn",
}
const ARRIVAL_FLAG: StringName = &"hint_ruins_arrival"
const TEXT_TIME: float = 4.0
## Before the city gate, the way in and home (the painting shows it), in pixels of the entrance room.
const ROAD_SPOT: Vector2 = Vector2(456, 150)
const SHUTTER_ART: String = "res://assets/environments/ruins/env_ruins_shutter_%d.png"
const SHUTTER_ART_SIDE: String = "res://assets/environments/ruins/env_ruins_shutter_side_%d.png"

## Variant seed of the next Ruins (0 = from the day). Read and cleared when a floor is built.
static var next_seed: int = 0
static var last_seed: int = 0
## Debug (Alt+3): the next Ruins are the last floor with Maren before the boss door.
static var start_at_boss_gate: bool = false

var room_art: MineRoomArt = null


func _init() -> void:
	super()
	area_level_id = SceneRouter.RUINS


func _ready() -> void:
	super._ready()
	_add_room_view()
	var before: Array[int] = [-1]
	room_view.room_changed.connect(func(index: int) -> void:
		room_art.show_lights(index, before[0])
		before[0] = index)
	if floor_number == 1 and not GameState.has_flag(ARRIVAL_FLAG):
		GameState.set_flag(ARRIVAL_FLAG)
		get_tree().create_timer(1.0, false).timeout.connect(_say_arrival)


func _say_arrival() -> void:
	if is_inside_tree() and is_instance_valid(_player):
		MarenHint.say(&"MAREN_RUINS_ARRIVAL", TEXT_TIME)


func _ambient_place() -> AmbientFx.Place:
	return AmbientFx.Place.RUINS


func _add_ambient() -> void:
	super._add_ambient()
	room_art = MineRoomArt.new()
	room_art.setup(self, floor_number, "ruins")
	add_child(room_art)


## D4: he does not come back while the road behind him is still unseen: whoever went home to rest after
## the fight walks straight to the warm wall. Afterwards he is a rematch like the other bosses.
func _after_build(seed_value: int) -> void:
	if GameState.world.has(GameState.CELEBRANT_FLAG) and not GameState.world.has(CellarCrack.SEEN_WALL):
		for child: Node in _entities.get_children():
			if child is HollowCelebrant:
				_entities.remove_child(child)
				child.free()
	if not is_instance_valid(boss):
		boss = null
	super._after_build(seed_value)


func _place_spawns() -> void:
	super._place_spawns()
	_place_screen_spawns(ROAD_SPOT)


func _workers() -> Array[WorkerData]:
	return WorkerDb.all()


func shutter_art() -> PackedStringArray:
	return [SHUTTER_ART % floor_number, SHUTTER_ART_SIDE % floor_number]


## C6.6 (bot): what stands in the middle of rooms and streets is walked round. Gates and obstacles
## come from the base, pits and traps from the rooms.
func _nav_obstacles() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = super() + _trap_outlines()
	for shape: Node in _entities.find_children("*", "CollisionShape2D", true, false):
		var body: StaticBody2D = shape.get_parent() as StaticBody2D
		if body == null or body is DoorShutter or body is FloorGate or body is SkillObstacle or body is RoomPit or not body.collision_layer & 1:
			continue
		var rect: RectangleShape2D = (shape as CollisionShape2D).shape as RectangleShape2D
		if rect == null or (shape as CollisionShape2D).disabled:
			continue
		# Feet circles sit 5 px above the origin that follows the path.
		var at: Vector2 = _entities.to_local((shape as CollisionShape2D).global_position) + Vector2(0, 4)
		var half: Vector2 = rect.size * 0.5
		outlines.append(PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]))
	return outlines


func _floors() -> Array[FloorData]:
	return FLOORS


func _pop_travel_floor() -> int:
	var wanted: int = MineTravel.next_ruins_floor
	MineTravel.next_ruins_floor = 0
	return wanted


func _pop_seed() -> int:
	var seed_value: int = next_seed
	next_seed = 0
	return seed_value


func _boss_gate_requested() -> bool:
	return start_at_boss_gate


func _clear_boss_gate_request() -> void:
	start_at_boss_gate = false


func day_seed_for(day: int, floor_index: int) -> int:
	return day_seed(day, floor_index)


static func day_seed(day: int, floor_index: int) -> int:
	return absi(hash("ruins:%d:%d" % [day, floor_index])) % 2147483646 + 1


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


## Below floor 1 the road home is gone: the entrance lamp takes its name (goals, bots).
func _arrange_exit() -> void:
	if floor_number == 1:
		return
	var path: Node = find_child("ExitPath", true, false)
	if path != null:
		path.free()
	for child: Node in _entities.get_children():
		if child is ProcessionLamp and (child as ProcessionLamp).room_id == floor_data.entrance:
			child.name = "ExitPath"


func _spawn_variant(kind: String, index: int) -> bool:
	if not VARIANT_SCENES.has(kind) or index < 0:
		return false
	var node: Node2D = (load(VARIANT_SCENES[kind]) as PackedScene).instantiate() as Node2D
	node.position = free_spot(rooms[index]["rect"] as Rect2, Vector2(24, 0)) + Vector2(24, 0)
	node.set_meta(&"room_index", index)
	_entities.add_child(node)
	return true


## Every room scene of every floor (tests).
static func all_room_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: FloorData in FLOORS:
		for room: RoomData in data.rooms:
			scenes.append(room.scene)
	return scenes
