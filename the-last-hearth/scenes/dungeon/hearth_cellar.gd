class_name HearthCellar
extends FixedDungeon
## The Cellar (D4, docs/redesign/CELLAR_ROOMS.md): two fixed floors under the inn, read from FloorData
## (tools/cellar/rooms.py, tools/gen_cellar_floors.py), painted by tools/pixel_art/paint_cellar_rooms.py.
## Floor 1 is home, floor 2 the Root Coal Road. The light goes down room by room and comes back at the
## table laid for two; behind it the Breath waits (H2-08). Falling to it costs nothing: Maren wakes at
## the table. Full build only.

const FLOORS: Array[FloorData] = [
	preload("res://data/floors/cellar_floor_1.tres"),
	preload("res://data/floors/cellar_floor_2.tres"),
]
const ARRIVAL_FLAG: StringName = &"hint_cellar_arrival"
const LAST_ROOM: StringName = &"H2-08"
const SPAWN_TABLE: StringName = &"table"
const TEXT_TIME: float = 4.5
## Foot of the stairs, in pixels of H1-01.
const ROAD_SPOT: Vector2 = Vector2(320, 160)
const TABLE_STEP: Vector2 = Vector2(0, 30)
## Her chair, in pixels of H2-08 (the painting shows it).
const SEAT_SPOT: Vector2 = Vector2(320, 66)
const STONES_AT: Vector2 = Vector2(62, 30)
const SHUTTER_ART: String = "res://assets/environments/cellar/env_cellar_shutter_%d.png"
const SHUTTER_ART_SIDE: String = "res://assets/environments/cellar/env_cellar_shutter_side_%d.png"
## Ambient of each room: like the hall upstairs at first, then less and less 🧪 (test_cellar_light).
const AMBIENT: Dictionary[StringName, Color] = {
	&"H1-01": Color(0.84, 0.74, 0.64), &"H1-02": Color(0.78, 0.69, 0.62), &"H1-03": Color(0.76, 0.68, 0.61), &"H1-04": Color(0.8, 0.7, 0.6),
	&"H1-05": Color(0.74, 0.66, 0.62), &"H1-06": Color(0.72, 0.65, 0.62), &"H1-07": Color(0.68, 0.62, 0.62), &"H1-08": Color(0.64, 0.59, 0.61),
	&"H2-01": Color(0.68, 0.65, 0.67), &"H2-02": Color(0.66, 0.65, 0.7), &"H2-03": Color(0.65, 0.65, 0.7), &"H2-04": Color(0.64, 0.65, 0.73),
	&"H2-05": Color(0.65, 0.63, 0.68), &"H2-06": Color(0.62, 0.62, 0.71), &"H2-07": Color(0.88, 0.77, 0.67), &"H2-08": Color(0.66, 0.65, 0.72),
}
## After the end: the fire is shared, the rooms are only cellar rooms.
const AFTER_LIGHT: Color = Color(0.9, 0.8, 0.68)

static var next_seed: int = 0
static var last_seed: int = 0
## Debug (Alt+B): the next Cellar is floor 2 with Maren before the last door.
static var start_at_boss_gate: bool = false

var room_art: MineRoomArt = null
var keeper: YsoldeSeat = null


func _init() -> void:
	super()
	area_level_id = SceneRouter.CELLAR


func _ready() -> void:
	super._ready()
	_add_room_view()
	var before: Array[int] = [-1]
	room_view.room_changed.connect(func(index: int) -> void:
		room_art.show_lights(index, before[0])
		_show_ambient(index)
		before[0] = index)
	if floor_number == 1 and not GameState.has_flag(ARRIVAL_FLAG):
		GameState.set_flag(ARRIVAL_FLAG)
		get_tree().create_timer(1.0, false).timeout.connect(_say_arrival)
	_seat_keeper()


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	_show_ambient(room_index_at(_player.global_position))
	if spawn_id == SPAWN_TABLE and RoadAdvice.waiting_room() == LAST_ROOM:
		get_tree().create_timer(0.7, false).timeout.connect(_voice_down_the_stairs)


func _say_arrival() -> void:
	if is_inside_tree() and is_instance_valid(_player):
		MarenHint.say(&"MAREN_CELLAR_ARRIVAL", TEXT_TIME)


static func ambient_of(id: StringName) -> Color:
	var color: Color = AMBIENT.get(id, Color(0.7, 0.65, 0.62))
	return color.lerp(AFTER_LIGHT, 0.6) if Ending.is_done() else color


func _show_ambient(index: int) -> void:
	if index >= 0 and SceneLight.current != null and is_instance_valid(SceneLight.current):
		SceneLight.current.go_to_ambient(ambient_of(get_room_id(index)))


func _ambient_place() -> AmbientFx.Place:
	return AmbientFx.Place.CELLAR


