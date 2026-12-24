extends "res://tests/art/a9_capturer.gd"
## Drives tests/art/capture_d1.gd. Shots are described by their name (see _shots).

const PANEL_ENTITIES: Dictionary[String, String] = {"WeaponPanel": "WeaponRack", "ForgePanel": "Forge", "MapPanel": "MapBoard"}


func _shots() -> Dictionary[String, Array]:
	var shots: Dictionary[String, Array] = {}
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("only="):
			continue
		for shot: String in arg.trim_prefix("only=").split(","):
			var parts: PackedStringArray = shot.split(".")
			if parts[0] == "room":
				shots[shot] = [&"dungeon", int(parts[1].left(1)), StringName(parts[1]), "d1room"]
			elif parts[0] == "panel":
				shots[shot] = [&"tavern", 0, &"", "panel %s %s" % [parts[1], parts[2]]]
	return shots


func _stage_shot(level: Node2D, player: Node2D, entry: Array, words: PackedStringArray) -> void:
	match words[0]:
		"d1room":
			var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", entry[2]))
			_move(player, rect.get_center() + Vector2(0, 40))
			await _wait(1.2)
		"panel":
			_unlock_everything()
			TranslationServer.set_locale(words[2])
			await _wait(0.2)
			_open_panel(level, player, words[1])
			await _wait(0.3)


func _unlock_everything() -> void:
	_state.call(&"record_antler_kill", &"LETTER_ANTLER")
	_state.call(&"record_foreman_kill", &"LETTER_FOREMAN")
	var world: Object = _state.get(&"world")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_tea", &"recipe_moss_cake", &"recipe_sap_glazed", &"key_iron"]:
		world.call(&"set_flag", flag)
	while _state.call(&"kindle_hearth", true):
		pass
	for id: StringName in [&"kitchen_cleaver", &"smith_hammer", &"woodcutter_axe"]:
		if not (_state.get(&"owned_weapons") as Array).has(id):
			(_state.get(&"owned_weapons") as Array).append(id)
	for file: String in DirAccess.get_files_at("res://data/skills/"):
		_state.call(&"unlock_skill", StringName(file.get_file().get_basename()))
	for quest: QuestData in QuestBook.all():
		(_state.get(&"quest_states") as Dictionary)[quest.id] = QuestData.State.ACTIVE


func _open_panel(level: Node2D, player: Node2D, panel_name: String) -> void:
	var panel: Control = get_tree().root.find_child(panel_name, true, false) as Control
	match panel_name:
		"CookPanel":
			panel.call(&"open", level.find_child("CookingStation", true, false))
		"BlessingPanel":
			panel.call(&"open", "test", RunModifiers.pool().slice(0, 3))
		"SettingsMenu":
			panel.call(&"open", null)
		_:
			if PANEL_ENTITIES.has(panel_name):
				(level.find_child(PANEL_ENTITIES[panel_name], true, false).find_child("Interactable", true, false) as Interactable).interacted.emit(player)
			else:
				panel.call(&"open")
