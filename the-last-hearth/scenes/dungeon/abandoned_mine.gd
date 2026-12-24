class_name AbandonedMine
extends FixedDungeon
## Abandoned Mine (C2, docs/redesign/MINE_LEVEL_DESIGN.md): three fixed, hand-made floors read from
## FloorData (rooms written by tools/gen_mine_floors.py). Floor building, doorways, daily variants
## and run memory live in FixedDungeon; this keeps the mine's floors, statics and variants.

const FLOORS: Array[FloorData] = [
	preload("res://data/floors/mine_floor_1.tres"),
	preload("res://data/floors/mine_floor_2.tres"),
	preload("res://data/floors/mine_floor_3.tres"),
]
const BAT_FLOCK_SCENE: PackedScene = preload("res://scenes/enemies/ash_bat_flock.tscn")
const VEIN_SCENE: PackedScene = preload("res://scenes/dungeon/ore_vein.tscn")

## Foot of the ladder up to the tavern, in pixels of the entrance room of floor 1.
const LADDER_SPOT: Vector2 = Vector2(72, 108)

## Variant seed of the next mine (0 = from the day). Read and cleared when a mine is built.
static var next_seed: int = 0
## Variant seed of the last mine built.
static var last_seed: int = 0
## Debug (Ctrl+F3): the next mine is floor 3 with Maren before the boss door.
static var start_at_boss_gate: bool = false

var room_art: MineRoomArt = null


func _init() -> void:
	super()
	area_level_id = SceneRouter.DUNGEON


## D1: the painted rooms replace the tile dressing of art S3 (MineFloorDressing).
func _add_ambient() -> void:
	super._add_ambient()
	room_art = MineRoomArt.new()
	room_art.setup(self, floor_number)
	add_child(room_art)


func _ready() -> void:
	super._ready()
	_add_room_view()
	var before: Array[int] = [-1]
	room_view.room_changed.connect(func(index: int) -> void:
		room_art.show_lights(index, before[0])
		before[0] = index)


## Ilse knows these galleries: saved, she marks the hidden room of every floor (COMBAT_V2 §3.3).
func revealed_room() -> int:
	if not WorkerDb.is_saved(&"ilse"):
		return -1
	for i: int in floor_data.rooms.size():
		if floor_data.rooms[i].id == StringName("%d-S" % floor_number):
			return i
	return -1


func _floors() -> Array[FloorData]:
	return FLOORS


func _pop_travel_floor() -> int:
	var wanted: int = MineTravel.next_floor
	MineTravel.next_floor = 0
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


## Same day and floor, same variant (reloading never changes it).
static func day_seed(day: int, floor_index: int) -> int:
	return absi(hash("mine:%d:%d" % [day, floor_index])) % 2147483646 + 1


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


func _arrange_exit() -> void:
	if floor_number == 1:
		return
	var ladder: Node = find_child("ExitLadder", true, false)
	if ladder != null:
		ladder.free()
	for child: Node in _entities.get_children():
		if child is LiftStation:
			child.name = "ExitPath"


func _nav_obstacles() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = super._nav_obstacles()
	for child: Node in _entities.get_children():
		var outline: PackedVector2Array = (child as RoomPit).outline() if child is RoomPit \
				else ((child as RoomTrap).nav_outline() if child is RoomTrap else PackedVector2Array())
		if not outline.is_empty():
			outlines.append(outline)
	return outlines


## D1: she arrives at the foot of the ladder, beside the stairs up, or beside the lift.
func _place_spawns() -> void:
	super._place_spawns()
	var home: int = room_index_of(floor_data.entrance)
	var entrance: Vector2 = (rooms[home]["rect"] as Rect2).position + LADDER_SPOT
	for child: Node in _entities.get_children():
		if int(child.get_meta(&"room_index", -1)) != home:
			continue
		if child is MineStairs and not (child as MineStairs).going_down:
			entrance = (child as Node2D).position + Vector2(28, 0)
		elif child is LiftStation:
			_set_spawn(SPAWN_LIFT, (child as Node2D).position + STATION_STEP)
	_set_spawn(SPAWN_ENTRANCE, entrance)
	_set_spawn(DEFAULT_SPAWN, entrance)


func _workers() -> Array[WorkerData]:
	return WorkerDb.all()


func _spawn_variant(kind: String, index: int) -> bool:
	match kind:
		"bats":
			var flock: Node2D = BAT_FLOCK_SCENE.instantiate() as Node2D
			flock.position = free_spot(rooms[index]["rect"] as Rect2) + Vector2(0, -32)
			flock.set_meta(&"room_index", index)
			_entities.add_child(flock)
		"vein":
			var vein: OreVein = VEIN_SCENE.instantiate() as OreVein
			vein.position = free_spot(rooms[index]["rect"] as Rect2) + Vector2(24, 0)
			vein.room = StringName("%d_variant" % index)
			vein.set_meta(&"room_index", index)
			vein.set_meta(&"spawn_key", "%d:%s:VariantVein" % [floor_number, get_room_id(index)])
			_entities.add_child(vein)
		_:
			return false
	return true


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


## Safety rule (§1.5), kept here for tests and the bot (FloorGraph holds it).
static func is_safe_to_block(data: FloorData, link: FloorLink) -> bool:
	return FloorGraph.is_safe_to_block(data, link)


static func held_from_above(data: FloorData) -> Callable:
	return FloorGraph.held_from_above(data)


static func essential_rooms(data: FloorData) -> Array[StringName]:
	return FloorGraph.essential_rooms(data)


## Every room scene of every floor (tests, economy sim).
static func all_room_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: FloorData in FLOORS:
		for room: RoomData in data.rooms:
			scenes.append(room.scene)
	return scenes


## Spawn keys gone today (tests, debug).
static func gone_keys() -> Array[String]:
	return memory_keys()
