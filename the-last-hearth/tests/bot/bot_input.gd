extends RefCounted
## B1: the bot's hands. Sends input the way a player does: actions through Input.parse_input_event
## (InputEventAction), the pointer as mouse motion and clicks as mouse buttons in window pixels.
## It never calls game functions; the brain only reads the game state to decide.

const MOVE_ACTIONS: Array[StringName] = [&"movement_left", &"movement_right", &"movement_up", &"movement_down"]

var _tree: SceneTree
var _held: Dictionary[StringName, bool] = {}
## Taps waiting for their release on the next frame.
var _pending_release: Array[StringName] = []
## Inputs sent (for the report).
var sent: int = 0


func _init(tree: SceneTree) -> void:
	_tree = tree


## Call once per frame before deciding: releases last frame's taps.
func tick() -> void:
	for action: StringName in _pending_release:
		_send(action, false)
	_pending_release.clear()


func press(action: StringName) -> void:
	if _held.get(action, false):
		return
	_held[action] = true
	_send(action, true)


func release(action: StringName) -> void:
	if not _held.get(action, false):
		return
	_held[action] = false
	_send(action, false)


func is_held(action: StringName) -> bool:
	return _held.get(action, false)


func release_all() -> void:
	for action: StringName in _held.keys():
		release(action)


## Press now, release on the next tick().
func tap(action: StringName) -> void:
	if _held.get(action, false) or _pending_release.has(action):
		return
	_send(action, true)
	_pending_release.append(action)


## Holds the movement keys for a direction (8-way, like a keyboard).
func move(direction: Vector2) -> void:
	var d: Vector2 = direction.normalized() if direction.length() > 0.001 else Vector2.ZERO
	_hold(&"movement_left", d.x < -0.38)
	_hold(&"movement_right", d.x > 0.38)
	_hold(&"movement_up", d.y < -0.38)
	_hold(&"movement_down", d.y > 0.38)


func stop() -> void:
	move(Vector2.ZERO)


## Moves the pointer over a world position (in the current camera view).
func point_world(world: Vector2) -> void:
	var vp: Viewport = _tree.root
	_motion(vp.get_final_transform() * (vp.get_canvas_transform() * world))


## Moves the pointer over a control and clicks it (press now, release next frame via a mouse event).
func click(control: Control) -> void:
	var vp: Viewport = _tree.root
	var at: Vector2 = vp.get_final_transform() * control.get_global_rect().get_center()
	click_at(at)


## Clicks a window position (chaos clicks).
func click_at(at: Vector2) -> void:
	_motion(at)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)
		sent += 1


func _motion(at: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)
	sent += 1


func _hold(action: StringName, down: bool) -> void:
	if down:
		press(action)
	else:
		release(action)


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	sent += 1
