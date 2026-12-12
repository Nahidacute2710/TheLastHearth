extends "res://tests/test_case.gd"
## C3.1–C3.2: boss loop frame (BossLoop, TimedEffects, glint before real attacks only, boss bar
## marks + loop clock) and the Hollow Foreman's three loops with their temporary results.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SEED: int = 5


func _boss() -> HollowForeman:
	return level().get("boss") as HollowForeman


## Floor 3, other enemies removed, god-mode player inside the arena, fight started.
func _fight() -> HollowForeman:
	await start_main()
	TranslationServer.set_locale("en")
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowForeman:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	var boss: HollowForeman = _boss()
	_teleport(boss.arena.get_center() + Vector2(-90, -50))
	await wait_physics(4)
	return boss


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _bar() -> Node:
	return main.find_child("BossBar", true, false)


## Moves the boss to phase `number` and waits out the transition.
func _to_phase(boss: HollowForeman, number: int) -> void:
	var ratio: float = 0.7 if number == 2 else 0.35
	var full: int = boss.get_health().max_health
	boss.get_health().take_damage(boss.get_health().current_health - int(full * ratio))
	await wait(boss.data.get("transition_time") + 0.1)


# --- pure frame ----------------------------------------------------------------------------------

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


# --- glint, feints, HUD ----------------------------------------------------------------------------

func test_the_glint_comes_0_35_s_before_the_hit_and_stays_lit() -> void:
	check_eq(AttackGlint.LEAD, 0.35, "lead time (owner 2026-12-12: 0.15 s was too short)")
	var boss: HollowForeman = await _fight()
	var glint: AttackGlint = boss.glint
	boss.call("_start_slam", false)
	var windup: float = boss.call("_windup_time")
	check(windup > AttackGlint.LEAD, "the slam wind-up is longer than the lead")
	await wait(windup - AttackGlint.LEAD - 0.1)
	check_eq(glint.flashes, 0, "no glint yet early in the wind-up")
	await wait(0.2)
	check_eq(glint.flashes, 1, "the glint shows about 0.35 s before the hit")
	check(glint.is_showing() and glint.visible, "and is still lit")


func test_real_attacks_glint_and_feints_never_do() -> void:
	var boss: HollowForeman = await _fight()
	var glint: AttackGlint = boss.glint
	check(glint != null, "the boss has a glint")
	boss.call("_start_slam", false)
	await wait(boss.call("_windup_time") + 0.05)
	check_eq(glint.flashes, 1, "a real slam glints before it lands")
	check(_played().has(&"boss_ding"), "with its ding")
	await wait(2.0)
	var before: int = glint.flashes
	_played().clear()
	boss.set("_queue", [{"attack": BossEnemy.Attack.SLAM, "windup": -1.0, "feint": true}] as Array[Dictionary])
	boss.call("_start_next_queued")
	check(boss.is_feinting(), "the queued slam is a feint")
	await wait(boss.call("_windup_time") + 0.1)
	check_eq(glint.flashes, before, "a feint never glints")
	check(not _played().has(&"boss_slam_windup"), "and has no scrape sound")
	check(not _played().has(&"boss_slam"), "and never lands")


func test_boss_bar_shows_the_loop_clock() -> void:
	var boss: HollowForeman = await _fight()
	await wait(0.4)
	var clock: BossLoopClock = _bar().call("get_clock")
	check(clock.visible, "the loop clock shows")
	check_eq(clock.label_text, "Furnace", "phase 1 label")
	check(clock.progress > 0.0, "it runs")
	check(boss.loop != null and not boss.loop.is_window_open(), "window closed at the start")


# --- phase 1: furnace ------------------------------------------------------------------------------

