extends "res://tests/mini_boss_case.gd"
## D1: the Chain Overseer.


func test_overseer_moves_hit_where_they_warn() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	boss.set_target(player())
	for id: StringName in [&"lash", &"late_beat", &"ring", &"hook", &"bind", &"yank"]:
		_ready_maren(boss, Vector2(-60, 0))
		await _run(boss, id)
		check(_lost() >= 1, "%s hits her at 60 px" % id)
		await wait(0.3)
	_ready_maren(boss, Vector2(-14, 0))
	await _run(boss, &"ring")
	check_eq(_lost(), 0, "hugging him is safe from the ring")
	_ready_maren(boss, Vector2(-80, 0))
	await _run(boss, &"hook")
	await wait(0.35)
	check(player().global_position.distance_to(boss.global_position) < 55.0, "hooked and dragged in (%.0f px)" % player().global_position.distance_to(boss.global_position))
	_ready_maren(boss, Vector2(-60, 0))
	await _run(boss, &"fake_lash")
	check_eq(_lost(), 0, "a feint never hits")
	check(boss.get_move() != &"fake_lash", "it is over")
	_ready_maren(boss, Vector2(-60, 0))
	boss.moves.start(boss.moves.get_move(&"prop"))
	await wait(boss.moves.windup_time() + 0.1)
	check_eq(level().find_children("*", "FallingRock", true, false).size(), 3, "rocks on their way down")
	await wait(1.6)
	check(_lost() >= 1, "standing still under them hurts")


func test_overseer_parried_lash_wraps_him_and_wears_off() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(60, 0)) as ChainOverseer
	boss.set_target(player())
	var cracks: Array[float] = []
	for i: int in 4:
		_ready_maren(boss, Vector2(-60, 0))
		boss.crack.value = 0.0
		await _parry(boss, &"lash")
		cracks.append(boss.crack.value)
		if i == 0:
			check(boss.is_bound() and boss.is_stunned(), "bound by his own chain")
			check_eq(_lost(), 0, "unhurt")
			await wait(2.2)
		else:
			await wait(1.5)
	check(cracks[0] > 55.0, "deep crack: %s" % [cracks])
	check(cracks[1] < cracks[0] and cracks[2] < cracks[1], "less each time: %s" % [cracks])
	check(cracks[3] < 1.0, "the fourth does nothing: %s" % [cracks])


func test_overseer_yank_comes_from_behind_her() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(60, 0)) as ChainOverseer
	boss.set_target(player())
	_ready_maren(boss, Vector2(-60, 0))
	var maren: Player = player() as Player
	maren.set("_pointer", maren.get_canvas_transform() * boss.global_position)
	maren.get_guard().press()
	await wait(0.4)
	await _run(boss, &"yank")
	check_eq(_lost(), 1, "a guard toward him does not hold it")
	_ready_maren(boss, Vector2(-60, 0))
	maren.get_guard().reset()
	maren.set("_pointer", maren.get_canvas_transform() * (maren.global_position + Vector2(-60, 0)))
	maren.get_guard().press()
	await wait(0.4)
	await _run(boss, &"yank")
	check_eq(_lost(), 0, "a guard toward the end of the chain does")


func test_overseer_calls_the_shift_in_phase_2_and_lets_go_when_relit() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.2)
	await _run(boss, &"shift_call")
	await wait(0.6)
	check_eq(boss.get_minions().size(), 2, "two miners come")
	(boss.get_minions()[0] as Node).free()
	check_eq(boss.get_minions().size(), 1, "one gone: no trouble")
	boss.call("_after_relight", player())
	check((boss.get_minions()[0] as Enemy).is_stunned(), "reminded, he lets the others go")
