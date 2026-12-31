extends "res://tests/test_case.gd"
## C1.6: the debug test room (` key): obstacles, armoured dummy, enemy keys, weapon/skill keys,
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
	debug.call("handle_debug_key", KEY_QUOTELEFT, false, false)
	await wait(0.8)


func _skill_hud() -> Control:
	return main.find_child("SkillHud", true, false) as Control


func test_f8_opens_the_room_with_dummy_obstacles_and_hud() -> void:
	await _enter()
	check_eq(router().get("current_level_id"), &"test_room", "` goes to the test room")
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
		check(room.handle_key(KEY_2 + i), "key %d" % (i + 2))
	await wait_physics(3)
	check(tree.get_nodes_in_group(&"enemies").size() >= before + 7, "an enemy of every kind")
	room.handle_key(KEY_0)
	await wait_physics(3)
	var left: Array[Node] = tree.get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check_eq(left.size(), 1, "0 clears all but the dummy")
	var first: WeaponData = _state().get("equipped_weapon")
	room.handle_key(KEY_G)
	check(_state().get("equipped_weapon") != first, "G swaps the weapon")
	for i: int in 4:
		room.handle_key(KEY_G)
	check(_state().call("owns_weapon", &"smith_hammer"), "every weapon owned")
	room.handle_key(KEY_T)
	check_eq((_state().get("skills") as SkillLoadout).unlocked.size(), SkillDB.all().size(), "T unlocks every skill")
	check_eq(_state().call("get_warmth"), 100, "and fills Warmth")
	check_eq(_skill_hud().call("get_shown_warmth"), 100, "HUD shows 100")
	check((_skill_hud().call("get_slot_state", 2) as Dictionary)["visible"], "slots appear on the HUD")


func test_pages_hold_every_mine_boss_worker_and_trap() -> void:
	await _enter()
	var room: TestRoom = _room()
	var help: Label = room.get_node("%Help") as Label
	var first: String = help.text
	room.handle_key(KEY_X)
	check(help.text != first and help.text.contains(tr(&"MINIBOSS_BROOD_MOTHER")), "page 2 named on screen")
	_body().call("set_god_mode", true)
	for i: int in 5:
		check(room.handle_key(KEY_2 + i), "Mine boss key %d" % (i + 2))
		await wait(0.6)
		var found: Array[Node] = tree.get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n != room.dummy and not n.is_queued_for_deletion())
		check(not found.is_empty(), "somebody came")
		room.handle_key(KEY_0)
		await wait_physics(3)
	room.handle_key(KEY_X)
	for i: int in 7:
		check(room.handle_key(KEY_2 + i), "trap key %d" % (i + 2))
	await wait(0.3)
	check_eq(tree.get_nodes_in_group(&"test_traps").size(), 7, "seven traps")
	check(not room.handle_key(KEY_9), "no eighth trap")
	room.handle_key(KEY_L)
	check_eq((_state().get("lunchbox") as Array).size(), 2, "two dishes")
	room.handle_key(KEY_0)
	await wait_physics(3)
	check_eq(tree.get_nodes_in_group(&"test_traps").size(), 0, "0 clears traps too")
	room.handle_key(KEY_X)
	check(help.text.contains(tr(&"MINIBOSS_LAMP_SNUFFER")), "page 4 holds the forest's mini-bosses")
	for i: int in 4:
		check(room.handle_key(KEY_2 + i), "forest boss key %d" % (i + 2))
		await wait(0.6)
		room.handle_key(KEY_0)
		await wait_physics(3)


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
	await wait(0.4)
	check(_body().use_special(Vector2.RIGHT), "and pressed again: she flies to the pickaxe")
	await wait(1.0)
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
	no_room_lock()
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
	no_room_lock()
	check(banner.get_queue().has(&"special") or banner.get_current() == &"special", "special-move hint on an expedition")
	check(banner.get_queue().has(&"charge") or banner.get_current() == &"charge", "charge hint with the hammer")
	_state().call("unlock_skill", &"coal_blast")
	await wait_physics(2)
	check(banner.get_queue().has(&"skills") or banner.get_current() == &"skills", "skills hint after the first unlock")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(banner.get_queue().has(&"altar") or banner.get_current() == &"altar", "altar hint in the tavern")