func test_smashing_the_furnace_stuns_and_weakens_for_a_while() -> void:
	var boss: HollowForeman = await _fight()
	_fill_furnace(boss)
	for i: int in 400:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	check(boss.loop.is_window_open(), "the boss reached the furnace and loads it")
	check(boss.furnace.loading, "the furnace loads")
	check_eq(boss.current_attack, BossEnemy.Attack.LOAD, "loading is the boss's move")
	var hurt: HurtboxComponent = boss.furnace.get_hurtbox()
	for i: int in 3:
		hurt.receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check_eq(boss.loop.last_result(), 1, "3 hits put it out")
	check(boss.is_stunned(), "stunned")
	check(boss.is_armor_broken(), "no armor")
	check(boss.effects.has(&"vulnerable"), "takes more damage for a while")
	check(not boss.furnace.loading, "the furnace stops")
	var before: int = boss.get_health().current_health
	boss.get_hurtbox().receive_hit(2, Vector2.ZERO, player())
	check(before - boss.get_health().current_health >= 5, "stunned x2 and +50 %% (%d)" % (before - boss.get_health().current_health))
	await wait((boss.data as ForemanData).vulnerable_time + 0.2)
	check(not boss.effects.has(&"vulnerable"), "temporary: it wears off")


func test_an_armor_breaking_hit_puts_the_furnace_out_at_once() -> void:
	var boss: HollowForeman = await _fight()
	_fill_furnace(boss)
	for i: int in 400:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	var effects: HitEffects = HitEffects.new()
	effects.armor_break = 1.0
	boss.furnace.get_hurtbox().receive_hit(1, Vector2.ZERO, player(), effects)
	await wait_physics(2)
	check_eq(boss.loop.last_result(), 1, "one armor-breaking hit is enough")


func test_a_loaded_furnace_makes_the_boss_red_hot() -> void:
	var boss: HollowForeman = await _fight()
	_fill_furnace(boss)
	for i: int in 400:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	await wait(boss.loop.window_length + 0.2)
	check_eq(boss.loop.last_result(), 0, "left alone, the loading succeeds for the boss")
	check(boss.effects.has(&"red_hot"), "Red-Hot")
	check(boss.call("_speed") > boss.data.move_speed, "faster while red-hot")
	boss.call("_start_slam", false)
	await wait(boss.call("_windup_time") + 0.1)
	var zones: int = 0
	for hazard: Node2D in boss.get_hazards():
		if hazard is BurnZone:
			zones += 1
	check_eq(zones, 1, "a red-hot slam leaves burning floor")


## Three sacks of coal in: the fuel bar is full and the boss heads back to load.
func _fill_furnace(boss: HollowForeman) -> void:
	for i: int in boss.furnace.fuel_max:
		boss.call("_on_carrier_delivered")


func _wait_window(boss: HollowForeman) -> void:
	for i: int in 400:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break


func test_a_freed_carrier_leaves_the_list() -> void:
	var boss: HollowForeman = await _fight()
	boss.call("_send_carrier")
	boss.call("_send_carrier")
	var carriers: Array[Node2D] = boss.get_carriers()
	check_eq(carriers.size(), 2, "two carriers")
	carriers[0].queue_free()
	await wait_physics(2)
	check_eq(boss.get_carriers().size(), 1, "a freed carrier leaves the list (BUG-002)")


