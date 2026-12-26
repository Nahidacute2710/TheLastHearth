extends "res://tests/test_case.gd"
## D4: the Cellar under the inn (docs/redesign/CELLAR_ROOMS.md): how its door opens, both floors, the
## ash of the regulars, grey embers and cold bowls, the four lamps, the Echoes, the table laid for two.

const GUESTS: Dictionary[StringName, StringName] = {&"traveler": &"H1-02", &"miner": &"H1-03", &"hunter": &"H1-04", &"courier": &"H1-06"}


func _enter(number: int, spawn: StringName = &"entrance", clear: bool = true) -> HearthCellar:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_cellar_floor = number
	router().call("go_to", &"cellar", spawn)
	await wait(0.8)
	if clear:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if not enemy is TheBreath:
				enemy.remove_from_group(&"enemies")
				enemy.queue_free()
	await wait_physics(2)
	return level() as HearthCellar


func _in(cellar: HearthCellar, script_class: String, room_id: StringName) -> Node2D:
	var index: int = cellar.room_index_of(room_id)
	for node: Node in cellar.find_children("*", script_class, true, false):
		if cellar.room_index_at((node as Node2D).global_position) == index:
			return node as Node2D
	return null


func _put(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()
	await wait_physics(4)


func _save(count: int) -> void:
	for i: int in count:
		GameState.world.set_flag(StringName("worker_%s" % WorkerDb.IDS[i]))


func _toasts() -> String:
	return "\n".join(main.find_child("Toast", true, false).call("get_messages") as PackedStringArray)


func _hearth(to: int) -> void:
	GameState.unlock_area(GameState.FOREST_AREA, false)
	GameState.unlock_area(GameState.RUINS_AREA, false)
	GameState.world.set_flag(&"root_coal_shard")
	while GameState.hearth_level < to and GameState.kindle_hearth(true):
		pass
	check_eq(GameState.hearth_level, to, "hearth %d for this test" % to)


# --- the door -----------------------------------------------------------------------------------------

func test_the_stone_opens_with_hearth_eight_and_the_warm_wall() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var panel: CellarPanel = main.find_child("CellarPanel", true, false) as CellarPanel
	GameState.record_celebrant_kill()
	panel.open()
	var down: Button = _button(panel, "CELLAR_GO_DOWN")
	check(not down.visible, "nobody goes down yet")
	check(_text(panel).contains("Hearth level 8 (now %d)" % GameState.hearth_level), "it says which hearth it waits for")
	check(_text(panel).contains("somewhere in Vael"), "and that the other side is in Vael")
	panel.close()
	GameState.world.set_flag(CellarCrack.SEEN_WALL)
	panel.open()
	check(not down.visible and not _text(panel).contains("somewhere in Vael"), "the wall alone is not enough")
	panel.close()
	_hearth(8)
	panel.open()
	check(down.visible and not _button(panel, "CELLAR_GO_TABLE").visible, "open: down, no short way yet")
	check(down.has_focus(), "one press goes down")
	down.pressed.emit()
	await wait(0.8)
	check(not tree.paused and level() is HearthCellar, "Maren is in the Cellar")
	check_eq((level() as HearthCellar).floor_number, 1, "floor 1")
	check(player().global_position.distance_to((level() as HearthCellar).get_room_rect_global(0).get_center()) < 120.0, "at the foot of the stairs")


func test_the_short_way_to_the_table_once_she_sat_there() -> void:
	await start_main()
	GameState.record_celebrant_kill()
	GameState.world.set_flag(CellarCrack.SEEN_WALL)
	_hearth(8)
	GameState.world.set_flag(SupperTable.TABLE_FLAG)
	var panel: CellarPanel = main.find_child("CellarPanel", true, false) as CellarPanel
	panel.open()
	_button(panel, "CELLAR_GO_TABLE").pressed.emit()
	await wait(0.8)
	var cellar: HearthCellar = level() as HearthCellar
	check_eq(cellar.floor_number, 2, "floor 2")
	check_eq(cellar.get_room_id(cellar.room_index_at(player().global_position)), &"H2-07", "at the table")


func _button(panel: Control, key: String) -> Button:
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).text == key:
			return button as Button
	return null


