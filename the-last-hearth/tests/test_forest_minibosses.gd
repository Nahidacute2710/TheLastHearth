extends "res://tests/test_case.gd"
## C5.2: the three Ash Forest mini-bosses (redesign/BOSSES.md §4.2): the Ash-Eyed Alpha (R1-10), the
## Elder Root (R2-10) and the Mother Wisp (R3-06). Each one teaches its loop with something to see
## (a line between wolves, a glowing heart with a beam, a white core spark), gets a phase 2 at 50 %
## with feints, glints before real hits, and is safe when the things it leaves are freed (BUG-002).

const ALPHA: PackedScene = preload("res://scenes/enemies/minibosses/ash_alpha.tscn")
const ELDER: PackedScene = preload("res://scenes/enemies/minibosses/elder_root.tscn")
const MOTHER: PackedScene = preload("res://scenes/enemies/minibosses/mother_wisp.tscn")


## Forest floor 1, no other enemies, Maren in god mode in the middle of a wide room.
func _forest() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.FOREST_AREA)
	MineTravel.next_forest_floor = 1
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var forest: Node = level()
	var rooms: Array[Dictionary] = forest.get("rooms")
	var room: Rect2 = rooms[int(forest.call("room_index_of", &"R1-10"))]["rect"]
	player().global_position = (forest as Node2D).to_global(room.get_center())
	player().reset_physics_interpolation()
	await wait_physics(2)


func _spawn(scene: PackedScene, offset: Vector2) -> Enemy:
	await _forest()
	return await _add(scene, offset)


func _add(scene: PackedScene, offset: Vector2) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	(level() as Level).add_enemy(enemy, player().global_position + offset)
	await wait_physics(3)
	return enemy


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func _own_data(boss: Enemy) -> MiniBossData:
	var md: MiniBossData = (boss.data as MiniBossData).duplicate()
	boss.data = md
	boss.set("_md", md)
	return md


func _to_phase_2(boss: Enemy) -> void:
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * 0.5))


func _wait_until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


# --- rooms, health, boss bar, phase 2 -----------------------------------------------------------

func test_each_floor_holds_its_mini_boss_with_a_boss_bar() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.FOREST_AREA)
	var wanted: Array = [["AshAlpha", 70, "Ash-Eyed Alpha"], ["ElderRoot", 100, "Elder Root"], ["MotherWisp", 84, "Mother Wisp"]]
	for floor_number: int in [1, 2, 3]:
		MineTravel.next_forest_floor = floor_number
		router().call("go_to", &"forest", &"entrance")
		await wait(0.8)
		var spawn: MiniBossSpawn = null
		for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
			spawn = node as MiniBossSpawn
		var row: Array = wanted[floor_number - 1]
		check(spawn != null and spawn.enemy != null and spawn.enemy.get_script().get_global_name() == StringName(row[0]), "floor %d holds the %s" % [floor_number, row[0]])
		if spawn == null or spawn.enemy == null:
			continue
		check_eq(spawn.enemy.get_health().max_health, int(row[1]), "its own health 🧪")
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy != spawn.enemy:
				enemy.remove_from_group(&"enemies")
				enemy.queue_free()
		player().call("set_god_mode", true)
		player().global_position = spawn.enemy.global_position + Vector2(50, 0)
		player().reset_physics_interpolation()
		await wait(0.8)
		var bar: Node = main.find_child("BossBar", true, false)
		check(bar.visible, "floor %d: the boss bar shows during the fight" % floor_number)
		check_eq(bar.call("get_name_text"), String(row[2]), "with its name")
		check_eq(bar.call("get_marks"), PackedFloat32Array([0.5]), "and a mark at phase 2")
		spawn.enemy.get_health().take_damage(999)
		await wait(0.4)
		check(not bar.visible, "floor %d: the bar hides when it falls" % floor_number)


