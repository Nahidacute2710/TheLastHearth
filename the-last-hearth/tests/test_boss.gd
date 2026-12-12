extends "res://tests/test_case.gd"
## L4: the Hollow Foreman. Boss room always deepest with a warning gate; fights only in its room;
## slam / charge / summon with telegraphs; phase 2 under half health; HP bar; first-kill rewards.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SEED: int = 5


func _state() -> Node:
	return tree.root.get_node("GameState")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _toasts() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _bar() -> Node:
	return main.find_child("BossBar", true, false)


func _boss() -> HollowForeman:
	return level().get("boss") as HollowForeman


## Mine with seed SEED; the other enemies removed; player at the boss door.
func _at_boss_gate(god: bool = true) -> HollowForeman:
	await start_main()
	TranslationServer.set_locale("en")
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)  # C2: the Foreman is on floor 3
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowForeman:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", god)
	level().call("move_player_to_boss_gate")
	await wait_physics(3)
	return _boss()


func _arena_point(boss: HollowForeman, offset: Vector2) -> Vector2:
	return boss.arena.get_center() + offset


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


func test_boss_room_is_always_the_deepest_with_one_door() -> void:
	for seed_value: int in range(1, 300):
		var layout: MineLayout = MineLayout.generate(seed_value, 8, 4, 6)
		var boss: int = layout.boss_room
		check(boss > 0, "seed %d: has a boss room" % seed_value)
		if boss <= 0:
			continue
		check_eq(layout.templates[boss], MineLayout.BOSS_TEMPLATE, "seed %d: boss template" % seed_value)
		check_eq(layout.door_directions(boss).size(), 1, "seed %d: one door into the boss room" % seed_value)
		for i: int in layout.room_count():
			if i != boss:
				check(layout.depths[i] < layout.depths[boss], "seed %d: boss room is the deepest" % seed_value)
		check_eq(layout.deepest_room(), boss, "seed %d: deepest_room() is the boss room" % seed_value)


func test_gate_warns_and_the_boss_waits_outside_its_room() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	check(boss != null, "the boss is in the mine")
	var gate: BossGate = level().get("boss_gate")
	check(gate != null, "a gate marks the boss door")
	check(not boss.arena.has_point(player().global_position), "the gate is outside the boss room")
	_played().clear()
	var start: Vector2 = player().global_position
	_teleport(start + (gate.global_position - start).normalized() * 60.0)
	await wait(0.3)
	check(gate.has_warned(), "walking up to the door warns")
	check(_toasts().has("Heavy footsteps beyond this door. Turn back if you are not ready."), "warning toast")
	check(_played().has(&"boss_warning"), "warning horn")
	await wait(0.8)
	check_eq(boss.state, Enemy.State.IDLE, "the boss does not come out")
	check(not _bar().visible, "no boss bar yet")
	_teleport(start)
	await wait(0.3)
	check_eq(_toasts().count("Heavy footsteps beyond this door. Turn back if you are not ready."), 1, "warns once")


func test_entering_shows_the_bar_and_leaving_hides_it() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	var outside: Vector2 = player().global_position
	_teleport(_arena_point(boss, Vector2(-60, 40)))
	await wait(0.3)
	check(boss.is_engaged(), "the fight starts inside the room")
	check(_bar().visible, "boss bar shows")
	check_eq(_bar().call("get_name_text"), "The Hollow Foreman", "bar shows the boss name")
	check_eq(_bar().call("get_ratio"), 1.0, "full health")
	var full: int = boss.get_health().max_health
	boss.get_health().take_damage(full / 4)
	check_eq(_bar().call("get_ratio"), float(full - full / 4) / full, "bar follows the health")
	_teleport(outside)
	await wait(3.5)
	check(not boss.is_engaged(), "leaving the room ends the fight")
	check(not _bar().visible, "bar hides")
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ENEMY_HOLLOW_FOREMAN_NAME"), "Quản Đốc Rỗng", "Vietnamese name")


