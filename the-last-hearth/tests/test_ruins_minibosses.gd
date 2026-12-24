extends "res://tests/test_case.gd"
## C6.3: the three Vael Ruins mini-bosses (RUINS_DESIGN.md §6): Guard-Captain (T1-12), Name-Scribe
## (T2-12), Torchbearer (T3-06). Each teaches its loop with something to see, has a phase 2 at 50 %,
## glints before real hits only, and survives its things being freed midway (BUG-002).

const DIR: String = "res://scenes/enemies/ruins/%s.tscn"


## The Captain's room (T1-12) with nobody else in it, Maren in god mode.
func _arena() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.RUINS_AREA)
	MineTravel.next_ruins_floor = 1
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var ruins: Node2D = level()
	var rooms: Array[Dictionary] = ruins.get("rooms")
	var room: Rect2 = rooms[int(ruins.call("room_index_of", &"T1-12"))]["rect"]
	player().global_position = ruins.to_global(room.get_center())
	player().reset_physics_interpolation()
	await wait_physics(2)


func _add(file: String, offset: Vector2) -> RuinsMiniBoss:
	var boss: RuinsMiniBoss = (load(DIR % file) as PackedScene).instantiate() as RuinsMiniBoss
	(level() as Level).add_enemy(boss, player().global_position + offset)
	await wait_physics(3)
	return boss


func _until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


func _hit(hurtbox: HurtboxComponent, from: Vector2, damage: int = 1, effects: HitEffects = null) -> bool:
	var source: Node2D = Node2D.new()
	level().add_child(source)
	source.global_position = from
	var landed: bool = hurtbox.receive_hit(damage, Vector2.ZERO, source, effects)
	source.queue_free()
	return landed


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func _to_half(boss: Enemy) -> void:
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * 0.5))
	await wait(MiniBossRage.ROAR_TIME + 0.1)


# --- common ------------------------------------------------------------------------------------------

func test_each_floor_holds_its_mini_boss_with_a_boss_bar() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.RUINS_AREA)
	var wanted: Array = [["GuardCaptain", 90, "Hollow Guard-Captain"], ["NameScribe", 110, "The Name-Scribe"], ["Torchbearer", 130, "The Torchbearer"]]
	for floor_number: int in [1, 2, 3]:
		MineTravel.next_ruins_floor = floor_number
		router().call("go_to", &"ruins", &"entrance")
		await wait(0.8)
		var spawn: MiniBossSpawn = null
		for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
			spawn = node as MiniBossSpawn
		var row: Array = wanted[floor_number - 1]
		check(spawn != null and spawn.enemy != null and spawn.enemy.get_script().get_global_name() == StringName(row[0]), "floor %d holds %s" % [floor_number, row[0]])
		if spawn == null or spawn.enemy == null:
			continue
		check_eq(spawn.enemy.get_health().max_health, int(row[1]), "its own health 🧪")
		check_eq(spawn.enemy.modulate, Color.WHITE, "own v2 art: no red elite tint")
		player().call("set_god_mode", true)
		player().global_position = spawn.enemy.global_position + Vector2(50, 0)
		player().reset_physics_interpolation()
		await wait(0.6)
		var bar: Node = main.find_child("BossBar", true, false)
		check(bar.visible, "the boss bar shows")
		check_eq(bar.call("get_name_text"), String(row[2]), "with its name")
		spawn.enemy.get_health().take_damage(999)
		await wait(0.4)
		check(not bar.visible, "and hides when it falls")
	check(GameState.world.has(&"key_guild_seal") and GameState.world.has(&"key_temple") and GameState.world.has(&"doc_rite_order"), "first kills give the Seal, the Temple Key and the Order of the Rite")


func test_all_three_roar_into_phase_2() -> void:
	await _arena()
	for file: String in ["guard_captain", "name_scribe", "torchbearer"]:
		var boss: RuinsMiniBoss = await _add(file, Vector2(80, 0))
		boss.get_health().take_damage(boss.get_health().current_health - int(boss.get_health().max_health * 0.5) - 1)
		check(not boss.is_raging(), file + ": phase 1 above half")
		boss.get_health().take_damage(1)
		check(boss.is_raging() and boss.get_hurtbox().is_invulnerable(), file + ": roars, untouchable")
		await wait(MiniBossRage.ROAR_TIME + 0.1)
		check(not boss.get_hurtbox().is_invulnerable(), file + ": then fights on")
		boss.queue_free()
		await wait_physics(2)


