class_name FloorData
extends Resource
## A fixed, hand-made dungeon floor (C2, MINE_LEVEL_DESIGN.md): its rooms on a grid, the doorways
## between them, where Maren arrives and where the stairs lead. Written by tools/gen_mine_floors.py.

@export var number: int = 1
## Tiles per grid cell.
@export var cell_size: Vector2i = Vector2i(24, 16)
@export var rooms: Array[RoomData] = []
@export var links: Array[FloorLink] = []
## Room with the lift station / ladder (arrival from above or from the tavern).
@export var entrance: StringName = &""
## Room with the stairs down to the next floor (&"" on the last floor).
@export var stairs_down: StringName = &""
## D1: hearth level the lantern needs to pass the cold on those stairs (0 = none).
@export var stairs_hearth: int = 0
## Daily variants offered on this floor (MINE_LEVEL_DESIGN.md §1.5), "kind target":
## "collapse 1-06>1-07" (rubble in that doorway), "bats 1-06" (one more flock), "vein 1-11" (one more vein).
@export var variants: PackedStringArray = []
## Where each key / puzzle flag of this floor is earned: flag -> room id (the graph test opens a
## gate once the room giving its key is reachable).
@export var key_sources: Dictionary[StringName, StringName] = {}


func room(id: StringName) -> RoomData:
	for data: RoomData in rooms:
		if data.id == id:
			return data
	return null


func room_index(id: StringName) -> int:
	for i: int in rooms.size():
		if rooms[i].id == id:
			return i
	return -1


func boss_room() -> StringName:
	for data: RoomData in rooms:
		if data.is_boss:
			return data.id
	return &""


func link_between(first: StringName, second: StringName) -> FloorLink:
	for link: FloorLink in links:
		if link.joins(first) and link.joins(second):
			return link
	return null
