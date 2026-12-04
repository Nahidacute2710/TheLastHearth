extends "res://tests/test_case.gd"
## S3: the first quest (the Ash Road Courier's lost mail bag) and the reusable quest system.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINE_SCENE: String = "res://scenes/dungeon/abandoned_mine.tscn"
const BAG_ITEM: String = "res://data/items/lost_mail_bag.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _quest() -> QuestData:
	return QuestBook.get_quest(&"lost_mail_bag")


func _courier() -> Node:
	return level().find_child("AshCourier", true, false)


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


func _hearth4() -> void:
	while int(_state().get("hearth_level")) < 4:
		_state().call("kindle_hearth", true)


func test_quest_book_lists_every_quest_and_texts_exist() -> void:
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at("res://data/quests/"):
		if file.ends_with(".tres"):
			files.append(file.get_basename())
	for id: String in files:
		check(QuestBook.get_quest(StringName(id)) != null, "%s listed in QuestBook" % id)
	check_eq(QuestBook.all().size(), files.size(), "nothing else in QuestBook")
	var quest: QuestData = _quest()
	check(quest.item.is_quest_item, "the mail bag is a quest item")
	check(ItemDB.has_item(&"lost_mail_bag"), "in ItemDB")
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for key: StringName in [quest.title_key, quest.summary_key, quest.done_key, quest.letter_key, quest.item.name_key]:
			check(tr(key) != String(key), "%s in %s" % [key, locale])


func test_courier_offers_the_quest_and_the_log_shows_it() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_hearth4()
	var inventory: Node = main.find_child("InventoryPanel", true, false)
	check_eq(inventory.call("get_quest_log_text"), "No quests yet.", "empty log")
	var box: Node = await _talk_to_courier()
	check(_choice_index(box, "Give back the mail bag") < 0, "no give-back choice before the quest")
	box.call("choose", _choice_index(box, "You look worried."))
	box.call("reveal")
	check(String(box.call("get_text")).contains("mail bag"), "the courier tells the story")
	box.call("advance")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 2, "accept / later")
	box.call("choose", 0)
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.ACTIVE, "quest active")
	var messages: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check(messages.has("New quest: The Lost Mail Bag"), "toast (%s)" % str(messages))
	box.call("reveal")
	box.call("advance")
	check(not box.call("is_open"), "dialogue over")
	check_eq(inventory.call("get_quest_log_text"), "- The Lost Mail Bag: Find the courier's mail bag somewhere in the mine and bring it back.", "log shows the quest")
	box = await _talk_to_courier()
	check(_choice_index(box, "You look worried.") < 0, "the offer is gone")
	var give: int = _choice_index(box, "Give back the mail bag")
	check(give >= 0 and not box.call("is_choice_enabled", give), "give-back shown, greyed out without the bag")
	box.call("skip")
	TranslationServer.set_locale("vi")
	check(String(inventory.call("get_quest_log_text")).begins_with("- Túi thư thất lạc:"), "log in Vietnamese")


func test_mail_bag_lies_in_a_random_room_never_the_start_or_boss_room() -> void:
	_state().call("start_quest", _quest())
	var rooms_used: Dictionary = {}
	for seed_value: int in range(1, 31):
		AbandonedMineScript.set("next_seed", seed_value)
		var mine: Node2D = (load(MINE_SCENE) as PackedScene).instantiate() as Node2D
		tree.root.add_child(mine)
		var pickups: Array[Pickup] = mine.call("get_quest_pickups")
		check_eq(pickups.size(), 1, "seed %d: one mail bag" % seed_value)
		if pickups.size() == 1:
			var index: int = pickups[0].get_meta(&"room_index")
			var layout: MineLayout = mine.get("layout")
			check(index != 0 and index != layout.boss_room, "seed %d: not in the start or boss room" % seed_value)
			var walls: TileMapLayer = mine.get_node("Walls") as TileMapLayer
			check_eq(walls.get_cell_source_id(walls.local_to_map(pickups[0].position)), -1, "seed %d: on the floor" % seed_value)
			check_eq(mine.call("room_index_at", mine.to_global(pickups[0].position)), index, "seed %d: inside its room" % seed_value)
			rooms_used[mine.get("rooms")[index]["id"]] = true
		mine.free()
	check(rooms_used.size() >= 3, "lands in different rooms (%d kinds)" % rooms_used.size())
	# Carrying it already (bag or stash): no second one.
	(_state().get("stash") as Inventory).add(load(BAG_ITEM), 1)
	AbandonedMineScript.set("next_seed", 5)
	var again: Node2D = (load(MINE_SCENE) as PackedScene).instantiate() as Node2D
	tree.root.add_child(again)
	check((again.call("get_quest_pickups") as Array).is_empty(), "no second bag while carrying one")
	again.free()


