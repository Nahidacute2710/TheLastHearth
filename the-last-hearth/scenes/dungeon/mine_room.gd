class_name MineRoom
extends Node2D
## A hand-made mine room template (ROOM_SIZE tiles), assembled into a run by AbandonedMine.
## Floor and Walls hold the tiles, Entities holds what lives in the room (pickups, vein spots,
## enemies), positioned in the room's own coordinates. Door zones must stay open on the inside:
## row 1 and row 14 at columns 10-13, columns 1 and 22 at rows 6-9 (see tools/gen_mine_rooms.py).

const ROOM_SIZE: Vector2i = Vector2i(24, 16)

@export var room_id: StringName = &""
## Keeps all of its vein spots and has more enemies: the reward room for skilled players.
@export var coal_rich: bool = false


func get_floor() -> TileMapLayer:
	return get_node("Floor") as TileMapLayer


func get_walls() -> TileMapLayer:
	return get_node("Walls") as TileMapLayer


func get_entities() -> Node2D:
	return get_node("Entities") as Node2D
