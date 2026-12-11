class_name AshForest
extends RoomDungeon
## Ash Forest (R1, Lô Rừng Tro): assembled like the mine (RoomDungeon) from 8 hand-made rooms where
## trees are the walls (tools/gen_forest_rooms.py). Ash Fog hides everything far from Maren; each
## room has a lantern that, lit with 1 Ember Coal, keeps the room lit for the rest of the run.
## The start room (the road home) is lit from the start. Same seed, death and carry rules as the mine.

const START_ROOM: PackedScene = preload("res://scenes/dungeon/forest_rooms/forest_room_start.tscn")
const BOSS_ROOM: PackedScene = preload("res://scenes/dungeon/forest_rooms/forest_room_boss.tscn")
const ROOM_POOL: Array[PackedScene] = [
	preload("res://scenes/dungeon/forest_rooms/forest_room_glade.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_thicket.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_deadfall.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_berry_hollow.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_twin_paths.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_stump_ring.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_burnt_grove.tscn"),
	preload("res://scenes/dungeon/forest_rooms/forest_room_root_den.tscn"),
]

## Seed of the next forest (0 = random). Read and cleared when a forest is built (tests, debug key).
static var next_seed: int = 0
## Seed of the last forest built (debug key Alt+F2 replays it).
static var last_seed: int = 0
## Debug (Alt+F3): the next forest places the player at the boss door.
static var start_at_boss_gate: bool = false

@onready var _fog: AshFog = %Fog


func _init() -> void:
	start_room = START_ROOM
	boss_room_scene = BOSS_ROOM
	room_pool = ROOM_POOL
	area_level_id = SceneRouter.FOREST


func place_player(spawn_id: StringName) -> void:
	super.place_player(spawn_id)
	if start_at_boss_gate:
		start_at_boss_gate = false
		move_player_to_boss_gate()


func get_fog() -> AshFog:
	return _fog


func get_lanterns() -> Array[Lantern]:
	var found: Array[Lantern] = []
	for child: Node in _entities.get_children():
		if child is Lantern and not child.is_queued_for_deletion():
			found.append(child as Lantern)
	return found


func is_room_lit(index: int) -> bool:
	return _fog.is_room_lit(get_room_rect_global(index))


func _take_seed() -> int:
	var seed_value: int = next_seed
	next_seed = 0
	return seed_value


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


func _after_build(_seed_value: int) -> void:
	var bounds: Rect2 = get_layout_rect()
	_fog.setup(_player, Rect2(to_global(bounds.position), bounds.size))
	_fog.light_room(get_room_rect_global(0))
	for lantern: Lantern in get_lanterns():
		lantern.lit.connect(_on_lantern_lit.bind(int(lantern.get_meta(&"room_index", -1))))


func _on_lantern_lit(room: int) -> void:
	if room >= 0:
		_fog.light_room(get_room_rect_global(room))
