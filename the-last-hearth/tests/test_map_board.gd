extends "res://tests/test_case.gd"
## R0 (Lô Rừng Tro): the map board by the tavern door lists the expedition areas. The mine is open,
## the Ash Forest opens with the first Hollow Foreman kill (saved), the Ruins are not open yet.
## The cellar hatch still leads to the mine.

const BOARD_POS: Vector2 = Vector2(480, 440)
const FOREST: String = "res://data/areas/ash_forest.tres"
const MINE: String = "res://data/areas/abandoned_mine.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _panel() -> Node:
	return main.find_child("MapPanel", true, false)


func _toasts() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _use_board() -> void:
	player().global_position = BOARD_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)


func test_board_lists_mine_open_forest_locked_ruins_not_open() -> void:
	await start_main()
	await _use_board()
	var panel: Node = _panel()
	check(panel.call("is_open"), "the board opens the map panel")
	check(tree.paused, "the world pauses while choosing")
	check_eq(panel.call("get_row_count"), 3, "mine, forest, ruins")
	check(panel.call("is_button_enabled", 0), "the mine can be chosen")
	check_eq(panel.call("get_button_text", 0), tr(&"MAP_BOARD_GO"), "mine: set out")
	check(not panel.call("is_button_enabled", 1), "the forest is locked at first")
	check_eq(panel.call("get_button_text", 1), tr(&"MAP_BOARD_LOCKED"), "forest: locked")
	check_eq(panel.call("get_detail_text", 1), tr(&"AREA_ASH_FOREST_LOCKED"), "forest: says how to open it")
	check(not panel.call("is_button_enabled", 2), "the ruins cannot be chosen")
	check_eq(panel.call("get_button_text", 2), tr(&"MAP_BOARD_NOT_OPEN"), "ruins: not open yet")
	TranslationServer.set_locale("vi")
	await tree.process_frame
	check_eq(panel.call("get_button_text", 2), "Chưa mở", "Vietnamese: not open yet")
	check_eq(tr(&"AREA_ASH_FOREST"), "Rừng Tro", "Vietnamese area name")
	panel.call("close")
	check(not tree.paused, "closing resumes the world")


func test_choosing_the_mine_goes_down_and_the_hatch_still_works() -> void:
	await start_main()
	await _use_board()
	_panel().call("press_button", 0)
	await wait(0.8)
	check_eq(router().get("current_level_id"), &"dungeon", "the board leads to the mine")
	check(not _panel().call("is_open") and not tree.paused, "panel closed, world running")
	check(main.find_child("HUD", true, false).visible, "HUD shown in the mine")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	var hatch: Node = level().find_child("CellarHatch", true, false)
	check_eq(hatch.get("target_level"), &"dungeon", "the cellar hatch still leads to the mine")


func test_forest_opens_with_the_first_foreman_kill_and_is_saved() -> void:
	await start_main()
	var forest: AreaData = load(FOREST)
	check(not _state().call("is_area_unlocked", forest), "locked in a new game")
	check(_state().call("is_area_unlocked", load(MINE)), "the mine is open from the start")
	_state().call("record_foreman_kill", &"")
	check(_state().call("is_area_unlocked", forest), "the first Foreman kill opens the forest")
	var toasts: PackedStringArray = _toasts()
	check(toasts.size() > 0 and toasts[toasts.size() - 1] == tr(&"TOAST_AREA_UNLOCKED") % tr(&"AREA_ASH_FOREST"), "a toast names the new place (%s)" % str(toasts))
	await _use_board()
	check_eq(_panel().call("get_detail_text", 1), tr(&"AREA_ASH_FOREST_DESC"), "the board shows the forest as reachable")
	check_eq(_panel().call("is_button_enabled", 1), router().call("has_level", &"forest"), "the button opens once the forest level exists")
	_panel().call("close")
	check(_saves().call("save_game"), "save")
	_state().call("start_new_game")
	check(not _state().call("is_area_unlocked", forest), "new game: locked again")
	check_eq(_saves().call("load_game"), 0, "load")
	check(_state().call("is_area_unlocked", forest), "the save keeps the forest open")


func test_old_save_with_the_foreman_beaten_opens_the_forest() -> void:
	await start_main()
	var data: Dictionary = _state().call("to_dict")
	data.erase("unlocked_areas")
	data["foreman_defeated"] = true
	_state().call("from_dict", data)
	check(_state().call("is_area_unlocked", load(FOREST)), "old save: Foreman beaten = forest open")
	check_eq(_toasts().size(), 0, "loading does not toast")


func test_setting_out_packs_ember_coal_from_the_stash() -> void:
	await start_main()
	var area: AreaData = AreaData.new()
	area.pack_ember_coal = 3
	var coal: ItemData = load("res://data/items/ember_coal.tres")
	var stash: Inventory = _state().get("stash")
	var bag: Inventory = _state().get("bag")
	stash.add(coal, 5)
	check_eq(_state().call("pack_for_area", area), 3, "packs up to the area's amount")
	check_eq(bag.count_of(coal), 3, "coal in the bag")
	check_eq(stash.count_of(coal), 2, "taken from the stash")
	bag.clear()
	check_eq(_state().call("pack_for_area", area), 2, "packs only what the stash has")
	check_eq(stash.count_of(coal), 0, "stash empty")
	check_eq(_state().call("pack_for_area", load(MINE)), 0, "the mine packs nothing")
