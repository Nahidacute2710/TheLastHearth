class_name FloorLink
extends Resource
## A doorway between two neighbouring rooms of a floor (C2). The door is cut in the shared wall;
## anything but OPEN puts a gate or a skill obstacle in it.

enum Kind {
	OPEN,
	## Opens only from room `a` (a bolt on that side); stays open for good (world flag).
	ONE_WAY,
	## Needs the world flag `key` (a key picked up); opening it is kept for good.
	KEY_GATE,
	## Opens by itself once the world flag `key` is set (a puzzle broke the fence).
	FLAG_GATE,
	## A skill obstacle (`obstacle` = scene name in scenes/dungeon/obstacles/) fills the doorway.
	SKILL,
}

@export var a: StringName = &""
@export var b: StringName = &""
@export var kind: Kind = Kind.OPEN
@export var key: StringName = &""
@export var obstacle: StringName = &""
## On the main path from the entrance to the stairs/boss: a daily variant never blocks it.
@export var main: bool = false


## World flag kept once the gate/door is open (or the obstacle cleared for good).
func open_flag() -> StringName:
	return StringName("link_%s_%s" % [a, b])


func joins(room_id: StringName) -> bool:
	return a == room_id or b == room_id


func other(room_id: StringName) -> StringName:
	return b if room_id == a else a
