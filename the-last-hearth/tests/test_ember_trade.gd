extends "res://tests/test_case.gd"
## L0: gold -> Ember Coal trade at the hearth (limit per day, saved), more veins and mushrooms.

const COAL_PATH: String = "res://data/items/ember_coal.tres"
const TABLE_PATH: String = "res://data/hearth/hearth_levels.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _panel() -> Node:
	return main.find_child("HearthPanel", true, false)


func _open_panel() -> void:
	level().find_child("HearthFlame", true, false).get_node("Interactable").call("interact", player())
	await tree.process_frame


func test_balance_data() -> void:
	var table: HearthTable = load(TABLE_PATH) as HearthTable
	check_eq(table.get_level(5).ember_cost, 25, "level 5 costs 25 coal")
	check_eq(table.trade_gold_per_ember, 15, "15 gold per coal")
	check_eq(table.trade_max_per_day, 3, "3 trades per day")
	var mine: Node = (load("res://scenes/dungeon/abandoned_mine.tscn") as PackedScene).instantiate()
	check(int(mine.get("min_veins")) >= 3, "at least 3 veins per run")
	mine.free()


func test_mine_keeps_at_least_three_veins() -> void:
	await start_main()
	for i: int in 3:
		router().call("go_to", &"dungeon", &"entrance")
		await wait(0.8)
		check(int((level().call("get_veins") as Array).size()) >= 3, "run %d has 3+ veins" % i)
		router().call("go_to", &"tavern", &"cellar_door")
		await wait(0.8)


func test_trade_from_the_panel_limit_and_hud() -> void:
	await start_main()
	var coal: Resource = load(COAL_PATH)
	_state().call("add_gold", 100)
	await _open_panel()
	check_eq(_panel().call("get_trade_text"), "Trade 15 gold for 1 Ember Coal (3 / 3 left today)", "trade text")
	check(_panel().call("is_trade_enabled"), "trade enabled with 100 gold")
	for i: int in 3:
		_panel().call("press_trade")
	check_eq(_stash().count_of(coal), 3, "3 coal in the stash")
	check_eq(_state().get("gold"), 55, "45 gold paid")
	check_eq(_panel().call("get_ember_text"), "Ember Coal in stash: 3 / 5", "panel coal count updated")
	check_eq(_panel().call("get_trade_text"), "No trades left today", "limit reached text")
	check(not _panel().call("is_trade_enabled"), "trade disabled after 3")
	_panel().call("press_trade")
	check_eq(_stash().count_of(coal), 3, "no 4th trade")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "55 gold", "HUD gold updated")
	var saved: Dictionary = tree.root.get_node("SaveManager").call("read_save")["data"]["game_state"]
	check_eq(int(saved["ember_trade_count"]), 3, "trade count saved")
	await tap(&"pause")
	_state().call("advance_day")
	check_eq(_state().call("get_ember_trades_left"), 3, "new day: 3 trades again")


func test_trade_needs_gold_and_survives_save_load_and_new_game() -> void:
	await start_main()
	_state().call("add_gold", 10)
	check(not _state().call("buy_ember"), "10 gold is not enough")
	_state().call("add_gold", 20)
	check(_state().call("buy_ember"), "30 gold: trade")
	var data: Dictionary = _state().call("to_dict")
	_state().call("start_new_game")
	check_eq(_state().call("get_ember_trades_left"), 3, "new game resets trades")
	_state().call("from_dict", data)
	check_eq(_state().call("get_ember_trades_left"), 2, "load: 2 trades left today")
	var old: Dictionary = data.duplicate()
	old.erase("ember_trade_day")
	old.erase("ember_trade_count")
	_state().call("from_dict", old)
	check_eq(_state().call("get_ember_trades_left"), 3, "old save without trade fields: 3 left")
	await _open_panel()
	tree.root.get_node("SaveManager").call("set_locale", "vi")
	check_eq(_panel().call("get_trade_text"), "Đổi 15 vàng lấy 1 Than Hồng (còn 3 / 3 lượt hôm nay)", "Vietnamese trade text")
	await tap(&"pause")


func test_trade_hidden_at_max_level() -> void:
	await start_main()
	for i: int in 4:
		_state().call("kindle_hearth", true)
	await _open_panel()
	check_eq(_panel().call("get_trade_text"), "", "no trade at max level")
	await tap(&"pause")
