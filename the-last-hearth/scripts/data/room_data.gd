class_name RoomData
extends Resource
## One hand-made room of a dungeon floor (C2, MINE_LEVEL_DESIGN.md §8). Written by
## tools/gen_mine_floors.py together with the room scene.

## "1-04": floor-room, as on the design map.
@export var id: StringName = &""
## Grid cell on the floor (one cell = MineRoom.ROOM_SIZE tiles).
@export var cell: Vector2i = Vector2i.ZERO
## Moves the room (tiles) from its cell's corner, for rooms bigger than a cell (D1).
@export var shift: Vector2i = Vector2i.ZERO
@export var scene: PackedScene
## Translation key of the room name (map, debug).
@export var name_key: StringName = &""
## The boss fights here (arena = the room).
@export var is_boss: bool = false
## Secret room: never on the main path, left out of the "visit every room" goals of the bot.
@export var is_secret: bool = false