## C3 playtest (owner 2026-12-12): phase 1 must teach itself. Each carrier that reaches the furnace
## fills one notch of a 3-notch bar; only a full bar sends the boss to load (the window).
func test_each_delivered_sack_fills_one_notch_and_a_full_bar_opens_the_window() -> void:
	var boss: HollowForeman = await _fight()
	check_eq(boss.furnace.fuel_max, 3, "a 3-notch fuel bar")
	check_eq(boss.furnace.fuel, 0, "empty at the start")
	boss.loop.time = boss.loop.window_at + 0.5
	await wait(1.0)
	check(not boss.loop.is_window_open(), "no coal: the window waits however long")
	check(not boss.is_returning_to_furnace(), "and the boss does not go back")
	boss.call("_on_carrier_delivered")
	boss.call("_on_carrier_delivered")
	check_eq(boss.furnace.fuel, 2, "+1 notch per carrier that arrives")
	check(not boss.is_returning_to_furnace(), "not full yet")
	boss.call("_on_carrier_delivered")
	check(boss.furnace.is_full(), "three: full")
	check(boss.is_returning_to_furnace(), "full: the boss heads back to load")
	_played().clear()
	await _wait_window(boss)
	check(boss.loop.is_window_open(), "it loads: the window opens")
	check(boss.furnace.loading, "the furnace loads")
	check(_played().has(&"furnace_alarm"), "the window has its own sound")
	var prompt: WorldText = boss.get("_smash_prompt")
	check(prompt != null and is_instance_valid(prompt) and prompt.blink, "a blinking prompt over the furnace")
	check_eq(prompt.text if prompt != null else "", "SMASH THE FURNACE!", "the prompt line (EN)")
	check(prompt != null and prompt.global_position.y < boss.furnace.global_position.y, "above the furnace")
	for i: int in 3:
		boss.furnace.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check_eq(boss.loop.last_result(), 1, "smashed")
	check_eq(boss.furnace.fuel, 0, "a smash empties the bar")
	check(boss.furnace.is_bursting(), "a clear break burst")
	check(not is_instance_valid(prompt), "the prompt goes away")


func test_a_carrier_killed_on_the_way_drops_its_sack_and_adds_nothing() -> void:
	var boss: HollowForeman = await _fight()
	boss.call("_send_carrier")
	var carrier: CoalCarrier = boss.get_carriers()[0] as CoalCarrier
	check(carrier.has_sack(), "a carrier holds a big sack over its head")
	await wait(SummonSpot.RISE_TIME + 0.1)
	carrier.get_health().take_damage(99)
	await wait_physics(2)
	check(not carrier.has_sack(), "it drops the sack when killed")
	var dropped: int = 0
	for node: Node in carrier.get_parent().get_children():
		if node is CoalCarrier.DroppedSack:
			dropped += 1
	check_eq(dropped, 1, "the sack lies on the floor")
	await wait(1.0)
	check_eq(boss.furnace.fuel, 0, "no notch")


func test_carriers_keep_coming_until_the_bar_would_be_full() -> void:
	var boss: HollowForeman = await _fight()
	var fd: ForemanData = boss.data as ForemanData
	boss.call("_on_carrier_delivered")
	boss.call("_on_carrier_delivered")
	await wait(fd.carrier_interval * 3.0 + 0.3)
	check_eq(boss.get_carriers().size(), 1, "two notches in: only one more carrier comes")


## The first phase 1 of a save, Maren says where the boss draws its strength; never again.
func test_maren_hints_at_the_furnace_once_per_save() -> void:
	var boss: HollowForeman = await _fight()
	await wait_physics(3)
	check(_has_flag(HollowForeman.HINT_FLAG), "the hint is marked as said (saved story flag)")
	var lines: Array[String] = []
	for node: Node in player().get_children():
		if node is WorldText:
			lines.append((node as WorldText).text)
	check_eq(lines, ["He draws his strength from that furnace..."] as Array[String], "Maren thinks aloud over her head")
	boss.set("_hint_checked", false)
	for node: Node in player().get_children():
		if node is WorldText:
			node.free()
	await wait_physics(3)
	var again: int = 0
	for node: Node in player().get_children():
		if node is WorldText:
			again += 1
	check_eq(again, 0, "not again in the same save")


func _has_flag(flag: StringName) -> bool:
	return tree.root.get_node("GameState").call("has_flag", flag)


# --- phase 2: night shift --------------------------------------------------------------------------

func test_night_shift_call_and_back_hits() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	check_eq(boss.loop.time < 0.5, true, "the shift loop starts")
	for i: int in 300:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	check(boss.loop.is_window_open(), "after three anvil taps the window opens")
	check(_played().has(&"boss_anvil"), "anvil taps")
	check_eq(boss.get_shift_miners().size(), 4, "four miners come out")
	check(boss.is_on_podium(), "the boss stands on its podium")
	boss.global_position = boss.podium
	boss.reset_physics_interpolation()
	await wait_physics(2)
	var behind: Vector2 = boss.global_position - boss.get_facing() * 20.0
	_teleport(behind)
	for i: int in 3:
		boss.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
		await wait_physics(1)
	check_eq(boss.loop.last_result(), 1, "three hits on its back succeed")
	check(boss.is_stunned(), "dazed")
	check_eq(boss.shift_count, 2, "the next call brings only 2")


