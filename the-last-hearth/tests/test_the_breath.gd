extends "res://tests/test_case.gd"
## D4: the last fight (H2-08): borrowed blows, eaten names, the fire shared out.


func _breath(saved: int = 0) -> TheBreath:
	await start_main()
	TranslationServer.set_locale("en")
	for i: int in saved:
		GameState.world.set_flag(StringName("worker_%s" % WorkerDb.IDS[i]))
	for id: StringName in [&"ash_step", &"coal_blast", &"fire_eye"]:
		GameState.unlock_skill(id)
	MineTravel.next_cellar_floor = 2
	router().call("go_to", &"cellar", &"entrance")
	await wait(0.8)
	var boss: TheBreath = (level() as HearthCellar).boss as TheBreath
	player().global_position = boss.global_position + Vector2(0, 90)
	player().reset_physics_interpolation()
	(player() as Player).set_god_mode(true)
	for i: int in 60:
		if boss.is_engaged() and not boss.is_transitioning():
			break
		await wait(0.1)
	check(boss.is_engaged(), "it has seen her")
	return boss


func _to_phase(boss: TheBreath, number: int) -> void:
	var health: HealthComponent = boss.get_health()
	var ratio: float = 0.5 if number == 2 else 0.04
	for i: int in 80:
		if boss.phase >= number and not boss.is_transitioning():
			break
		if not boss.is_transitioning() and health.current_health > health.max_health * ratio:
			health.take_damage(maxi(int(health.current_health - health.max_health * ratio), 1))
		await wait(0.1)
	check_eq(boss.phase, number, "phase %d" % number)


func _skill_hud() -> Control:
	return main.find_child("SkillHud", true, false) as Control


## Slots with a picture on the HUD (an empty name is only a name).
func _still_grey(boss: TheBreath) -> int:
	return boss.taken.filter(func(slot: StringName) -> bool: return slot != &"").size()


func _calls() -> Array[Node]:
	return tree.get_nodes_in_group(&"name_calls")


## The fire stones beside the seat mend Maren once, and catch again when the fight turns a page.
func test_the_stones_of_the_fire_mend_her_again_in_every_phase() -> void:
	var boss: TheBreath = await _breath()
	var stones: Array[Node] = tree.get_nodes_in_group(WarmSpot.GROUP)
	check_eq(stones.size(), 2, "one on each side of the seat")
	var maren: Player = player() as Player
	maren.set_god_mode(false)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	maren.get_health().take_damage(3)
	var hurt: int = maren.get_health().current_health
	maren.global_position = (stones[0] as Node2D).global_position
	maren.reset_physics_interpolation()
	await wait(WarmSpot.TIME + 0.3)
	check_eq(maren.get_health().current_health, hurt + WarmSpot.HEAL, "warmed")
	check(main.find_child("HUD", true, false).get("current_health") == maren.get_health().current_health, "the hearts show it")
	check((stones[0] as WarmSpot).spent and not (stones[1] as WarmSpot).spent, "only the one she stood by")
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	maren.set_god_mode(true)
	await _to_phase(boss, 2)
	check(not (stones[0] as WarmSpot).spent, "it burns again in phase 2")


func test_it_strikes_with_the_blows_of_the_old_bosses() -> void:
	var boss: TheBreath = await _breath()
	check(boss.memory in TheBreath.MEMORIES, "one of the three shows at its heart")
	var known: Array[String] = ["hollow_foreman", "ash_antler", "hollow_celebrant"]
	var seen: Array[StringName] = []
	for i: int in known.size():
		boss.call("_next_memory")
		seen.append(boss.memory)
		var ready: int = 0
		for move: EnemyMove in boss.moves.moves:
			if move.liking.is_valid() and float(move.liking.call(null)) > 0.0:
				ready += 1
		check(ready >= 3, "%s brings at least three blows (%d)" % [boss.memory, ready])
	for who: String in known:
		check(StringName(who) in seen, "%s is remembered" % who)


func test_eaten_names_come_back_one_by_one_and_the_buttons_still_work() -> void:
	var boss: TheBreath = await _breath(2)
	await _to_phase(boss, 2)
	await wait(0.2)
	var hud: Control = _skill_hud()
	check(&"special" in (hud.call("get_eaten_slots") as Array[StringName]), "the weapon's name is gone from the HUD")
	check_eq((hud.call("get_eaten_slots") as Array[StringName]).size(), _still_grey(boss) + 1, "HUD and fight agree")
	var before: int = boss.taken.size()
	check(before >= TheBreath.CALLS_LEAST, "always enough names for the scene")
	for i: int in 80:
		if not _calls().is_empty():
			break
		await wait(0.1)
	check_eq(_calls().size(), 1, "a name is called down the chimney")
	var health: int = boss.get_health().current_health
	player().global_position = (_calls()[0] as Node2D).global_position
	player().reset_physics_interpolation()
	await wait(0.8)
	check_eq(boss.taken.size(), before - 1, "one name is back")
	check_eq((hud.call("get_eaten_slots") as Array[StringName]).size(), _still_grey(boss) + 1, "on the HUD too")
	check(boss.get_health().current_health < health, "and it hurt")


