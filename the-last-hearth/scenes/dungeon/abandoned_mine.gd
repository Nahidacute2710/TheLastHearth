class_name AbandonedMine
extends RoomDungeon
## Abandoned Mine (L1, VS-C). Assembly, doors, boss room and navigation live in RoomDungeon (shared
## with the Ash Forest, R1). The seed is printed to the log, so a layout can be replayed (set
## AbandonedMine.next_seed, or the debug key).
## Veins: min_veins..max_veins normal rooms keep one of their vein spots (different rooms);
## a coal-rich room keeps coal_rich_veins of its spots.
## L4: the boss room (Hollow Foreman) hangs behind the deepest room; a BossGate warns at its door
## and the boss only fights inside its room (arena).

const START_ROOM: PackedScene = preload("res://scenes/dungeon/rooms/mine_room_start.tscn")
const BOSS_ROOM: PackedScene = preload("res://scenes/dungeon/rooms/mine_room_boss.tscn")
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

@export var min_veins: int = 3
@export var max_veins: int = 3
@export var coal_rich_veins: int = 3


func _init() -> void:
	start_room = START_ROOM
	boss_room_scene = BOSS_ROOM
	room_pool = ROOM_POOL
	area_level_id = SceneRouter.DUNGEON


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	if start_at_boss_gate:
		start_at_boss_gate = false
		move_player_to_boss_gate()


func _take_seed() -> int:
	var seed_value: int = next_seed
	next_seed = 0
	return seed_value


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


func _choose_resources(spots: Dictionary[int, Array], seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 7919
	var normal_rooms: Array[int] = []
	var keep: Array[OreVein] = []
	for index: int in spots:
		var room_spots: Array = spots[index]
		shuffle(room_spots, rng)
		if rooms[index]["coal_rich"]:
			for i: int in mini(coal_rich_veins, room_spots.size()):
				keep.append(room_spots[i])
		elif not room_spots.is_empty():
			normal_rooms.append(index)
	shuffle(normal_rooms, rng)
	var wanted: int = mini(rng.randi_range(min_veins, max_veins), normal_rooms.size())
	for i: int in wanted:
		keep.append(spots[normal_rooms[i]][0])
	for index: int in spots:
		for vein: OreVein in spots[index]:
			if not keep.has(vein):
				_entities.remove_child(vein)
				vein.queue_free()