func _text(panel: Control) -> String:
	var texts: PackedStringArray = []
	for label: Node in panel.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			texts.append(tr((label as Label).text))
	return " ".join(texts)


# --- floors -------------------------------------------------------------------------------------------

func test_sixteen_rooms_all_within_reach() -> void:
	var count: int = 0
	for number: int in [1, 2]:
		var cellar: HearthCellar = await _enter(number)
		count += cellar.rooms.size()
		for flag: StringName in [&"cellar_lamps"]:
			GameState.world.set_flag(flag)
		await wait(0.6)
		var map: RID = cellar.get_world_2d().navigation_map
		for index: int in cellar.rooms.size():
			var rect: Rect2 = cellar.get_room_rect_global(index)
			var goal: Vector2 = NavigationServer2D.map_get_closest_point(map, rect.get_center())
			var path: PackedVector2Array = NavigationServer2D.map_get_path(map, player().global_position, goal, true)
			check(path.size() > 0 and path[path.size() - 1].distance_to(goal) < 24.0, "%s can be walked to" % cellar.get_room_id(index))
	check_eq(count, 16, "sixteen rooms")


func test_the_way_home_and_the_way_down() -> void:
	var cellar: HearthCellar = await _enter(1)
	var door: Node2D = cellar.find_child("ExitPath", true, false) as Node2D
	check(door != null and cellar.get_room_id(cellar.room_index_at(door.global_position)) == &"H1-01", "home is up the stairs of the first room")
	var down: MineStairs = _in(cellar, "MineStairs", &"H1-08") as MineStairs
	check(down != null and down.going_down, "the last room leads down")
	cellar = await _enter(2)
	var up: MineStairs = cellar.find_child("ExitPath", true, false) as MineStairs
	check(up != null and not up.going_down, "from below, the stairs she came by lead up")


## The words of every reading, note and lamp exist in both languages.
func test_everything_that_can_be_read_has_words() -> void:
	var keys: Array[StringName] = [&"CELLAR_READ_TABLE", &"CELLAR_READ_BOWL", &"CELLAR_READ_BOWL_LIT", &"CALL_YSOLDE"]
	for number: int in [1, 2]:
		var cellar: HearthCellar = await _enter(number)
		for node: Node in cellar.find_children("*", "WallReading", true, false):
			keys.append((node as WallReading).text_key)
	for id: StringName in WorkerDb.IDS:
		keys.append(StringName("ECHO_" + String(id).to_upper()))
		keys.append(StringName("CALL_" + String(id).to_upper()))
	for id: StringName in GUESTS:
		for prefix: String in ["CELLAR_ASK_", "CELLAR_CLUE_", "CALL_"]:
			keys.append(StringName(prefix + String(id).to_upper()))
	for key: StringName in keys:
		for language: String in ["en", "vi"]:
			var text: StringName = TranslationServer.get_translation_object(language).get_message(key)
			check(text != &"", "%s in %s" % [key, language])
			check(not String(text).to_lower().contains("bà ngoại") and not String(text).to_lower().contains("grandm"), "%s keeps the secret" % key)


# --- the ash of the regulars ----------------------------------------------------------------------------

func test_a_guest_takes_his_dish_from_the_shelf_and_remembers_a_lamp() -> void:
	await _enter(1, &"entrance", false)
	for id: StringName in GUESTS:
		var guest: AshGuest = _in(level() as HearthCellar, "AshGuest", GUESTS[id]) as AshGuest
		check(guest != null and guest.guest_id == id, "%s waits in %s" % [id, GUESTS[id]])
		check(not guest.is_in_group(&"enemies"), "%s holds no door shut" % id)
	var guest: AshGuest = _in(level() as HearthCellar, "AshGuest", &"H1-02") as AshGuest
	player().call("set_god_mode", true)
	guest.call("_offer", player())
	check(_toasts().contains(tr(guest.customer.wanted_item.name_key)), "without it, she reads which dish it is")
	check(not GameState.world.has(AshGuest.flag_of(&"traveler")), "and nothing is remembered")
	GameState.lunchbox = [guest.customer.wanted_item] as Array[ItemData]
	GameState.stash.add(guest.customer.wanted_item, 1)
	check_eq(guest.dish_source(), &"lunchbox", "the lunch box first")
	var warm: int = GameState.get_warmth()
	guest.call("_offer", player())
	check(GameState.lunchbox.is_empty() and GameState.stash.count_of(guest.customer.wanted_item) == 1, "one dish, out of the box")
	check(GameState.world.has(AshGuest.flag_of(&"traveler")) and guest.is_dead(), "he remembers and is at rest")
	check(GameState.get_warmth() > warm, "it warms her")
	await wait(0.5)
	await _enter(1, &"entrance", false)
	check(_in(level() as HearthCellar, "AshGuest", &"H1-02") == null, "he does not come back")


