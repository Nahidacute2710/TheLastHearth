extends "res://tests/test_case.gd"
## Lô Nhân Viên (GAMEPLAY_SYSTEMS §4.5): the Hiring Board appears with the Iron Key (full build),
## sparkles once, hires three staff paid every morning. The porter brings goods, the cook cooks
## from the stash (and speeds up the stove), the server carries dishes to waiting guests for a tip.
## Unpaid staff take the day off. Hired staff are saved.

const TRAVELER_POS: Vector2 = Vector2(430, 340)
const MUSHROOM: String = "res://data/items/cave_mushroom.tres"
const COAL: String = "res://data/items/ember_coal.tres"
const WOOD: String = "res://data/items/ash_wood.tres"
const STEW: String = "res://data/items/mushroom_stew.tres"
const BOARD_OFFSET: Vector2 = Vector2(0, 14)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _roster() -> StaffRoster:
	return _state().get("staff") as StaffRoster


func _table() -> StaffTable:
	return load("res://data/staff/staff_table.tres") as StaffTable


func _messages() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _gold_text() -> String:
	return main.find_child("DayGoldDisplay", true, false).call("get_gold_text")


func _board() -> HiringBoard:
	return level().find_child("HiringBoard", true, false) as HiringBoard


func _panel() -> StaffPanel:
	return main.find_child("StaffPanel", true, false) as StaffPanel


func _member(node_name: String) -> StaffMember:
	return level().find_child(node_name, true, false) as StaffMember


func _hire_all_free() -> void:
	for data: StaffData in _table().staff:
		_state().call("hire_staff", data, true)


func test_three_applicants_have_texts_and_numbers() -> void:
	await start_main()
	check_eq(_table().staff.size(), 3, "three applicants")
	var roles: Array[int] = []
	for data: StaffData in _table().staff:
		roles.append(data.role)
		check(data.hire_cost > 0 and data.wage > 0, "%s costs and wage" % data.id)
		for locale: String in ["en", "vi"]:
			TranslationServer.set_locale(locale)
			for key: StringName in [data.name_key, data.role_key, data.intro_key, data.effect_key]:
				check(tr(key) != String(key), "%s %s (%s)" % [data.id, key, locale])
	check_eq(roles, [StaffData.Role.COOK, StaffData.Role.SERVER, StaffData.Role.PORTER] as Array[int], "one of each role")


func test_roster_pays_in_board_order_and_unpaid_take_the_day_off() -> void:
	var roster := StaffRoster.new()
	var table: StaffTable = load("res://data/staff/staff_table.tres")
	check(roster.hire(&"cook") and roster.hire(&"server"), "hired two")
	check(not roster.hire(&"cook"), "no double hire")
	check_eq(roster.total_wage(table), 35, "15 + 20 a day")
	var result: Dictionary = roster.pay_wages(table, 30)
	check_eq(result["paid"], 15, "only the cook could be paid")
	check_eq(result["off"], [&"server"] as Array[StringName], "the server is off")
	check(roster.is_working(&"cook") and not roster.is_working(&"server"), "the server does not work today")
	result = roster.pay_wages(table, 100)
	check(roster.is_working(&"server"), "paid again the next morning, back at work")
	var copy := StaffRoster.new()
	var data: Dictionary = roster.to_save()
	(data["hired"] as Array).append("ghost")
	check(copy.from_save(data, table), "loads")
	check_eq(copy.hired, [&"cook", &"server"] as Array[StringName], "unknown ids dropped")
	check(copy.from_save(null, table) and copy.hired.is_empty(), "old saves: nobody hired")
	check(not copy.from_save("junk", table), "malformed rejected")
	check(roster.dismiss(&"cook") and not roster.is_hired(&"cook"), "dismissed")


