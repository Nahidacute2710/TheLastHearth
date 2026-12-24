extends "res://tests/test_case.gd"
## D1 part A: every panel, in English and Vietnamese and with both text sizes, stays inside the
## screen with the worst case of content; what does not fit scrolls, also with a gamepad.

const LOCALES: PackedStringArray = ["en", "vi"]
const SKILLS_DIR: String = "res://data/skills/"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _settings() -> GameSettings:
	return tree.root.get_node("SaveManager").get("settings") as GameSettings


func _unlock_everything() -> void:
	var state: Node = _state()
	state.call("unlock_area", &"ash_forest", true)
	state.call("record_antler_kill", &"LETTER_ANTLER")
	state.call("record_foreman_kill", &"LETTER_FOREMAN")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_tea", &"recipe_moss_cake", &"recipe_sap_glazed", &"key_iron"]:
		GameState.world.set_flag(flag)
	while state.call("kindle_hearth", true):
		pass
	for id: StringName in [&"kitchen_cleaver", &"smith_hammer", &"woodcutter_axe"]:
		if not (state.get("owned_weapons") as Array).has(id):
			(state.get("owned_weapons") as Array).append(id)
	for file: String in DirAccess.get_files_at(SKILLS_DIR):
		state.call("unlock_skill", StringName(file.get_file().get_basename()))
	for entry: StoryEntryData in MemoryBookPanel.BOOK.entries:
		GameState.world.set_flag(entry.id)
	for quest: QuestData in QuestBook.all():
		(state.get("quest_states") as Dictionary)[quest.id] = QuestData.State.ACTIVE


func _open(panel_name: String) -> Control:
	var panel: Control = main.find_child(panel_name, true, false) as Control
	match panel_name:
		"CookPanel":
			EventBus.cook_panel_requested.emit(level().find_child("CookingStation", true, false))
		"StaffPanel", "SkillAltarPanel", "MemoryBookPanel", "CellarPanel", "InventoryPanel", "InnPanel", "HearthPanel":
			panel.call("open")
		"BlessingPanel":
			var longest: Array[BlessingData] = RunModifiers.pool()
			longest.sort_custom(func(a: BlessingData, b: BlessingData) -> bool: return TranslationServer.translate(a.description_key).length() > TranslationServer.translate(b.description_key).length())
			EventBus.blessing_altar_requested.emit("test", longest.slice(0, 3) as Array[BlessingData])
		"NameWallPanel":
			for id: StringName in WorkerDb.IDS:
				(tree.root.get_node("GameState").get("world") as WorldFlags).set_flag(StringName("worker_%s" % id))
			panel.call("open")
		"SettingsMenu":
			panel.call("open", main.find_child("PauseMenu", true, false))
		_:
			var entity: String = {"WeaponPanel": "WeaponRack", "ForgePanel": "Forge", "MapPanel": "MapBoard"}[panel_name]
			(level().find_child(entity, true, false).find_child("Interactable", true, false) as Interactable).interacted.emit(player())
	return panel


func _frame_of(panel: Control) -> Control:
	return panel.find_child("Frame", true, false) as Control


## Texts and buttons that stick out of the frame, unless they are inside a scroll box.
func _overflowing(node: Node, frame: Control) -> PackedStringArray:
	var found: PackedStringArray = []
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		if control is ScrollContainer:
			if not frame.get_global_rect().grow(0.5).encloses(control.get_global_rect()):
				found.append("scroll box %s" % control.get_global_rect())
			for inner: Node in control.get_children():
				var box: Control = inner as Control
				if box != null and not box is ScrollBar and box.get_combined_minimum_size().x > control.size.x + 0.5:
					found.append("%s wider than its scroll box" % box.name)
			continue
		if (control is Label or control is Button) and not frame.get_global_rect().grow(0.5).encloses(control.get_global_rect()):
			found.append(String(control.get(&"text")).left(24))
		found.append_array(_overflowing(control, frame))
	return found


func _check_all_modes(panel_name: String) -> void:
	await start_main()
	_unlock_everything()
	await wait_physics(2)
	for locale: String in LOCALES:
		for large: bool in [false, true]:
			TranslationServer.set_locale(locale)
			_settings().large_text = large
			_settings().apply_text_size()
			await tree.process_frame
			var label: String = "%s %s large=%s" % [panel_name, locale, large]
			var panel: Control = _open(panel_name)
			for i: int in 5:
				await tree.process_frame
			check(panel.visible, label + " opens")
			var frame: Control = _frame_of(panel)
			check(panel.get_viewport_rect().encloses(frame.get_global_rect()), "%s inside the screen (%s)" % [label, frame.get_global_rect()])
			var out: PackedStringArray = _overflowing(frame, frame)
			check(out.is_empty(), "%s texts inside the frame: %s" % [label, ", ".join(out)])
			panel.call("close")
			await tree.process_frame


func test_staff_panel() -> void:
	await _check_all_modes("StaffPanel")


func test_cook_panel() -> void:
	await _check_all_modes("CookPanel")


func test_forge_panel() -> void:
	await _check_all_modes("ForgePanel")


func test_weapon_panel() -> void:
	await _check_all_modes("WeaponPanel")


func test_hearth_panel() -> void:
	await _check_all_modes("HearthPanel")


func test_map_panel() -> void:
	await _check_all_modes("MapPanel")


func test_inn_panel() -> void:
	await _check_all_modes("InnPanel")


func test_skill_altar_panel() -> void:
	await _check_all_modes("SkillAltarPanel")


func test_memory_book_panel() -> void:
	await _check_all_modes("MemoryBookPanel")


func test_blessing_panel() -> void:
	await _check_all_modes("BlessingPanel")


func test_cellar_panel() -> void:
	await _check_all_modes("CellarPanel")


func test_name_wall_panel() -> void:
	await _check_all_modes("NameWallPanel")


func test_inventory_panel() -> void:
	await _check_all_modes("InventoryPanel")


func test_settings_menu() -> void:
	await _check_all_modes("SettingsMenu")


func test_staff_panel_scrolls_to_the_last_person_with_a_pad() -> void:
	await start_main()
	_unlock_everything()
	TranslationServer.set_locale("vi")
	_state().set("gold", 9999)
	var panel: Control = _open("StaffPanel")
	for i: int in 4:
		await tree.process_frame
	var buttons: Array = panel.get("_buttons")
	(buttons[0] as Button).grab_focus()
	for i: int in buttons.size() - 1:
		var press: InputEventJoypadButton = InputEventJoypadButton.new()
		press.button_index = JOY_BUTTON_DPAD_DOWN
		press.pressed = true
		Input.parse_input_event(press)
		await tree.process_frame
		press = press.duplicate()
		press.pressed = false
		Input.parse_input_event(press)
		await tree.process_frame
	await tree.process_frame
	var last: Button = buttons[buttons.size() - 1]
	check(last.has_focus(), "d-pad reaches the last person")
	var box: ScrollContainer = panel.find_child("FitScroll", true, false) as ScrollContainer
	check(box.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "the focused row is scrolled into view (%s in %s)" % [last.get_global_rect(), box.get_global_rect()])
	panel.call("close")
