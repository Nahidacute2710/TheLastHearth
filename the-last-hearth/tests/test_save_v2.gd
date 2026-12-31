extends "res://tests/test_case.gd"
## C1.1: save_version 2 (old saves are not migrated) and the four new rebindable actions.

const NEW_ACTIONS: Array[StringName] = [&"special", &"guard", &"skill_1", &"skill_2", &"skill_3", &"lunch"]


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
	check(label.text.begins_with("This save is from an older version"), "outdated line: %s" % label.text)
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
	var keys: Dictionary[StringName, Key] = {&"guard": KEY_SHIFT, &"skill_1": KEY_Q, &"skill_2": KEY_F, &"skill_3": KEY_R, &"lunch": KEY_1}
	for action: StringName in keys:
		var event: InputEvent = InputMap.action_get_events(action)[0]
		check(event is InputEventKey and (event as InputEventKey).physical_keycode == keys[action], "%s default key" % action)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_G
	check_eq(_saves().call("rebind_action", &"skill_2", key), &"", "spell skill rebinds to G")
	check_eq((InputMap.action_get_events(&"skill_2")[0] as InputEventKey).physical_keycode, KEY_G, "InputMap follows")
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
	check_eq(settings_menu.call("get_key_text", &"skill_1"), "Q / RB", "Q and the pad button shown for the combat skill")


func test_settings_from_before_d1_keep_skill_keys_under_the_new_names() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("keys", "skill_combat", [{"type": "key", "physical_keycode": KEY_G}])
	config.set_value("keys", "skill_move", [{"type": "key", "physical_keycode": KEY_SHIFT}])
	var settings: GameSettings = GameSettings.new()
	settings.from_config(config)
	check_eq((settings.get_events(&"skill_1")[0] as InputEventKey).physical_keycode, KEY_G, "own key kept")
	check_eq((settings.get_events(&"skill_3")[0] as InputEventKey).physical_keycode, KEY_R, "Shift now guards: the skill goes to R")


func test_save_from_before_d1_keeps_skills_and_leaves_a_copy() -> void:
	var old: Dictionary = {"save_version": 2, "game_state": {"day": 7, "gold": 120, "equipped_weapon": "rusty_pickaxe",
			"owned_weapons": ["rusty_pickaxe", "kitchen_cleaver"], "stash": [],
			"skills": {"unlocked": ["ash_step", "fire_parry", "coal_blast"], "equipped": {"move": "ash_step", "combat": "fire_parry", "spell": "coal_blast"}}}}
	var text: String = JSON.stringify(old)
	DirAccess.remove_absolute(String(_saves().call("get_before_d1_path")))  # (the first copy is kept: another test may have left one)
	write_save_text(text)
	check_eq(_saves().call("load_game"), 0, "the old save opens")
	var loadout: SkillLoadout = tree.root.get_node("GameState").get("skills") as SkillLoadout
	check_eq(loadout.slot_of(&"coal_blast"), 1, "coal blast still on F")
	check_eq(loadout.slot_of(&"ash_step"), 2, "ash step moves to R")
	check(loadout.is_unlocked(&"fire_parry") and loadout.slot_of(&"fire_parry") < 0, "Fire Parry kept as a guard upgrade")
	var copy: String = _saves().call("get_before_d1_path")
	check(FileAccess.file_exists(copy), "a copy of the old save is kept")
	check_eq(FileAccess.get_file_as_string(copy), text, "untouched")
	DirAccess.remove_absolute(copy)
