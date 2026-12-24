extends "res://tests/test_case.gd"
## L5: Glowing Moss in the mine, the four new dishes and their next-run buffs, one meal per run,
## the Foreman-locked recipe, the HUD food icon and saving the buff.

const STOVE_POS: Vector2 = Vector2(520, 110)
const MOSS_ROOMS: Array[String] = ["hall", "cavern", "ring", "nooks"]


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> RefCounted:
	return _state().get("stash")


func _bag() -> RefCounted:
	return _state().get("bag")


func _hud() -> Node:
	return main.find_child("HUD", true, false)


func _item(id: String) -> ItemData:
	return load("res://data/items/%s.tres" % id) as ItemData


func _eat(id: String) -> bool:
	_stash().call("add", _item(id), 1)
	return _state().call("eat_from_stash", _item(id))


func _go_down() -> void:
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	player().call("set_god_mode", true)


func test_glowing_moss_grows_on_every_floor() -> void:
	for data: FloorData in load("res://scenes/dungeon/abandoned_mine.gd").get("FLOORS"):
		var moss: int = 0
		for room_data: RoomData in data.rooms:
			var room: Node = room_data.scene.instantiate()
			for child: Node in room.find_children("*", "Pickup", true, false):
				if (child as Pickup).item.id == &"glow_moss":
					moss += (child as Pickup).count
			room.free()
		check(moss >= 1, "moss grows on floor %d (%d)" % [data.number, moss])
	check(_item("glow_moss").icon != null, "moss has an icon")


func test_moss_and_wings_follow_the_bag_rules() -> void:
	await start_main()
	var moss: ItemData = _item("glow_moss")
	var wing: ItemData = _item("bat_wing")
	await _go_down()
	level().call("spawn_pickup", moss, 2, player().global_position)
	await wait_physics(4)
	check_eq(_bag().call("count_of", moss), 2, "moss picked up into the bag")
	_bag().call("add", wing, 3)
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check_eq(_stash().call("count_of", moss), 2, "safe return stores moss")
	check_eq(_stash().call("count_of", wing), 3, "safe return stores bat wings")
	await _go_down()
	_bag().call("add", moss, 1)
	_bag().call("add", wing, 1)
	tree.root.get_node("EventBus").emit_signal("player_died")
	check_eq(_bag().call("count_of", moss), 0, "death loses bag moss")
	check_eq(_bag().call("count_of", wing), 0, "death loses bag wings")
	check_eq(_stash().call("count_of", moss), 2, "stash moss is kept")


func test_each_dish_lists_its_buff_in_the_cook_panel() -> void:
	await start_main()
	_stash().call("add", _item("glow_moss"), 2)
	var stove: Node = level().find_child("CookingStation", true, false)
	check_eq((stove.call("get_offered_recipes") as Array).size(), 1, "C4.1: day 1 the stove knows only the stew")
	GameState.world.set_flag(&"recipe_moss_tea")
	check_eq((stove.call("get_offered_recipes") as Array).size(), 2, "the tea scroll adds the tea")
	player().global_position = STOVE_POS
	await wait_physics(5)
	await tap(&"interact")
	var panel: Node = main.find_child("CookPanel", true, false)
	check_eq(panel.call("get_row_count"), 2, "stew + tea on the stove")
	check(not panel.call("is_button_enabled", 0), "stew missing mushrooms")
	check(panel.call("is_button_enabled", 1), "tea can be cooked with 2 moss")
	check_eq(panel.call("get_needs_text", 1), "Needs: 2 Glowing Moss (have 2)", "tea needs line")
	await cook_in_panel(1)
	check(stove.call("is_cooking"), "tea is cooking")
	await wait(2.5)
	check_eq(_stash().call("count_of", _item("glow_moss_tea")), 1, "tea in the stash")
	check_eq(_stash().call("count_of", _item("glow_moss")), 0, "moss used")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_cake"]:
		GameState.world.set_flag(flag)
	check_eq((stove.call("get_offered_recipes") as Array).size(), 4, "every mine scroll: four dishes (hotpot still hidden)")


func test_buff_texts() -> void:
	await start_main()
	check_eq(_item("mushroom_stew").get_buff_text(), "+2 max health", "stew")
	check_eq(_item("bat_wing_skewer").get_buff_text(), "+1 damage", "skewer")
	check_eq(_item("glow_moss_tea").get_buff_text(), "+20% move speed", "tea")
	check_eq(_item("moss_cake").get_buff_text(), "dodge ready 40% sooner", "cake")
	check_eq(_item("ember_hotpot").get_buff_text(), "+1 max health, heal 1 every 10 s in the mine", "hotpot")


func test_skewer_adds_damage_to_every_swing() -> void:
	await start_main()
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	check(_eat("bat_wing_skewer"), "ate the skewer")
	check_eq(_hud().call("get_food_icon_id"), &"bat_wing_skewer", "HUD shows the skewer icon")
	await _go_down()
	var hitbox: Node = player().get_node("WeaponPivot/Hitbox")
	player().call("attack_towards", Vector2.RIGHT)
	await wait(0.13)
	check_eq(hitbox.get("damage"), 3, "pickaxe 2 + 1")


func test_tea_makes_the_player_faster() -> void:
	await start_main()
	var base: float = (player().get("data") as Resource).get("max_speed")
	check(_eat("glow_moss_tea"), "ate the tea")
	Input.action_press(&"movement_right")
	await wait(0.4)
	var speed: float = player().velocity.length()
	Input.action_release(&"movement_right")
	check(absf(speed - base * 1.2) < 1.0, "speed is +20%% (%.1f vs base %.1f)" % [speed, base])


