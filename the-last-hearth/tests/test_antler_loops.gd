extends "res://tests/test_case.gd"
## C5.2: the Ash Antler's three looping phases (redesign/BOSSES.md §3): lanterns (relight → dim,
## four out → blazing), dead trees (lure the charge into one → stun, miss → second charge) and the
## burning forest (roll through or stand by a lit lantern → no armor, burned → 1 damage + Warmth
## frozen, shown on the HUD). Every loop teaches itself on screen (prompt, guide line, hint once);
## real hits glint, feints do not.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")


func _boss() -> AshAntler:
	return level().get("boss") as AshAntler


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		if not node.is_queued_for_deletion():
			lines.append((node as WorldText).text)
	return lines


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


## The boss clearing (R3-12), other enemies gone, Maren inside the arena so the fight starts.
func _fight(god: bool = true) -> AshAntler:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(&"ash_forest")
	AshForestScript.set("start_at_boss_gate", true)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is AshAntler:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", god)
	var boss: AshAntler = _boss()
	_teleport(boss.arena.get_center() + Vector2(-90, 0))
	boss.set("_summon_cooldown_left", 999.0)
	for i: int in 60:
		await tree.physics_frame
		if boss.is_engaged() and boss.loop != null and boss.arena_props != null:
			break
	return boss


## A point `distance` px from the Antler, toward the middle of the clearing (always inside it).
func _near(boss: AshAntler, distance: float) -> Vector2:
	var toward: Vector2 = boss.global_position.direction_to(boss.arena.get_center())
	if toward == Vector2.ZERO:
		toward = Vector2.LEFT
	return boss.global_position + toward * distance


func _to_phase(boss: AshAntler, number: int) -> void:
	var ratio: float = boss.data.get("phases")[number - 1].from_ratio
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * ratio))
	await wait(boss.data.get("transition_time") + 0.1)
	boss.set("_summon_cooldown_left", 999.0)


func _own_data(boss: AshAntler) -> AntlerData:
	var ad: AntlerData = (boss.data as AntlerData).duplicate()
	boss.data = ad
	boss.set("_ad", ad)
	boss.set("_boss", ad)
	return ad


## Moves the loop clock to its window so the next move is the loop move.
func _loop_due(boss: AshAntler) -> void:
	boss.loop.time = boss.loop.window_at - 0.01


func _wait_until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


func test_three_phases_290_health_and_loop_labels() -> void:
	var boss: AshAntler = await _fight()
	check_eq(boss.get_health().max_health, 290, "290 health 🧪 (BOSSES.md §3, tuned by the boss bot)")
	var phases: Array = boss.data.get("phases")
	check_eq(phases.size(), 3, "three phases")
	check_eq([phases[1].from_ratio, phases[2].from_ratio], [0.7, 0.35], "at 70 % and 35 %")
	var bar: Node = main.find_child("BossBar", true, false)
	check_eq(bar.call("get_marks"), PackedFloat32Array([0.7, 0.35]), "the bar marks both")
	await wait(0.2)
	check_eq((bar.call("get_clock") as BossLoopClock).label_text, "Lanterns", "loop label: Lanterns")
	await _to_phase(boss, 2)
	check_eq(boss.phase, 2, "phase 2")
	await wait(0.2)
	check_eq((bar.call("get_clock") as BossLoopClock).label_text, "Dead trees", "loop label: Dead trees")
	await _to_phase(boss, 3)
	check_eq(boss.phase, 3, "phase 3")
	await wait(0.2)
	check_eq((bar.call("get_clock") as BossLoopClock).label_text, "Fire ring", "loop label: Fire ring")


func test_arena_has_six_lit_lanterns_and_four_dry_trees() -> void:
	var boss: AshAntler = await _fight()
	var lanterns: Array[Lantern] = boss.arena_props.get_lanterns()
	check_eq(lanterns.size(), 6, "six lanterns around the clearing")
	check_eq(boss.arena_props.lit_lanterns().size(), 6, "all lit at the start")
	check_eq(boss.arena_props.standing_trees().size(), 4, "four dry trees")
	var fog: AshFog = level().call("get_fog") as AshFog
	await wait_physics(2)
	for lantern: Lantern in lanterns:
		check(boss.arena.grow(4.0).has_point(lantern.global_position), "inside the arena")
		check(fog.is_point_lit(lantern.global_position + Vector2(20, 0)), "each lit lantern lights the fog around it")
		check(lantern.is_in_group(&"lanterns"), "Root Torch can relight it (group lanterns)")


