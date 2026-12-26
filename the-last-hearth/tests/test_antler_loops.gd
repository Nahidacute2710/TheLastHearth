extends "res://tests/test_case.gd"
## D2 (COMBAT_V2.md §8.6): the Ash Antler's clearing and his three phases. A lamp that has burned long
## enough makes him falter, less each time; he roars lamps out and is angry for a while; trees fall
## (phase 2), the forest burns (phase 3); and he ends before the lantern, not by a blow.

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


## The boss clearing (R4-12), other enemies gone, Maren inside the arena so the fight starts.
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
	for i: int in 60:
		await tree.physics_frame
		if boss.is_engaged() and boss.arena_props != null:
			break
	return boss


## A point `distance` px from the Antler, toward the middle of the clearing (always inside it).
func _near(boss: AshAntler, distance: float) -> Vector2:
	var toward: Vector2 = boss.global_position.direction_to(boss.arena.get_center())
	if toward == Vector2.ZERO:
		toward = Vector2.LEFT
	return boss.global_position + toward * distance


func _begin(boss: AshAntler, id: StringName) -> void:
	boss.target = player()
	boss.moves.start(boss.moves.get_move(id))


func _still(boss: AshAntler) -> void:
	boss.moves.cancel()
	boss.moves.rest(60.0)


func _wait_until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


func test_three_phases_each_with_its_set_piece() -> void:
	var boss: AshAntler = await _fight()
	check(boss.moves.moves.size() >= 12, "%d moves" % boss.moves.moves.size())
	var health: HealthComponent = boss.get_health()
	var phases: Array = boss.data.get("phases")
	check_eq(phases.size(), 3, "three phases")
	for number: int in [2, 3]:
		health.take_damage(health.current_health - int(health.max_health * phases[number - 1].from_ratio) + 1)
		await wait_physics(2)
		check_eq(boss.phase, number, "phase %d" % number)
		var piece: StringName = [&"falling_trees", &"burning_ring"][number - 2]
		check(await _wait_until(func() -> bool: return boss.get_move() == piece, 300), "opens with %s" % piece)
		await wait(0.5)


func test_arena_has_four_lamps_and_four_dry_trees() -> void:
	var boss: AshAntler = await _fight()
	var props: AntlerArena = boss.arena_props
	check_eq(props.get_lanterns().size(), 4, "four lamps in the corners")
	check_eq(props.lit_lanterns().size(), 2, "two of them burn at the start")
	check_eq(props.standing_trees().size(), 4, "four dry trees")
	for lamp: Lantern in props.get_lanterns():
		check(boss.arena.has_point(lamp.global_position), "inside the clearing")
	props.get_lanterns()[0].queue_free()
	await wait_physics(3)
	check_eq(props.get_lanterns().size(), 3, "a freed lamp leaves the list (BUG-002)")


func test_a_lamp_that_burned_long_makes_him_falter_less_each_time() -> void:
	var boss: AshAntler = await _fight()
	_still(boss)
	var worths: Array[float] = []
	boss.faltered.connect(func(worth: float) -> void: worths.append(worth))
	var lamp: Lantern = boss.arena_props.lit_lanterns()[0]
	boss.global_position = lamp.global_position.lerp(boss.arena.get_center(), 0.25)
	boss.reset_physics_interpolation()
	await wait(1.0)
	check(worths.is_empty(), "a fresh flame does nothing yet")
	for i: int in 2:
		boss.global_position = lamp.global_position.lerp(boss.arena.get_center(), 0.25)
		boss.arena_props.set("_burned", {lamp.get_instance_id(): 7.9})
		check(await _wait_until(func() -> bool: return worths.size() == i + 1, 90), "full: he falters (%d)" % (i + 1))
		if i == 0:
			check(boss.is_stunned() or boss.is_shattered(), "head low")
			check(boss.get_light_radius() < boss.light_radius, "his own fire goes low")
			check(boss.arena_props.burned_for(lamp) < 1.0, "the lamp starts again")
		await wait(2.4)
		_still(boss)
	check(worths.size() == 2 and worths[1] < worths[0], "worth less the second time (%s)" % str(worths))


func test_roar_puts_out_two_lamps_and_makes_him_angry() -> void:
	var boss: AshAntler = await _fight()
	_still(boss)
	for lamp: Lantern in boss.arena_props.dark_lanterns():
		lamp.light(true)
	check_eq(boss.arena_props.lit_lanterns().size(), 4, "all burning")
	_begin(boss, &"roar")
	await wait(1.4)
	check_eq(boss.arena_props.lit_lanterns().size(), 2, "two blown out")
	check(boss.is_blazing(), "and he is angry")
	check(_texts().has(tr(&"ANTLER_LANTERN_PROMPT")), "a prompt over the dark ones")
	var fog: AshFog = level().call("get_fog")
	check(fog.thickness_factor < 1.0 or fog.thickness_factor > 1.0, "the fog changes with his anger")
	_still(boss)
	await wait(6.5)
	check(not boss.is_blazing(), "it passes")


func test_charge_fells_a_dry_tree_and_nothing_stuns_him() -> void:
	var boss: AshAntler = await _fight()
	_still(boss)
	var dry: DeadTree = boss.arena_props.standing_trees()[0]
	boss.global_position = dry.global_position + Vector2(80, 0)
	boss.reset_physics_interpolation()
	_teleport(dry.global_position + Vector2(-60, 0))
	_begin(boss, &"charge")
	check(await _wait_until(func() -> bool: return not dry.standing, 150), "the tree goes over")
	check(not boss.is_stunned(), "he is not stunned by it")


