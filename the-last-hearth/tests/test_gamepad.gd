extends "res://tests/test_case.gd"
## Lô Hoàn Thiện P2: gamepad (Xbox / PlayStation) for every action, right-stick aim, menus by focus,
## button labels following the device in use, gamepad rebinding kept apart from the keyboard.

const GAMEPLAY_ACTIONS: Array[StringName] = [
	&"movement_up", &"movement_down", &"movement_left", &"movement_right",
	&"interact", &"attack", &"dodge", &"inventory",
	&"special", &"skill_1", &"skill_2", &"skill_3", &"guard", &"swap_weapon", &"lunch", &"pause",
]


func after_each() -> void:
	await super.after_each()
	InputGlyphs.using_gamepad = false
	InputGlyphs.pad = InputGlyphs.Pad.XBOX


func _joy_button(index: JoyButton, pressed: bool = true) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _press_pad(index: JoyButton) -> void:
	Input.parse_input_event(_joy_button(index, true))
	await tree.process_frame
	Input.parse_input_event(_joy_button(index, false))
	await tree.process_frame


func test_every_action_has_keyboard_and_gamepad_defaults_without_overlap() -> void:
	var owner_of: Dictionary = {}
	for action: StringName in GAMEPLAY_ACTIONS:
		var keyboard: int = 0
		var pad: int = 0
		for event: InputEvent in InputMap.action_get_events(action):
			if GameSettings.is_gamepad(event):
				pad += 1
				var key: String = str(GameSettings.event_to_dict(event))
				check(not owner_of.has(key), "%s: %s is not also %s" % [action, key, owner_of.get(key, "")])
				owner_of[key] = action
			else:
				keyboard += 1
		check(keyboard >= 1, "%s has a keyboard/mouse binding" % action)
		check(pad >= 1, "%s has a gamepad binding" % action)
	for direction: StringName in [&"movement_up", &"movement_down", &"movement_left", &"movement_right"]:
		var stick: bool = false
		for event: InputEvent in InputMap.action_get_events(direction):
			stick = stick or event is InputEventJoypadMotion
		check(stick, "%s: left stick (the d-pad is for quick actions, D1)" % direction)
	check_eq(InputGlyphs.describe(_joy_button(JOY_BUTTON_A)), "A", "Xbox names")
	for ui: StringName in [&"ui_accept", &"ui_cancel", &"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		var pad_ok: bool = false
		for event: InputEvent in InputMap.action_get_events(ui):
			pad_ok = pad_ok or GameSettings.is_gamepad(event)
		check(pad_ok, "%s works on the pad (menus)" % ui)
	check(InputMap.action_has_event(&"ui_accept", _joy_button(JOY_BUTTON_A)), "A presses a focused button")
	check(InputMap.action_has_event(&"ui_cancel", _joy_button(JOY_BUTTON_B)), "B closes panels")


func test_labels_follow_the_device_and_the_pad_type() -> void:
	check(InputGlyphs.note_event(_joy_button(JOY_BUTTON_A)), "a pad button switches to the gamepad")
	check(InputGlyphs.using_gamepad, "using the gamepad")
	check_eq(InputGlyphs.label(&"interact"), "A", "interact on A")
	check_eq(InputGlyphs.label(&"skill_2"), "RT", "spell on the right trigger")
	check(not InputGlyphs.note_event(_joy_axis(JOY_AXIS_LEFT_X, 0.1)), "stick drift does not switch")
	InputGlyphs.pad = InputGlyphs.pad_for("PS5 Controller")
	check_eq(InputGlyphs.label(&"interact"), "Cross", "PlayStation names")
	check_eq(InputGlyphs.label(&"skill_2"), "R2", "PlayStation trigger")
	check_eq(InputGlyphs.pad_for("Xbox Wireless Controller"), InputGlyphs.Pad.XBOX, "Xbox pad")
	check(InputGlyphs.note_event(_key(KEY_W)), "a key switches back")
	check_eq(InputGlyphs.label(&"interact"), "E", "keyboard label again")


func test_prompt_and_hints_switch_labels_on_screen() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var interactables: Array[Node] = level().find_children("*", "Interactable", true, false)
	check(not interactables.is_empty(), "the tavern has interactables")
	EventBus.interaction_focus_changed.emit(interactables[0])
	await tree.process_frame
	var prompt: Label = main.find_child("InteractionPrompt", true, false) as Label
	check(prompt.text.begins_with("[E]") or prompt.text.contains("E"), "keyboard prompt (%s)" % prompt.text)
	Input.parse_input_event(_joy_button(JOY_BUTTON_LEFT_STICK))
	await tree.process_frame
	Input.parse_input_event(_joy_button(JOY_BUTTON_LEFT_STICK, false))
	await tree.process_frame
	check(InputGlyphs.using_gamepad, "the watcher saw the pad")
	check(prompt.text.contains("A") and not prompt.text.contains("[E]"), "the prompt shows the A button (%s)" % prompt.text)
	var dialogue: Control = main.find_child("DialogueBox", true, false) as Control
	var hint: Label = dialogue.find_child("Hint", true, false) as Label
	check(hint.text.begins_with("A to continue"), "dialogue hint with pad buttons (%s)" % hint.text)
	check(hint.text.ends_with("B to skip"), "skip on B (%s)" % hint.text)
	Input.parse_input_event(_key(KEY_W))
	await tree.process_frame
	check(prompt.text.contains("E"), "back to the keyboard prompt (%s)" % prompt.text)
	check(hint.text.begins_with("Click / E"), "dialogue hint back to the keyboard (%s)" % hint.text)
	EventBus.interaction_focus_changed.emit(null)


func test_right_stick_aims_and_walking_direction_is_the_fallback() -> void:
	await start_main()
	var hero: Player = player() as Player
	InputGlyphs.using_gamepad = true
	Input.parse_input_event(_joy_axis(JOY_AXIS_RIGHT_X, 1.0))
	await tree.process_frame
	var aim: Vector2 = hero.get_aim_position() - hero.global_position
	check(aim.x > 30.0 and absf(aim.y) < 20.0, "right stick right aims right (%s)" % aim)
	Input.parse_input_event(_joy_axis(JOY_AXIS_RIGHT_X, 0.0))
	Input.parse_input_event(_joy_axis(JOY_AXIS_RIGHT_Y, -1.0))
	await tree.process_frame
	aim = hero.get_aim_position() - hero.global_position
	check(aim.y < -20.0, "stick up aims up (%s)" % aim)
	Input.parse_input_event(_joy_axis(JOY_AXIS_RIGHT_Y, 0.0))
	await tree.process_frame
	Input.action_press(&"movement_left")
	await wait_physics(2)
	aim = hero.get_aim_position() - hero.global_position
	Input.action_release(&"movement_left")
	check(aim.x < -30.0, "no stick: aims where Maren walks (%s)" % aim)
	InputGlyphs.using_gamepad = false
	Input.parse_input_event(_mouse_motion(Vector2(500, 180)))
	await tree.process_frame
	check(not InputGlyphs.using_gamepad, "the mouse takes the aim back")


func _mouse_motion(at: Vector2) -> InputEventMouseMotion:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.relative = Vector2(10, 0)
	return motion


func test_gamepad_rebind_keeps_the_keyboard_and_survives_save() -> void:
	var settings: GameSettings = GameSettings.new()
	check_eq(settings.rebind(&"attack", _joy_button(JOY_BUTTON_RIGHT_SHOULDER)), &"skill_1", "RB is taken by the first skill")
	check_eq(settings.rebind(&"attack", _joy_button(JOY_BUTTON_RIGHT_STICK)), &"", "attack moved to the right stick click")
	var events: Array[InputEvent] = settings.get_events(&"attack")
	var mouse: bool = false
	var pad_buttons: Array[int] = []
	for event: InputEvent in events:
		mouse = mouse or event is InputEventMouseButton
		if event is InputEventJoypadButton:
			pad_buttons.append((event as InputEventJoypadButton).button_index)
	check(mouse, "the mouse button stays")
	check_eq(pad_buttons, [JOY_BUTTON_RIGHT_STICK] as Array[int], "only the new pad button")
	check_eq(settings.rebind(&"dodge", _key(KEY_C)), &"", "keyboard rebind of dodge")
	var has_b: bool = false
	for event: InputEvent in settings.get_events(&"dodge"):
		has_b = has_b or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B)
	check(has_b, "the pad's B stays on dodge after a keyboard rebind")
	check_eq(settings.rebind(&"skill_1", _joy_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)), &"skill_3", "LT is the third skill's")
	settings.rebind(&"skill_3", _joy_button(JOY_BUTTON_LEFT_STICK))
	check_eq(settings.rebind(&"skill_1", _joy_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)), &"", "a trigger can be bound")
	var copy: GameSettings = GameSettings.new()
	copy.from_config(settings.to_config())
	check_eq(SettingsMenu.describe_binding(copy.get_events(&"attack")), SettingsMenu.describe_binding(settings.get_events(&"attack")), "saved and loaded")
	check(SettingsMenu.describe_binding(copy.get_events(&"skill_1")).ends_with("LT"), "trigger saved (%s)" % SettingsMenu.describe_binding(copy.get_events(&"skill_1")))
	# A settings file from before P2 only has keyboard keys: the pad defaults stay.
	var old: ConfigFile = ConfigFile.new()
	old.set_value("keys", "attack", [{"type": "key", "physical_keycode": KEY_J}])
	var from_old: GameSettings = GameSettings.new()
	from_old.from_config(old)
	var old_pad: bool = false
	for event: InputEvent in from_old.get_events(&"attack"):
		old_pad = old_pad or event is InputEventJoypadButton
	check(old_pad, "old settings keep the gamepad default")
	check(GameSettings.dict_to_event({"type": "joy_axis", "axis": 99, "value": 1}) == null, "bad axis rejected")
	check(GameSettings.dict_to_event({"type": "joy_button", "button_index": -1}) == null, "bad button rejected")


