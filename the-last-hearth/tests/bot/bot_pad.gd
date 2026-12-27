extends "res://tests/bot/bot_input.gd"
## D6: the bot with a gamepad in its hands and nothing else (bot_runner.gd -- pad=1): sticks and
## buttons as a real pad sends them, no mouse at all. To press a button in a menu it walks the focus
## there with the d-pad, one step at a time, then presses A. A button it cannot walk to is a finding.

signal lost(control_name: String)

const STEP_FRAMES: int = 6  # ten presses a second
const PATIENCE_FRAMES: int = 240
const SIDES: Dictionary[Side, JoyButton] = {
	SIDE_LEFT: JOY_BUTTON_DPAD_LEFT, SIDE_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	SIDE_TOP: JOY_BUTTON_DPAD_UP, SIDE_BOTTOM: JOY_BUTTON_DPAD_DOWN,
}

var _target: Control = null
var _wait_frames: int = 0
var _tried_frames: int = 0
var _pressed_button: int = -1
var _stick: Vector2 = Vector2.INF
## Presses on the way through menus (for the report).
var menu_presses: int = 0


func tick() -> void:
	super.tick()
	if _pressed_button >= 0:
		_button(_pressed_button as JoyButton, false)
		_pressed_button = -1
	_walk_to_target()


## The brain waits while the focus is still on its way.
func busy() -> bool:
	return _target != null


func move(direction: Vector2) -> void:
	var d: Vector2 = direction.normalized() if direction.length() > 0.001 else Vector2.ZERO
	var stick: Vector2 = Vector2(signf(d.x) if absf(d.x) > 0.38 else 0.0, signf(d.y) if absf(d.y) > 0.38 else 0.0)
	for action: StringName in MOVE_ACTIONS:
		_held[action] = false
	_held[&"movement_left"] = stick.x < 0.0
	_held[&"movement_right"] = stick.x > 0.0
	_held[&"movement_up"] = stick.y < 0.0
	_held[&"movement_down"] = stick.y > 0.0
	if stick != _stick:
		_stick = stick
		_axis(JOY_AXIS_LEFT_X, stick.x)
		_axis(JOY_AXIS_LEFT_Y, stick.y)


## Aims with the right stick.
func point_world(world: Vector2) -> void:
	var player: Node2D = _tree.get_first_node_in_group(&"player_body") as Node2D
	if player == null:
		return
	var way: Vector2 = (world - player.global_position - Vector2(0, -6)).normalized()
	_axis(JOY_AXIS_RIGHT_X, way.x)
	_axis(JOY_AXIS_RIGHT_Y, way.y)


func click(control: Control) -> void:
	if control == _target:
		return
	_target = control
	_tried_frames = 0


func release_all() -> void:
	super.release_all()
	move(Vector2.ZERO)


func _walk_to_target() -> void:
	if _target == null:
		return
	if not is_instance_valid(_target) or not _target.is_visible_in_tree():
		_target = null
		return
	_tried_frames += 1
	if _wait_frames > 0:
		_wait_frames -= 1
		return
	_wait_frames = STEP_FRAMES
	if _tried_frames > PATIENCE_FRAMES:
		lost.emit("%s from %s" % [_target.name, _tree.root.gui_get_focus_owner()])
		_target = null
		return
	var here: Control = _tree.root.gui_get_focus_owner()
	if here == _target:
		_push(JOY_BUTTON_A)
		_target = null
	elif here == null:
		_push(JOY_BUTTON_DPAD_DOWN)
	else:
		var side: int = _first_step(here)
		if side >= 0:
			_push(SIDES[side])


## The first d-pad press on the shortest way from `here` to the target; -1 when there is none.
func _first_step(here: Control) -> int:
	var first: Dictionary[Control, int] = {here: -1}
	var queue: Array[Control] = [here]
	while not queue.is_empty():
		var at: Control = queue.pop_front()
		for side: Side in SIDES:
			var next: Control = at.find_valid_focus_neighbor(side)
			if next == null or first.has(next):
				continue
			first[next] = side if at == here else first[at]
			if next == _target:
				return first[next]
			queue.append(next)
	return -1


func _push(button: JoyButton) -> void:
	_button(button, true)
	_pressed_button = button
	menu_presses += 1


func _send(action: StringName, pressed: bool) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			_button((event as InputEventJoypadButton).button_index, pressed)
			return
		if event is InputEventJoypadMotion:
			var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
			_axis(motion.axis, motion.axis_value if pressed else 0.0)
			return
	lost.emit("no gamepad button for %s" % action)


func _button(index: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	sent += 1


func _axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	sent += 1