func test_fire_ring_burns_and_a_lit_lamp_is_an_island() -> void:
	var boss: AshAntler = await _fight()
	_still(boss)
	var lamp: Lantern = boss.arena_props.lit_lanterns()[0]
	var hits: Array[bool] = []
	for by_lamp: bool in [true, false]:
		var at: Vector2 = lamp.global_position + Vector2(8, 0) if by_lamp else boss.arena.get_center() + Vector2(-40, 30)
		boss.global_position = boss.arena.get_center() + Vector2(30, 0)
		player().call("set_god_mode", false)
		GameState.add_warmth(50)
		_teleport(at)
		boss.arena_props.set_physics_process(false)  # (the lamp's warmth would hide a burn)
		boss.call("_spawn_fire_ring")
		boss.get_ring().ended.connect(func(hit: bool) -> void: hits.append(hit))
		var before: int = int(player().call("get_health").get("current_health"))
		for i: int in 400:
			await tree.physics_frame
			_teleport(at)
			if boss.get_ring() == null:
				break
		var after: int = int(player().call("get_health").get("current_health"))
		check_eq(after, before if by_lamp else before - 1, "by a lamp: %s" % by_lamp)
		check_eq(int(main.find_child("HUD", true, false).get("current_health")), after, "HUD shows the health")
		await wait(0.3)
	check_eq(hits, [false, true] as Array[bool], "the ring passes by the lamp")
	check(GameState.is_warmth_frozen(), "burned: Warmth stands still for a while")


func test_rain_and_trees_are_drawn_before_they_land() -> void:
	var boss: AshAntler = await _fight()
	for id: StringName in [&"falling_trees", &"ember_rain"]:
		_still(boss)
		_begin(boss, id)
		await wait(boss.moves.windup_time() + 0.3)
		var kind: String = "LaneStrike" if id == &"falling_trees" else "FireBrand"
		check(not level().find_children("*", kind, true, false).is_empty(), "%s is on the ground first" % id)
		await wait(4.0)


func test_he_ends_before_the_lantern_not_by_a_blow() -> void:
	var boss: AshAntler = await _fight()
	boss.get_health().take_damage(99999)
	check((player() as Player).get_hurtbox().sheltered, "safe at once, also from what lands in this very frame")
	await wait_physics(3)
	check(boss.kneeling and not boss.is_dead(), "his fire goes low and he stands there")
	check(not GameState.antler_defeated, "nothing is decided yet")
	check(boss.can_relight() if boss.has_method("can_relight") else true, "the lantern can do something")
	var before: int = int(player().call("get_health").get("current_health"))
	await wait(3.0)
	check_eq(int(player().call("get_health").get("current_health")), before, "nobody can lose here")
	boss.relit(player() as Player)
	await wait(1.0)
	check(GameState.antler_defeated, "the forest remembers")
	check(GameState.skills.unlocked.has(&"fire_ring"), "Ring of Fire unlocked")
	check(is_instance_valid(boss) and not boss.leaving, "he keeps his head low for a while")
	for i: int in 300:
		await tree.physics_frame
		if boss.leaving:
			break
	check(boss.leaving, "then he turns to the trees")
	check_eq(boss.arena_props.lit_lanterns().size(), 4, "every lamp of the clearing burns")
	for i: int in 500:
		await tree.physics_frame
		if not is_instance_valid(boss):
			break
	check(not is_instance_valid(boss), "and is gone")
	for text: String in _texts():
		check(not text.contains("Ysolde"), "nobody says why")


## D3: a burning lamp warms Maren, once in each phase; the HUD's hearts follow.
func test_a_lamp_warms_her_once_in_every_phase() -> void:
	var boss: AshAntler = await _fight()
	var health: HealthComponent = player().call("get_health") as HealthComponent
	health.current_health = 1
	var lamp: Lantern = boss.arena_props.lit_lanterns()[0]
	boss.set_physics_process(false)
	_teleport(lamp.global_position + Vector2(0, 16))
	await wait(AntlerArena.WARM_TIME + 0.3)
	check_eq(health.current_health, 1 + AntlerArena.WARM_HEAL, "the lamp warmed her")
	check_eq((main.find_child("HUD", true, false) as Control).get("current_health"), 1 + AntlerArena.WARM_HEAL, "the HUD shows it")
	await wait(AntlerArena.WARM_TIME + 0.5)
	check_eq(health.current_health, 1 + AntlerArena.WARM_HEAL, "only once")
	check(not boss.arena_props.warm_lamps().has(lamp), "no heart over it any more")
	boss.arena_props.renew_warmth()
	await wait(AntlerArena.WARM_TIME + 0.3)
	check_eq(health.current_health, 1 + 2 * AntlerArena.WARM_HEAL, "a new phase, new warmth")


## BUG-027: he raised the fallen trees while standing on one, and it grew through him.
func test_a_tree_never_rises_through_somebody() -> void:
	var boss: AshAntler = await _fight()
	_still(boss)
	var trees: Array[DeadTree] = boss.arena_props.get_trees()
	for dead: DeadTree in trees:
		dead.fall(Vector2.RIGHT)
	await wait_physics(3)
	boss.global_position = trees[0].global_position + Vector2(4, 2)
	boss.reset_physics_interpolation()
	_teleport(trees[1].global_position + Vector2(0, 3))
	await wait_physics(2)
	boss.arena_props.raise_trees()
	check(not trees[0].standing, "not through the Antler")
	check(not trees[1].standing, "not through Maren")
	check(trees[2].standing and trees[3].standing, "the free ones rise")