## Every real move glints LEAD seconds before it lands; feints never do.
func test_real_moves_glint_and_feints_do_not() -> void:
	await _arena()
	for file: String in ["guard_captain", "torchbearer"]:
		var boss: RuinsMiniBoss = await _add(file, Vector2(40, 0))
		check(await _until(func() -> bool: return boss.state == Enemy.State.WINDUP, 200), file + " attacks")
		check(await _until(func() -> bool: return boss.state == Enemy.State.ATTACK, 120), file + " strikes")
		check(boss.glint.flashes >= 1, file + ": a real hit glints first")
		await _to_half(boss)
		boss._md = boss._md.duplicate() as MiniBossData
		boss._md.feint_chance = 1.0
		boss.set("_loop_left", 99.0)
		check(await _until(func() -> bool: return boss.is_feinting(), 500), file + " feints in phase 2")
		var before: int = boss.glint.flashes
		await _until(func() -> bool: return not boss.is_feinting(), 120)
		check_eq(boss.glint.flashes, before, file + ": no glint on a feint")
		check(await _until(func() -> bool: return boss.state == Enemy.State.WINDUP and not boss.is_feinting(), 90), file + ": the real one follows")
		boss.queue_free()
		await wait_physics(2)


# --- Guard-Captain -------------------------------------------------------------------------------------

func _stick(boss: GuardCaptain) -> bool:
	boss.set("_loop_left", 0.0)
	return await _until(func() -> bool: return boss.is_stuck(), 400)


func test_captain_shield_covers_his_front() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	await wait_physics(40)
	var facing: Vector2 = boss.get_facing()
	check(not _hit(boss.get_hurtbox(), boss.global_position + facing * 20.0), "front: blocked")
	check(_hit(boss.get_hurtbox(), boss.global_position - facing * 20.0), "back: hurt")


func test_captain_charge_sticks_in_the_wall_and_his_back_opens() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	check(await _stick(boss), "the charge ends in a wall")
	check(_texts().has("THE SHIELD IS STUCK!"), "said on screen")
	check(GameState.has_flag(&"hint_captain_shield"), "Maren says what to do, once")
	var facing: Vector2 = boss.get_facing()
	check(not _hit(boss.get_hurtbox(), boss.global_position + facing * 20.0), "his front is still covered")
	_hit(boss.get_hurtbox(), boss.global_position - facing * 20.0)
	check(not boss.is_stunned(), "one hit is not enough")
	_hit(boss.get_hurtbox(), boss.global_position - facing * 20.0)
	await wait_physics(3)
	check(boss.is_stunned() and boss.shield_broken, "two hits on his back break it")
	check(_hit(boss.get_hurtbox(), boss.global_position + facing * 20.0), "now even his front is open")


func test_captain_armor_break_cracks_the_stuck_shield() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	await _stick(boss)
	var crack: HitEffects = HitEffects.new()
	crack.armor_break = 2.0
	_hit(boss.get_hurtbox(), boss.global_position + boss.get_facing() * 20.0, 1, crack)
	await wait_physics(3)
	check(boss.is_stunned(), "Armor Piercer on the shield works too")


func test_captain_missed_window_means_three_thrusts() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	await _stick(boss)
	check(await _until(func() -> bool: return not boss.is_stuck(), 200), "he pulls it free")
	check(not boss.shield_broken and boss.get_move() == GuardCaptain.THRUST, "and thrusts at once")


func test_captain_calls_two_guards_in_phase_2() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	await _to_half(boss)
	check(await _until(func() -> bool: return tree.get_nodes_in_group(GuardCaptain.GUARDS).size() == 2, 300), "a Shield Wall of two")
	for guard: Node in tree.get_nodes_in_group(GuardCaptain.GUARDS):
		check((guard as Enemy).hunts and (guard as Enemy).data.loot.is_empty(), "they know where she is and drop nothing")
	tree.get_nodes_in_group(GuardCaptain.GUARDS)[0].queue_free()
	await wait_physics(3)
	boss.set("_wall_left", 0.0)
	await wait_physics(5)
	check(tree.get_nodes_in_group(GuardCaptain.GUARDS).size() <= 2, "never more than two, one freed midway or not")


# --- Name-Scribe -----------------------------------------------------------------------------------------

func _read(boss: NameScribe) -> bool:
	boss.set("_loop_left", 0.0)
	return await _until(func() -> bool: return boss.is_reading(), 300)


func test_scribe_letters_land_around_maren() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(110, 0)) as NameScribe
	check(await _until(func() -> bool: return tree.get_nodes_in_group(&"ash_glyphs").size() > 0, 300), "he writes")
	var closest: float = INF
	for node: Node in tree.get_nodes_in_group(&"ash_glyphs"):
		var letter: AshGlyph = node as AshGlyph
		check(letter.is_real and letter.warmth_loss == 10 and letter.damage == 2, "a real letter: 2 damage, erases 10 Warmth")
		closest = minf(closest, letter.global_position.distance_to(player().global_position))
	check(closest < 6.0, "one right under her")


## Regression: the letter's strokes had garbage points (a golden line across the whole room).
func test_ash_letters_stay_inside_their_circle() -> void:
	for stroke: PackedVector2Array in AshGlyph.strokes():
		check(stroke.size() >= 2, "a stroke is a line")
		for point: Vector2 in stroke:
			check(point.length() <= 1.0, "stroke point %s inside the letter" % point)


