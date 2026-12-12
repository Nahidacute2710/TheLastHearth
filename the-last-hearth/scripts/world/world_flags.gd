class_name WorldFlags
extends RefCounted
## Lasting state of the hand-made dungeon floors (C2, docs/redesign/MINE_LEVEL_DESIGN.md §1.4):
## chests opened, puzzles solved, one-way doors and gates opened, lift stations, blasted walls,
## keys and story items picked up. Pure data (string id -> int), saved under "world_flags".
## Ids are free-form and chosen by the floor data: "chest_1_03", "lift_2", "key_copper"...
## Keys live here, not in the bag, so death never takes them (MIGRATION.md, decision 5).

signal changed(id: StringName, value: int)

var _values: Dictionary[StringName, int] = {}


func has(id: StringName) -> bool:
	return _values.get(id, 0) != 0


func get_value(id: StringName) -> int:
	return _values.get(id, 0)


## Sets `id` (1 by default). Returns true when the value changed.
func set_flag(id: StringName, value: int = 1) -> bool:
	if id == &"" or get_value(id) == value:
		return false
	if value == 0:
		_values.erase(id)
	else:
		_values[id] = value
	changed.emit(id, value)
	return true


func clear() -> void:
	_values.clear()


## Ids set, sorted (tests, debug).
func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(_values.keys())
	result.sort()
	return result


func to_save() -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in _values:
		result[String(id)] = _values[id]
	return result


## Unknown shapes are ignored (a save from before C2 has no world flags).
func from_save(data: Variant) -> void:
	_values.clear()
	if not data is Dictionary:
		return
	for key: Variant in data as Dictionary:
		var value: int = int((data as Dictionary)[key])
		if value != 0 and str(key) != "":
			_values[StringName(str(key))] = value
