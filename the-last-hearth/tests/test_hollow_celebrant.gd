extends "res://tests/test_case.gd"
## D3: the Hollow Celebrant (docs/redesign/RUINS_ROOMS.md): six keepers hold the ring and cover him;
## each one called back thins the cover, slows him, opens the floor and leaves a light. He can be won
## without them. Three phases; three marks forget a skill (HUD, BUG-001); keepers freed midway break
## nothing (BUG-002); the lantern ends it, never a blow.


## The altar of floor 5, Maren in god mode, the fight engaged.
func _fight() -> HollowCelebrant:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.RUINS_AREA)
	(load("res://scenes/dungeon/ruins.gd") as GDScript).set("start_at_boss_gate", true)
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowCelebrant:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	var boss: HollowCelebrant = level().get("boss") as HollowCelebrant
	if boss == null:
		check(false, "the Celebrant waits in V5-13")
		return null
	_put(boss.arena.get_center() + Vector2(-60, 40))
	await _until(func() -> bool: return boss.is_engaged() and boss.rite != null, 90)
	return boss


func _put(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


func _until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


func _hit(boss: Enemy, damage: int = 1, effects: HitEffects = null) -> void:
	boss.get_hurtbox().receive_hit(damage, Vector2.ZERO, player(), effects)


func _phase(boss: HollowCelebrant, number: int) -> void:
	var health: HealthComponent = boss.get_health()
	for next: int in range(boss.phase + 1, number + 1):
		health.take_damage(health.current_health - int(health.max_health * boss._boss.phases[next - 1].from_ratio))
		await _until(func() -> bool: return not boss.is_transitioning(), 200)


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func _run(boss: HollowCelebrant, id: StringName) -> void:
	boss.moves.cancel()
	boss._change_state(Enemy.State.CHASE)
	boss.moves.start(boss.moves.get_move(id))


## Wakes the keeper of a post, breaks him open and calls him back.
func _call_back(boss: HollowCelebrant, post: int) -> void:
	var keeper: RiteKeeper = boss.rite.keeper_at(post)
	keeper.let_loose(player())
	await wait_physics(2)
	keeper.add_crack(999.0)
	await wait_physics(2)
	keeper.relit(player() as Player)
	await wait_physics(2)


func test_six_keepers_hold_the_ring_round_him() -> void:
	var boss: HollowCelebrant = await _fight()
	check_eq(boss.rite.keepers.size(), 6, "six keepers")
	check_eq(boss.rite.holding().size() + boss.rite.awake().size(), 6, "all of them alive")
	check_eq(boss.rite.pillars.size(), 4, "four name pillars")
	check(boss.moves.moves.size() >= 12, "at least 12 moves (%d)" % boss.moves.moves.size())
	var bar: Node = main.find_child("BossBar", true, false)
	check(bar.visible and bar.call("get_name_text") == "The Hollow Celebrant", "boss bar with his name")
	for i: int in 6:
		check(boss.arena.has_point(boss.rite.post_spot(i)), "post %d inside the hall" % i)
		check(boss.rite.keeper_at(i) != null and not boss.rite.keeper_at(i).get_hurtbox().monitorable, "a holding keeper cannot be struck")
	check(await _until(func() -> bool: return boss.rite.awake().size() == 2, 260), "two wake after a moment")
	await _phase(boss, 2)
	check_eq(boss.phase, 2, "phase 2")
	check_eq(boss.rite.awake().size(), 2, "two again, the first ones went back to the fire")
	await _phase(boss, 3)
	check_eq(boss.phase, 3, "phase 3")


func test_calling_a_keeper_back_weakens_him() -> void:
	var boss: HollowCelebrant = await _fight()
	var cover: float = boss._damage_factor()
	var speed: float = boss._speed_factor()
	check(cover <= 0.7, "six threads take a good part of every blow (%.2f)" % cover)
	(player() as Player).get_health().take_damage(3)
	var hurt: int = (player() as Player).get_health().current_health
	await _call_back(boss, 3)
	check_eq(boss.rite.freed_count(), 1, "one let go")
	check(boss._damage_factor() > cover, "less cover")
	check(boss._speed_factor() < speed, "slower")
	check(boss.is_stunned() or boss.crack.value > 0.0, "and he falters")
	check((player() as Player).get_health().current_health > hurt, "a little warmth for Maren")
	check(_texts().has(tr_en("CELEBRANT_LET_GO_1")), "he calls after them")
	var inside: Vector2 = boss.rite.post_spot(3)
	boss.rite.risen = 1.0
	check(not boss.rite.burns_at(inside), "that arc of the ring is out")
	check(boss.rite.burns_at(boss.rite.post_spot(0)), "the others burn on")
	check(boss.rite.is_safe(inside), "a light stays where he stood")


func tr_en(key: String) -> String:
	return TranslationServer.translate(key)


func test_a_keeper_struck_down_helps_nobody() -> void:
	var boss: HollowCelebrant = await _fight()
	var cover: float = boss._damage_factor()
	var keeper: RiteKeeper = boss.rite.keeper_at(1)
	keeper.let_loose(player())
	await wait_physics(2)
	keeper.crumble()
	await wait(0.6)
	check(boss.rite.keeper_at(1) == null, "gone")
	check_eq(boss._damage_factor(), cover, "the Celebrant took his thread himself")
	check(not boss.rite.is_safe(boss.rite.post_spot(1)), "and no light stays")


func test_the_ring_burns_once_and_pushes_inward() -> void:
	var boss: HollowCelebrant = await _fight()
	check(await _until(func() -> bool: return boss.rite.risen >= 1.0, 200), "it rises with Maren inside")
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	player().call("set_god_mode", false)
	var before: int = (player() as Player).get_health().current_health
	_put(boss.rite.global_position + RiteCircle.post_offset(4))
	await wait(0.5)
	check_eq((player() as Player).get_health().current_health, before - 1, "one burn")
	check(RiteCircle.depth(player().global_position - boss.rite.global_position) < 0.0, "back inside")


func test_hitting_him_while_he_reads_breaks_it_off() -> void:
	var boss: HollowCelebrant = await _fight()
	_run(boss, &"read")
	check(await _until(func() -> bool: return boss.is_reading(), 120), "he reads")
	check(_texts().has("INTERRUPT HIS READING!"), "said on screen")
	for i: int in 3:
		boss.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(3)
	check(not boss.is_reading() and boss.is_stunned(), "three hits: he loses his place")
	check(tree.get_nodes_in_group(&"flame_rings").is_empty(), "no fire answers")
	await _until(func() -> bool: return not boss.is_stunned(), 300)
	_run(boss, &"read")
	check(await _until(func() -> bool: return not tree.get_nodes_in_group(&"flame_rings").is_empty(), 400), "left alone: a ring of fire")


func test_he_drinks_only_from_those_who_hold() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 2)
	boss.get_health().take_damage(100)
	var before: int = boss.get_health().current_health
	_run(boss, &"drink")
	await _until(func() -> bool: return boss.is_reading(), 120)
	check(boss.rite.drawn_post >= 0, "from one of them")
	await _until(func() -> bool: return not boss.is_reading(), 300)
	check(boss.get_health().current_health > before, "left alone he heals a little")
	check(boss.get_health().current_health <= int(boss.get_health().max_health * boss._boss.phases[1].from_ratio), "never over the mark")
	for i: int in 6:
		if boss.rite.keeper_at(i) != null:
			await _call_back(boss, i)
	check_eq(boss._damage_factor(), 1.0, "nobody holds: no cover left")
	check_eq(boss.moves.get_move(&"drink").liking.call(MarenRead.of(boss)), 0.0, "and nothing to drink")


