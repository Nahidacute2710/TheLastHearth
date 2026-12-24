extends "res://tests/test_case.gd"
## D1 part A: the key name and the cost of a HUD skill slot never touch the icon, each other or the
## next slot, whatever key, mouse button or gamepad button is bound.

const SkillHud: GDScript = preload("res://scenes/ui/skill_hud.gd")


func test_label_boxes_do_not_touch() -> void:
	var pitch: float = SkillHud.SLOT_SIZE + SkillHud.SLOT_GAP
	var icon: Rect2 = Rect2(Vector2.ZERO, Vector2(SkillHud.SLOT_SIZE, SkillHud.SLOT_SIZE))
	var cost: Rect2 = SkillHud.cost_rect(Vector2.ZERO)
	var key: Rect2 = SkillHud.key_rect(Vector2.ZERO)
	check(not cost.intersects(icon), "the cost is not over the icon")
	check(not key.intersects(icon), "the key name is not over the icon")
	check(cost.end.x <= SkillHud.cost_rect(Vector2(pitch, 0)).position.x, "costs of two slots apart")
	check(key.end.x <= SkillHud.key_rect(Vector2(pitch, 0)).position.x, "key names of two slots apart")


func test_every_short_label_fits_its_box() -> void:
	var room: float = SkillHud.key_rect(Vector2.ZERO).size.x
	var font: Font = SkillHud.LABEL_FONT
	var events: Array[InputEvent] = []
	for code: Key in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_SPACE, KEY_TAB, KEY_ESCAPE, KEY_CAPSLOCK, KEY_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_Q, KEY_W, KEY_M, KEY_KP_5, KEY_PAGEDOWN]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code
		events.append(key)
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_XBUTTON1]:
		var mouse: InputEventMouseButton = InputEventMouseButton.new()
		mouse.button_index = button
		events.append(mouse)
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]:
		var pad: InputEventJoypadButton = InputEventJoypadButton.new()
		pad.button_index = button
		events.append(pad)
	var action: StringName = &"special"
	var before: Array[InputEvent] = InputMap.action_get_events(action)
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for kind: InputGlyphs.Pad in [InputGlyphs.Pad.XBOX, InputGlyphs.Pad.PLAYSTATION]:
			InputGlyphs.pad = kind
			for event: InputEvent in events:
				InputMap.action_erase_events(action)
				InputMap.action_add_event(action, event)
				InputGlyphs.using_gamepad = InputGlyphs.is_gamepad_event(event)
				var text: String = InputGlyphs.short_label(action)
				var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SkillHud.LABEL_SIZE).x
				check(width > 0.0 and width <= room, "'%s' is %d px wide, room %d" % [text, width, room])
	InputMap.action_erase_events(action)
	for event: InputEvent in before:
		InputMap.action_add_event(action, event)
	InputGlyphs.using_gamepad = false
	InputGlyphs.pad = InputGlyphs.Pad.XBOX
