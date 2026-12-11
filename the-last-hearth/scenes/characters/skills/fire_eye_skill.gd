extends SkillAction
## "Mắt Lửa" (spell slot): for 8 s hidden switches, illusory walls and faint carvings show (group
## `fire_eye_reveal`, `set_revealed(bool)`), and enemies in the Ash Fog show as outlines
## (EventBus.fire_eye_changed). Values 🧪.

const DURATION: float = 8.0
const REVEAL_GROUP: StringName = &"fire_eye_reveal"

var time_left: float = 0.0


func activate(_direction: Vector2) -> bool:
	time_left = DURATION
	_set_active(true)
	EventBus.sfx_requested.emit(&"fire_eye")
	return true


func is_active() -> bool:
	return time_left > 0.0


func cancel() -> void:
	if time_left > 0.0:
		time_left = 0.0
		_set_active(false)


func _tick(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	if time_left <= 0.0:
		_set_active(false)


func _set_active(active: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group(REVEAL_GROUP):
		if node.has_method(&"set_revealed"):
			node.call(&"set_revealed", active)
	EventBus.fire_eye_changed.emit(active)


func _exit_tree() -> void:
	super._exit_tree()
	cancel()