func test_scribe_book_ends_the_reading() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	check(await _read(boss), "he stops and reads")
	check(_texts().has("THE BOOK!"), "said on screen")
	check(boss.blast.safe_spots.size() >= 2, "safe rounds are marked while he reads")
	for i: int in 3:
		check(boss.is_reading(), "still reading before hit %d" % (i + 1))
		_hit(boss.book.get_hurtbox(), boss.global_position + Vector2(-20, 0))
	await wait_physics(3)
	check(boss.is_stunned(), "three blows on the book: stunned")
	await wait(0.4)
	check_eq(tree.get_nodes_in_group(&"ash_glyphs").size(), 0, "every letter went out")
	check_eq(level().find_children("*", "RoomBlast", true, false).size(), 0, "and the great letter too")


func test_scribe_book_falls_to_one_throw_from_afar() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	await _read(boss)
	_hit(boss.book.get_hurtbox(), boss.global_position + Vector2(-90, 0))
	await wait_physics(3)
	check(boss.is_stunned(), "one thrown knife is enough")


func test_scribe_missed_reading_bursts_all_but_the_marked_rounds() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	await _read(boss)
	player().call("set_god_mode", false)
	var health: Node = player().call("get_health")
	var before: int = int(health.get("current_health"))
	var blast: RoomBlast = boss.blast
	player().global_position = blast.safe_spots[0]
	check(await _until(func() -> bool: return not boss.is_reading(), 240), "he finishes")
	await wait_physics(3)
	check_eq(int(health.get("current_health")), before, "a marked round is safe")
	check(not blast.is_safe(blast.global_position), "his own spot is not")


func test_scribe_copies_have_no_shadow_and_pop() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	await _to_half(boss)
	check(await _until(func() -> bool: return boss.get_copies().size() == 2, 300), "two copies")
	check(GameState.has_flag(&"hint_scribe_shadow"), "Maren notices the shadow")
	var copies: Array[Node] = boss.get_copies()
	check(copies[0].is_in_group(&"fire_eye_reveal"), "Fire Eye tells them apart")
	_hit((copies[0] as ScribeCopy).get_hurtbox(), player().global_position)
	await wait_physics(3)
	check_eq(boss.get_copies().size(), 1, "one hit and it is ash")
	boss.get_health().take_damage(999)
	await wait_physics(3)
	check_eq(boss.get_copies().size(), 0, "the last one goes with him")


# --- Torchbearer ------------------------------------------------------------------------------------------

func _plant(boss: Torchbearer) -> bool:
	boss.set("_loop_left", 0.0)
	return await _until(func() -> bool: return boss.is_planted(), 300)


func test_torch_sweep_leaves_fire_that_goes_out() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(44, 0)) as Torchbearer
	boss.set("_loop_left", 99.0)
	check(await _until(func() -> bool: return tree.get_nodes_in_group(&"rite_fires").size() > 0, 300), "a burning lane")
	boss.queue_free()
	await wait(3.3)
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 0, "burnt out after 3 s")


func test_torch_pole_falls_on_him() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(60, 0)) as Torchbearer
	check(await _plant(boss), "he plants the torch")
	check(_texts().has("KNOCK IT OVER!"), "said on screen")
	GameState.equip_weapon(load("res://data/items/rusty_pickaxe.tres") as WeaponData)
	for i: int in 4:
		_hit(boss.pole.get_hurtbox(), player().global_position)
	check(boss.is_planted(), "four light blows are not enough")
	_hit(boss.pole.get_hurtbox(), player().global_position)
	await wait_physics(3)
	check(boss.is_stunned() and boss.is_armor_broken(), "the fifth is: stunned, no armor")
	check_eq(tree.get_nodes_in_group(&"torch_pole_fire").size(), 0, "the ring of fire goes with it")


func test_heavy_weapons_count_double_on_the_pole() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(60, 0)) as Torchbearer
	await _plant(boss)
	GameState.equip_weapon(load("res://data/items/smith_hammer.tres") as WeaponData)
	for i: int in 3:
		_hit(boss.pole.get_hurtbox(), player().global_position)
	await wait_physics(3)
	check(boss.is_stunned(), "three hammer blows")


func test_torch_missed_window_means_a_full_circle() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(60, 0)) as Torchbearer
	await _plant(boss)
	check(await _until(func() -> bool: return not boss.is_planted(), 300), "he pulls it out")
	check_eq(boss.get_move(), Torchbearer.CIRCLE, "and sweeps all round")
	check_eq(level().find_children("*", "TorchPole", true, false).size(), 0, "no pole left behind")


func test_torch_phase_2_fans_fire_and_the_pole_may_vanish() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(60, 0)) as Torchbearer
	await _to_half(boss)
	await _plant(boss)
	await wait(1.1)
	check(tree.get_nodes_in_group(&"rite_fires").size() >= 12, "three lanes of fire")
	boss.pole.queue_free()
	await wait_physics(3)
	check(await _until(func() -> bool: return boss.get_move() == Torchbearer.CIRCLE, 300), "a pole freed midway breaks nothing")