func test_a_struck_guest_cannot_be_killed_only_relit() -> void:
	var cellar: HearthCellar = await _enter(1)
	var guest: AshGuest = _in(cellar, "AshGuest", &"H1-03") as AshGuest
	player().call("set_god_mode", true)
	await _put(guest.global_position + Vector2(24, 0))
	for i: int in 30:
		if guest.is_shattered():
			break
		guest.get_hurtbox().receive_hit(12, Vector2.ZERO, player())
		await wait_physics(12)
	check(not guest.is_dead(), "still standing")
	check(guest.is_shattered(), "blows open it, no more")
	guest.relit(player() as Player)
	check(GameState.world.has(AshGuest.flag_of(&"miner")), "relit counts as well as the dish")


## BUG-002 rule: the level may go away while it still speaks.
func test_leaving_in_the_middle_of_a_question() -> void:
	var cellar: HearthCellar = await _enter(1)
	var guest: AshGuest = _in(cellar, "AshGuest", &"H1-06") as AshGuest
	await _put(guest.global_position + Vector2(40, 0))
	guest.call("_plead")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(1.0)
	check(level().scene_file_path.contains("tavern"), "home, and nothing broke")


# --- embers and bowls -----------------------------------------------------------------------------------

func test_a_darting_ember_falls_into_a_cold_bowl() -> void:
	var cellar: HearthCellar = await _enter(1, &"entrance", false)
	var bowl: ColdBowl = _in(cellar, "ColdBowl", &"H1-03") as ColdBowl
	var ember: GreyEmber = null
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		if node is GreyEmber and cellar.room_index_at((node as Node2D).global_position) == cellar.room_index_of(&"H1-03"):
			ember = node as GreyEmber
	check(ember != null and not bowl.lit, "embers and a cold bowl")
	ember.global_position = bowl.global_position + Vector2(-6, 0)
	await wait_physics(3)
	check(not bowl.lit, "one that only drifts by is not caught")
	ember.get_hurtbox().receive_hit(1, Vector2(40, 0), player())
	await wait_physics(4)
	check(ember.is_dead() and bowl.lit, "knocked in: it burns again")
	player().call("get_health").call("take_damage", 2)
	var before: int = player().call("get_health").get("current_health")
	await _put(bowl.global_position + Vector2(0, 16))
	check(int(player().call("get_health").get("current_health")) > before and bowl.spent, "standing by it warms once")
	check(main.find_child("HUD", true, false).get("current_health") == player().call("get_health").get("current_health"), "the hearts show it")


# --- the four lamps -------------------------------------------------------------------------------------

func test_the_lamps_go_by_the_order_of_the_evening() -> void:
	var cellar: HearthCellar = await _enter(1)
	var puzzle: SequencePuzzle = _in(cellar, "SequencePuzzle", &"H1-07") as SequencePuzzle
	var spot: Dictionary[int, int] = {}
	for i: int in puzzle.part_symbols.size():
		spot[puzzle.part_symbols[i]] = i
	puzzle.use_part(spot[1])
	await wait(0.4)
	check_eq(puzzle.progress, 0, "the counter first is wrong")
	check(tree.get_nodes_in_group(&"enemies").any(func(node: Node) -> bool: return node is GreyEmber), "and embers come for it")
	for symbol: int in [0, 1, 2, 3]:
		puzzle.use_part(spot[symbol])
		await wait_physics(2)
	check(puzzle.is_solved() and GameState.world.has(&"cellar_lamps"), "door, counter, stove, stairs")