func test_board_hidden_until_the_iron_key_then_sparkles_and_hires() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	check(_board() != null, "board in the tavern")
	check(not _board().visible, "hidden before the Iron Key")
	check(not _state().call("is_staff_unlocked"), "locked")
	_state().get("world").set_flag(&"key_iron")
	await wait_physics(2)
	check(_board().visible, "the board appears with the Iron Key")
	check((_board().find_child("NewMarker", false, false) as NewMarker).is_shown(), "and sparkles")
	check(_messages().has("Someone pinned notices on a board by the tavern door."), "toast (%s)" % str(_messages()))
	player().global_position = _board().global_position + BOARD_OFFSET
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	check(_panel().is_open(), "the board panel opens")
	check(tree.paused, "world paused")
	check(not (_board().find_child("NewMarker", false, false) as NewMarker).is_shown(), "sparkle cleared")
	check_eq(_panel().get_row_count(), 3, "three applicants")
	check_eq(_panel().get_button_text(0), "Hire 60 g (15/day)", "cook price")
	check(not _panel().is_button_enabled(0), "no gold, no hire")
	check(_panel().get_detail_text(0).contains("cooks up to 3 dishes"), "cook effect (%s)" % _panel().get_detail_text(0))
	check(_panel().get_detail_text(2).contains("2 Ember Coal"), "porter delivery listed (%s)" % _panel().get_detail_text(2))
	_state().call("add_gold", 70)
	await wait_physics(1)
	check(_panel().is_button_enabled(0), "enabled with 70 gold")
	_panel().press_button(0)
	await wait_physics(1)
	check_eq(_state().get("gold"), 10, "60 gold paid")
	check_eq(_gold_text(), "10 gold", "HUD gold after hiring")
	check(_roster().is_hired(&"cook"), "cook hired")
	check_eq(_panel().get_button_text(0), "Dismiss (15/day)", "row shows dismiss")
	check_eq(_panel().get_wage_text(), "Wages each morning: 15 gold. Staff who cannot be paid take that day off.", "wage total")
	await tap(&"pause")
	check(not _panel().is_open() and not tree.paused, "Esc closes")
	check(_member("StaffCook").is_shown(), "the cook stands at the stove")
	check(not _member("StaffServer").is_shown(), "nobody else hired")
	check_eq(_state().get("world").get_value(&"new_staff"), 0, "the sparkle does not come back")


func test_morning_wages_delivery_and_cooking_update_stash_and_hud() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().get("world").set_flag(&"key_iron")
	_hire_all_free()
	await wait_physics(1)
	check(_member("StaffCook").is_shown() and _member("StaffServer").is_shown() and _member("StaffPorter").is_shown(), "all three in the tavern")
	_state().call("add_gold", 100)
	_state().call("advance_day")
	await wait_physics(2)
	check_eq(_state().get("gold"), 40, "15 + 20 + 25 wages paid")
	check_eq(_gold_text(), "40 gold", "HUD gold after wages")
	check_eq(_stash().count_of(load(COAL)), 2, "porter brought 2 Ember Coal")
	check_eq(_stash().count_of(load(MUSHROOM)), 0, "the cook used the porter's mushrooms")
	check_eq(_stash().count_of(load(STEW)), 1, "one Mushroom Stew ready for the traveler")
	check(_messages().has("Staff wages: -60 gold"), "wage toast (%s)" % str(_messages()))
	check(_messages().has("Old Odo brought 2 Ember Coal, 2 Cave Mushroom."), "delivery toast")
	check(_messages().has("Brenna cooked 1 Mushroom Stew."), "cook toast")
	var delta: Dictionary = _roster().last_stash_delta
	check_eq(delta.get(&"ember_coal", 0), 2, "morning stash delta: +2 coal (%s)" % str(delta))
	check_eq(delta.get(&"cave_mushroom", 0), 0, "delivered mushrooms cooked the same morning")
	check_eq(delta.get(&"mushroom_stew", 0), 1, "morning stash delta: +1 stew")
	check_eq(_roster().mornings, 1, "one working morning counted")
	check_eq(_stash().count_of(load(WOOD)), 0, "no wood before the forest opens")
	_state().call("unlock_area", &"ash_forest", false)
	_state().call("add_gold", 20)  # 60 total: wages for all three
	_state().call("advance_day")
	await wait_physics(2)
	check_eq(_stash().count_of(load(WOOD)), 2, "forest open: 2 Ash Wood too")
	check_eq(_state().get("gold"), 0, "all wages paid")
	_state().call("add_gold", 18)
	_state().call("advance_day")
	await wait_physics(2)
	check_eq(_state().get("gold"), 3, "only the cook (15) was paid")
	check_eq(_gold_text(), "3 gold", "HUD gold")
	check(_roster().is_working(&"cook"), "the cook works")
	check(not _member("StaffPorter").is_working() and not _member("StaffServer").is_working(), "the others are off")
	check(_messages().has("Old Odo takes the day off (no wage)."), "day-off toast (%s)" % str(_messages()))
	check_eq(_stash().count_of(load(WOOD)), 2, "no delivery on a day off")


func test_cook_makes_the_stove_faster_while_working() -> void:
	await start_main()
	var base: float = _state().call("get_cook_time_factor")
	_state().call("hire_staff", _table().get_role(StaffData.Role.COOK), true)
	check(is_equal_approx(_state().call("get_cook_time_factor"), base * 0.5), "half the cook time with the cook")
	_roster().off_today.append(&"cook")
	check(is_equal_approx(_state().call("get_cook_time_factor"), base), "not on a day off")


