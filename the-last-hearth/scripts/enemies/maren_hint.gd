class_name MarenHint
extends RefCounted
## C6: Maren thinks aloud over her head the first time she meets a mechanic (one story flag per
## line, so it is said once per game). Static helper; no state.

const COLOR: Color = Color(1.0, 0.95, 0.8)
const TIME: float = 4.0
const OFFSET: Vector2 = Vector2(0.0, -26.0)


## Says the line behind `key` unless `flag` is already set. Returns true when it was said.
static func once(target: Node2D, flag: StringName, key: StringName) -> bool:
	if GameState.has_flag(flag) or target == null or not is_instance_valid(target):
		return false
	GameState.set_flag(flag)
	WorldText.show_at(target, target.global_position + OFFSET, target.tr(key), COLOR, TIME)
	return true
