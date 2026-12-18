class_name InputGlyphs
extends RefCounted
## Which device the player used last (keyboard/mouse or gamepad) and the label of an action's
## button on that device, for the HUD, prompts and hints (Lô Hoàn Thiện P2). Main feeds every input
## event to `note_event()`; a change is announced with EventBus.input_device_changed.
## Gamepad names follow the pad: Xbox (A, B, X, Y, LB...) or PlayStation (Cross, Circle, L1...).

enum Pad { XBOX, PLAYSTATION }

## Stick or trigger movement below this does not switch the device (resting sticks drift).
const AXIS_SWITCH_THRESHOLD: float = 0.5

const _XBOX_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_GUIDE: "Xbox",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}
const _PS_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_GUIDE: "PS",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}

static var using_gamepad: bool = false
static var pad: Pad = Pad.XBOX


## Updates the last used device from an input event. True when the device changed.
static func note_event(event: InputEvent) -> bool:
	var gamepad: bool = using_gamepad
	if event is InputEventJoypadButton:
		gamepad = true
		pad = pad_for(Input.get_joy_name(event.device))
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < AXIS_SWITCH_THRESHOLD:
			return false
		gamepad = true
		pad = pad_for(Input.get_joy_name(event.device))
	elif event is InputEventKey or event is InputEventMouseButton:
		gamepad = false
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0:
		gamepad = false
	else:
		return false
	if gamepad == using_gamepad:
		return false
	using_gamepad = gamepad
	return true


static func pad_for(joy_name: String) -> Pad:
	var lower: String = joy_name.to_lower()
	for word: String in ["playstation", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
		if lower.contains(word):
			return Pad.PLAYSTATION
	return Pad.XBOX


static func is_gamepad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## Label of the first button bound to `action` on the device in use (falls back to any binding).
static func label(action: StringName) -> String:
	var fallback: String = "?"
	for event: InputEvent in InputMap.action_get_events(action):
		if is_gamepad_event(event) == using_gamepad:
			return describe(event)
		if fallback == "?":
			fallback = describe(event)
	return fallback


## Short name of a key, mouse button or gamepad input.
static func describe(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		var names: Dictionary[int, String] = _PS_BUTTONS if pad == Pad.PLAYSTATION else _XBOX_BUTTONS
		var index: int = (event as InputEventJoypadButton).button_index
		return names.get(index, "Button %d" % index)
	if event is InputEventJoypadMotion:
		return describe_axis((event as InputEventJoypadMotion).axis, (event as InputEventJoypadMotion).axis_value)
	return GameSettings.describe_event(event)


static func describe_axis(axis: int, value: float) -> String:
	var playstation: bool = pad == Pad.PLAYSTATION
	match axis:
		JOY_AXIS_TRIGGER_LEFT:
			return "L2" if playstation else "LT"
		JOY_AXIS_TRIGGER_RIGHT:
			return "R2" if playstation else "RT"
		JOY_AXIS_LEFT_X:
			return "LS Left" if value < 0.0 else "LS Right"
		JOY_AXIS_LEFT_Y:
			return "LS Up" if value < 0.0 else "LS Down"
		JOY_AXIS_RIGHT_X:
			return "RS Left" if value < 0.0 else "RS Right"
		JOY_AXIS_RIGHT_Y:
			return "RS Up" if value < 0.0 else "RS Down"
	return "Axis %d" % axis