func test_each_forest_mini_boss_roars_into_phase_2_at_half_health() -> void:
	await _forest()
	for scene: PackedScene in [ALPHA, ELDER, MOTHER]:
		var boss: Enemy = await _add(scene, Vector2(70, 0))
		var rage: MiniBossRage = boss.get("rage")
		boss.get_health().take_damage(boss.get_health().current_health - int(boss.get_health().max_health * 0.5) - 1)
		check_eq(rage.phase, 1, "%s: phase 1 just above half" % boss.name)
		_played().clear()
		boss.get_health().take_damage(1)
		check_eq(rage.phase, 2, "%s: phase 2 at 50 %%" % boss.name)
		check(_played().has(&"boss_roar"), "%s: roars" % boss.name)
		check(boss.get_hurtbox().is_invulnerable(), "%s: cannot be hurt while it roars" % boss.name)
		await wait(MiniBossRage.ROAR_TIME + 0.1)
		check(not boss.get_hurtbox().is_invulnerable(), "%s: then it can be hurt again" % boss.name)
		boss.queue_free()
		await wait_physics(2)


# --- Ash-Eyed Alpha ------------------------------------------------------------------------------

func _howl(boss: AshAlpha) -> void:
	boss.set("_howl_left", 0.0)
	await _wait_until(func() -> bool: return boss.is_ring_up(), 200)


func test_alpha_howls_a_ring_of_wolves_around_maren() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	_played().clear()
	boss.set("_howl_left", 0.0)
	check(await _wait_until(func() -> bool: return boss.is_howling(), 240), "it stops and howls")
	var flashes: int = boss.glint.flashes
	check(_played().has(&"alpha_howl"), "with its own howl")
	check(await _wait_until(func() -> bool: return boss.is_ring_up(), 120), "then the ring rises")
	check_eq(boss.glint.flashes, flashes, "a howl is not a hit: no glint")
	var wolves: Array[Node2D] = boss.ring.get_wolves()
	check_eq(wolves.size(), 3, "three wolves")
	for wolf: Node2D in wolves:
		var d: float = wolf.global_position.distance_to(player().global_position)
		check(d >= 50.0 and d <= 130.0, "around Maren (%d px)" % d)
		check((wolf as Enemy).hunts, "and hunting her at once")
	check(_texts().has("BREAK THE RING!"), "a blinking prompt says what to do")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_RING"), "and Maren's hint the first time, on the bottom band")
	check(GameState.has_flag(&"hint_alpha_ring"), "only once per save")


func test_alpha_ring_broken_stuns_it() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	await _howl(boss)
	var wolf: Enemy = boss.ring.get_wolves()[0] as Enemy
	_played().clear()
	wolf.get_health().take_damage(999)
	await wait_physics(3)
	check(not boss.is_ring_up(), "a dead wolf breaks the ring")
	check(boss.is_stunned(), "the alpha loses heart: stunned")
	check(boss.is_armor_broken(), "and no armor")
	check(_played().has(&"alpha_whimper"), "whimper sound")


func test_alpha_ring_holds_and_it_frenzies() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	var md: MiniBossData = _own_data(boss)
	md.window_time = 0.5
	await _howl(boss)
	_played().clear()
	await wait(0.7)
	check(not boss.is_ring_up(), "the window ends")
	check(boss.is_frenzied(), "the ring held: frenzy")
	check(_played().has(&"alpha_snarl"), "snarl sound")
	check(not boss.is_stunned(), "no stun")


func test_freed_ring_wolf_breaks_the_ring_safely() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	await _howl(boss)
	var ring: PackRing = boss.ring
	ring.get_wolves()[1].queue_free()
	await wait_physics(3)
	check(not is_instance_valid(ring) or ring.is_queued_for_deletion(), "a freed wolf ends the ring without errors (BUG-002)")
	check(boss.is_stunned(), "and counts as broken")


func test_alpha_triple_pounce_glints_every_pounce() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(60, 0)) as AshAlpha
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 0.0
	md.special_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_howl_left", 999.0)
	var flashes: int = boss.glint.flashes
	var attacks: int = 0
	var was_attacking: bool = false
	for i: int in 240:
		player().global_position = boss.global_position + Vector2(50, 0)
		await tree.physics_frame
		var attacking: bool = boss.state == Enemy.State.ATTACK
		if attacking and not was_attacking:
			attacks += 1
		was_attacking = attacking
		if attacks >= 3:
			break
	check(attacks >= 3, "phase 2: three pounces in a row (%d)" % attacks)
	check(boss.glint.flashes - flashes >= 3, "each real pounce glints")


