extends "res://tests/test_case.gd"
## D4 part E: at the end of the demo (both upper floors done, hearth 5, everybody of floors 1–2 home)
## nothing in the tavern names what lies further on.

## Text keys of later places, people and things. Whatever they say must not be readable anywhere.
const LATER: Array[StringName] = [&"AREA_ASH_FOREST", &"AREA_ASHEN_RUINS", &"ENEMY_ASH_ANTLER_NAME", &"ENEMY_HOLLOW_CELEBRANT_NAME",
	&"ENEMY_THE_BREATH_NAME", &"WORKER_RUNA_NAME", &"WORKER_OSK_NAME", &"WORKER_LINNET_NAME", &"WORKER_EDDA_NAME", &"WORKER_JOSS_NAME", &"WORKER_PELL_NAME", &"WORKER_ANSELM_NAME"]
## Scripts that open a panel, by panel name ("": it has `open()`).
const PANELS: Dictionary = {"NameWallPanel": "", "SkillAltarPanel": "", "MemoryBookPanel": "", "InventoryPanel": "", "HearthPanel": "",
	"CookPanel": "cook", "WeaponPanel": "WeaponRack", "ForgePanel": "Forge", "MapPanel": "MapBoard"}


func _state() -> Node:
	return tree.root.get_node("GameState")


func _finish_the_demo() -> void:
	var state: Node = _state()
	for i: int in 4:
		state.call("kindle_hearth", true)
	var world: WorldFlags = state.get("world") as WorldFlags
	for flag: StringName in [&"key_iron", &"miniboss_1_10", &"miniboss_2_11", &"recipe_bat_skewer", &"recipe_moss_tea",
			&"puzzle_1_04", &"chest_2_08_1", &"doc_vael_carving_1", &"doc_vael_decree"]:
		world.set_flag(flag)
	for worker: WorkerData in WorkerDb.all():
		if worker.area == &"mine":
			world.set_flag(StringName("worker_%s" % worker.id))
	state.call("pay_owed_skills", false)
	for id: StringName in [&"rusty_pickaxe", &"kitchen_cleaver"]:
		(state.get("owned_weapons") as Array).append(id)


func _texts(node: Node, into: PackedStringArray) -> void:
	for child: Node in node.get_children():
		if child is CanvasItem and not (child as CanvasItem).visible:
			continue
		for property: StringName in [&"text", &"tooltip_text"]:
			if child is Control and property in child:
				var said: String = String(child.get(property))
				into.append(said)
				into.append(TranslationServer.translate(said))
		_texts(child, into)


func _open(panel_name: String) -> Control:
	var panel: Control = main.find_child(panel_name, true, false) as Control
	var how: String = PANELS[panel_name]
	if how == "":
		panel.call("open")
	elif how == "cook":
		tree.root.get_node("EventBus").emit_signal("cook_panel_requested", level().find_child("CookingStation", true, false))
	else:
		var at: Node = level().find_child(how, true, false)
		(at.find_child("Interactable", true, false) as Interactable).interacted.emit(player())
	return panel


func test_no_panel_names_what_comes_after_the_demo() -> void:
	await start_main()
	_finish_the_demo()
	await wait_physics(2)
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		var words: PackedStringArray = []
		for key: StringName in LATER:
			var word: String = String(TranslationServer.translate(key))
			check(word != String(key), "%s has a text" % key)
			words.append(word)
		for panel_name: String in PANELS:
			var panel: Control = _open(panel_name)
			await tree.process_frame
			await tree.process_frame
			check(panel.visible, "%s opens" % panel_name)
			var said: PackedStringArray = []
			_texts(panel, said)
			for word: String in words:
				for line: String in said:
					check(not line.contains(word), "%s %s says '%s': %s" % [panel_name, locale, word, line.left(60)])
			panel.call("close")
			await tree.process_frame


func test_the_tavern_keeps_the_later_doors_out_of_sight() -> void:
	await start_main()
	_finish_the_demo()
	router().call("go_to", &"tavern", &"entrance")
	await wait(0.8)
	var crack: Node = level().find_child("CellarCrack", true, false)
	check(not _state().call("is_area_id_unlocked", &"ash_forest"), "the forest road is shut")
	check(not _state().call("is_area_id_unlocked", &"ashen_ruins"), "the Ruins are shut")
	check(crack != null and not Ending.is_cellar_open(), "no way under the inn")
	for id: StringName in [&"hunter", &"halden", &"maeve"]:
		check(tree.get_nodes_in_group(&"tavern_customers").filter(func(c: Node) -> bool: return c.call("is_present") and (c.get("data") as Resource).get("id") == id).is_empty(), "%s does not come" % id)
