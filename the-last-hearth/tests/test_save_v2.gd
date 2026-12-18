extends "res://tests/test_case.gd"
## C1.1: save_version 2 (old saves are not migrated) and the four new rebindable actions.

const NEW_ACTIONS: Array[StringName] = [&"special", &"skill_move", &"skill_combat", &"skill_spell"]


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _menu() -> Node:
	return main.find_child("MainMenu", true, false)


func _v1_save() -> String:
	return JSON.stringify({"save_version": 1, "game_state": {"day": 7, "gold": 120, "equipped_weapon": "", "stash": []}})


func test_save_version_is_two() -> void:
	check_eq(_saves().get("SAVE_VERSION"), 2, "redesign save version")
	_saves().call("save_game")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_saves().call("get_save_path")))
	check_eq(int((data as Dictionary)["save_version"]), 2, "written with version 2")


func test_v1_save_is_outdated_and_kept_as_a_copy() -> void:
	write_save_text(_v1_save())
	check_eq(_saves().call("load_game"), 4, "load reports OUTDATED_VERSION")
	check(not _saves().call("check_save"), "Continue is not offered")
	check_eq(_saves().get("last_error_key"), &"MENU_SAVE_OUTDATED", "outdated message key")
	check(not _saves().call("has_save_file"), "old save moved out of the slot")
	var copy: String = _saves().call("get_outdated_backup_path", 1)
	check(copy.ends_with("slot_1.v1.json"), "copy name")
	check(FileAccess.file_exists(copy), "old save kept as a copy")
	check_eq(FileAccess.get_file_as_string(copy), _v1_save(), "copy is the untouched old save")
	DirAccess.remove_absolute(copy)


func test_menu_shows_old_version_line_without_continue() -> void:
	write_save_text(_v1_save())
	await boot_to_menu()
	var label: Label = _menu().find_child("ErrorLabel", true, false) as Label
	var continue_button: Button = _menu().find_child("ContinueButton", true, false) as Button
	check(label.visible, "message line shown")
	check_eq(label.text, "MENU_SAVE_OUTDATED", "outdated line (translation key)")
	check(tr(label.text).contains("New Game"), "message asks for a new game: %s" % tr(label.text))
	check(not continue_button.visible, "no Continue for an old save")
	check((_menu().find_child("NewGameButton", true, false) as Button).visible, "New Game offered")
	DirAccess.remove_absolute(_saves().call("get_outdated_backup_path", 1))


func test_new_actions_have_default_bindings_and_are_rebindable() -> void:
	for action: StringName in NEW_ACTIONS:
		check(InputMap.has_action(action), "%s exists" % action)
		check(GameSettings.REBINDABLE_ACTIONS.has(action), "%s is rebindable" % action)
		# One keyboard/mouse input plus one gamepad input (Polish P2).
		check_eq(InputMap.action_get_events(action).size(), 2, "%s has a key and a pad default" % action)
	var special: InputEvent = InputMap.action_get_events(&"special")[0]
	check(special is InputEventMouseButton and (special as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT, "special on the right mouse button")
	var keys: Dictionary[StringName, Key] = {&"skill_move": KEY_SHIFT, &"skill_combat": KEY_Q, &"skill_spell": KEY_F}
	for action: StringName in keys:
		var event: InputEvent = InputMap.action_get_events(action)[0]
		check(event is InputEventKey and (event as InputEventKey).physical_keycode == keys[action], "%s default key" % action)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_R
	check_eq(_saves().call("rebind_action", &"skill_spell", key), &"", "spell skill rebinds to R")
	check_eq((InputMap.action_get_events(&"skill_spell")[0] as InputEventKey).physical_keycode, KEY_R, "InputMap follows")
	_saves().call("reset_key_bindings")


func test_settings_menu_lists_the_new_actions() -> void:
	await boot_to_menu()
	var settings_menu: Node = main.find_child("SettingsMenu", true, false)
	(_menu().find_child("SettingsButton", true, false) as Button).pressed.emit()
	for action: StringName in NEW_ACTIONS:
		var button: Button = settings_menu.find_child(String(action), true, false) as Button
		check(button != null, "row for %s" % action)
		if button != null:
			check(button.text != "", "%s shows its key" % action)
	check_eq(settings_menu.call("get_key_text", &"skill_combat"), "Q / LB", "Q and the pad button shown for the combat skill")
