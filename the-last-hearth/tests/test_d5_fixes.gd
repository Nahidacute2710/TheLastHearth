extends "res://tests/test_case.gd"
## D5 (A): what the bot logs asked for: chains of leaps one can read, the Mother's sparks one at a time,
## warmth in her clearing, a word before the Foreman's door, wood in the Ruins, and the Bonfire Night
## that asks twice before it burns the next level's wood.

const WOOD_PATH: String = "res://data/items/ash_wood.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _spawned(path: String) -> Enemy:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	player().call("set_god_mode", true)
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	(level() as Level).add_enemy(enemy, player().global_position + Vector2(90, 0))
	await wait_physics(3)
	return enemy


func test_alpha_chains_can_be_read() -> void:
	var boss: AshAlpha = await _spawned("res://scenes/enemies/minibosses/ash_alpha.tscn") as AshAlpha
	for move: EnemyMove in boss.moves.moves:
		if String(move.id).begins_with("storm_") or String(move.id).begins_with("triple_"):
			check(move.windup * AshAlpha.FAST >= 0.4, "%s is announced for %.2f s in the fast phases" % [move.id, move.windup * AshAlpha.FAST])
	check(AshAlpha.HUNT_EVERY >= AshAlpha.HUNT_WARN + AshAlpha.HUNT_RUN + 0.1, "one run is over before the next is drawn")


func test_mother_sparks_come_one_at_a_time() -> void:
	check(MotherWisp.APART_WARN >= 0.9, "each spark is drawn long enough")
	check(MotherWisp.APART_EVERY >= 0.8, "and more than one hit's grace apart (0.8 s)")
	var room: Node = (load("res://scenes/dungeon/forest/floor_4/room_r4_06.tscn") as PackedScene).instantiate()
	check(room.find_child("Warmth1", true, false) != null, "coals to warm at in her clearing")
	room.free()


func _go_to_the_foremans_door() -> Array[String]:
	var said: Array[String] = []
	var bus: Node = tree.root.get_node("EventBus")
	var hear: Callable = func(line: String, _seconds: float) -> void: said.append(line)
	bus.connect("maren_spoke", hear)
	MineTravel.next_floor = 3
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	player().call("set_god_mode", true)
	var mine: AbandonedMine = level() as AbandonedMine
	player().global_position = mine.to_global((mine.rooms[mine.room_index_of(&"3-11")]["rect"] as Rect2).get_center())
	player().reset_physics_interpolation()
	await wait(0.6)
	bus.disconnect("maren_spoke", hear)
	return said


func test_an_unforged_weapon_gets_a_word_before_the_foreman() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var weapon: WeaponData = load("res://data/items/rusty_pickaxe.tres")
	_state().call("equip_weapon", weapon)
	check((await _go_to_the_foremans_door()).has(tr(&"MAREN_FORGE_FIRST")), "she thinks of the forge")
	_state().call("upgrade_weapon", weapon, true)
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(not (await _go_to_the_foremans_door()).has(tr(&"MAREN_FORGE_FIRST")), "not with a forged weapon")


func test_ruins_give_a_little_wood() -> void:
	var found: int = 0
	for path: String in ["floor_1/room_v1_10", "floor_2/room_v2_03", "floor_3/room_v3_11", "floor_5/room_v5_07"]:
		var room: Node = (load("res://scenes/dungeon/ruins/%s.tscn" % path) as PackedScene).instantiate()
		for vein: Node in room.find_children("Timber*", "", true, false):
			check_eq((vein as OreVein).loot.item.id, &"ash_wood", "%s gives Ash Wood" % path)
			found += 1
		room.free()
	check_eq(found, 4, "four burnt timbers in the Ruins")


func test_bonfire_asks_twice_before_it_burns_the_next_level() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", _state().get("FOREST_AREA"))
	while int(_state().get("hearth_level")) < 7:
		_state().call("kindle_hearth", true)
	_state().call("unlock_area", &"ashen_ruins")
	(_state().get("world") as WorldFlags).set_flag(&"root_coal_shard")
	var stash: Inventory = _state().get("stash")
	_state().call("add_gold", 200)
	stash.add(load(WOOD_PATH), 15)
	level().find_child("HearthFlame", true, false).get_node("Interactable").call("interact", player())
	await tree.process_frame
	var panel: HearthPanel = main.find_child("HearthPanel", true, false) as HearthPanel
	check(panel.get_bonfire_text().contains("level 8"), "it says what the wood is for: %s" % panel.get_bonfire_text())
	panel.press_bonfire()
	check_eq(stash.count_of(load(WOOD_PATH)), 15, "the first press burns nothing")
	check_eq(panel.get_bonfire_button_text(), "Burn it anyway", "it asks")
	panel.press_bonfire()
	check_eq(stash.count_of(load(WOOD_PATH)), 9, "the second one burns it")
	stash.add(load(WOOD_PATH), 20)
	check_eq(int(_state().call("get_bonfire_shortfall")), -1, "with wood to spare there is nothing to ask")


## A hit on Maren gives her a breath: the Mother pauses and her children pause longer.
func test_the_mother_eases_off_after_a_hit() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	var maren: Player = player() as Player
	var mother: MotherWisp = (load("res://scenes/enemies/minibosses/mother_wisp.tscn") as PackedScene).instantiate() as MotherWisp
	(level() as Level).add_enemy(mother, maren.global_position + Vector2(90, 0))
	mother.moves.rest(60.0)  # nobody strikes before the blow of this test (she would still be blinking)
	await wait(1.2)
	mother._call_children()
	for child: AshWisp in mother.get_children_near():
		child.moves.rest(60.0)
	await wait(1.2)
	check(not mother.get_children_near().is_empty(), "a child is there")
	mother.moves._wait = 0.0
	for child: AshWisp in mother.get_children_near():
		child.moves._wait = 0.0
	var before: int = maren.get_health().current_health
	maren.get_hurtbox().receive_hit(1, Vector2.ZERO, mother)
	check_eq(maren.get_health().current_health, before - 1, "she was hit")
	for child: AshWisp in mother.get_children_near():
		check(child.moves._wait >= MotherWisp.EASE_CHILDREN - 0.1, "the child waits (%.2f)" % child.moves._wait)
	check(mother.moves._wait >= MotherWisp.EASE - 0.1, "and so does she")