func test_mail_bag_survives_death_and_is_turned_in_for_the_reward_and_letter() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_hearth4()
	_state().call("start_quest", _quest())
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var pickups: Array[Pickup] = level().call("get_quest_pickups")
	check_eq(pickups.size(), 1, "a mail bag in this mine")
	player().global_position = pickups[0].global_position
	player().reset_physics_interpolation()
	await wait_physics(6)
	check_eq((_state().get("bag") as Inventory).count_of(load(BAG_ITEM)), 1, "picked up")
	check(_state().call("has_quest_item", _quest()), "counts as found")
	check(String(main.find_child("InventoryPanel", true, false).call("get_quest_log_text")).ends_with("(found)"), "log says found")
	player().call("get_health").call("take_damage", 99)
	await wait(2.5)
	check(_state().call("has_quest_item", _quest()), "kept on death (back in the tavern it goes to the stash)")
	check_eq((_state().get("stash") as Inventory).count_of(load(BAG_ITEM)), 1, "stored in the stash on the way back")
	var gold: int = _state().get("gold")
	var box: Node = await _talk_to_courier()
	var give: int = _choice_index(box, "Give back the mail bag")
	check(box.call("is_choice_enabled", give), "can give it back now")
	box.call("choose", give)
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.DONE, "quest done")
	check_eq(int(_state().get("gold")) - gold, 40, "+40 gold")
	check_eq(_state().call("get_affinity", &"ash_courier"), 3, "+3 affinity")
	check(not _state().call("has_quest_item", _quest()), "the bag is handed over")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_MAIL_BAG"), "letter kept at the hearth")
	var texts: Array[String] = []
	while box.call("is_open") and texts.size() < 6:
		box.call("reveal")
		texts.append(box.call("get_text"))
		box.call("advance")
	check(texts.has(tr(&"LETTER_MAIL_BAG")), "the letter is read out (%s)" % str(texts))
	if box.call("is_open"):
		box.call("skip")
	await tree.process_frame
	await tree.process_frame
	if box.call("is_open"):
		box.call("skip")
	box = await _talk_to_courier()
	check(_choice_index(box, "Give back the mail bag") < 0, "no give-back after it is done")
	check(_choice_index(box, "You look worried.") < 0, "no new offer")
	box.call("skip")
	check(String(main.find_child("InventoryPanel", true, false).call("get_quest_log_text")).contains("(returned)"), "log shows it done")


func test_quests_save_load_reset_and_debug_key() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	var debug: Node = main.find_child("DebugTools", true, false)
	debug.call("_handle_ctrl_key", KEY_F7)
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.ACTIVE, "Ctrl+F7 starts it")
	debug.call("_handle_ctrl_key", KEY_F7)
	check(_state().call("has_quest_item", _quest()), "Ctrl+F7 again gives the bag")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.NONE, "new game: no quest")
	check_eq(saves.call("load_game"), 0, "load")
	check_eq(_state().call("get_quest_state", &"lost_mail_bag"), QuestData.State.ACTIVE, "quest from the save")
	var data: Dictionary = _state().call("to_dict")
	data["quests"] = {"lost_mail_bag": 7, "no_such_quest": 1}
	_state().call("from_dict", data)
	check_eq(_state().get("quest_states"), {&"lost_mail_bag": QuestData.State.DONE} as Dictionary[StringName, int], "clamped, unknown dropped")
	data["quests"] = ["lost_mail_bag"]
	write_save_text(JSON.stringify({"save_version": 1, "game_state": data}))
	check_eq(saves.call("load_game"), 2, "bad quests field: CORRUPT")