func test_slam_is_telegraphed_and_hurts_nearby() -> void:
	var boss: HollowForeman = await _at_boss_gate(false)
	_played().clear()
	_teleport(boss.global_position + Vector2(30, 0))
	# C3: a close move is a slam or a sweep at random; ask for the slam.
	boss.set("_queue", [{"attack": BossEnemy.Attack.SLAM, "windup": -1.0, "feint": false}] as Array[Dictionary])
	var marker: GroundMarker = boss.get_node("%GroundMarker")
	var saw_circle: bool = false
	for i: int in 120:
		await tree.physics_frame
		if boss.state == Enemy.State.WINDUP and boss.current_attack == HollowForeman.Attack.SLAM:
			saw_circle = saw_circle or (marker.visible and marker.get_circles().size() == 1)
		if _played().has(&"boss_slam"):
			break
	check(saw_circle, "a red circle shows the slam area")
	check(_played().has(&"boss_slam_windup"), "slam wind-up sound")
	check(_played().has(&"boss_slam"), "slam sound")
	await wait(0.2)
	check(int(player().call("get_health").get("current_health")) < 5, "the slam hurts the player in the circle")


func test_charge_into_a_wall_stuns_and_doubles_damage() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	# Far from the boss, against the room's left wall: the charge goes past and hits the wall.
	_teleport(Vector2(boss.arena.position.x + 4.0, boss.global_position.y))
	var line: Line2D = boss.get_node("%ChargeLine")
	var saw_line: bool = false
	var stunned: bool = false
	_played().clear()
	for i: int in 300:
		await tree.physics_frame
		saw_line = saw_line or line.visible
		if boss.is_stunned():
			stunned = true
			break
	check(saw_line, "the charge path is shown")
	check(_played().has(&"boss_charge_windup"), "charge wind-up sound")
	check(stunned, "charging into the wall stuns it")
	var before: int = boss.get_health().current_health
	boss.get_node("%Hurtbox").call("receive_hit", 2, Vector2(100, 0), player())
	check_eq(boss.get_health().current_health, before - 4, "double damage while stunned")
	check(boss.is_stunned(), "a hit does not end the stun (super armor)")


## C3: in phase 1 Coal Carriers come out of the side hatches and walk to the furnace; they drop
## nothing and never attack.
func test_coal_carriers_walk_to_the_furnace_without_loot() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	_teleport(_arena_point(boss, Vector2(-70, -40)))
	_played().clear()
	var fd: ForemanData = boss.data as ForemanData
	for i: int in int((fd.carrier_interval + 1.0) * 60.0):
		await tree.physics_frame
		if not boss.get_carriers().is_empty():
			break
	var carriers: Array[Node2D] = boss.get_carriers()
	check_eq(carriers.size(), 1, "one Coal Carrier after carrier_interval")
	check(_played().has(&"boss_summon"), "a sound when it comes out")
	if carriers.is_empty():
		return
	var carrier: CoalCarrier = carriers[0] as CoalCarrier
	check(carrier != null, "it is a Coal Carrier")
	check(carrier.data.loot.is_empty(), "carriers drop nothing")
	check_eq(carrier.target, boss.furnace, "it heads for the furnace")
	var start: float = carrier.global_position.distance_to(boss.furnace.front())
	await wait(1.0)
	check(is_instance_valid(carrier) and carrier.global_position.distance_to(boss.furnace.front()) < start, "it walks toward the furnace")


func test_phases_start_at_70_and_35_percent() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	_teleport(_arena_point(boss, Vector2(-70, -40)))
	await wait(0.2)
	_played().clear()
	var full: int = boss.get_health().max_health
	check_eq(full, 300, "300 health 🧪 (owner 2026-12-12: more health for the bosses)")
	check_eq(_bar().call("get_marks"), PackedFloat32Array([0.7, 0.35]), "the bar marks where phases start")
	boss.get_health().take_damage(full - int(full * 0.7) - 1)
	check_eq(boss.phase, 1, "phase 1 above 70 %")
	var before: Vector2 = player().global_position
	boss.get_health().take_damage(1)
	check_eq(boss.phase, 2, "phase 2 at 70 %")
	check(boss.is_transitioning(), "a short transition")
	check(boss.get_hurtbox().is_invulnerable(), "invulnerable during it")
	check(_played().has(&"boss_roar"), "roar")
	check(_toasts().has("NIGHT SHIFT! KEEP DIGGING!"), "the phase line")
	check(not boss.furnace.smashable, "the furnace is dragged to the wall")
	await wait_physics(4)
	check(player().global_position.distance_to(boss.global_position) > before.distance_to(boss.global_position), "the player is pushed away")
	await wait(2.2)
	check(not boss.is_transitioning(), "the transition ends")
	check(boss.call("_speed") > boss.data.move_speed, "faster in later phases")
	boss.get_health().take_damage(boss.get_health().current_health - int(full * 0.35))
	check_eq(boss.phase, 3, "phase 3 at 35 %")
	check(boss.furnace.broken, "the furnace breaks")
	check(_toasts().has("Deeper... the coal is down there... deeper!"), "the phase 3 line")