func test_server_carries_the_dish_to_a_waiting_customer_for_a_tip() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("hire_staff", _table().get_role(StaffData.Role.SERVER), true)
	_stash().add(load(STEW), 1)
	await wait(1.0)
	var server: StaffServer = _member("StaffServer") as StaffServer
	check(server.is_shown(), "the server is in the tavern")
	var start: Vector2 = server.global_position
	await wait(2.6)
	check(server.state == StaffServer.State.TO_TABLE, "walking to the table")
	check(server.get_carrying() == load(STEW), "carrying the stew")
	check(server.global_position != start, "moving")
	await wait(6.0)
	check_eq(_stash().count_of(load(STEW)), 0, "the stew was served")
	check_eq(_state().get("gold"), 35, "30 + 5 tip")
	check_eq(_gold_text(), "35 gold", "HUD gold")
	check(_messages().has("Pip brings Mushroom Stew to Weary Traveler (+35 gold)"), "serve toast (%s)" % str(_messages()))
	var traveler: Node2D = level().find_child("WearyTraveler", true, false)
	check(not traveler.visible, "the traveler is done for today")


func test_server_drops_a_customer_freed_mid_walk() -> void:
	await start_main()
	_state().call("hire_staff", _table().get_role(StaffData.Role.SERVER), true)
	_stash().add(load(STEW), 1)
	await wait(4.0)
	var server: StaffServer = _member("StaffServer") as StaffServer
	check(server.state == StaffServer.State.TO_TABLE, "on the way")
	level().find_child("WearyTraveler", true, false).free()
	await wait(0.5)
	check(server.state == StaffServer.State.BACK, "turns back when the customer is gone")
	check_eq(_stash().count_of(load(STEW)), 1, "nothing served")
	check(server.get_carrying() == null, "tray empty")


func test_hired_staff_are_saved_and_old_saves_sparkle_once() -> void:
	await start_main()
	_state().get("world").set_flag(&"key_iron")
	_state().call("hire_staff", _table().get_role(StaffData.Role.PORTER), true)
	_roster().off_today.append(&"porter")
	check(tree.root.get_node("SaveManager").call("save_game"), "saved")
	_state().call("start_new_game")
	check(_roster().hired.is_empty(), "new game: nobody hired")
	check_eq(tree.root.get_node("SaveManager").call("load_game"), 0, "loaded")
	check_eq(_roster().hired, [&"porter"] as Array[StringName], "porter still hired")
	check(not _roster().is_working(&"porter"), "still off today")
	var data: Dictionary = _state().call("to_dict")
	data.erase("staff")
	data["world_flags"] = {"key_iron": 1}
	_state().call("from_dict", data)
	check(_roster().hired.is_empty(), "a save from before the batch has no staff")
	check(_state().get("world").has(&"new_staff"), "and the board sparkles once")


## D4: Brenna leaves what the next forge step of the weapon in hand needs (BUG-028: the wings went into
## skewers every morning), and still cooks with what is over.
func test_the_cook_leaves_the_forge_material_alone() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().get("world").set_flag(&"key_iron")
	_hire_all_free()
	_state().get("world").set_flag(&"recipe_bat_skewer")
	var wing: ItemData = load("res://data/items/bat_wing.tres")
	var pickaxe: WeaponData = load("res://data/items/rusty_pickaxe.tres")
	_state().call("equip_weapon", pickaxe)
	_state().get("weapon_levels")[&"rusty_pickaxe"] = 1
	var wanted: Array[ItemData] = [load("res://data/items/bat_wing_skewer.tres")]
	var cook: StaffData = (_state().get("STAFF_TABLE") as StaffTable).get_role(StaffData.Role.COOK)
	var keep: Dictionary[ItemData, int] = StaffWork.forge_needs(_state())
	check_eq(keep.get(wing, 0), 3, "the pickaxe asks for three wings")
	_stash().add(wing, 3)
	check(StaffRoster.cook_morning(cook, _stash(), wanted, keep).is_empty(), "nothing cooked from them")
	check_eq(_stash().count_of(wing), 3, "all three left")
	check(not StaffRoster.cook_morning(cook, _stash(), wanted).is_empty(), "without a forge step she would have")
	_stash().add(wing, 3)
	_state().call("add_gold", 100)
	_state().call("advance_day")
	await wait_physics(2)
	check(_stash().count_of(wing) >= 3, "a real morning keeps them too")
	check_eq(_gold_text(), "%d gold" % int(_state().get("gold")), "HUD gold after the wages")
