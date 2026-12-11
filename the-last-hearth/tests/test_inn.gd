extends "res://tests/test_case.gd"
## R5: Hearth Flame levels 6–7 (gold + Ember Coal + Ash Wood, only once the Ash Forest is open),
## guest rooms (rent each morning, breakfast requests), warm rooms burning wood, and the InnPanel.

const TRAVELER_POS: Vector2 = Vector2(430, 340)
const WOOD: String = "res://data/items/ash_wood.tres"
const COAL: String = "res://data/items/ember_coal.tres"
const STEW: String = "res://data/items/mushroom_stew.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _inn() -> InnBook:
	return _state().get("inn") as InnBook


func _messages() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _kindle_to(target: int) -> void:
	while int(_state().get("hearth_level")) < target:
		if not _state().call("kindle_hearth", true):
			return


func _open_forest_inn(level_target: int = 6) -> void:
	_state().call("unlock_area", &"ash_forest", true)
	_kindle_to(level_target)


func test_inn_book_rooms_cycle() -> void:
	var inn := InnBook.new()
	inn.set_room_count(2)
	check_eq(inn.check_in(&"a"), 0, "first room")
	check_eq(inn.check_in(&"a"), -1, "a guest takes one room only")
	check_eq(inn.check_in(&"b"), 1, "second room")
	check_eq(inn.check_in(&"c"), -1, "full")
	check_eq(inn.start_new_day(), [&"a", &"b"] as Array[StringName], "both pay in the morning")
	check_eq(inn.get_state(0), InnBook.RoomState.BREAKFAST, "waiting for breakfast")
	check_eq(inn.finish_breakfast(0), &"a", "served")
	check_eq(inn.get_state(0), InnBook.RoomState.EMPTY, "room free again")
	check_eq(inn.finish_breakfast(0), &"", "nothing to serve twice")
	check_eq(inn.start_new_day(), [] as Array[StringName], "nobody pays twice")
	check_eq(inn.get_state(1), InnBook.RoomState.EMPTY, "an unserved lodger leaves the next morning")
	inn.check_in(&"c")
	var copy := InnBook.new()
	copy.from_save(inn.to_save())
	check_eq(copy.room_count(), 2, "rooms saved")
	check_eq(copy.get_guest(0), &"c", "guest saved")
	inn.set_room_count(1)
	check_eq(inn.room_count(), 1, "shrinks")


func test_levels_6_and_7_need_the_forest_and_ash_wood() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_kindle_to(7)
	check_eq(_state().get("hearth_level"), 5, "capped at 5 while only the mine is open")
	check(_state().call("is_hearth_max_level"), "max level for now")
	_state().call("unlock_area", &"ash_forest", true)
	check(not _state().call("is_hearth_max_level"), "the forest opens levels 6–7")
	var next: HearthLevelData = _state().call("get_next_hearth_level")
	check_eq([next.level, next.gold_cost, next.ember_cost, next.wood_cost], [6, 300, 30, 20], "level 6 cost")
	_state().call("add_gold", 300)
	_stash().add(load(COAL), 30)
	check_eq(_state().call("get_kindle_block"), &"need_wood", "blocked by wood")
	var panel: Node = main.find_child("HearthPanel", true, false)
	EventBus.hearth_panel_requested.emit()
	await wait_physics(2)
	check(String(panel.call("get_wood_text")).contains("0 / 20"), "panel shows the wood cost (%s)" % panel.call("get_wood_text"))
	panel.call("close")
	_stash().add(load(WOOD), 25)
	check(_state().call("kindle_hearth"), "kindled with wood")
	check_eq(_state().get("hearth_level"), 6, "level 6")
	check_eq(_stash().count_of(load(WOOD)), 5, "20 wood spent")
	check_eq(_state().get("gold"), 0, "gold spent")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "0 gold", "HUD gold")
	check_eq(_inn().room_count(), 2, "two rooms at level 6")
	_kindle_to(7)
	check_eq(_inn().room_count(), 3, "three rooms at level 7")
	check(_state().call("is_hearth_max_level"), "7 is the top")


func test_ledger_appears_with_the_rooms() -> void:
	await start_main()
	var ledger: Node2D = level().find_child("InnLedger", true, false)
	check(ledger != null, "ledger in the tavern")
	check(not ledger.call("is_open"), "hidden before level 6")
	_open_forest_inn()
	check(ledger.call("is_open"), "shown at level 6")
	check_eq(ledger.call("get_prompt_key"), &"PROMPT_INN_LEDGER", "prompt key")