func test_alpha_feint_pounce_has_no_glint() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(60, 0)) as AshAlpha
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 1.0
	md.special_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_howl_left", 999.0)
	_played().clear()
	check(await _wait_until(func() -> bool:
		player().global_position = boss.global_position + Vector2(50, 0)
		return boss.is_feinting(), 200), "phase 2: a feint pounce")
	var flashes: int = boss.glint.flashes
	await wait(boss.data.windup_time + 0.05)
	check_eq(boss.glint.flashes, flashes, "a feint never glints")
	check(not _played().has(&"wolf_growl"), "nor growls")
	await wait(md.feint_pause + md.follow_windup + 0.1)
	check(boss.glint.flashes > flashes, "then a real pounce comes, glinting")


# --- Elder Root ----------------------------------------------------------------------------------

func test_elder_heart_lights_and_a_hit_stuns_it() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -20)) as ElderRoot
	var md: MiniBossData = _own_data(boss)
	md.window_time = 5.0
	check(await _wait_until(func() -> bool: return boss.get_hearts().size() == 3, 120), "three heart roots in the room")
	var heart: HeartRoot = boss.get_hearts()[0]
	heart.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(not boss.is_stunned(), "a dark heart does nothing")
	_played().clear()
	boss.set("_heart_left", 0.0)
	check(await _wait_until(func() -> bool: return boss.get_lit_heart() != null, 30), "a heart lights up")
	check(_played().has(&"heart_glow"), "with a chime")
	check(_texts().has("STRIKE THE GLOWING HEART!"), "and a prompt over it")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_HEART"), "Maren's hint the first time, on the bottom band")
	boss.set("_line_left", 0.0)
	await _wait_until(func() -> bool: return not boss.get_lines().is_empty(), 120)
	boss.get_lit_heart().get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(boss.is_stunned(), "a hit on the lit heart stuns the Elder")
	check(boss.is_armor_broken(), "and takes its armor")
	check(boss.get_lines().is_empty(), "its roots pull back")
	check(boss.get_lit_heart() == null, "the heart goes dark")
	check(_played().has(&"root_retreat"), "rustle sound")


func test_elder_missed_heart_sends_two_lines() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -60)) as ElderRoot
	var md: MiniBossData = _own_data(boss)
	md.window_time = 0.4
	boss.set("_line_left", 999.0)
	await _wait_until(func() -> bool: return boss.get_hearts().size() == 3, 120)
	boss.set("_heart_left", 0.0)
	await _wait_until(func() -> bool: return boss.get_lit_heart() != null, 30)
	check(await _wait_until(func() -> bool: return boss.get_lines().size() == 2, 60), "missed: two root lines at once")
	check(boss.get_lit_heart() == null, "and the heart goes dark")


func test_root_line_marks_before_bursting_and_follows_maren() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(-100, 0)) as ElderRoot
	boss.set("_heart_left", 999.0)
	boss.set("_line_left", 0.0)
	var flashes: int = boss.glint.flashes
	check(await _wait_until(func() -> bool: return not boss.get_lines().is_empty(), 400), "it sends a root line (state %d)" % boss.state)
	if boss.get_lines().is_empty():
		return
	check(boss.glint.flashes > flashes, "the real line glints first")
	var line: RootLine = boss.get_lines()[0]
	var start: Vector2 = boss.global_position
	player().global_position = start + Vector2(90, 60)
	player().reset_physics_interpolation()
	var marked_first: bool = false
	var lowest: float = -INF
	for i: int in 90:
		await tree.physics_frame
		if not is_instance_valid(line):
			break
		var spots: Array[Vector2] = line.pending_spots()
		if not spots.is_empty():
			marked_first = true
			lowest = maxf(lowest, spots[-1].y)
	check(marked_first, "spots are marked on the ground before they burst")
	check(lowest > start.y + 8.0, "the line bends toward Maren (%.0f vs %.0f)" % [lowest, start.y])
	# BUG-002: a freed line leaves the list.
	boss.set("_line_left", 0.0)
	await _wait_until(func() -> bool: return not boss.get_lines().is_empty(), 200)
	if not boss.get_lines().is_empty():
		boss.get_lines()[0].queue_free()
		await wait_physics(2)
		check(boss.get_lines().all(func(l: RootLine) -> bool: return is_instance_valid(l)), "a freed line leaves the list (BUG-002)")