func _add_ambient() -> void:
	super._add_ambient()
	room_art = MineRoomArt.new()
	room_art.setup(self, floor_number, "cellar")
	add_child(room_art)


# --- the last room ------------------------------------------------------------------------------------

## Ysolde on her chair, and the Breath told where she sits. Once it is over neither is here.
func _seat_keeper() -> void:
	var index: int = room_index_of(LAST_ROOM)
	if index < 0 or Ending.step() > 0:
		return
	keeper = YsoldeSeat.new()
	keeper.position = (rooms[index]["rect"] as Rect2).position + SEAT_SPOT
	_entities.add_child(keeper)
	var breath: TheBreath = boss as TheBreath
	if breath != null:
		for side: int in [-1, 1]:  # the stones of her fire: warm for Maren too
			var stones: WarmSpot = WarmSpot.new()
			stones.look = &"coals"
			stones.position = keeper.position + Vector2(side * STONES_AT.x, STONES_AT.y)
			_entities.add_child(stones)
		breath.seat = keeper.global_position
		breath.shared_out.connect(_on_shared_out)


func _on_shared_out() -> void:
	if _player.is_dead():
		return
	Ending.begin()
	EventBus.ending_requested.emit()


## Falling to the Breath is no way home and costs nothing (GameState asks).
func forgives_fall() -> bool:
	return get_room_id(room_index_at(_player.global_position)) == LAST_ROOM


func _on_player_died() -> void:
	if not forgives_fall():
		await super._on_player_died()
		return
	await get_tree().create_timer(_player.data.death_delay, false).timeout
	GameState.world.set_flag(SupperTable.TABLE_FLAG)
	MineTravel.next_cellar_floor = MineTravel.CELLAR_FLOORS
	SceneRouter.go_to(SceneRouter.CELLAR, SPAWN_TABLE)


## The third time in a row somebody has heard it from upstairs.
func _voice_down_the_stairs() -> void:
	if not is_inside_tree() or not RoadAdvice.is_waiting():
		return
	var who: WorkerData = RoadAdvice.pick_worker(WorkerDb.saved())
	RoadAdvice.open_talk(who.name_key if who != null else &"CUSTOMER_OLD_MINER_NAME")


# --- floors ---------------------------------------------------------------------------------------------

func _after_build(seed_value: int) -> void:
	for child: Node in _entities.get_children():
		var known: bool = child is AshGuest and GameState.world.has(AshGuest.flag_of((child as AshGuest).guest_id))
		if known or (child is TheBreath and Ending.step() > 0):
			_entities.remove_child(child)
			child.free()
		elif child is EchoAltar:
			(child as EchoAltar).floor_number = floor_number
	if not is_instance_valid(boss):
		boss = null
	super._after_build(seed_value)


func _place_spawns() -> void:
	super._place_spawns()
	_place_screen_spawns(ROAD_SPOT)
	for child: Node in _entities.get_children():
		if child is SupperTable:
			_set_spawn(SPAWN_TABLE, (child as Node2D).position + TABLE_STEP)


func shutter_art() -> PackedStringArray:
	return [SHUTTER_ART % floor_number, SHUTTER_ART_SIDE % floor_number]


## What stands in the rooms is walked round, like in the Ruins.
func _nav_obstacles() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = super() + _trap_outlines()
	for shape: Node in _entities.find_children("*", "CollisionShape2D", true, false):
		var body: StaticBody2D = shape.get_parent() as StaticBody2D
		if body == null or body is DoorShutter or body is FloorGate or body is SkillObstacle or body is RoomPit or not body.collision_layer & 1:
			continue
		var rect: RectangleShape2D = (shape as CollisionShape2D).shape as RectangleShape2D
		if rect == null or (shape as CollisionShape2D).disabled:
			continue
		var at: Vector2 = _entities.to_local((shape as CollisionShape2D).global_position) + Vector2(0, 4)
		var half: Vector2 = rect.size * 0.5
		outlines.append(PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]))
	return outlines


func _floors() -> Array[FloorData]:
	return FLOORS


func _pop_travel_floor() -> int:
	var wanted: int = MineTravel.next_cellar_floor
	MineTravel.next_cellar_floor = 0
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
	return absi(hash("cellar:%d:%d" % [day, floor_index])) % 2147483646 + 1


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


## The road home is the stairs of H1-01; from floor 2 the way up is the stairs she came by.
func _arrange_exit() -> void:
	if floor_number == 1:
		return
	var path: Node = find_child("ExitPath", true, false)
	if path != null:
		path.free()
	for child: Node in _entities.get_children():
		if child is MineStairs and not (child as MineStairs).going_down:
			child.name = "ExitPath"


## Every room scene of both floors (tests).
static func all_room_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: FloorData in FLOORS:
		for room: RoomData in data.rooms:
			scenes.append(room.scene)
	return scenes
