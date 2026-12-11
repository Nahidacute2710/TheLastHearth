extends "res://tests/test_case.gd"
## R5: the Ash Hunter (after the Ash Forest opens; Sap-Glazed Wolf Meat, three bond milestones) and
## the second courier quest, the Ash Road, which hides its item in the Ash Forest.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const FOREST_SCENE: String = "res://scenes/dungeon/ash_forest.tscn"
const HUNTER_POS: Vector2 = Vector2(320, 146)
const GLAZED_MEAT: String = "res://data/items/sap_glazed_meat.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _hunter() -> Node:
	return level().find_child("Hunter", true, false)


func _courier() -> Node:
	return level().find_child("AshCourier", true, false)


func _ash_road() -> QuestData:
	return QuestBook.get_quest(&"ash_road")


func _finish_mail_bag_quest() -> void:
	var first: QuestData = QuestBook.get_quest(&"lost_mail_bag")
	_state().call("start_quest", first)
	(_state().get("bag") as Inventory).add(first.item, 1)
	_state().call("complete_quest", first)


func _talk_to_courier() -> Node:
	player().global_position = _courier().global_position + Vector2(0, 10)
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	var box: Node = dialogue_box()
	box.call("reveal")
	return box


func _choice_index(box: Node, text: String) -> int:
	for i: int in box.call("get_choice_count"):
		if String(box.call("get_choice_text", i)).ends_with(text):
			return i
	return -1


func test_hunter_data_and_texts() -> void:
	var hunter: CustomerData = load("res://data/customers/hunter.tres")
	check_eq(hunter.wanted_item.id, &"sap_glazed_meat", "likes forest meat")
	check_eq(hunter.breakfast_item.id, &"night_berry_tart", "berry tart for breakfast")
	check_eq(hunter.requires_area, &"ash_forest", "after the forest opens")
	check_eq(hunter.milestones.size(), 3, "three bond milestones")
	check(CustomerDB.get_customer(&"hunter") == hunter, "in CustomerDB")
	var keys: Array[StringName] = [hunter.name_key, hunter.prompt_key, &"DIALOGUE_HUNTER_GREET", &"DIALOGUE_HUNTER_THANKS",
		&"DIALOGUE_HUNTER_FOREST", &"DIALOGUE_ASK_FOREST"]
	for milestone: AffinityMilestone in hunter.milestones:
		for line: DialogueLine in milestone.dialogue.lines:
			keys.append(line.text_key)
			for choice: DialogueChoice in line.choices:
				keys.append(choice.text_key)
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			check(tr(key) != String(key), "%s in %s" % [key, locale])


func test_hunter_comes_after_the_forest_opens_and_pays_45() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	check(not _hunter().call("is_present"), "no hunter before the forest")
	_state().call("unlock_area", &"ash_forest", true)
	await wait_physics(2)
	check(_hunter().call("is_present"), "hunter once the forest opens")
	check_eq((_hunter().get_node("Interactable") as Interactable).prompt_key, &"PROMPT_SERVE_GLAZED_MEAT", "prompt names the dish")
	(_state().get("stash") as Inventory).add(load(GLAZED_MEAT), 1)
	player().global_position = HUNTER_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await serve_in_dialogue()
	check_eq(_state().get("gold"), 45, "paid 45")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "45 gold", "HUD gold")
	check_eq(_state().call("get_affinity", &"hunter"), 3, "bond +3 (first milestone reached)")
	check(not _hunter().call("is_present"), "leaves after eating")