func test_debug_keys_avoid_editor_shortcuts() -> void:
	await start_main()
	var debug: Node = main.find_child("DebugTools", true, false)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var enemies_before: int = tree.get_nodes_in_group(&"enemies").size()
	# A game run from the editor hands plain F8/F9/F10 to the editor; F5–F12 must do nothing here.
	for key: Key in [KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12]:
		debug.call("handle_debug_key", key, false, false)
	await wait_physics(3)
	check_eq(router().get("current_level_id"), &"dungeon", "no plain F5–F12 key changes the level")
	check(not _body().is_dead(), "none kills Maren")
	check(not _body().is_god_mode(), "none toggles god mode")
	check_eq(tree.get_nodes_in_group(&"enemies").size(), enemies_before, "none spawns enemies")
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		debug.call("handle_debug_key", key, false, true)
	await wait_physics(3)
	check(tree.get_nodes_in_group(&"enemies").size() >= enemies_before + 4, "Ctrl+1–4 spawn miner, bats, thrower, beetle")
	debug.call("handle_debug_key", KEY_QUOTELEFT, false, true)
	check(_body().is_god_mode(), "Ctrl+` toggles god mode")
	debug.call("handle_debug_key", KEY_QUOTELEFT, false, true)
	debug.call("handle_debug_key", KEY_0, false, true)
	check(_body().is_dead(), "Ctrl+0 kills Maren")
	await wait(1.5)
	check_eq((main.find_child("HUD", true, false) as Node).get("current_health"), _body().get_health().current_health, "HUD follows the health")


func test_special_pressed_mid_swing_is_the_finisher_of_that_blow() -> void:
	await _enter()
	var room: TestRoom = _room()
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	_body().global_position = room.dummy.global_position + Vector2(-20, 8)
	_body().reset_physics_interpolation()
	await wait_physics(3)
	var attack: PlayerAttack = _body().get_attack()
	check(_body().attack_towards(Vector2.RIGHT), "a swing starts")
	_body().use_special(Vector2.RIGHT)
	check(not attack.has_buffered_special(), "not the special")
	await wait(0.3)
	check_eq(attack.last_finisher, 1, "the first finisher follows the blow")
	check_eq(attack.get_special().get_cooldown_ratio(), 0.0, "the special is still ready")
	_body().use_special(Vector2.RIGHT)
	check(attack.has_buffered_special() or attack.get_special().is_busy(), "pressed again in the finisher: the special waits its turn")


func test_special_buffer_expires_and_a_dodge_drops_it() -> void:
	await _enter()
	_state().call("equip_weapon", load("res://data/items/smith_hammer.tres"))
	await wait_physics(3)
	var attack: PlayerAttack = _body().get_attack()
	var hammer: WeaponData = _state().call("get_active_weapon")
	attack.open_follow_up(PlayerAttack.OPEN_PARRY, 1.0)  # an opening blow has no finisher
	_body().press_attack(Vector2.RIGHT)
	_body().release_attack(Vector2.RIGHT)
	check(attack.is_swinging(), "a slow swing starts")
	_body().use_special(Vector2.RIGHT)
	check(attack.has_buffered_special(), "pressed during the wind-up")
	attack.cancel_for_dodge()
	check(not attack.has_buffered_special(), "a dodge drops the buffered press")
	await wait(hammer.special_buffer + 1.0)
	check_eq(attack.get_special().get_cooldown_ratio(), 0.0, "the slam did not fire on its own")


func test_pickaxe_special_is_heavy_and_shakes_the_armoured_enemy() -> void:
	await _enter()
	var room: TestRoom = _room()
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	_body().global_position = room.dummy.global_position + Vector2(-20, 8)
	_body().reset_physics_interpolation()
	await wait_physics(3)
	var attack: PlayerAttack = _body().get_attack()
	check(_body().use_special(Vector2.RIGHT), "thrown")
	await wait(0.35)
	check(_body().use_special(Vector2.RIGHT), "flies to it")
	var shook: bool = false
	var broken_after: float = -1.0
	for frame: int in 30:
		await wait_physics(1)
		shook = shook or float(room.dummy.get("_shake_left")) > 0.0
		if broken_after < 0.0 and room.dummy.is_armor_broken():
			broken_after = (frame + 1) / 60.0
	check(broken_after > 0.0 and broken_after <= 0.3, "it comes down at once (%.2f s)" % broken_after)
	check(shook, "the armoured dummy shakes (no screen shake)")
	check_eq(attack.get_hit_stop_time(), 0.08, "a heavier hit-stop than a normal hit")
	await wait(0.6)
	attack.attack_towards(Vector2.RIGHT)
	await wait(0.15)
	check_eq(attack.get_hit_stop_time(), (_state().call("get_active_weapon") as WeaponData).hit_stop_time, "normal hits keep the weapon's hit-stop")