func test_served_guest_stays_pays_rent_and_wants_breakfast() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_open_forest_inn()
	_stash().add(load(STEW), 1)
	player().global_position = TRAVELER_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await serve_in_dialogue()
	check_eq(_state().get("gold"), 30, "paid for the stew")
	check(_inn().has_guest(&"weary_traveler"), "the traveler took a room")
	check(_messages().has("Weary Traveler takes a room for the night."), "check-in toast (%s)" % str(_messages()))
	var panel: Node = main.find_child("InnPanel", true, false)
	EventBus.inn_panel_requested.emit()
	await wait_physics(2)
	check(panel.call("is_open"), "panel opens")
	check_eq(panel.call("get_row_count"), 2, "one row per room")
	check_eq(panel.call("get_button_text", 0), "Booked", "room 1 booked")
	check_eq(panel.call("get_detail_text", 0), "Sleeping. Pays 12 gold in the morning.", "rent shown")
	check_eq(panel.call("get_button_text", 1), "Free", "room 2 free")
	panel.call("close")
	_state().call("advance_day")
	await wait_physics(2)
	check_eq(_state().get("gold"), 42, "rent 12 paid in the morning")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "42 gold", "HUD gold after rent")
	check(_messages().has("1 lodgers paid 12 gold for their rooms."), "rent toast")
	EventBus.inn_panel_requested.emit()
	await wait_physics(2)
	check_eq(panel.call("get_button_text", 0), "Serve", "breakfast requested")
	check(String(panel.call("get_detail_text", 0)).begins_with("Wants Glowmoss Tea for breakfast (stash: 0)"), "breakfast dish shown (%s)" % panel.call("get_detail_text", 0))
	check(not panel.call("is_button_enabled", 0), "greyed out without the dish")
	_stash().add(load("res://data/items/glow_moss_tea.tres"), 1)
	await wait_physics(1)
	check(panel.call("is_button_enabled", 0), "enabled once the tea is in the stash")
	var points: int = _state().call("get_affinity", &"weary_traveler")
	panel.call("press_button", 0)
	await wait_physics(1)
	check_eq(_state().get("gold"), 52, "breakfast tip 10")
	check_eq(int(_state().call("get_affinity", &"weary_traveler")), points + 2, "breakfast bond points")
	check_eq(panel.call("get_button_text", 0), "Free", "room free after breakfast")
	check(_messages().has("Weary Traveler eats breakfast and leaves 10 gold."), "breakfast toast")
	panel.call("close")


func test_warm_rooms_burn_wood_for_more_rent() -> void:
	await start_main()
	_open_forest_inn(7)
	_inn().check_in(&"weary_traveler")
	_inn().check_in(&"old_miner")
	_stash().add(load(WOOD), 1)
	_state().call("advance_day")
	check_eq(_state().get("gold"), 12 + 8 + 12, "one warm room (1 wood), one plain")
	check_eq(_stash().count_of(load(WOOD)), 0, "wood burned")


func test_rooms_saved_loaded_and_cleared() -> void:
	await start_main()
	_open_forest_inn()
	_inn().check_in(&"old_miner")
	var data: Dictionary = _state().call("to_dict")
	_state().call("from_dict", JSON.parse_string(JSON.stringify(data)))
	check_eq(_inn().room_count(), 2, "rooms back")
	check_eq(_inn().get_guest(0), &"old_miner", "guest back")
	check_eq(_inn().get_state(0), InnBook.RoomState.BOOKED, "state back")
	_state().call("start_new_game")
	check_eq(_inn().room_count(), 0, "new game: no rooms")


func test_new_dialogue_and_inn_texts_exist() -> void:
	var keys: Array[StringName] = [&"INN_TITLE", &"INN_HINT", &"INN_ROOM", &"INN_WANTS_BREAKFAST", &"INN_SERVE_BREAKFAST",
		&"INN_SLEEPING", &"INN_BOOKED", &"INN_FREE", &"INN_FREE_DETAIL", &"PROMPT_INN_LEDGER", &"TOAST_INN_CHECK_IN",
		&"TOAST_INN_RENT", &"TOAST_INN_BREAKFAST", &"HEARTH_UNLOCK_6", &"HEARTH_UNLOCK_7", &"HEARTH_BLOCK_WOOD"]
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			check(tr(key) != String(key), "%s in %s" % [key, locale])
	for id: String in ["weary_traveler", "old_miner", "ash_courier", "hunter"]:
		check((load("res://data/customers/%s.tres" % id) as CustomerData).breakfast_item != null, "%s has a breakfast" % id)
