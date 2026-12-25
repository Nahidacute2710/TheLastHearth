extends "res://tests/mini_boss_case.gd"
## D1: the Hollow Demolisher.


func test_demolisher_moves() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(70, 0)) as HollowDemolisher
	boss.set_target(player())
	_ready_maren(boss, Vector2(-75, 0))
	await _run(boss, &"set_keg")
	check_eq(boss.get_kegs().size(), 1, "a keg at his feet")
	await _run(boss, &"kick_keg")
	check(boss.get_kegs()[0].is_lit(), "kicked at her, burning")
	await wait(1.2)
	check(_lost() >= 1, "it reaches her")
	_ready_maren(boss, Vector2(-60, 0))
	await _run(boss, &"dynamite")
	await wait(1.4)
	check(_lost() >= 1, "dynamite")
	_ready_maren(boss, Vector2(-26, 0))
	await _run(boss, &"hammer")
	check_eq(_lost(), 1, "hammer up close")
	_ready_maren(boss, Vector2(-40, 0))
	for go: int in 3:  # a blast of his own still on its way may break it off
		if not level().find_children("*", "Rubble", true, false).is_empty():
			break
		boss.crack.mend(true)
		await _run(boss, &"blow_wall")
	check(_lost() >= 1, "the wall goes")
	check(level().find_children("*", "Rubble", true, false).size() >= 1, "and the room is another")
	for keg: PowderKeg in boss.get_kegs():
		keg.free()
	_ready_maren(boss, Vector2(-70, 0))
	await _run(boss, &"set_keg")
	await _run(boss, &"set_keg")
	boss.moves.start(boss.moves.get_move(&"light_chain"))
	await wait(boss.moves.windup_time() + 0.1)
	boss.set_physics_process(false)
	var kegs: Array[PowderKeg] = boss.get_kegs()
	check(kegs.size() >= 2 and kegs.all(func(keg: PowderKeg) -> bool: return keg.is_lit()), "every fuse burns")
	if not kegs.is_empty():
		kegs[0].free()
	await wait(2.4)
	check_eq(boss.get_kegs().size(), 0, "all gone off (one vanished midway)")


func test_demolisher_gets_his_powder_back() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(70, 0)) as HollowDemolisher
	boss.set_target(null)
	var maren: Player = player() as Player
	var worths: Array[float] = []
	boss.blasted.connect(func(worth: float) -> void: worths.append(worth))
	var hp: int = boss.get_health().current_health
	for i: int in 4:
		boss.crack.value = 0.0
		var keg: PowderKeg = PowderKeg.new()
		boss.get_parent().add_child(keg)
		keg.global_position = boss.global_position + Vector2(-45, 0)
		await wait_physics(2)
		maren.global_position = keg.global_position + Vector2(-30, 0)
		maren.set("_pointer", maren.get_canvas_transform() * boss.global_position)
		CombatArea.hit(keg.get_hurtbox(), 1, maren.global_position, 0.0, maren)
		if i == 0:
			await wait(0.35)
			check(boss.is_stunned() and boss.crack.value > 40.0, "a keg kicked into him cracks and stops him")
		await wait(0.9)
	check(boss.get_health().current_health < hp, "and hurts")
	check(worths.size() == 4 and worths[0] == 1.0 and worths[1] < 1.0 and worths[3] == 0.0, "less each time: %s" % [worths])
	boss.crack.habits.clear()
	boss.crack.value = 0.0
	boss.set_target(maren)
	_ready_maren(boss, Vector2(-60, 0))
	maren.get_guard().reset()
	maren.set("_pointer", maren.get_canvas_transform() * boss.global_position)
	boss.last_seen_position = maren.global_position
	boss.call("_change_state", Enemy.State.CHASE)
	boss.moves.start(boss.moves.get_move(&"dynamite"))
	for i: int in 120:
		await tree.physics_frame
		var sticks: Array[Node] = level().find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is DynamiteStick)
		if not sticks.is_empty() and (sticks[0] as Node2D).global_position.distance_to(maren.global_position) < 24.0:
			maren.get_guard().press()
			break
	await wait(0.7)
	check_eq(maren.get_guard().parries, 1, "the stick turned")
	check(boss.crack.value > 20.0 or boss.is_shattered(), "it went off in his hands")


func test_trip_mine_waits_for_a_foot() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(120, 0)) as HollowDemolisher
	boss.set_target(null)
	_ready_maren(boss, Vector2(-90, 0))
	var mine: TripMine = TripMine.new()
	boss.get_parent().add_child(mine)
	mine.global_position = player().global_position + Vector2(40, 0)
	await wait(1.0)
	check(not mine.is_triggered(), "quiet")
	player().global_position = mine.global_position
	await wait_physics(3)
	check(mine.is_triggered(), "stepped on")
	await wait(0.6)
	check_eq(_lost(), 1, "bang")
