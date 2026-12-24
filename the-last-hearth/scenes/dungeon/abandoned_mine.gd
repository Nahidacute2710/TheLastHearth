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

## Variant seed of the next mine (0 = from the day). Read and cleared when a mine is built.
static var next_seed: int = 0
## Variant seed of the last mine built.
static var last_seed: int = 0
## Debug (Ctrl+F3): the next mine is floor 3 with Maren before the boss door.
static var start_at_boss_gate: bool = false


func _init() -> void:
	super()
	area_level_id = SceneRouter.DUNGEON


## Art S3: floor 2 (the deep coal galleries) gets its own dressing: rails, puddles, steam, sparkle.
func _add_ambient() -> void:
	super._add_ambient()
	if floor_number != 2:
		return
	var veins: Array[Vector2] = []
	for child: Node in _entities.get_children():
		if child is OreVein:
			veins.append((child as Node2D).global_position)
	var dressing: MineFloorDressing = MineFloorDressing.new()
	dressing.setup(_floor, get_walls(), rooms, veins, floor_number)
	add_child(dressing)
	# Over the floor tiles, under the walls' props and every entity.
	move_child(dressing, get_walls().get_index() + 1)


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