func test_ash_road_follows_the_mail_bag_and_needs_the_forest() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	while int(_state().get("hearth_level")) < 4:
		_state().call("kindle_hearth", true)
	_finish_mail_bag_quest()
	check(_courier().call("get_current_quest") == null, "no second quest while the forest is closed")
	_state().call("unlock_area", &"ash_forest", true)
	check(_courier().call("get_current_quest") == _ash_road(), "the Ash Road comes next")
	var box: Node = await _talk_to_courier()
	var ask: int = _choice_index(box, "Is there more mail?")
	check(ask >= 0, "new quest choice")
	check(_choice_index(box, "You look worried.") < 0, "old offer gone")
	box.call("choose", ask)
	box.call("reveal")
	check(String(box.call("get_text")).contains("Ash Road"), "the courier tells the story")
	box.call("advance")
	box.call("reveal")
	box.call("choose", 0)
	check_eq(_state().call("get_quest_state", &"ash_road"), QuestData.State.ACTIVE, "quest active")
	var messages: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check(messages.has("New quest: The Ash Road"), "toast (%s)" % str(messages))
	box.call("skip")
	await tree.process_frame
	if box.call("is_open"):
		box.call("skip")
	check(String(main.find_child("InventoryPanel", true, false).call("get_quest_log_text")).contains("The Ash Road: Find the old courier's tin"), "log shows it")
	(_state().get("stash") as Inventory).add(_ash_road().item, 1)
	var gold: int = _state().get("gold")
	box = await _talk_to_courier()
	var give: int = _choice_index(box, "Give the courier the tin")
	check(give >= 0 and box.call("is_choice_enabled", give), "can give the tin")
	box.call("choose", give)
	check_eq(_state().call("get_quest_state", &"ash_road"), QuestData.State.DONE, "done")
	check_eq(int(_state().get("gold")) - gold, 60, "+60 gold")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "%d gold" % (gold + 60), "HUD gold")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_ASH_ROAD"), "letter kept at the hearth")
	check(not tr(&"LETTER_ASH_ROAD").contains("Ysolde"), "the name is signed only once, elsewhere")
	box.call("skip")
	await tree.process_frame
	if box.call("is_open"):
		box.call("skip")


func test_tin_lies_only_in_the_forest() -> void:
	_state().call("start_quest", _ash_road())
	for seed_value: int in range(1, 9):
		AshForestScript.set("next_seed", seed_value)
		var forest: Node2D = (load(FOREST_SCENE) as PackedScene).instantiate() as Node2D
		tree.root.add_child(forest)
		var pickups: Array[Pickup] = forest.call("get_quest_pickups")
		check_eq(pickups.size(), 1, "seed %d: one tin" % seed_value)
		if pickups.size() == 1:
			check_eq(pickups[0].get("item").id, &"ash_road_tin", "seed %d: the tin" % seed_value)
			check(int(pickups[0].get_meta(&"room_index")) != 0, "seed %d: not in the start room" % seed_value)
		forest.free()
	var mine: Node2D = (load("res://scenes/dungeon/abandoned_mine.tscn") as PackedScene).instantiate() as Node2D
	tree.root.add_child(mine)
	check((mine.call("get_quest_pickups") as Array).is_empty(), "no tin in the mine")
	mine.free()


func test_debug_keys_for_inn_and_ash_road() -> void:
	await start_main()
	var debug: Node = main.find_child("ForestDebugTools", true, false)
	check(debug != null, "forest debug tools")
	debug.call("_handle_ctrl_key", KEY_F12)
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.DONE, "Ctrl+F12: mail bag done")
	debug.call("_handle_ctrl_key", KEY_F12)
	check_eq(_state().call("get_quest_state", &"ash_road"), QuestData.State.ACTIVE, "Ctrl+F12 again: Ash Road started")
	debug.call("_handle_ctrl_key", KEY_F12)
	check(_state().call("has_quest_item", _ash_road()), "Ctrl+F12 again: the tin")
	_state().call("unlock_area", &"ash_forest", true)
	while int(_state().get("hearth_level")) < 6:
		_state().call("kindle_hearth", true)
	debug.call("_handle_ctrl_key", KEY_F8)
	var inn: InnBook = _state().get("inn")
	check(inn.has_guest(&"weary_traveler") and inn.has_guest(&"old_miner"), "Ctrl+F8 fills the free rooms")
