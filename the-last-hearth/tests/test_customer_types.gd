extends "res://tests/test_case.gd"
## L5: three customer types (Weary Traveler, Old Miner, Ash Road Courier) with their own dish,
## price and prompt, arriving with the Hearth Flame level.

const MINER_POS: Vector2 = Vector2(200, 146)
const COURIER_POS: Vector2 = Vector2(176, 340)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _customer(node_name: String) -> Node:
	return level().find_child(node_name, true, false)


func _display() -> Node:
	return main.find_child("DayGoldDisplay", true, false)


func _messages() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _kindle_to(target: int) -> void:
	while int(_state().get("hearth_level")) < target:
		_state().call("kindle_hearth", true)


func _serve_at(at: Vector2) -> void:
	player().global_position = at
	await wait_physics(5)
	await tap(&"interact")


func test_customer_types_differ() -> void:
	var traveler: CustomerData = load("res://data/customers/weary_traveler.tres")
	var miner: CustomerData = load("res://data/customers/old_miner.tres")
	var courier: CustomerData = load("res://data/customers/ash_courier.tres")
	check_eq(traveler.wanted_item.id, &"mushroom_stew", "traveler wants stew")
	check_eq(miner.wanted_item.id, &"bat_wing_skewer", "old miner wants the skewer")
	check_eq(courier.wanted_item.id, &"glow_moss_tea", "courier wants tea")
	check_eq([traveler.payment, miner.payment, courier.payment], [30, 50, 20], "different prices")
	check_eq([traveler.min_hearth_level, miner.min_hearth_level, courier.min_hearth_level], [1, 2, 4], "arrive by hearth level")
	check(miner.sprite != traveler.sprite and courier.sprite != traveler.sprite, "own sprites")


func test_new_customers_arrive_with_the_hearth_flame() -> void:
	await start_main()
	check(_customer("WearyTraveler").call("is_present"), "traveler on level 1")
	check(not _customer("OldMiner").call("is_present"), "no old miner on level 1")
	check(not _customer("AshCourier").call("is_present"), "no courier on level 1")
	check(not (_customer("OldMiner").get_node("Interactable") as Interactable).enabled, "hidden miner cannot be served")
	_kindle_to(2)
	check(_customer("OldMiner").call("is_present"), "old miner from level 2")
	check(not _customer("AshCourier").call("is_present"), "still no courier on level 2")
	_kindle_to(4)
	check(_customer("AshCourier").call("is_present"), "courier from level 4")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(_customer("OldMiner").call("is_present"), "old miner after reloading the tavern")
	check(_customer("AshCourier").call("is_present"), "courier after reloading the tavern")


func test_old_miner_pays_50_for_a_skewer() -> void:
	await start_main()
	_kindle_to(2)
	var skewer: Resource = load("res://data/items/bat_wing_skewer.tres")
	check_eq((_customer("OldMiner").get_node("Interactable") as Interactable).prompt_key, &"PROMPT_SERVE_SKEWER", "prompt names the skewer")
	_state().get("stash").call("add", load("res://data/items/mushroom_stew.tres"), 1)
	await _serve_at(MINER_POS)
	check(_messages().has("Old Miner is waiting for Bat Wing Skewer"), "waits for his own dish (%s)" % str(_messages()))
	check_eq(_state().get("gold"), 0, "stew is not accepted")
	_state().get("stash").call("add", skewer, 1)
	await tap(&"interact")
	check_eq(_state().get("gold"), 50, "paid 50")
	check_eq(_display().call("get_gold_text"), "50 gold", "HUD gold")
	check(_messages().has("Old Miner paid 50 gold"), "paid toast")
	check(not _customer("OldMiner").call("is_present"), "leaves after eating")
	check(_customer("WearyTraveler").call("is_present"), "the traveler still waits")
	_state().call("advance_day")
	await wait_physics(2)
	check(_customer("OldMiner").call("is_present"), "back the next day")


func test_courier_pays_20_for_tea_or_the_tea_can_be_eaten() -> void:
	await start_main()
	_kindle_to(4)
	var tea: Resource = load("res://data/items/glow_moss_tea.tres")
	_state().get("stash").call("add", tea, 1)
	# Eat it instead of selling it: the courier then has nothing to buy.
	check(_state().call("eat_from_stash", tea), "ate the tea")
	await _serve_at(COURIER_POS)
	check(_messages().has("Ash Road Courier is waiting for Glowmoss Tea"), "courier waits (%s)" % str(_messages()))
	check_eq(_state().get("gold"), 0, "no gold for an eaten dish")
	_state().get("stash").call("add", tea, 1)
	await tap(&"interact")
	check_eq(_state().get("gold"), 20, "paid 20")
	check_eq(_display().call("get_gold_text"), "20 gold", "HUD gold")
	var saved: Dictionary = tree.root.get_node("SaveManager").call("read_save")["data"]["game_state"]
	check_eq(int(saved["customer_served_day"]["ash_courier"]), 1, "served day saved")


func test_debug_keys_for_ingredients_dishes_and_recipes() -> void:
	await start_main()
	var debug: Node = main.find_child("DebugTools", true, false)
	check(debug != null, "debug tools in a debug build")
	var stash: RefCounted = _state().get("stash")
	for key: Key in [KEY_F6, KEY_F7]:
		debug.call("_handle_shift_key", key)
	check_eq(stash.call("count_of", load("res://data/items/bat_wing.tres")), 5, "Shift+F6 adds wings")
	check_eq(stash.call("count_of", load("res://data/items/glow_moss.tres")), 5, "Shift+F6 adds moss")
	for id: String in ["mushroom_stew", "bat_wing_skewer", "glow_moss_tea", "moss_cake", "ember_hotpot"]:
		check_eq(stash.call("count_of", load("res://data/items/%s.tres" % id)), 1, "Shift+F7 adds %s" % id)
	debug.call("_handle_ctrl_key", KEY_F4)
	check((load("res://data/recipes/ember_hotpot.tres") as RecipeData).is_unlocked(), "Ctrl+F4 unlocks the hotpot")
	check(_state().call("eat_from_stash", load("res://data/items/moss_cake.tres")), "ate")
	debug.call("_handle_ctrl_key", KEY_F5)
	check(not _state().call("has_food_buff"), "Ctrl+F5 clears the buff")
	check_eq(main.find_child("HUD", true, false).call("get_food_icon_id"), &"", "HUD icon cleared")