func test_cake_shortens_the_dodge_cooldown() -> void:
	await start_main()
	var base: float = (player().get("data") as Resource).get("dodge_cooldown")
	check(_eat("moss_cake"), "ate the cake")
	check(player().call("dodge", Vector2.RIGHT), "dodged")
	var left: float = player().get("_dodge_cooldown_left")
	check(absf(left - base * 0.6) < 0.02, "cooldown is 60%% (%.2f vs %.2f)" % [left, base])


func test_hotpot_heals_in_the_mine_only() -> void:
	await start_main()
	var hotpot: ItemData = _item("ember_hotpot")
	check_eq(hotpot.buff_regen_interval, 10.0, "hotpot heals every 10 s")
	check_eq(hotpot.buff_max_health, 1, "hotpot also gives +1 max health")
	# Faster copy so the test does not wait 10 s.
	var quick: ItemData = hotpot.duplicate() as ItemData
	quick.buff_regen_interval = 0.3
	_state().call("_set_food_buff", quick)
	var health: HealthComponent = player().call("get_health")
	health.take_damage(1)
	var tavern_health: int = health.current_health
	await wait(0.6)
	check_eq(health.current_health, tavern_health, "no healing in the tavern")
	await _go_down()
	health = player().call("get_health")
	check_eq(health.max_health, 6, "+1 max health in the mine")
	health.take_damage(2)
	await wait(0.45)
	check_eq(health.current_health, 5, "healed 1 after the interval")
	check_eq(_hud().get("current_health"), 5, "HUD shows the heal")
	await wait(0.4)
	check_eq(health.current_health, 6, "healed to full")
	await wait(0.4)
	check_eq(health.current_health, 6, "never above max")


func test_one_meal_per_run_and_the_buff_ends_after_the_run() -> void:
	await start_main()
	check(_eat("glow_moss_tea"), "first meal")
	_stash().call("add", _item("moss_cake"), 1)
	check(not _state().call("can_eat", _item("moss_cake")), "a second meal is refused")
	check(not _state().call("eat_from_stash", _item("moss_cake")), "eat_from_stash refuses too")
	check_eq(_stash().call("count_of", _item("moss_cake")), 1, "cake not taken")
	check_eq(_state().call("get_food_speed_factor"), 1.2, "tea buff kept")
	await _go_down()
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(not _state().call("has_food_buff"), "buff gone after the run")
	check_eq(_hud().call("get_food_icon_id"), &"", "HUD food icon hidden")
	check(_state().call("can_eat", _item("moss_cake")), "can eat again")


func test_hotpot_unlocks_after_the_foreman() -> void:
	await start_main()
	var hotpot: RecipeData = load("res://data/recipes/ember_hotpot.tres")
	check(not hotpot.is_unlocked(), "locked on a new game")
	_stash().call("add", load("res://data/items/cave_mushroom.tres"), 2)
	_stash().call("add", _item("bat_wing"), 1)
	_stash().call("add", load("res://data/items/ember_coal.tres"), 2)
	var stove: Node = level().find_child("CookingStation", true, false)
	check(not stove.call("cook", hotpot), "cannot cook a locked recipe")
	player().global_position = STOVE_POS
	await wait_physics(5)
	await tap(&"interact")
	var panel: Node = main.find_child("CookPanel", true, false)
	check_eq(panel.call("get_row_count"), 1, "C4.1: the locked hotpot is hidden, not shown locked")
	panel.call("close")
	_state().call("record_foreman_kill", &"LETTER_FOREMAN")
	check(hotpot.is_unlocked(), "unlocked after the Foreman")
	await tap(&"interact")
	check_eq(panel.call("get_row_count"), 3, "stew + hotpot + the tart (the Foreman opens the forest; C5.1: glazed meat needs its scroll)")
	check(panel.call("is_button_enabled", 1), "hotpot can be cooked now")
	await cook_in_panel(1)
	check(stove.call("is_cooking"), "hotpot cooking")


func test_food_buff_is_saved_and_old_stew_saves_still_load() -> void:
	await start_main()
	check(_eat("moss_cake"), "ate the cake")
	var saves: Node = tree.root.get_node("SaveManager")
	check(saves.call("save_game"), "saved")
	check_eq(str(saves.call("read_save")["data"]["game_state"]["food_buff"]), "moss_cake", "food buff in the save")
	_state().call("start_new_game")
	check(not _state().call("has_food_buff"), "new game clears it")
	check_eq(_hud().call("get_food_icon_id"), &"", "HUD icon cleared")
	check_eq(saves.call("load_game"), 0, "load OK")
	check_eq((_state().get("food_buff") as ItemData).id, &"moss_cake", "cake buff loaded")
	check_eq(_hud().call("get_food_icon_id"), &"moss_cake", "HUD icon after load")
	write_save_text(JSON.stringify({"save_version": 2, "game_state": {"day": 3, "gold": 5, "equipped_weapon": "", "stash": [], "max_health_buff": 2}}))
	check_eq(saves.call("load_game"), 0, "old save loads")
	check_eq((_state().get("food_buff") as ItemData).id, &"mushroom_stew", "old buff becomes the stew")
	check_eq(_state().get("max_health_buff"), 2, "still +2 max health")
	check_eq(_hud().call("get_food_icon_id"), &"mushroom_stew", "HUD shows the stew icon")
	write_save_text(JSON.stringify({"save_version": 2, "game_state": {"day": 3, "gold": 5, "equipped_weapon": "", "stash": [], "food_buff": "no_such_dish"}}))
	check_eq(saves.call("read_save")["result"], 2, "unknown dish id is a corrupt save")
