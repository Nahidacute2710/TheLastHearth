class_name AshForest
extends FixedDungeon
## Ash Forest (D2, docs/redesign/FOREST_ROOMS.md): four fixed floors of one-screen rooms read from
## FloorData (written by tools/gen_forest_floors.py), painted by tools/pixel_art/paint_forest_rooms.py
## and built like the mine (FixedDungeon): the camera holds a room, roots close its trails in a fight.
## Trees are the walls. Ash Fog hides the creatures far from Maren; a lantern lit with 1 Ember Coal
## keeps its room lit for the rest of the run. The entrance room is lit from the start; a solved
## lantern puzzle lights its room too. Campfires take the place of the mine's lifts.

const FLOORS: Array[FloorData] = [
	preload("res://data/floors/forest_floor_1.tres"),
	preload("res://data/floors/forest_floor_2.tres"),
	preload("res://data/floors/forest_floor_3.tres"),
	preload("res://data/floors/forest_floor_4.tres"),
]
const WOLF_PACK_SCENE: PackedScene = preload("res://scenes/enemies/ash_wolf_pack.tscn")
const TRUNK_SCENE: PackedScene = preload("res://scenes/dungeon/ash_trunk.tscn")
const WISP_SCENE: PackedScene = preload("res://scenes/enemies/ash_wisp.tscn")
## Room holding the items of active forest quests (the courier's tin of the Ash Road).
const QUEST_ROOM: StringName = &"R1-03"
## Where the trail from the tavern comes in, in pixels of the entrance room of floor 1.
const TRAIL_SPOT: Vector2 = Vector2(64, 172)

## Variant seed of the next forest (0 = from the day). Read and cleared when a forest is built.
static var next_seed: int = 0
## Variant seed of the last forest built.
static var last_seed: int = 0
## Debug (Alt+F3): the next forest is the last floor with Maren before the boss door.
static var start_at_boss_gate: bool = false

## The light of a lit lantern: colour, strength, and reach in room widths 🧪.
const ROOM_GLOW: Color = Color(1.0, 0.84, 0.6)
const ROOM_GLOW_ENERGY: float = 0.95
const ROOM_GLOW_REACH: float = 0.95

var room_art: MineRoomArt = null

var _room_glows: Dictionary[int, PointLight2D] = {}

@onready var _fog: AshFog = %Fog


func _init() -> void:
	super()
	area_level_id = SceneRouter.FOREST


func _add_ambient() -> void:
	super._add_ambient()
	room_art = MineRoomArt.new()
	room_art.setup(self, floor_number, "forest")
	add_child(room_art)


func _ready() -> void:
	super._ready()
	_add_room_view()
	var before: Array[int] = [-1]
	room_view.room_changed.connect(func(index: int) -> void:
		room_art.show_lights(index, before[0])
		_show_room_glows(index, before[0])
		before[0] = index)


func _nav_obstacles() -> Array[PackedVector2Array]:
	return super._nav_obstacles() + _trap_outlines()


func _place_spawns() -> void:
	super._place_spawns()
	_place_screen_spawns(TRAIL_SPOT)


## Linnet drew every trail she walked: saved, she marks the hidden clearings.
func revealed_room() -> int:
	return room_index_of(StringName("R%d-S" % floor_number)) if WorkerDb.is_saved(&"linnet") else -1


func _workers() -> Array[WorkerData]:
	return WorkerDb.all()


func _ambient_place() -> AmbientFx.Place:
	return AmbientFx.Place.FOREST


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


func _floors() -> Array[FloorData]:
	return FLOORS


func _pop_travel_floor() -> int:
	var wanted: int = MineTravel.next_forest_floor
	MineTravel.next_forest_floor = 0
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
	return absi(hash("forest:%d:%d" % [day, floor_index])) % 2147483646 + 1


func _remember_seed(seed_value: int) -> void:
	last_seed = seed_value