func test_roar_puts_out_two_and_relighting_both_dims_the_antlers() -> void:
	var boss: AshAntler = await _fight()
	_played().clear()
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.current_attack == BossEnemy.Attack.CALL, 120), "it roars")
	var flashes: int = boss.glint.flashes
	check(await _wait_until(func() -> bool: return boss.loop.is_window_open(), 120), "the window opens after the roar")
	check_eq(boss.glint.flashes, flashes, "a roar is not a hit: no glint")
	var dark: Array[Lantern] = boss.arena_props.dark_lanterns()
	check_eq(dark.size(), 2, "two lanterns go out")
	check(_played().has(&"lantern_snuff"), "hiss sound")
	check_eq(_texts().count("RELIGHT THE LANTERNS!"), 2, "a prompt over each dark lantern")
	check_eq(boss.arena_props.guide, AntlerArena.Guide.LANTERNS, "a dotted trail to the nearest one")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_LANTERNS"), "Maren's hint the first time, on the bottom band")
	var fog: AshFog = level().call("get_fog") as AshFog
	await wait_physics(2)
	check(not (fog.get("_lights") as Dictionary).has(StringName("antler_lantern_%d" % boss.arena_props.get_lanterns().find(dark[0]))), "a dark lantern gives no light")
	var speed: float = boss.call("_speed")
	for lantern: Lantern in dark:
		lantern.get_node("Interactable").emit_signal("interacted", player())
	await wait_physics(2)
	check(boss.is_dim(), "both relit: the antlers dim")
	check(boss.is_armor_broken(), "no armor")
	check(float(boss.call("_speed")) < speed, "slower")
	check(float(boss.call("_damage_factor")) > 1.0, "takes more damage")
	check(_played().has(&"antler_dim"), "dim sound")
	check(not _texts().has("RELIGHT THE LANTERNS!"), "the prompts go")
	check_eq(boss.arena_props.guide, AntlerArena.Guide.NONE, "and the trail")
	check_eq(boss.arena_props.lit_lanterns().size(), 6, "all six lit again")
	await wait(6.2)
	check(not boss.is_dim(), "only for a while (until the next cycle)")


func test_four_dark_lanterns_set_the_antlers_blazing() -> void:
	var boss: AshAntler = await _fight()
	var ad: AntlerData = _own_data(boss)
	boss.data.get("phases")[0].loop_window = 0.5
	_loop_due(boss)
	await _wait_until(func() -> bool: return boss.loop.is_window_open(), 120)
	boss.loop.window_length = 0.5
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	boss.arena_props.snuff(2, rng)
	check_eq(boss.arena_props.dark_lanterns().size(), 4, "four out")
	var fog: AshFog = level().call("get_fog") as AshFog
	var sight: float = fog.get_vision_radius()
	_played().clear()
	check(await _wait_until(func() -> bool: return boss.is_blazing(), 60), "window missed with four out: Blazing Antlers")
	check(_played().has(&"antler_blaze"), "blaze sound")
	await wait_physics(2)
	check(fog.get_vision_radius() < sight * 0.8, "thicker fog (%.0f → %.0f)" % [sight, fog.get_vision_radius()])
	check(await _wait_until(func() -> bool: return level().find_children("*", "ThrownRock", true, false).size() >= 3, 120), "ember bolts in three directions")
	await wait(ad.blaze_time + 0.2)
	check(not boss.is_blazing(), "only for a while")
	await wait_physics(2)
	check(is_equal_approx(fog.thickness_factor, 1.0), "the fog thins again")


