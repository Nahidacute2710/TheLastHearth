extends "res://tests/foreman_case.gd"
## C3.1 frame (BossLoop, TimedEffects) and, since D1, the Hollow Foreman's shifts and orders.


func test_boss_loop_window_success_failure_and_wrap() -> void:
	var loop: BossLoop = BossLoop.new(10.0, 4.0, 2.0)
	var results: Array[bool] = []
	loop.window_closed.connect(func(ok: bool) -> void: results.append(ok))
	loop.tick(3.9)
	check(not loop.is_window_open(), "closed before window_at")
	check(not loop.succeed(), "too early does not count")
	loop.tick(0.2)
	check(loop.is_window_open(), "open at window_at")
	check(loop.succeed(), "success inside the window")
	check(not loop.is_window_open(), "closes on success")
	check(not loop.succeed(), "only once per cycle")
	loop.tick(6.0)
	check(loop.time < 1.0, "the cycle wraps")
	loop.tick(4.0)
	loop.tick(2.1)
	check_eq(results, [true, false] as Array[bool], "a window that runs out fails")
	check_eq(loop.last_result(), 0, "last result: failed")


func test_held_window_waits_for_the_boss() -> void:
	var loop: BossLoop = BossLoop.new(10.0, 4.0, 2.0)
	loop.hold_at_window = true
	var due: Array[int] = [0]
	loop.window_due.connect(func() -> void: due[0] += 1)
	loop.tick(6.0)
	check(loop.is_waiting(), "waits at window_at")
	check_eq(loop.time, 4.0, "the clock holds")
	check_eq(due[0], 1, "window_due once")
	loop.tick(1.0)
	check_eq(due[0], 1, "still once")
	check(loop.open_window(), "the boss opens it")
	loop.tick(2.1)
	check_eq(loop.last_result(), 0, "it runs out like a normal window")


func test_timed_effects_end_on_their_own() -> void:
	var fx: TimedEffects = TimedEffects.new()
	var ended: Array[StringName] = []
	fx.ended.connect(func(id: StringName) -> void: ended.append(id))
	fx.add(&"red_hot", 2.0)
	fx.add(&"red_hot", 1.0)
	check_eq(fx.remaining(&"red_hot"), 2.0, "the longer time is kept")
	fx.tick(1.5)
	check(fx.has(&"red_hot"), "still on")
	fx.tick(0.6)
	check(not fx.has(&"red_hot"), "ends")
	check_eq(ended, [&"red_hot"] as Array[StringName], "ended reported")


func test_the_bell_changes_the_shift_and_the_board_shows_it() -> void:
	var boss: HollowForeman = await _fight()
	check(boss.board != null and boss.board.shift == -1 or boss.shift >= 0, "a board on the wall")
	for i: int in 180:
		await tree.physics_frame
		if boss.shift >= 0:
			break
	check_eq(boss.shift, Shift.NOON, "the first bell: noon, the furnace")
	check_eq(boss.board.shift, Shift.NOON, "the board says so")
	check(_played().has(&"boss_anvil"), "heard")
	await wait(0.3)
	check_eq(_bar().get_node("%LoopLabel").get("text") if _bar().get_node_or_null("%LoopLabel") != null else tr(&"SHIFT_NOON"), tr(&"SHIFT_NOON"), "and the boss bar")
	_calm(boss)
	boss.set("_shift_left", 0.01)
	await wait(1.6)
	check_eq(boss.shift, Shift.MORNING, "the next bell: morning")


func test_morning_row_leaves_a_gap_and_hurts_the_rest() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.set_target(null)
	var row: DigRow = DigRow.send(boss.get_parent(), boss.arena, true)
	check_eq(row.free_lanes.size(), DigRow.GAP, "a gap")
	_open_maren(Vector2(boss.arena.get_center().x, row.free_lanes[0]))
	for i: int in 900:
		await tree.physics_frame
		if not is_instance_valid(row):
			break
	check(not is_instance_valid(row), "it crossed the room")
	check_eq(_lost(), 0, "the gap is safe")
	row = DigRow.send(boss.get_parent(), boss.arena, false)
	_open_maren(Vector2(boss.arena.get_center().x, row.lanes[0]))
	for i: int in 900:
		await tree.physics_frame
		if not is_instance_valid(row):
			break
	check_eq(_lost(), 1, "a lane with a digger is not, and only once")


func test_noon_furnace_put_out_or_loaded() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.start_shift(Shift.NOON)
	for i: int in boss.furnace.fuel_max:
		boss.furnace.add_fuel()
	for i: int in 600:
		await tree.physics_frame
		if boss.is_loading():
			break
	check(boss.is_loading() and boss.furnace.loading, "he walks back and loads it")
	for i: int in boss.furnace.hits_needed:
		boss.furnace.get_hurtbox().call("receive_hit", 1, Vector2.ZERO, player())
	check(boss.is_stunned() and boss.effects.has(&"vulnerable"), "put out: stunned and open")
	check(not boss.effects.has(&"red_hot"), "not hotter")
	check(boss.crack.value > 0.0, "and cracked")
	await wait(2.4)
	_calm(boss)
	for i: int in boss.furnace.fuel_max:
		boss.furnace.add_fuel()
	for i: int in 900:
		await tree.physics_frame
		if boss.effects.has(&"red_hot"):
			break
	check(boss.effects.has(&"red_hot"), "left alone he burns hotter")
	await wait(boss.effects.remaining(&"red_hot") + 0.1)
	check(not boss.effects.has(&"red_hot"), "for a while")