func _arrange_exit() -> void:
	if floor_number == 1:
		return
	var path: Node = find_child("ExitPath", true, false)
	if path != null:
		path.free()
	for child: Node in _entities.get_children():
		if child is CampfireStation:
			child.name = "ExitPath"


func _spawn_variant(kind: String, index: int) -> bool:
	var scene: PackedScene = {"wolves": WOLF_PACK_SCENE, "trunk": TRUNK_SCENE, "wisp": WISP_SCENE}.get(kind)
	if scene == null or index < 0:
		return false
	var node: Node2D = scene.instantiate() as Node2D
	node.position = free_spot(rooms[index]["rect"] as Rect2, Vector2(24, 0)) + Vector2(24, 0)
	node.set_meta(&"room_index", index)
	if node is OreVein:
		(node as OreVein).room = StringName("%d_variant" % index)
		node.set_meta(&"spawn_key", "%d:%s:VariantTrunk" % [floor_number, get_room_id(index)])
	_entities.add_child(node)
	return true


## Quest items lie in a fixed room on floor 1.
func _place_quest_items(_seed_value: int) -> void:
	if floor_number != 1:
		return
	var index: int = room_index_of(QUEST_ROOM)
	for quest: QuestData in GameState.get_quests(QuestData.State.ACTIVE):
		if quest.item == null or GameState.has_quest_item(quest) or quest.area_level_id != area_level_id:
			continue
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = quest.item
		pickup.count = 1
		pickup.position = free_spot(rooms[index]["rect"] as Rect2, Vector2(-32, 16)) + Vector2(-32, 16)
		pickup.set_meta(&"room_index", index)
		pickup.set_meta(&"quest_id", quest.id)
		_entities.add_child(pickup)


func _after_build(seed_value: int) -> void:
	super._after_build(seed_value)
	var bounds: Rect2 = get_layout_rect()
	_fog.setup(_player, Rect2(to_global(bounds.position), bounds.size), floor_number)
	var trees: ForestTrees = ForestTrees.new()
	trees.setup(get_walls(), floor_number)
	add_child(trees)
	# Over the ground, under the props on it and every entity.
	move_child(trees, get_walls().get_index() + 1)
	trees.add_shapes_to(_fog, _fog.get_shape_material())
	_on_lantern_lit(room_index_of(floor_data.entrance))
	for lantern: Lantern in get_lanterns():
		lantern.lit.connect(_on_lantern_lit.bind(int(lantern.get_meta(&"room_index", -1))))
	for child: Node in _entities.get_children():
		if child is SequencePuzzle:
			var puzzle: SequencePuzzle = child as SequencePuzzle
			var room: int = int(puzzle.get_meta(&"room_index", -1))
			if puzzle.is_solved():
				_on_lantern_lit(room)
			else:
				puzzle.solved.connect(_on_lantern_lit.bind(room))


func _on_lantern_lit(room: int) -> void:
	if room >= 0:
		_fog.light_room(get_room_rect_global(room))
		_add_room_glow(room)


## D2.1: a lit lantern does more than clear the haze: the whole room is warm and bright.
func _add_room_glow(room: int) -> void:
	if _room_glows.has(room):
		return
	var rect: Rect2 = get_room_rect_global(room)
	var glow: PointLight2D = PointLight2D.new()
	glow.name = "RoomGlow%d" % room
	glow.texture = Vfx.light_texture()
	glow.texture_scale = rect.size.x * ROOM_GLOW_REACH / 32.0
	glow.color = ROOM_GLOW
	glow.energy = 0.0
	add_child(glow)
	glow.global_position = rect.get_center()
	_room_glows[room] = glow
	glow.create_tween().tween_property(glow, "energy", ROOM_GLOW_ENERGY, 0.6)


func _show_room_glows(now: int, before: int) -> void:
	for room: int in _room_glows:
		_room_glows[room].visible = ArtStyle.is_v2() and (room == now or room == before)


## Every room scene of every floor (tests).
static func all_room_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for data: FloorData in FLOORS:
		for room: RoomData in data.rooms:
			scenes.append(room.scene)
	return scenes
