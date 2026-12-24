class_name MarenHint
extends RefCounted
## C6 (A9: on the band at the bottom of the screen, never over a figure): Maren thinks aloud the first time she meets a mechanic (one story flag per
## line, so it is said once per game). Static helper; no state.

const TIME: float = 4.0


## Says the line behind `key` unless `flag` is already set. Returns true when it was said.
static func once(target: Node2D, flag: StringName, key: StringName) -> bool:
	if GameState.has_flag(flag) or target == null or not is_instance_valid(target):
		return false
	GameState.set_flag(flag)
	say(key)
	return true


## Says the line behind `key` now.
static func say(key: StringName, seconds: float = TIME) -> void:
	EventBus.maren_spoke.emit(TranslationServer.translate(key), seconds)
