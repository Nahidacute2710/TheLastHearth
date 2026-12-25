extends "res://tests/foreman_case.gd"
## D1: the Hollow Foreman's own moves: what each one does, feints, the cart, walls, phases.


func test_he_has_at_least_nine_moves_and_picks_by_situation() -> void:
	var boss: HollowForeman = await _fight()
	var real: Array = boss.moves.moves.filter(func(move: EnemyMove) -> bool: return not move.feint)
	check(real.size() >= 9, "%d real moves" % real.size())
	check(boss.moves.moves.size() - real.size() >= 2, "and feints")
	await _to_phase(boss, 2)
	boss.set("_bell_due", false)
	var read: MarenRead = MarenRead.of(boss)
	read.distance = 40.0
	read.guarding = 0.0
	var plain: int = 0
	var held: int = 0
	for i: int in 200:
		boss.moves.history.clear()
		plain += int(boss.moves.choose(read).id == &"breath")
	read.guarding = 2.0
	for i: int in 200:
		held += int(boss.moves.choose(read).id == &"breath")
	check(held > plain + 15, "he breathes fire at someone who only guards (%d > %d)" % [held, plain])


func test_real_attacks_glint_and_feints_never_do() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.moves.breath = 9.0
	var glint: AttackGlint = boss.glint
	var before: int = glint.flashes
	await _run(boss, &"staff")
	check_eq(glint.flashes, before + 1, "a real blow glints")
	check(_played().has(&"boss_slam"), "and lands")
	_played().clear()
	await _run(boss, &"fake_charge")
	check_eq(glint.flashes, before + 1, "a feint never glints")
	check(not _played().has(&"boss_charge_windup"), "nor makes the sound of one")


func test_close_moves_and_breath_hurt_where_they_warn() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.moves.breath = 9.0
	for id: StringName in [&"staff", &"shovel", &"breath"]:
		_open_maren(boss.global_position + Vector2(-40, 0))
		await _run(boss, id)
		check_eq(_lost(), 1, "%s" % id)
		await wait(0.5)
	_open_maren(boss.global_position + Vector2(-40, 0))
	var maren: Player = player() as Player
	maren.get_guard().reset()
	maren.set("_pointer", maren.get_canvas_transform() * boss.global_position)
	maren.get_guard().press()
	await wait(0.4)
	await _run(boss, &"breath")
	check_eq(_lost(), 1, "no guard holds the breath")
	maren.get_guard().release()
	await wait(0.6)
	_open_maren(boss.global_position + Vector2(-40, 0))
	_ready_to_move(boss)
	boss.moves.start(boss.moves.get_move(&"breath"))
	await wait(boss.moves.windup_time() * 0.9)
	_teleport(boss.global_position + Vector2(10, 50))
	await wait(1.0)
	check_eq(_lost(), 0, "but stepping out of the cone does")


func test_coal_and_parried_lumps() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.moves.breath = 9.0
	_open_maren(boss.global_position + Vector2(-88, 0))
	await _run(boss, &"coal_fan")
	await wait(0.4)
	check(_lost() >= 1, "burning coal where she stood")
	await wait(3.0)
	_open_maren(boss.global_position + Vector2(-90, 0))
	_ready_to_move(boss)
	boss.moves.start(boss.moves.get_move(&"three_lumps"))
	await wait(boss.moves.windup_time() + 0.8)
	check_eq(int(boss.get("_lumps")), 3, "three of them")
	var hp: int = boss.get_health().current_health
	var lump: ThrownRock = (load("res://scenes/enemies/thrown_rock.tscn") as PackedScene).instantiate() as ThrownRock
	boss.get_parent().add_child(lump)
	lump.launch(boss.global_position + Vector2(-60, -6), Vector2.LEFT, HollowForeman.ROCK_DATA, boss)
	lump.reflect(player(), Vector2.RIGHT, 3)
	await wait(0.8)
	check(boss.get_health().current_health < hp, "one sent back hurts him")


func test_charge_into_a_wall_no_longer_stuns() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.moves.breath = 9.0
	_teleport(Vector2(boss.arena.position.x + 6.0, boss.global_position.y))
	var from: Vector2 = boss.global_position
	await _run(boss, &"charge")
	check(boss.global_position.distance_to(from) > 40.0, "he went (%.0f px)" % boss.global_position.distance_to(from))
	check(not boss.is_stunned(), "and stands on his feet")


func test_the_cart_runs_over_whoever_is_on_the_rails() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_calm(boss)
	boss.moves.breath = 9.0
	_open_maren(Vector2(boss.arena.get_center().x, boss.rails[0]))
	var maren: Player = player() as Player
	maren.set("_pointer", maren.get_canvas_transform() * (maren.global_position + Vector2(50, 0)))
	boss.set_target(player())
	boss.call("_send_cart")
	await wait(2.6)
	check_eq(_lost(), 2, "standing on the rails")
	_open_maren(Vector2(boss.arena.get_center().x, boss.rails[0] + 34.0))
	boss.call("_send_cart")
	await wait(2.6)
	check_eq(_lost(), 0, "beside them")
	boss.global_position = Vector2(boss.arena.get_center().x, boss.rails[0])
	boss.reset_physics_interpolation()
	boss.crack.value = 0.0
	boss.set_physics_process(false)
	var hp: int = boss.get_health().current_health
	boss.call("_send_cart")
	await wait(2.6)
	check(boss.get_health().current_health < hp and boss.crack.value > 30.0, "his own cart does not spare him")


func test_death_in_the_middle_of_everything_is_clean() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_calm(boss)
	boss.start_shift(Shift.EVENING)
	boss.call("_send_cart")
	boss.call("_send_row")
	boss.call("_order_shield")
	await wait(0.4)
	(boss.get_hazards()[0] as Node).free()
	await finish(boss)
	await wait(1.0)
	check(get_carts_and_rows().is_empty(), "nothing goes on without him")
	check((main.find_child("Audio", true, false).get("played") as Array).size() > 0, "ok")


func get_carts_and_rows() -> Array:
	var found: Array = level().find_children("*", "OreCartRun", true, false)
	found.append_array(level().find_children("*", "DigRow", true, false))
	return found


## D2: phases 2 and 3 open behind a ring of workers.
func test_foreman_opens_a_phase_behind_a_ring_of_workers() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	for i: int in 600:
		await tree.physics_frame
		if boss.get_move() == &"order_ring" and boss.state == Enemy.State.RECOVER:
			break
	await wait(1.6)
	check(boss.get_shift_miners().size() >= HollowForeman.RING_COUNT, "three workers")
	var closed: int = 0
	for turn: int in 40:  # they walk to their places
		closed = 0
		for i: int in 6:
			closed += 1 if not boss.guards_toward(boss.global_position + Vector2.from_angle(TAU * i / 6.0) * 40.0).is_empty() else 0
		if closed >= 4:
			break
		await wait(0.1)
	check(closed >= 4, "hardly a way round them (%d of 6 sides)" % closed)
	(boss.get_shift_miners()[0] as Node).free()
	await wait_physics(3)
	check(boss.get_shift_miners().size() >= 2, "one gone: a gap, no trouble")