# --- Echoes --------------------------------------------------------------------------------------------

func test_three_people_home_make_one_echo_a_floor() -> void:
	var cellar: HearthCellar = await _enter(1)
	var altar: EchoAltar = _in(cellar, "EchoAltar", &"H1-04") as EchoAltar
	check_eq(altar.echoes_left(), 0, "nobody saved: murmurs only")
	altar.call("_use", player())
	check(not altar.is_listening() and _toasts().contains(tr(&"TOAST_ECHO_NONE")), "and she is told why")
	_save(7)
	check_eq(EchoAltar.echoes_per_floor(), 2, "seven people: two")
	player().call("get_health").call("take_damage", 3)
	altar.call("_use", player())
	await wait(EchoAltar.LISTEN_TIME + 0.3)
	check_eq(int(player().call("get_health").get("current_health")), int(player().call("get_max_health")), "all health back")
	check_eq(altar.echoes_left(), 1, "one left here")
	cellar = await _enter(2)
	altar = cellar.find_children("*", "EchoAltar", true, false)[0] as EchoAltar
	check_eq(altar.echoes_left(), 2, "the floor below has its own")


# --- the table -----------------------------------------------------------------------------------------

func test_falling_to_the_breath_costs_nothing_and_she_wakes_at_the_table() -> void:
	var cellar: HearthCellar = await _enter(2)
	GameState.bag.add(GameState.HEARTH_TABLE.cost_item, 5)
	var day: int = GameState.day
	await _put(cellar.boss.global_position + Vector2(0, 90))
	player().call("get_health").call("take_damage", 999)
	await wait(3.0)
	cellar = level() as HearthCellar
	check(cellar != null and cellar.floor_number == 2, "still below")
	check_eq(cellar.get_room_id(cellar.room_index_at(player().global_position)), &"H2-07", "at the table laid for two")
	check_eq(GameState.day, day, "no day is lost")
	check_eq(GameState.bag.count_of(GameState.HEARTH_TABLE.cost_item), 5, "nor anything she carried")
	check_eq(int(player().call("get_health").get("current_health")), int(player().call("get_max_health")), "rested")
	check(not tree.paused, "and nothing to click away")
	check(main.find_child("HUD", true, false).get("current_health") == player().call("get_max_health"), "the HUD shows full hearts")


func test_sitting_at_the_table_mends_her_and_fills_the_lunch_box() -> void:
	var cellar: HearthCellar = await _enter(2)
	var table: SupperTable = tree.get_first_node_in_group(&"supper_tables") as SupperTable
	GameState.lunchbox = [] as Array[ItemData]
	await _put(table.global_position + Vector2(0, 26))
	player().call("get_health").call("take_damage", 3)
	table.call("_use", player())
	check_eq(GameState.lunchbox.size(), GameState.LUNCH_SLOTS, "stew for the way")
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), int(player().call("get_max_health")), "whole again, on the HUD too")
	if bool(tree.paused):
		await tap(&"ui_cancel")
	GameState.lunchbox.clear()
	table.call("_use", player())
	check(GameState.lunchbox.is_empty(), "only once each time she comes")
	check(cellar.floor_number == 2, "still below")


func test_the_third_fall_brings_a_voice_down_the_stairs() -> void:
	var cellar: HearthCellar = await _enter(2)
	_save(1)
	for i: int in 3:
		await _put(cellar.boss.global_position + Vector2(0, 90))
		player().call("get_health").call("take_damage", 999)
		await wait(3.2)
		cellar = level() as HearthCellar
	check(bool(dialogue_box().call("is_open")), "somebody shouts down")
	check_eq(RoadAdvice.lifeline_room(), HearthCellar.LAST_ROOM, "and lends the rope for that room")


func test_other_rooms_still_cost_a_trip() -> void:
	var cellar: HearthCellar = await _enter(1)
	await _put(cellar.get_room_rect_global(cellar.room_index_of(&"H1-06")).get_center())
	player().call("get_health").call("take_damage", 999)
	await wait(4.0)
	check(level().scene_file_path.contains("tavern"), "home, like from every road")