## D5: page 5 is the Cellar, page 6 the sounds.
func test_the_cellar_page_calls_everyone_from_down_there() -> void:
	await _enter()
	var room: TestRoom = level() as TestRoom
	room.page = 4
	(player() as Player).set_god_mode(true)
	for index: int in TestRoom.CELLAR_SCENES.size():
		var enemy: Enemy = room.spawn_from_page(4, index) as Enemy
		check(enemy != null, "%s comes" % TestRoom.CELLAR_SCENES[index])
		await wait(0.5)
		room.clear_enemies()
		await wait_physics(3)
	check_eq(TestRoom.PAGES[4].size(), TestRoom.CELLAR_SCENES.size(), "a key for each")


func test_the_sound_page_plays_everything_and_puts_it_back() -> void:
	await _enter()
	var room: TestRoom = level() as TestRoom
	var music: MusicDirector = main.get_node("Music") as MusicDirector
	var ambience: AmbiencePlayer = main.get_node("Ambience") as AmbiencePlayer
	while room.page != TestRoom.SOUND_PAGE:
		room.handle_key(KEY_X)
	for i: int in music.table.tracks.size():
		check(room.handle_key(KEY_2), "next piece")
		await wait_physics(2)
		check_eq(music.get_playing(), music.table.tracks[i].id, "it plays")
		check((room.find_child("Help", true, false) as Label).text.contains(String(music.table.tracks[i].id)), "and the help says which")
	room.handle_key(KEY_4)
	check(music.audition_fight, "the fight layer")
	room.handle_key(KEY_5)
	await wait_physics(2)
	check_eq(ambience.get_playing(), ambience.table.tracks[0].id, "a place")
	var played: Array[StringName] = (main.get_node("Audio") as AudioDirector).played
	room.handle_key(KEY_6)
	check_eq(played.back(), SfxLibrary.IDS[0], "a sound")
	room.handle_key(KEY_9)
	check(music.audition == &"" and ambience.audition == &"", "back to normal")
	check(not room.handle_key(KEY_B), "nothing plays: no other version to hear")
	room.handle_key(KEY_2)
	router().call("go_to", &"tavern")
	await wait(1.0)
	check(music.audition == &"", "and nothing is left when she goes home")
	check_eq(music.get_playing(), &"tavern_day", "the tavern sounds like the tavern")


## D7: seven pieces have two versions; the game itself knows only the one Thanh chose (D7.1).
func test_b_changes_between_the_two_versions_of_a_piece() -> void:
	await _enter()
	var room: TestRoom = level() as TestRoom
	var music: MusicDirector = main.get_node("Music") as MusicDirector
	var help: Label = room.find_child("Help", true, false) as Label
	while room.page != TestRoom.SOUND_PAGE:
		room.handle_key(KEY_X)
	var two: Array[StringName] = []
	for track: MusicTrack in music.table.tracks:
		room.handle_key(KEY_2)
		await wait_physics(2)
		if not room.handle_key(KEY_B):
			check(help.text.contains(tr("TESTROOM_ONLY_A")), "%s: the help says there is one" % track.id)
			continue
		two.append(track.id)
		await wait_physics(2)
		var letter: String = "a" if track.version == "b" else "b"
		check_eq(music.get_playing(), StringName(track.id + "_" + letter), "the other version plays")
		check(help.text.contains(tr("TESTROOM_HEARS_" + letter.to_upper())), "and the help says so")
		var other: MusicTrack = music.on_trial.find(StringName(track.id + "_" + letter))
		check_eq(other.has_fight_layer(), track.has_fight_layer(), "%s: the same layers" % track.id)
		var b: MusicTrack = track if track.version == "b" else other
		check(b.calm.ends_with("_b.ogg") and not (other if b == track else track).calm.ends_with("_b.ogg"), "%s: the letters are right" % track.id)
		var calm: float = (load(b.calm) as AudioStream).get_length()
		check(calm >= 120.0 and calm <= 180.0, "%s: two to three minutes (%.0f s)" % [track.id, calm])
		if other.has_fight_layer():
			check(absf((load(b.fight) as AudioStream).get_length() - calm) < 0.02, "%s: both layers as long" % track.id)
			room.handle_key(KEY_4)
			await wait_physics(2)
			check_eq(music.current_voice().fight_goal, 1.0, "the fight layer of the other")
		room.handle_key(KEY_B)
		await wait_physics(2)
		check_eq(music.get_playing(), track.id, "and back")
	check_eq(two, [&"tavern_day", &"tavern_night", &"mine", &"boss_foreman", &"boss_antler", &"boss_celebrant", &"breath_1"] as Array[StringName], "the seven")
	router().call("go_to", &"tavern")
	await wait(1.0)
	check(music.on_trial == null, "outside the test room there is only one")
	check_eq(music.get_playing(), &"tavern_day", "the game plays A")