func test_miners_left_over_join_the_boss() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	for i: int in 300:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	var miners: Array[Node2D] = boss.get_shift_miners()
	miners[0].queue_free()
	await wait_physics(2)
	check_eq(boss.get_shift_miners().size(), 3, "a freed miner leaves the list (BUG-002)")
	await wait(boss.loop.window_length + 0.2)
	check_eq(boss.loop.last_result(), 0, "miners still standing: failed")
	check(boss.effects.has(&"night_shift"), "night shift: more combos and double charges until the next cycle")
	await wait_physics(2)
	check(boss.get_shift_miners().is_empty(), "the miners fell in line behind it")
	check(boss.effects.remaining(&"night_shift") <= boss.loop.cycle, "temporary")


func test_killing_the_whole_shift_succeeds() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	for i: int in 300:
		await tree.physics_frame
		if boss.loop.is_window_open():
			break
	for miner: Node2D in boss.get_shift_miners():
		(miner.call("get_health") as HealthComponent).take_damage(99)
	await wait_physics(3)
	check_eq(boss.loop.last_result(), 1, "all miners down in time")


# --- phase 3: cave-in ------------------------------------------------------------------------------

func _wait_rocks(boss: HollowForeman) -> Array[FallingRock]:
	var rocks: Array[FallingRock] = []
	for i: int in 600:
		await tree.physics_frame
		rocks.clear()
		for hazard: Node2D in boss.get_hazards():
			if hazard is FallingRock:
				rocks.append(hazard as FallingRock)
		if rocks.size() == 3:
			break
	return rocks


func test_a_rock_on_the_boss_stuns_it_and_drops_a_coal_lump() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 3)
	boss.loop.time = boss.loop.window_at - 0.05
	var rocks: Array[FallingRock] = await _wait_rocks(boss)
	check_eq(rocks.size(), 3, "a wall bash brings 3 rock shadows")
	check(boss.loop.is_window_open(), "the window is the fall time")
	# Hold the boss under the middle rock until it lands.
	for i: int in 400:
		boss.global_position = rocks[1].global_position if is_instance_valid(rocks[1]) else boss.global_position
		boss.velocity = Vector2.ZERO
		await tree.physics_frame
		if boss.loop.is_resolved():
			break
	check_eq(boss.loop.last_result(), 1, "a rock landed on it")
	check(boss.is_stunned(), "stunned")
	var chunks: int = 0
	for hazard: Node2D in boss.get_hazards():
		if hazard is WarmthChunk:
			chunks += 1
	check_eq(chunks, 1, "a coal lump falls off its chest")


func test_a_charge_through_a_shadow_brings_the_rock_down_at_once() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 3)
	boss.loop.time = boss.loop.window_at - 0.05
	var rocks: Array[FallingRock] = await _wait_rocks(boss)
	var rock: FallingRock = rocks[1]
	check(rock.time_left() > 1.0, "the rock is not due yet")
	boss.global_position = rock.global_position
	boss.current_attack = BossEnemy.Attack.CHARGE
	boss.state = Enemy.State.ATTACK
	await wait_physics(2)
	check(not is_instance_valid(rock), "the charge shook it down early")
	check_eq(boss.loop.last_result(), 1, "and it counts as a hit on the boss")