func test_who_calls_with_nobody_saved_and_with_everybody() -> void:
	await start_main()
	check_eq(TheBreath.callers_tonight(), TheBreath.REGULARS, "the regulars alone")
	GameState.world.set_flag(&"worker_harl")
	check_eq(TheBreath.callers_tonight()[0], &"harl", "those brought home first")
	for id: StringName in WorkerDb.IDS + TheBreath.REGULARS:
		for lang: String in ["en", "vi"]:
			TranslationServer.set_locale(lang)
			check(not TheBreath.caller_line(id).begins_with("CALL_"), "%s has something to call (%s)" % [id, lang])
	TranslationServer.set_locale("en")


func test_the_third_phase_is_no_fight() -> void:
	var boss: TheBreath = await _breath()
	await _to_phase(boss, 2)
	await _to_phase(boss, 3)
	check(boss.is_hungry(), "only hungry now")
	(player() as Player).set_god_mode(false)
	var health: int = boss.get_health().current_health
	var maren: int = int(player().call("get_health").get("current_health"))
	for i: int in 120:
		if boss.can_be_shared():
			break
		await wait(0.1)
	check(boss.can_be_shared(), "after the last name it can be shared")
	check((_skill_hud().call("get_eaten_slots") as Array[StringName]).is_empty(), "every name is back on the HUD")
	check_eq(boss.moves.current, null, "no blow is coming")
	var card: FirePostcard = main.find_child("FirePostcard", true, false) as FirePostcard
	var over: Array[bool] = [false]
	boss.shared_out.connect(func() -> void: over[0] = true)
	var pieces: int = (boss.data as BreathData).pieces
	check_eq(pieces, FirePostcard.PLACES.size(), "a picture for every piece")
	for i: int in pieces:
		player().global_position = boss.global_position + Vector2(0, 24)
		player().reset_physics_interpolation()
		await wait_physics(4)
		await tap(&"interact")
		for j: int in 60:
			if boss.shared > i:
				break
			await wait(0.1)
		check_eq(boss.shared, i + 1, "piece %d flies" % (i + 1))
		await wait(FirePiece.TIME + 0.2)
		check_eq(card.shown, i + 1, "and is seen coming down")
	check_eq(boss.get_health().current_health, health, "nothing hurt it")
	check_eq(int(player().call("get_health").get("current_health")), maren, "and it hurt nobody")
	for i: int in 60:
		if over[0]:
			break
		await wait(0.1)
	check(over[0] and Ending.is_playing(), "the end begins")


func test_leaving_while_it_eats_names() -> void:
	var boss: TheBreath = await _breath()
	await _to_phase(boss, 2)
	await wait(3.0)
	router().call("go_to", &"tavern")
	await wait(2.5)
	check((_skill_hud().call("get_eaten_slots") as Array[StringName]).is_empty(), "nothing stays grey at home")
	check(_calls().is_empty(), "nobody is left calling")


## D5: a full red bar in the last phase read as a boss that healed itself.
func test_the_bar_turns_into_a_row_of_hearths() -> void:
	var boss: TheBreath = await _breath()
	TranslationServer.set_locale("en")
	var bar: BossBar = main.find_child("BossBar", true, false) as BossBar
	check(bar.is_health_shown(), "a health bar while it is a fight")
	await _to_phase(boss, 3)
	check(not bar.is_health_shown(), "no health in phase 3")
	for i: int in 900:
		if boss.can_be_shared():
			break
		await tree.physics_frame
	check(boss.can_be_shared(), "it can be shared")
	check(bar.visible and bar.get_share_row().visible, "the row of hearths is there")
	check(not bar.is_health_shown(), "and still no health bar")
	check_eq(bar.get_share_row().done, 0, "none lit yet")
	check(bar.get_share_row().get_hint().contains("ring"), "it says where to stand: %s" % bar.get_share_row().get_hint())
	check(boss.find_child("ShareRing", true, false) != null or boss.get_node_or_null(^"ShareRing") != null, "and the ring is on the floor")
	player().global_position = boss.global_position + Vector2(0, 30)
	player().reset_physics_interpolation()
	await wait_physics(4)
	await tap(&"interact")
	for i: int in 400:
		if boss.shared > 0:
			break
		await tree.physics_frame
	check_eq(bar.get_share_row().done, 1, "one hearth lit")


## D7 (BUG-040): the first sight of an old boss in the fire read a big sheet and stopped the game for 90 ms.
func test_everybody_it_shows_is_loaded_with_the_room() -> void:
	var boss: TheBreath = await _breath()
	var figure: BreathFigure = boss.find_child("Figure", false, false) as BreathFigure
	for id: StringName in TheBreath.MEMORIES + TheBreath.LATE_MEMORIES:
		check(figure.knows(id), "%s is loaded before it is remembered" % id)
	figure.show_figure(&"ash_antler")
	await wait(1.2)
	check_eq(figure.who, &"ash_antler", "it shows")
	check(figure.texture != null, "with a picture")
