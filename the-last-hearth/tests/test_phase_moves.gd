extends "res://tests/mini_boss_case.gd"
## D2 (COMBAT_V2.md §8.3): each phase of a Mine mini-boss opens with something new, and what it
## leaves on the floor survives the boss (or the thing itself) going away midway (BUG-002).


func _to(boss: Enemy, ratio: float) -> void:
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * ratio))
	await wait(MiniBossRage.ROAR_TIME + 0.15)


func _lanes() -> Array[Node]:
	return level().find_children("*", "LaneStrike", true, false)


func test_overseer_drags_chains_then_whirls() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	boss.set_target(player())
	await _to(boss, 0.6)
	check_eq(boss.rage.phase, 2, "phase 2")
	check_eq(boss.get_move(), &"drag_chains", "opens with the chains")
	await wait(boss.moves.windup_time() + ChainOverseer.CHAIN_EVERY * 1.5)
	check(_lanes().size() >= 2, "chains lie ready across the room")
	(_lanes()[0] as Node).free()
	boss.get_health().take_damage(99999)
	await wait(0.4)
	check_eq(_lanes().size(), 0, "on his knees nothing lands any more")


func test_lane_strike_hits_what_it_shows() -> void:
	var boss: Enemy = await _spawn(OVERSEER, Vector2(150, 0))
	boss.set_physics_process(false)
	var maren: Player = player() as Player
	_ready_maren(boss, Vector2(-100, 0))
	var lane: LaneStrike = LaneStrike.across(boss, maren.global_position + Vector2(0, 30), Vector2.RIGHT, 200.0, 0.2)
	await wait(0.4)
	check_eq(_lost(), 0, "beside the strip: nothing")
	check(lane.has_landed(), "landed")
	LaneStrike.across(boss, maren.global_position, Vector2.RIGHT, 200.0, 0.2)
	await wait(0.4)
	check_eq(_lost(), 1, "on it: one")
	await wait(0.5)
	check_eq(_lanes().size(), 0, "and it goes away")


func test_overseer_phase_3_alternates_out_and_in() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(60, 0)) as ChainOverseer
	boss.set_target(player())
	await _to(boss, 0.6)
	await _to(boss, 0.3)
	check_eq(boss.rage.phase, 3, "phase 3")
	var seen: Array[StringName] = []
	for i: int in 360:
		await tree.physics_frame
		if boss.get_move() != &"" and (seen.is_empty() or seen.back() != boss.get_move()):
			seen.append(boss.get_move())
	check(str(seen.slice(0, 3)) == str([&"whirl_out", &"whirl_in", &"whirl_last"]), "out, in, out (%s)" % str(seen))


func test_demolisher_brings_the_roof_down_then_rings_her_with_kegs() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(90, 0)) as HollowDemolisher
	boss.set_target(player())
	await _to(boss, 0.6)
	check_eq(boss.get_move(), &"cave_in", "phase 2 opens with the roof")
	await wait(boss.moves.windup_time() + 1.4)
	check(level().find_children("*", "FallingRock", true, false).size() >= 1, "rocks on their way")
	await wait(2.4)
	check(level().find_children("*", "Rubble", true, false).size() >= 1, "rubble stays as cover")
	for rock: Node in level().find_children("*", "FallingRock", true, false):
		rock.free()
	await _to(boss, 0.3)
	for i: int in 60:
		if boss.get_move() != &"":
			break
		await tree.physics_frame
	check_eq(boss.get_move(), &"cave_in", "phase 3 opens with the roof once more")
	(player() as Player).get_health().heal(20)
	for i: int in 400:
		if boss.get_move() == &"last_fuse":
			break
		await tree.physics_frame
	check_eq(boss.get_move(), &"last_fuse", "then his last fuse")
	await wait(boss.moves.windup_time() + 0.2)
	var lit: Array[PowderKeg] = boss.get_kegs().filter(func(keg: PowderKeg) -> bool: return keg.is_lit())
	check(lit.size() >= HollowDemolisher.FUSE_KEGS, "kegs all round, burning (%d)" % lit.size())
	await finish(boss)
	check_eq(boss.get_kegs().size() if is_instance_valid(boss) else 0, 0, "gone when he kneels")


func test_brood_wakes_the_nest_then_comes_up_three_times() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(80, 0)) as BroodMother
	boss.set_target(player())
	await _to(boss, 0.6)
	check_eq(boss.get_move(), &"lay", "phase 2: the nest wakes")
	await wait(1.4)
	check(boss.get_eggs().size() >= 2, "eggs")
	await _to(boss, 0.3)
	check_eq(boss.get_move(), &"burrow_one", "phase 3: under the floor")
	var times: int = 0
	var under: bool = false
	for i: int in 600:
		await tree.physics_frame
		if boss.is_hidden() and not under:
			times += 1
		under = boss.is_hidden()
		if boss.get_move() == &"burrow_last" and boss.state == Enemy.State.RECOVER:
			break
	check_eq(times, 3, "three times")
	check_eq(level().find_children("*", "LandingZone", true, false).size(), 0, "no ring left behind")
