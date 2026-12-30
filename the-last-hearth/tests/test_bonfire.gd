extends "res://tests/test_case.gd"
## Forest batch end: the Bonfire Night, a repeatable gold and Ash Wood sink at hearth level 7.

const WOOD_PATH: String = "res://data/items/ash_wood.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _hud() -> Node:
	return main.find_child("HUD", true, false)


func _panel() -> Node:
	return main.find_child("HearthPanel", true, false)


func _open_panel() -> void:
	level().find_child("HearthFlame", true, false).get_node("Interactable").call("interact", player())
	await tree.process_frame


func _reach_level_7() -> void:
	_state().call("unlock_area", _state().get("FOREST_AREA"))
	while int(_state().get("hearth_level")) < 7:
		_state().call("kindle_hearth", true)


func test_hidden_until_level_7_then_reasons() -> void:
	await start_main()
	_state().call("unlock_area", _state().get("FOREST_AREA"))
	for i: int in 5:
		_state().call("kindle_hearth", true)
	check_eq(_state().get("hearth_level"), 6, "level 6")
	await _open_panel()
	check(not _panel().call("is_bonfire_shown"), "no Bonfire Night row at level 6")
	await tap(&"pause")
	_state().call("kindle_hearth", true)
	_state().call("add_gold", -int(_state().get("gold")))
	await _open_panel()
	check(_panel().call("is_bonfire_shown"), "row shown at level 7")
	check((_panel().find_child("KindleButton", true, false) as Button).disabled, "the hidden Kindle button is not left enabled at the top level")
	check_eq(_panel().call("get_bonfire_button_text"), "Bonfire Night (80 gold, 6 Ash Wood)", "button shows the cost")
	check(not _panel().call("is_bonfire_enabled"), "disabled without gold")
	check_eq(_panel().call("get_bonfire_text"), "Not enough gold", "reason: gold")
	_state().call("add_gold", 100)
	check_eq(_panel().call("get_bonfire_text"), "Not enough Ash Wood in the stash", "reason: wood")
	_stash().add(load(WOOD_PATH), 8)
	check(_panel().call("is_bonfire_enabled"), "enabled with 100 gold and 8 wood")
	check_eq(_panel().call("get_bonfire_text"), "+1 max health on the next expedition.", "effect text")


func test_lighting_pays_and_adds_health_for_one_expedition() -> void:
	await start_main()
	_reach_level_7()
	_state().call("add_gold", 100 - int(_state().get("gold")))
	_stash().add(load(WOOD_PATH), 8)
	var base_max: int = int(_hud().get("max_health"))
	await _open_panel()
	_panel().call("press_bonfire")
	check(_state().get("bonfire_warmth"), "warm")
	check_eq(_state().get("gold"), 20, "80 gold paid")
	check_eq(_stash().count_of(load(WOOD_PATH)), 2, "6 wood burned")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "20 gold", "HUD gold updated")
	check_eq(_hud().get("max_health"), base_max + 1, "HUD shows one more pip")
	check(not _panel().call("is_bonfire_enabled"), "cannot light twice")
	check_eq(_panel().call("get_bonfire_text"), "Burning: +1 max health on the next expedition.", "warm text")
	await tap(&"pause")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	check_eq(player().call("get_health").get("max_health"), base_max + 1, "bonus in the mine")
	check_eq(_hud().get("current_health"), base_max + 1, "HUD full pips in the mine")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(not _state().get("bonfire_warmth"), "warmth used up after the run")
	check_eq(_hud().get("max_health"), base_max, "HUD back to the base pips")


func test_warmth_saved_and_reset_by_new_game() -> void:
	await start_main()
	_reach_level_7()
	_state().call("add_gold", 80 - int(_state().get("gold")))
	_stash().add(load(WOOD_PATH), 6)
	check(_state().call("light_bonfire"), "lit")
	var base_max: int = int(_hud().get("max_health")) - 1
	await tree.process_frame  # the save is made at the end of the frame
	var saved: Dictionary = (tree.root.get_node("SaveManager").call("read_save") as Dictionary)["data"]["game_state"]
	check(bool(saved["bonfire_warmth"]), "warmth autosaved")
	main.call("return_to_menu")
	await wait(0.3)
	main.call("continue_game")
	await wait(0.6)
	check(_state().get("bonfire_warmth"), "warm after Continue")
	check_eq(_hud().get("max_health"), base_max + 1, "HUD shows the bonus pip after Continue")
	main.call("return_to_menu")
	await wait(0.3)
	main.call("start_new_game")
	await wait(0.6)
	check(not _state().get("bonfire_warmth"), "new game clears the warmth")
	check_eq(_hud().get("max_health"), 5, "HUD 5 pips after new game")
