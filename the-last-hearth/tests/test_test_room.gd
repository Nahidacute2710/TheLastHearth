extends "res://tests/test_case.gd"
## C1.6: the debug test room (F8): obstacles, armoured dummy, enemy keys, weapon/skill keys,
## floating damage numbers, death refill. Also the C1 first-play hints.


func _state() -> Node:
	return tree.root.get_node("GameState")


func _room() -> TestRoom:
	return level() as TestRoom


func _body() -> Player:
	return player() as Player


func _enter() -> void:
	await start_main()
	var debug: Node = main.find_child("DebugTools", true, false)
	debug.call("handle_debug_key", KEY_F8, false, false)
	await wait(0.8)


func _skill_hud() -> Control:
	return main.find_child("SkillHud", true, false) as Control


func test_f8_opens_the_room_with_dummy_obstacles_and_hud() -> void:
	await _enter()
	check_eq(router().get("current_level_id"), &"test_room", "F8 goes to the test room")
	var room: TestRoom = _room()
	check(room.dummy != null and room.dummy.data.super_armor, "an armoured dummy stands there")
	check_eq(room.obstacles.size(), 6, "six skill obstacles")
	var kinds: Array[String] = []
	for obstacle: Node2D in room.obstacles:
		kinds.append(obstacle.scene_file_path.get_file().get_basename())
	check_eq(kinds, ["ash_veil", "cracked_wall", "illusory_wall", "hook_chasm", "ash_pit", "dry_roots"], "one of each")
	check(room.find_child("FireAltar", true, false) != null, "an altar to choose skills")
	check(_skill_hud().visible, "the Warmth bar shows (it counts as an expedition)")
	check(not (room.get_node("%Help") as Label).text.is_empty(), "key help on screen")


func test_keys_spawn_every_enemy_swap_weapons_and_unlock_skills() -> void:
	await _enter()
	var room: TestRoom = _room()
	var before: int = tree.get_nodes_in_group(&"enemies").size()
	for i: int in 7:
		check(room.handle_key(KEY_1 + i), "key %d" % (i + 1))
	await wait_physics(3)
	check(tree.get_nodes_in_group(&"enemies").size() >= before + 7, "an enemy of every kind")
	room.handle_key(KEY_0)
	await wait_physics(3)
	var left: Array[Node] = tree.get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check_eq(left.size(), 1, "0 clears all but the dummy")
	var first: WeaponData = _state().get("equipped_weapon")
	room.handle_key(KEY_R)
	check(_state().get("equipped_weapon") != first, "R swaps the weapon")
	for i: int in 4:
		room.handle_key(KEY_R)
	check(_state().call("owns_weapon", &"smith_hammer"), "every weapon owned")
	room.handle_key(KEY_T)
	check_eq((_state().get("skills") as SkillLoadout).unlocked.size(), SkillDB.all().size(), "T unlocks every skill")
	check_eq(_state().call("get_warmth"), 100, "and fills Warmth")
	check_eq(_skill_hud().call("get_shown_warmth"), 100, "HUD shows 100")
	check((_skill_hud().call("get_slot_state", SkillData.Slot.MOVE) as Dictionary)["visible"], "slots appear on the HUD")


func test_hits_show_floating_numbers_and_the_dummy_heals() -> void:
	await _enter()
	var room: TestRoom = _room()
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	_body().global_position = room.dummy.global_position + Vector2(-20, 8)
	_body().reset_physics_interpolation()
	await wait_physics(2)
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.2)
	check(room.damage_numbers_shown >= 1, "a damage number floats up")
	check(room.dummy.get_health().current_health < room.dummy.get_health().max_health, "the dummy took damage")
	await wait(3.3)
	check_eq(room.dummy.get_health().current_health, room.dummy.get_health().max_health, "healed after 3 s")
	room.spawn_enemy(4)  # the pack places its wolves, then frees itself
	await wait(0.3)
	var wolves: Array[Node] = tree.get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is AshWolf)
	check(not wolves.is_empty(), "pack members spawned")
	var shown: int = room.damage_numbers_shown
	(wolves[0] as Enemy).get_hurtbox().receive_hit(1, Vector2.ZERO, _body())
	check_eq(room.damage_numbers_shown, shown + 1, "pack members show numbers too")


func test_special_slot_shows_the_weapon_special_cooldown() -> void:
	await _enter()
	var room: TestRoom = _room()
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	await wait_physics(3)
	var state: Dictionary = _skill_hud().call("get_special_state")
	check(state["visible"], "a special slot with a weapon")
	check_eq(state["cooldown"], 0.0, "ready")
	_body().global_position = room.dummy.global_position + Vector2(-20, 8)
	_body().reset_physics_interpolation()
	await wait_physics(2)
	check(_body().use_special(Vector2.RIGHT), "special used")
	await wait(1.2)
	state = _skill_hud().call("get_special_state")
	check(state["cooldown"] > 0.0 and state["cooldown"] < 1.0, "the slot shades while it cools down (%s)" % state["cooldown"])
	check(room.dummy.is_armor_broken(), "Armor Break opened the dummy's armour")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(not (_skill_hud().call("get_special_state") as Dictionary)["visible"], "hidden in the tavern")


func test_no_damage_numbers_outside_the_test_room() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	check(level().find_children("*", "DamageNumber", true, false).is_empty(), "none in the mine")
	check(not (level() is TestRoom), "the mine is not the test room")


func test_dying_in_the_test_room_refills_health_and_keeps_the_day() -> void:
	await _enter()
	var day: int = _state().get("day")
	_body().get_health().take_damage(99)
	await wait(1.2)
	check_eq(router().get("current_level_id"), &"test_room", "still in the test room")
	check(not _body().is_dead(), "back on her feet")
	check_eq(_body().get_health().current_health, _body().get_health().max_health, "full health")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check_eq(_state().get("day"), day, "leaving the test room does not pass a day")


func test_c1_first_play_hints() -> void:
	await start_main()
	var banner: HintBanner = main.find_child("HintBanner", true, false) as HintBanner
	banner.clear()
	_state().call("equip_weapon", load("res://data/items/smith_hammer.tres"))
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	check(banner.get_queue().has(&"special") or banner.get_current() == &"special", "special-move hint on an expedition")
	check(banner.get_queue().has(&"charge") or banner.get_current() == &"charge", "charge hint with the hammer")
	_state().call("unlock_skill", &"coal_blast")
	await wait_physics(2)
	check(banner.get_queue().has(&"skills") or banner.get_current() == &"skills", "skills hint after the first unlock")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(banner.get_queue().has(&"altar") or banner.get_current() == &"altar", "altar hint in the tavern")
