class_name TimedEffects
extends RefCounted
## C3.1: temporary effects on a boss or mini-boss (BOSSES.md §1: a loop result lasts only until the
## next cycle, never the whole fight). Each effect is an id with seconds left; adding an effect that
## is already on keeps the longer time. Node-free so it can be tested alone.

signal started(id: StringName)
signal ended(id: StringName)

var _left: Dictionary[StringName, float] = {}


func add(id: StringName, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var was_on: bool = has(id)
	_left[id] = maxf(float(_left.get(id, 0.0)), seconds)
	if not was_on:
		started.emit(id)


func has(id: StringName) -> bool:
	return float(_left.get(id, 0.0)) > 0.0


func remaining(id: StringName) -> float:
	return float(_left.get(id, 0.0))


func remove(id: StringName) -> void:
	if _left.erase(id):
		ended.emit(id)


func clear() -> void:
	for id: StringName in _left.keys():
		remove(id)


func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _left:
		out.append(id)
	return out


func tick(delta: float) -> void:
	for id: StringName in _left.keys():
		_left[id] = float(_left[id]) - delta
		if float(_left[id]) <= 0.0:
			remove(id)