func test_first_kill_rewards_then_later_kills_coal_only() -> void:
	var boss: HollowForeman = await _at_boss_gate()
	_teleport(_arena_point(boss, Vector2(-70, 0)))
	await wait(0.3)
	var at: Vector2 = boss.global_position
	boss.get_health().take_damage(999)
	await wait(0.5)
	check(not _bar().visible, "bar hides when the boss dies")
	check(_state().get("foreman_defeated"), "defeat recorded")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_FOREMAN"), "a new letter part")
	check(_toasts().has("The Hollow Foreman falls. A folded letter page slips from his coat."), "first-kill toast")
	var coal: int = _coal_near(at)
	check(coal >= 19, "lots of coal on the first kill (%d)" % coal)
	check(_toasts().has("...we dug... what for, again?"), "its last words")
	check((_state().get("skills") as SkillLoadout).is_unlocked(&"fire_parry"), "first kill: the Fire Parry ember")
	check((_state().get("world") as WorldFlags).has(&"mem_mine_3"), "first kill: Memory Fragment 3")
	# Second time: a new mine, the boss again.
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)  # C2: the Foreman is on floor 3
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var again: HollowForeman = _boss()
	var letters: int = (_state().get("hearth_letters") as Array).size()
	at = again.global_position
	again.get_health().take_damage(999)
	await wait(0.5)
	coal = _coal_near(at)
	check(coal >= 4 and coal <= 5, "later kills: 4–5 coal (%d)" % coal)
	check_eq((_state().get("hearth_letters") as Array).size(), letters, "no new letter part")
	check(_toasts().has("The Hollow Foreman falls again. Only coal is left in the dust."), "later-kill toast")


func test_defeat_is_saved_and_reset_by_new_game() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	_state().call("record_foreman_kill", &"LETTER_FOREMAN")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check(not _state().get("foreman_defeated"), "new game: not defeated")
	check(not (_state().get("hearth_letters") as Array).has(&"LETTER_FOREMAN"), "new game: letter hidden")
	check_eq(saves.call("load_game"), 0, "load")
	check(_state().get("foreman_defeated"), "defeat from the save")
	TranslationServer.set_locale("en")
	var panel: Node = main.find_child("HearthPanel", true, false)
	panel.call("open")
	var texts: PackedStringArray = panel.call("get_letter_texts")
	panel.call("close")
	check(texts.has(tr(&"LETTER_FOREMAN")), "the hearth panel shows the foreman's letter part")


func test_debug_start_at_boss_gate() -> void:
	await start_main()
	AbandonedMineScript.set("start_at_boss_gate", true)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var gate: BossGate = level().get("boss_gate")
	check(player().global_position.distance_to(gate.global_position) < 130.0, "the player starts at the boss door")
	check(not AbandonedMineScript.get("start_at_boss_gate"), "the flag is used once")
	var key_gate: FloorGate = null
	var doorways: Dictionary = level().get("doorway_nodes")
	for link: FloorLink in doorways:
		if link.kind == FloorLink.Kind.KEY_GATE and (String(link.a) == "3-12" or String(link.b) == "3-12"):
			key_gate = doorways[link] as FloorGate
	check(key_gate != null and key_gate.is_open() and not key_gate.is_solid(), "the boss gate is already open on the first trip (C3.4: it stayed shut)")


func _coal_near(at: Vector2) -> int:
	var coal: int = 0
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup and (child as Pickup).item.id == &"ember_coal" and (child as Node2D).global_position.distance_to(at) < 40.0:
			coal += (child as Pickup).count
	return coal + int(_state().get("bag").call("count_of", load("res://data/items/ember_coal.tres")))
