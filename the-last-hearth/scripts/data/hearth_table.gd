class_name HearthTable
extends Resource
## All Hearth Flame levels, in order (levels[0] is level 1, the starting level).
## Instance: data/hearth/hearth_levels.tres. Effects of a level apply to every level above it too.

@export var levels: Array[HearthLevelData] = []
## Item paid with gold to kindle a level (Ember Coal).
@export var cost_item: ItemData
## R5: second cost item of the late levels (Ash Wood).
@export var wood_item: ItemData

@export_group("Inn (R5)")
## Gold a lodger pays each morning 🧪.
@export var room_rent: int = 12
## Extra rent for a warm room (burns 1 wood item from the stash) 🧪.
@export var warm_room_bonus: int = 8
## Gold tip and affinity points for serving a lodger's breakfast 🧪.
@export var breakfast_tip: int = 10
@export var breakfast_points: int = 2

@export_group("Bonfire Night (end of the forest batch)")
## Hearth level that offers the Bonfire Night: an always-available gold + wood sink.
@export_range(1, 7) var bonfire_level: int = 7
@export var bonfire_gold: int = 80
@export var bonfire_wood: int = 6
## Extra max health for the next expedition (gone on return or death, like a dish).
@export var bonfire_max_health: int = 1


func max_level() -> int:
	return levels.size()


## Data of a level (1-based), or null when out of range.
func get_level(level: int) -> HearthLevelData:
	if level < 1 or level > levels.size():
		return null
	return levels[level - 1]


func cook_batch_size(level: int) -> int:
	var size: int = 1
	for data: HearthLevelData in _reached(level):
		size += data.cook_batch_bonus
	return size


func cook_time_factor(level: int) -> float:
	var factor: float = 1.0
	for data: HearthLevelData in _reached(level):
		factor *= data.cook_time_factor
	return factor


func customer_slots(level: int) -> int:
	var slots: int = 1
	for data: HearthLevelData in _reached(level):
		slots += data.customer_slot_bonus
	return slots


func max_health_bonus(level: int) -> int:
	var bonus: int = 0
	for data: HearthLevelData in _reached(level):
		bonus += data.max_health_bonus
	return bonus


func dodge_distance_factor(level: int) -> float:
	var factor: float = 1.0
	for data: HearthLevelData in _reached(level):
		factor *= data.dodge_distance_factor
	return factor


## Guest rooms of the inn at `level` (R5).
func inn_rooms(level: int) -> int:
	var rooms: int = 0
	for data: HearthLevelData in _reached(level):
		rooms += data.inn_rooms
	return rooms


func has_warm_rooms(level: int) -> bool:
	for data: HearthLevelData in _reached(level):
		if data.warm_rooms:
			return true
	return false


## Highest level offered while `is_open` (a Callable taking an area id) says which areas are open:
## levels tied to a locked area, and every level after them, are not offered yet.
## C6.5: the same for levels tied to a world flag (`has_flag`; none given = not set).
func offered_max_level(is_open: Callable, has_flag: Callable = Callable()) -> int:
	for data: HearthLevelData in levels:
		if data.requires_area != &"" and not is_open.call(data.requires_area):
			return data.level - 1
		if data.requires_flag != &"" and not (has_flag.is_valid() and has_flag.call(data.requires_flag)):
			return data.level - 1
	return levels.size()


## Letter keys revealed up to `level`, in order.
func letters_up_to(level: int) -> Array[StringName]:
	var keys: Array[StringName] = []
	for data: HearthLevelData in _reached(level):
		if data.letter_key != &"":
			keys.append(data.letter_key)
	return keys


func _reached(level: int) -> Array[HearthLevelData]:
	return levels.slice(0, clampi(level, 0, levels.size()))