func test_lure_into_a_dead_tree_fells_it_and_stuns() -> void:
	var boss: AshAntler = await _fight()
	await _to_phase(boss, 2)
	_played().clear()
	_teleport(_near(boss, 90.0))
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.is_luring(), 400), "the lure charge winds up")
	# Maren steps behind a tree while it aims (it follows her until the glint).
	var tree_node: DeadTree = boss.arena_props.standing_trees()[0]
	for other: DeadTree in boss.arena_props.standing_trees():
		if other.global_position.distance_to(boss.global_position) < tree_node.global_position.distance_to(boss.global_position):
			tree_node = other
	var through: Vector2 = boss.global_position.direction_to(tree_node.global_position)
	_teleport(tree_node.global_position + through * 26.0)
	check(boss.loop.is_window_open(), "the window is the wind-up")
	check(_texts().has("LURE IT INTO A DEAD TREE!"), "prompt over the Antler")
	check_eq(boss.arena_props.guide, AntlerArena.Guide.TREES, "dotted lines through each tree")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_TREES"), "Maren's hint the first time, on the bottom band")
	var flashes: int = boss.glint.flashes
	check(await _wait_until(func() -> bool: return boss.is_stunned(), 180), "it charges into the tree: stunned")
	check(boss.glint.flashes > flashes, "the real charge glinted first")
	check(not tree_node.standing, "the tree falls")
	check(_played().has(&"tree_fall"), "crack and crash")
	check_eq(boss.loop.last_result(), 1, "the loop counts it")
	var before: int = boss.get_health().current_health
	boss.get_hurtbox().receive_hit(2, Vector2.ZERO, player())
	check_eq(boss.get_health().current_health, before - 4, "double damage while stunned")


func test_a_missed_lure_charges_again_at_once() -> void:
	var boss: AshAntler = await _fight()
	await _to_phase(boss, 2)
	# Maren to the side of the Antler, with no tree in the way.
	for tree_node: DeadTree in boss.arena_props.standing_trees():
		tree_node.global_position += Vector2(0, -400)
	_teleport(_near(boss, 70.0))
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.is_luring(), 400), "the lure charge winds up")
	check(await _wait_until(func() -> bool: return boss.loop.is_resolved(), 180), "the lure charge ends")
	check_eq(boss.loop.last_result(), 0, "missed")
	check(await _wait_until(func() -> bool: return boss.state == Enemy.State.WINDUP and boss.current_attack == BossEnemy.Attack.CHARGE, 60), "a second charge at once")


func test_fire_ring_rolled_through_drops_armor() -> void:
	var boss: AshAntler = await _fight()
	await _to_phase(boss, 3)
	_teleport(_near(boss, 80.0))
	_played().clear()
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.get_ring() != null, 400), "it stomps and the ring spreads")
	check(_played().has(&"antler_ring"), "roaring fire sound")
	check(_texts().has("ROLL THROUGH THE FIRE RING!"), "prompt at Maren")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_FIRE_RING"), "Maren's hint the first time, on the bottom band")
	check(boss.loop.is_window_open(), "the window is open while it spreads")
	# Rolling: the hurtbox is invulnerable while the band passes.
	var hurtbox: HurtboxComponent = player().call("get_hurtbox")
	var rolled: bool = false
	for i: int in 300:
		var ring: FireRing = boss.get_ring()
		if ring == null:
			break
		if absf(ring.global_position.distance_to(player().global_position) - ring.radius) < 20.0 and not rolled:
			hurtbox.start_invulnerability(0.4)
			rolled = true
		await tree.physics_frame
	check(rolled, "Maren rolled as it reached her")
	check_eq(boss.loop.last_result(), 1, "it passed her: success")
	check(boss.is_armor_broken(), "the Antler loses its armor")


func test_fire_ring_burns_and_freezes_warmth_on_the_hud() -> void:
	var boss: AshAntler = await _fight(false)
	await _to_phase(boss, 3)
	_teleport(_near(boss, 80.0))
	GameState.set_warmth(10)
	var health: HealthComponent = player().call("get_health")
	var before: int = health.current_health
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.get_ring() != null, 400), "the ring comes")
	_teleport(boss.get_ring().global_position + boss.get_ring().global_position.direction_to(boss.arena.get_center()) * 70.0)
	check(await _wait_until(func() -> bool: return boss.get_ring() == null, 300), "the ring passes")
	check_eq(health.current_health, before - 1, "it burns Maren for 1")
	check_eq(boss.loop.last_result(), 0, "failed")
	check(GameState.is_warmth_frozen(), "Warmth frozen")
	check_eq(GameState.add_warmth(5), 0, "kills and hits add no Warmth while frozen")
	check_eq(GameState.get_warmth(), 10, "the bar does not fill")
	var hud: Node = main.find_child("SkillHud", true, false)
	check(hud != null and bool(hud.call("is_frozen_shown")), "the HUD bar shows it frozen")
	await wait_physics(1)
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), health.current_health, "HUD shows the health")
	await wait(5.2)
	check(not GameState.is_warmth_frozen(), "for 5 s only")
	check_eq(GameState.add_warmth(5), 5, "then it fills again")