func test_three_ash_marks_forget_one_skill_with_a_warning() -> void:
	var boss: HollowCelebrant = await _fight()
	GameState.unlock_skill(&"ash_step")
	GameState.set_warmth(100)
	await _phase(boss, 2)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	var hud: Node = main.find_child("SkillHud", true, false)
	var slot: int = -1
	for each: int in SkillLoadout.SLOT_COUNT:
		if GameState.skills.get_equipped(each) != null:
			slot = each
	for i: int in 3:
		boss.marks.add_mark()
	check(boss.marks.is_warning(), "the third one warns first")
	check(hud.call("get_slot_state", slot)["fading"], "the slot shakes on the HUD")
	check(await _until(func() -> bool: return bool(hud.call("get_slot_state", slot)["forgotten"]), 90), "then the slot is forgotten")
	var skills: PlayerSkills = player().find_children("*", "PlayerSkills", true, false)[0] as PlayerSkills
	check(not skills.use_slot(slot, Vector2.RIGHT), "it cannot be used")
	await wait(3.2)
	check(not skills.is_forgotten(slot) and not hud.call("get_slot_state", slot)["forgotten"], "only for 3 s, HUD too")


func test_the_light_of_a_freed_keeper_keeps_the_ash_off() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 2)
	await _call_back(boss, 2)
	boss.rite.call_back()
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 2:
		boss.marks.add_mark()
	_put(boss.rite.post_spot(2) + Vector2(0, -10))
	await wait(1.3)
	check_eq(boss.marks.marks, 0, "a second in the light: remembered")
	player().call("set_god_mode", false)
	boss._send_wave(0, 400.0)
	await wait(1.0)
	check_eq(boss.marks.marks, 0, "the wave passes her by")
	_put(boss.rite.global_position + Vector2(40, 20))
	boss._send_wave(0, 200.0)
	await wait(1.0)
	check_eq(boss.marks.marks, 1, "anywhere else it leaves a mark")