func test_settings_menu_captures_a_pad_button_and_shows_it() -> void:
	await boot_to_menu()
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	menu.open()
	menu.start_rebind(&"special")
	Input.parse_input_event(_joy_button(JOY_BUTTON_LEFT_STICK))
	await tree.process_frame
	check(not menu.is_capturing(), "capture ended")
	check(menu.get_key_text(&"special").ends_with("LS"), "row shows the new pad button (%s)" % menu.get_key_text(&"special"))
	check(menu.get_key_text(&"special").contains("/"), "and the mouse button too")
	menu.press_reset_keys()
	menu.close()
	SaveManager.reset_key_bindings()


func test_pad_navigation_focuses_a_menu_that_has_no_focus() -> void:
	await start_main()
	var pause_menu: Control = main.find_child("PauseMenu", true, false) as Control
	Input.parse_input_event(_joy_button(JOY_BUTTON_START))
	await tree.process_frame
	Input.parse_input_event(_joy_button(JOY_BUTTON_START, false))
	await tree.process_frame
	check(pause_menu.visible and tree.paused, "Start pauses")
	main.get_viewport().gui_release_focus()
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	var focus: Control = main.get_viewport().gui_get_focus_owner()
	check(focus != null and pause_menu.is_ancestor_of(focus), "the pad focuses a pause menu button (%s)" % focus)
	await _press_pad(JOY_BUTTON_START)
	check(not tree.paused, "Start resumes")
	main.get_viewport().gui_release_focus()
	await _press_pad(JOY_BUTTON_A)
	check(main.get_viewport().gui_get_focus_owner() == null, "in play, A is interact: no menu focus is forced")