func test_a_lit_lantern_is_an_island_from_the_ring() -> void:
	var boss: AshAntler = await _fight(false)
	await _to_phase(boss, 3)
	var lantern: Lantern = boss.arena_props.lit_lanterns()[0]
	_teleport(lantern.global_position + lantern.global_position.direction_to(boss.arena.get_center()) * 14.0)
	var health: HealthComponent = player().call("get_health")
	var before: int = health.current_health
	_loop_due(boss)
	check(await _wait_until(func() -> bool: return boss.get_ring() != null, 400), "the ring comes")
	check(await _wait_until(func() -> bool: return boss.get_ring() == null, 400), "the ring passes")
	check_eq(health.current_health, before, "standing by a lit lantern: not burned")
	check_eq(boss.loop.last_result(), 1, "counts as a success")


func test_feint_lowers_the_antlers_without_a_glint_then_sweeps() -> void:
	var boss: AshAntler = await _fight()
	await _to_phase(boss, 2)
	var ad: AntlerData = _own_data(boss)
	ad.feint_chance = 1.0
	ad.combo_chance = 0.0
	boss.loop.running = false
	var feinted: bool = false
	for i: int in 400:
		if boss.state == Enemy.State.CHASE and boss.global_position.distance_to(player().global_position) < 100.0:
			_teleport(_near(boss, 120.0))
		await tree.physics_frame
		if boss.is_feinting():
			feinted = true
			break
	if not feinted:
		print("DEBUG feint: state=%d attack=%d d=%.0f q=%d" % [boss.state, boss.current_attack, boss.global_position.distance_to(player().global_position), boss.queued_moves()])
	check(feinted, "a feint charge")
	check((boss.get_node("%ChargeLine") as Line2D).visible, "with the charge line")
	var flashes: int = boss.glint.flashes
	await wait(boss.data.windup_time + 0.05)
	check_eq(boss.glint.flashes, flashes, "a feint never glints")
	check(await _wait_until(func() -> bool: return boss.current_attack == BossEnemy.Attack.SLAM, 90), "then a sweep")
	check(await _wait_until(func() -> bool: return boss.glint.flashes > flashes, 90), "the real sweep glints")


func test_phase_combos_queue_three_and_four_moves() -> void:
	var boss: AshAntler = await _fight()
	await _to_phase(boss, 2)
	var ad: AntlerData = _own_data(boss)
	ad.combo_chance = 1.0
	ad.feint_chance = 0.0
	boss.loop.time = 0.0
	(boss.get("_queue") as Array).clear()  # the AI may have queued a move of its own meanwhile
	boss.call("_pick_close_move")
	check_eq(boss.queued_moves(), 2, "phase 2: Sweep – Sweep – Charge (two left after the first)")
	check_eq(boss.current_attack, BossEnemy.Attack.SLAM, "starting with a sweep")
	await _to_phase(boss, 3)
	boss.loop.time = 0.0
	(boss.get("_queue") as Array).clear()
	boss.call("_pick_close_move")
	check_eq(boss.queued_moves(), 3, "phase 3: Stomp – Sweep – Sweep – Charge")
	check_eq(boss.current_attack, BossEnemy.Attack.BASH, "starting with a stomp")


func test_called_wolves_rise_near_maren_and_hunt() -> void:
	var boss: AshAntler = await _fight()
	boss.set("_summon_cooldown_left", 0.0)
	boss.loop.time = 0.0
	check(await _wait_until(func() -> bool: return boss.get_alive_minions() == 2, 240), "two Ash Wolves")
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is AshWolf:
			var d: float = (enemy as Node2D).global_position.distance_to(player().global_position)
			check(d <= 140.0, "near Maren (%d px)" % d)
			check((enemy as Enemy).hunts, "hunting her at once")


func test_first_kill_unlocks_the_ring_of_fire() -> void:
	var boss: AshAntler = await _fight()
	var props: AntlerArena = boss.arena_props
	props.snuff(3, RandomNumberGenerator.new())
	boss.get_health().take_damage(999)
	await wait(0.5)
	check(GameState.skills.unlocked.has(&"fire_ring"), "Ring of Fire unlocked (SKILLS.md: Hạ Lão Gạc Tro)")
	check_eq(props.lit_lanterns().size(), 6, "the clearing lights up again")
	check(_texts().is_empty() or not _texts().has("RELIGHT THE LANTERNS!"), "no prompt left")