func test_calling_the_names_back_in_order_breaks_him() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 3)
	boss.moves.cancel()
	boss._change_state(Enemy.State.CHASE)
	boss.chant.start(RandomNumberGenerator.new())
	check(await _until(func() -> bool: return boss.is_answer_time(), 500), "four pillars shine, then it is her turn")
	check(_texts().has("STRIKE THE PILLARS IN ORDER!"), "said on screen")
	for i: int in 4:
		boss.chant.next_pillar().get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(3)
	check(boss.is_stunned() and boss.crack.value > 0.0, "right: he breaks")
	await _until(func() -> bool: return not boss.is_stunned(), 300)
	boss.chant.start(RandomNumberGenerator.new())
	await _until(func() -> bool: return boss.is_answer_time(), 500)
	boss.rite.pillars[boss.chant.order[2]].get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(3)
	var waves: Array[Node] = tree.get_nodes_in_group(&"ash_waves")
	check(waves.size() == 1 and (waves[0] as AshWave).damage == 2, "wrong: a wave of 2 damage")


func test_every_move_runs_and_cleans_up() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 3)
	for move: EnemyMove in boss.moves.moves:
		_put(boss.global_position + Vector2(46, 0))
		_run(boss, move.id)
		await wait_physics(4)
		check_eq(boss.get_move(), move.id, "%s starts" % move.id)
		boss.moves.cancel()
	check_eq(boss.rite.drawn_post, -1, "nothing left hanging")


func test_he_kneels_and_the_lantern_ends_it() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 2)
	boss.rite.keeper_at(boss.rite.holding()[0]).free()  # BUG-002: one is gone midway
	boss.marks.free()
	boss._send_wave(0, 300.0)
	await wait(0.4)
	await finish(boss)
	await wait(0.5)
	check(GameState.world.has(GameState.CELEBRANT_FLAG), "the kill is remembered")
	check(GameState.world.has(&"mem_ruins_3") and GameState.world.has(&"root_coal_shard"), "Memory Fragment and Root Coal shard")
	check_eq(tree.get_nodes_in_group(&"ash_waves").size(), 0, "no wave left behind")
	check(not main.find_child("BossBar", true, false).visible, "boss bar gone")
	check(boss.rite.over and boss.rite.holding().is_empty(), "whoever still held may go")
	check(is_instance_valid(boss), "he has more to say")
	var id: int = boss.get_instance_id()
	boss = null
	check(await _until(func() -> bool: return not is_instance_id_valid(id), 700), "then he goes")


## D6: the weak bot fell to the second and third blow arriving together, not to one move.
func test_a_blow_that_lands_is_followed_by_a_breath() -> void:
	var boss: HollowCelebrant = await _fight()
	var keeper: RiteKeeper = boss.rite.keeper_at(2)
	keeper.let_loose(player())
	await wait_physics(2)
	boss.moves.cancel()
	boss.moves._wait = 0.0
	keeper.moves._wait = 0.0
	player().call("get_hurtbox").hurt.emit(1, Vector2.ZERO, boss)
	check(boss.moves._wait >= HollowCelebrant.EASE - 0.05, "he waits a breath")
	check(keeper.moves._wait >= HollowCelebrant.EASE_KEEPERS - 0.05, "the keeper beside him waits longer")
	check(boss.rite._spare_left > 1.0, "the ring gives her back without burning her as well")
	keeper.moves._wait = 0.0
	_run(boss, &"sweep")
	boss.moves.let_up(HollowCelebrant.EASE)
	await wait_physics(2)
	check(keeper.moves._wait > 0.3, "keepers hold theirs while his own blow is on its way")
	await _until(func() -> bool: return boss.moves.current == null, 200)
	check(not boss.moves.history.has(&"sweep_back"), "a sweep that landed is not followed by the second one")
	check(boss.moves._wait >= HollowCelebrant.EASE, "and the breath is counted from its end")