# --- Mother Wisp ---------------------------------------------------------------------------------

func _split(boss: MotherWisp) -> void:
	boss.set("_split_left", 0.0)
	await _wait_until(func() -> bool: return boss.split, 200)


func test_mother_splits_into_sparks_with_one_core() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(80, 0)) as MotherWisp
	_played().clear()
	await _split(boss)
	check(boss.split, "it splits")
	check(_played().has(&"wisp_split"), "with a pop")
	var sparks: Array[WispSpark] = boss.get_sparks()
	check_eq(sparks.size(), 5, "five sparks")
	check_eq(sparks.filter(func(s: WispSpark) -> bool: return s.core).size(), 1, "one carries the core")
	check(_texts().has("PUT OUT THE WHITE SPARK!"), "a prompt over the core")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_CORE"), "Maren's hint the first time, on the bottom band")
	for spark: WispSpark in sparks:
		check(spark.hunts, "sparks hunt Maren at once")


func test_mother_core_lost_means_no_heal_and_a_stun() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(80, 0)) as MotherWisp
	var md: MiniBossData = _own_data(boss)
	md.window_time = 2.0
	boss.get_health().take_damage(30)
	var hurt: int = boss.get_health().current_health
	await _split(boss)
	boss.get_core().get_health().take_damage(999)
	await wait(2.2)
	check(not boss.split, "the sparks merge back")
	check_eq(boss.get_health().current_health, hurt, "core lost: no heal")
	check(boss.is_stunned(), "dimmed: stunned")
	check(boss.is_armor_broken(), "and no armor")


func test_mother_core_alive_heals_it() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(80, 0)) as MotherWisp
	var md: MiniBossData = _own_data(boss)
	md.window_time = 2.0
	boss.get_health().take_damage(30)
	var hurt: int = boss.get_health().current_health
	await _split(boss)
	await wait(1.0)
	check(boss.get_sparks().all(func(s: WispSpark) -> bool: return s.recalled), "the sparks fly home along dotted lines")
	# BUG-002: a freed plain spark leaves the list.
	for spark: WispSpark in boss.get_sparks():
		if not spark.core:
			spark.queue_free()
			break
	await wait(1.2)
	check(not boss.split, "merged")
	check(boss.get_health().current_health > hurt, "core alive: it heals")
	check(not boss.is_stunned(), "no stun")


func test_mother_volley_aims_at_maren_and_feints_in_phase_2() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(110, 0)) as MotherWisp
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 0.0
	md.special_interval = 999.0
	boss.set("_split_left", 999.0)
	var flashes: int = boss.glint.flashes
	check(await _wait_until(func() -> bool: return boss.find_parent("*") != null and level().find_children("*", "ThrownRock", true, false).size() > 0, 240), "it spits embers")
	check(boss.glint.flashes > flashes, "a real volley glints")
	var embers: Array[Node] = level().find_children("*", "ThrownRock", true, false)
	check_eq(embers.size(), md.fan_count, "%d embers in phase 1" % md.fan_count)
	var middle: Node2D = embers[embers.size() / 2] as Node2D
	await wait_physics(4)
	if is_instance_valid(middle):
		var heading: Vector2 = (middle.get("velocity") as Vector2).normalized() if middle.get("velocity") != null else Vector2.ZERO
		if heading != Vector2.ZERO:
			check(heading.dot(middle.global_position.direction_to(player().global_position)) > 0.8, "the middle ember flies at Maren")
	for ember: Node in embers:
		ember.queue_free()
	md.feint_chance = 1.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_split_left", 999.0)
	boss.set("_volley_left", 0.0)
	check(await _wait_until(func() -> bool: return boss.is_feinting(), 200), "phase 2: a feint volley")
	flashes = boss.glint.flashes
	await wait(boss.data.windup_time + 0.05)
	check_eq(boss.glint.flashes, flashes, "a feint never glints")
	check(await _wait_until(func() -> bool: return level().find_children("*", "ThrownRock", true, false).size() >= md.chain_barrels, 120), "then a real, wider volley")