func test_missed_rocks_leave_rubble_and_thrown_rocks() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 3)
	boss.loop.time = boss.loop.window_at - 0.05
	var rocks: Array[FallingRock] = await _wait_rocks(boss)
	rocks[0].queue_free()
	for i: int in 400:
		# Keep the boss far from every shadow.
		boss.global_position = boss.arena.position + Vector2(20, 20)
		boss.velocity = Vector2.ZERO
		await tree.physics_frame
		if boss.loop.is_resolved():
			break
	check_eq(boss.loop.last_result(), 0, "all rocks missed (one freed midway)")
	var rubble: int = 0
	for hazard: Node2D in boss.get_hazards():
		if hazard is Rubble:
			rubble += 1
	check_eq(rubble, 3, "rubble on the floor")
	check(boss.effects.has(&"rock_throw"), "it throws rocks until the next cycle")


# --- C3 playtest fixes ---------------------------------------------------------------------------

func _thrown_rocks() -> Array[ThrownRock]:
	var rocks: Array[ThrownRock] = []
	for node: Node in level().find_children("*", "Node2D", true, false):
		if node is ThrownRock and not node.is_queued_for_deletion():
			rocks.append(node as ThrownRock)
	return rocks


## C3 playtest bug: the Foreman threw every rock the same way (Maren's position used as a direction).
func test_thrown_rocks_aim_at_maren_wherever_she_stands() -> void:
	var boss: HollowForeman = await _fight()
	var center: Vector2 = boss.arena.get_center()
	for offset: Vector2 in [Vector2(-90, 0), Vector2(90, 0), Vector2(0, -70)]:
		boss.global_position = center
		boss.velocity = Vector2.ZERO
		_teleport(center + offset)
		await wait_physics(2)
		for old: ThrownRock in _thrown_rocks():
			old.queue_free()
		await wait_physics(1)
		boss.call("_throw_rock")
		var rocks: Array[ThrownRock] = _thrown_rocks()
		check_eq(rocks.size(), 3, "a fan of 3 rocks")
		var middle: Vector2 = Vector2.ZERO
		for rock: ThrownRock in rocks:
			middle += rock.direction
		var to_maren: Vector2 = (boss.global_position + Vector2(0, -16)).direction_to(player().global_position)
		check(middle.normalized().dot(to_maren) > 0.95, "the fan is aimed at Maren at %s" % offset)


func test_thrown_rocks_lead_a_running_maren() -> void:
	var boss: HollowForeman = await _fight()
	var from: Vector2 = Vector2(0, 0)
	var runner: CharacterBody2D = player()
	runner.global_position = Vector2(100, 0)
	runner.velocity = Vector2(0, 80)
	var aim: Vector2 = ThrownRock.aim_at(from, runner, 150.0, 0.5)
	check(aim.y > 0.05, "aims a little ahead of where she runs")
	check(aim.x > 0.9, "but still mostly at her")
	runner.velocity = Vector2.ZERO
	check(boss != null, "boss present")


## C3 playtest bug: the night-shift miners came out at far hatches and never noticed Maren.
func test_called_miners_rise_near_maren_and_hunt_her_at_once() -> void:
	var boss: HollowForeman = await _fight()
	await _to_phase(boss, 2)
	_teleport(boss.arena.get_center() + Vector2(-60, -30))
	await wait_physics(2)
	boss.call("_call_shift")
	var miners: Array[Node2D] = boss.get_shift_miners()
	check(miners.size() >= 2, "miners called")
	var space: PhysicsDirectSpaceState2D = boss.get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 6.0
	for miner: Node2D in miners:
		var d: float = miner.global_position.distance_to(player().global_position)
		check(d >= 78.0 and d <= 122.0, "a miner comes up 80–120 px from Maren (%d)" % int(d))
		check(SummonSpot.is_free(space, miner.global_position, circle), "not inside a wall")
		check((miner as Enemy).is_rising(), "rising out of the ground")
	await wait(SummonSpot.RISE_TIME + 0.15)
	for miner: Node2D in boss.get_shift_miners():
		var enemy: Enemy = miner as Enemy
		check(not enemy.is_rising(), "risen")
		check(enemy.state != Enemy.State.IDLE, "hunting Maren right away (state %s)" % Enemy.State.keys()[enemy.state])