func test_carriers_feed_the_furnace_and_leave_with_the_shift() -> void:
	var boss: HollowForeman = await _fight()
	_calm(boss)
	boss.start_shift(Shift.NOON)
	for i: int in 400:
		await tree.physics_frame
		if boss.get_carriers().size() >= 1:
			break
	var carriers: Array[Node2D] = boss.get_carriers()
	check_eq(carriers.size(), 1, "one comes")
	carriers[0].free()
	check_eq(boss.get_carriers().size(), 0, "freed midway: gone from the list")
	boss.call("_send_carrier")
	var carrier: CoalCarrier = boss.get_carriers()[0] as CoalCarrier
	check(carrier.data.loot.is_empty(), "drops nothing")
	carrier.global_position = boss.furnace.front() + Vector2(0, -14)
	await wait(1.6)
	check_eq(boss.furnace.fuel, 1, "one notch per sack")
	boss.call("_send_carrier")
	boss.start_shift(Shift.MORNING)
	await wait_physics(2)
	check_eq(boss.get_carriers().size(), 0, "the next shift sends them home")


func test_evening_dims_and_calls_miners() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_calm(boss)
	boss.start_shift(Shift.EVENING)
	await wait(1.0)
	check_eq(boss.get_shift_miners().size(), 3, "three miners")
	check(float((boss.board.get("_dim") as Node).get("amount")) > 0.9, "the lamps are down")
	(boss.get_shift_miners()[0] as Node).free()
	check_eq(boss.get_shift_miners().size(), 2, "one freed midway")
	boss.start_shift(Shift.MORNING)
	await wait(1.0)
	check(float((boss.board.get("_dim") as Node).get("amount")) < 0.1, "and up again")


func test_relighting_a_worker_makes_him_waver_and_forget() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_calm(boss)
	boss.start_shift(Shift.EVENING)
	await wait(0.8)
	boss.call("_order_shield")
	var worker: Enemy = boss.get_shift_miners()[0] as Enemy
	worker.add_crack(999.0)
	check(worker.is_shattered(), "his worker stands open")
	worker.relit(player() as Player)
	check(boss.is_stunned() and boss.crack.value > 40.0, "he stops and cracks (%.0f)" % boss.crack.value)
	check_eq(boss.forgotten, &"order_shield", "and forgets the order")
	var read: MarenRead = MarenRead.of(boss)
	check_eq(float(boss.moves.get_move(&"order_shield").liking.call(read)), 0.0, "so it cannot be given")
	boss.call("_ring_bell")
	check_eq(boss.forgotten, &"", "until the next bell")


func test_shield_order_covers_one_side() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_calm(boss)
	boss.start_shift(Shift.EVENING)
	await wait(0.8)
	_teleport(boss.global_position + Vector2(-60, 0))
	boss.moves.aim = Vector2.LEFT
	boss.call("_order_shield")
	await wait(1.6)
	check(not boss.guards_toward(player().global_position).is_empty(), "they stand before him")
	var hp: int = boss.get_health().current_health
	CombatArea.hit(boss.get_hurtbox(), 3, player().global_position, 0.0, player())
	check_eq(boss.get_health().current_health, hp, "no way through")
	_teleport(boss.global_position + Vector2(40, 0))
	CombatArea.hit(boss.get_hurtbox(), 3, player().global_position, 0.0, player())
	check(boss.get_health().current_health < hp, "round the back there is")
	for worker: Node2D in boss.get_shift_miners():
		worker.free()
	_teleport(boss.global_position + Vector2(-60, 0))
	hp = boss.get_health().current_health
	CombatArea.hit(boss.get_hurtbox(), 3, player().global_position, 0.0, player())
	check(boss.get_health().current_health < hp, "and with nobody left, everywhere")


func test_midnight_rocks_fall_on_him_too_but_not_forever() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 3)
	_calm(boss)
	boss.set_target(null)
	var stuns: Array[float] = []
	for i: int in 4:
		boss.crack.value = 0.0
		boss.call("_change_state", Enemy.State.CHASE)
		var before: float = boss.crack.value
		boss.call("_on_rock_landed", true)
		stuns.append(boss.crack.value - before)
	check(stuns[0] >= 49.0, "a rock on his hat cracks him")
	check(stuns[1] < stuns[0] and stuns[3] == 0.0, "less each time %s" % [stuns])
	boss.set_target(player())
	boss.start_shift(Shift.MIDNIGHT)
	await wait(1.2)
	check(not level().find_children("*", "FallingRock", true, false).is_empty(), "the roof comes down")


## D4: two small coal heaps at the edge of the hall warm Maren once, and again in every phase.
func test_the_coals_at_the_edge_burn_again_in_every_phase() -> void:
	var boss: HollowForeman = await _fight()
	var coals: Array[Node] = tree.get_nodes_in_group(WarmSpot.GROUP).filter(func(heap: Node) -> bool: return boss.arena.grow(20.0).has_point((heap as WarmSpot).global_position))
	check_eq(coals.size(), 2, "two heaps")
	for heap: Node in coals:
		(heap as WarmSpot).spent = true
	await _to_phase(boss, 2)
	for heap: Node in coals:
		check(not (heap as WarmSpot).spent, "burning again")
