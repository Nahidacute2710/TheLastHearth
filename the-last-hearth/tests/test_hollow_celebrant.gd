extends "res://tests/test_case.gd"
## C6.4: the Hollow Celebrant (RUINS_DESIGN.md §5): 340 health, three looping phases (interrupt the
## rite, ash marks and firelight, call the names back), each taught on screen; results are temporary;
## the forgotten skill shows on the HUD (BUG-001) and things freed midway break nothing (BUG-002).


## Floor 3's ritual hall, Maren in god mode, the fight engaged.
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
		check(false, "the Celebrant waits in T3-11")
		return null
	_put(boss.arena.get_center() + Vector2(-60, 40))
	await _until(func() -> bool: return boss.is_engaged() and boss.loop != null and boss.rite != null, 90)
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


func _due(boss: HollowCelebrant) -> void:
	boss.loop.time = boss.loop.window_at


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


func test_he_waits_in_the_ritual_hall_with_three_phases() -> void:
	var boss: HollowCelebrant = await _fight()
	check_eq(boss.get_health().max_health, 340, "340 health 🧪")
	check_eq(boss.rite.furnaces.size(), 4, "four furnaces")
	check_eq(boss.rite.pillars.size(), 4, "four name pillars")
	var bar: Node = main.find_child("BossBar", true, false)
	check(bar.visible and bar.call("get_name_text") == "The Hollow Celebrant", "boss bar with his name")
	for furnace: RiteFurnace in boss.rite.furnaces:
		check(boss.arena.has_point(furnace.global_position), "furnace inside the hall")
	await _phase(boss, 2)
	check_eq(boss.phase, 2, "phase 2 at 70 %")
	await _phase(boss, 3)
	check_eq(boss.phase, 3, "phase 3 at 35 %")


# --- phase 1 ----------------------------------------------------------------------------------------

func test_interrupting_two_readings_makes_him_kneel() -> void:
	var boss: HollowCelebrant = await _fight()
	_due(boss)
	check(await _until(func() -> bool: return boss.is_reading(), 500), "he reads at a furnace")
	check(_texts().has("INTERRUPT HIS READING!"), "said on screen")
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		if (node as WorldText).text == "INTERRUPT HIS READING!":
			check((node as WorldText).global_position.y >= boss.arena.position.y + 40.0, "below the boss bar, even at the top furnace")
	check(GameState.has_flag(&"hint_celebrant_rite"), "Maren's hint, once")
	for i: int in 3:
		_hit(boss)
	await wait_physics(3)
	check(not boss.is_reading() and not boss.is_stunned(), "three hits: he loses his place")
	check_eq(boss.rite.lit().size(), 0, "that furnace stays dark")
	check(await _until(func() -> bool: return boss.is_reading(), 700), "he goes on to the next one")
	var crack: HitEffects = HitEffects.new()
	crack.armor_break = 2.0
	_hit(boss, 1, crack)
	await wait_physics(3)
	check(boss.is_stunned() and boss.is_armor_broken(), "one Armor Piercer, the second time: he kneels")
	check(await _until(func() -> bool: return not boss.is_stunned(), 300), "only for a while")


func test_four_lit_furnaces_release_the_devouring_flame() -> void:
	var boss: HollowCelebrant = await _fight()
	_due(boss)
	check(await _until(func() -> bool: return boss.rite.lit().size() == 1, 700), "the first burns")
	check(await _until(func() -> bool: return not tree.get_nodes_in_group(&"ash_waves").is_empty(), 1800), "all four: a ring of fire")
	check_eq((tree.get_nodes_in_group(&"ash_waves")[0] as AshWave).damage, 2, "that hurts")
	check_eq(boss.rite.lit().size(), 0, "then the furnaces go out: nothing is kept")


func test_a_lit_furnace_can_be_put_out() -> void:
	var boss: HollowCelebrant = await _fight()
	var furnace: RiteFurnace = boss.rite.furnaces[1]
	GameState.unlock_skill(&"ash_step")
	GameState.set_warmth(0)
	furnace.light(true)
	furnace.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	check(furnace.is_lit, "one blow is not enough")
	furnace.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	check(not furnace.is_lit, "two are")
	check_eq(GameState.get_warmth(), 10, "+10 Warmth")
	check_eq(main.find_child("SkillHud", true, false).call("get_shown_warmth"), 10, "on the HUD too")
	furnace.light(true)
	furnace.get_hurtbox().receive_hit(3, Vector2.ZERO, player())
	check(not furnace.is_lit, "or one Coal Blast")


# --- phase 2 ----------------------------------------------------------------------------------------

func test_three_ash_marks_forget_one_skill_with_a_warning() -> void:
	var boss: HollowCelebrant = await _fight()
	GameState.unlock_skill(&"ash_step")
	GameState.set_warmth(100)
	await _phase(boss, 2)
	check_eq(boss.rite.lit().size(), 1, "one fire always burns")
	_put(boss.arena.get_center() + Vector2(50, 40))
	var hud: Node = main.find_child("SkillHud", true, false)
	var slot: int = -1
	for each: SkillData.Slot in SkillLoadout.SLOT_KEYS:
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


func test_firelight_wipes_the_marks() -> void:
	var boss: HollowCelebrant = await _fight()
	GameState.unlock_skill(&"ash_step")
	await _phase(boss, 2)
	for i: int in 3:
		boss.marks.add_mark()
	_put(boss.rite.lit()[0].global_position + Vector2(0, 24))
	boss.marks.warning = 5.0
	boss.marks.set("_warn_left", 5.0)
	await wait(1.2)
	check_eq(boss.marks.marks, 0, "one second by the fire: remembered")


func test_ash_wave_marks_unless_in_firelight() -> void:
	var boss: HollowCelebrant = await _fight()
	player().call("set_god_mode", false)
	await _phase(boss, 2)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	_put(boss.global_position + Vector2(50, 50))
	var health: Node = player().call("get_health")
	var before: int = int(health.get("current_health"))
	var wave: AshWave = boss._send_wave(0, 200.0)
	wave.is_safe = Callable()
	await _until(func() -> bool: return wave == null or not is_instance_valid(wave) or wave.has_met(), 120)
	check_eq(boss.marks.marks, 1, "one mark")
	check_eq(int(health.get("current_health")), before, "no damage")
	var second: AshWave = boss._send_wave(0, 200.0)
	second.is_safe = func(_at: Vector2) -> bool: return true
	await wait(1.4)
	check_eq(boss.marks.marks, 1, "firelight lets it pass")


func test_hitting_him_by_the_fire_burns_him_and_missing_heals_him() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 2)
	_due(boss)
	check(await _until(func() -> bool: return boss.is_warming(), 700), "he warms himself at a furnace")
	check(_texts().has("HIT HIM BY THE FIRE!"), "said on screen")
	_hit(boss)
	_hit(boss)
	await wait_physics(3)
	check(boss.is_stunned(), "his own fire burns him")
	check(boss.rite.lit().size() >= 1, "a fire always stays")
	await _until(func() -> bool: return not boss.is_stunned(), 300)
	boss.get_health().take_damage(40)
	boss.loop.restart()
	_due(boss)
	await _until(func() -> bool: return boss.is_warming(), 700)
	var before: int = boss.get_health().current_health
	await _until(func() -> bool: return not boss.is_warming(), 300)
	var after: int = boss.get_health().current_health
	check(after > before and after <= int(340 * 0.7), "missed: heals a little, never over the mark (%d -> %d)" % [before, after])


# --- phase 3 ----------------------------------------------------------------------------------------

func test_calling_the_names_back_in_order_stuns_him() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 3)
	_due(boss)
	check(await _until(func() -> bool: return boss.is_answer_time(), 500), "four pillars shine, then it is her turn")
	check(_texts().has("STRIKE THE PILLARS IN ORDER!"), "said on screen")
	check(boss.rite.pillars.all(func(p: NamePillar) -> bool: return p.waiting), "all four pillars wait, outlined")
	for i: int in 4:
		boss.chant.next_pillar().get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(3)
	check(boss.is_stunned() and boss.is_armor_broken(), "right: stunned, no armour")


func test_a_wrong_pillar_sends_the_wave_of_oblivion() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 3)
	_due(boss)
	await _until(func() -> bool: return boss.is_answer_time(), 500)
	boss.rite.pillars[boss.chant.order[2]].get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(3)
	check(not boss.is_stunned(), "wrong: no stun")
	var waves: Array[Node] = tree.get_nodes_in_group(&"ash_waves")
	check(waves.size() == 1 and (waves[0] as AshWave).damage == 2, "a wave of 2 damage")
	check(not boss.chant.is_answering(), "the pillars go dark")


func test_feint_pillar_is_dim_and_silent() -> void:
	var boss: HollowCelebrant = await _fight()
	var audio: Node = main.find_child("Audio", true, false)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	(audio.get("played") as Array).clear()
	boss.chant.feint(RandomNumberGenerator.new())
	for id: StringName in audio.get("played"):
		check(not String(id).begins_with("rite_note"), "no note on a feint")


# --- moves and end ----------------------------------------------------------------------------------

func test_real_blows_glint_and_feints_do_not() -> void:
	var boss: HollowCelebrant = await _fight()
	boss._cd = boss._cd.duplicate() as CelebrantData
	boss._cd.feint_chance = 0.0
	boss.loop.running = false
	_put(boss.global_position + Vector2(30, 0))
	check(await _until(func() -> bool: return boss.state == Enemy.State.ATTACK, 400), "he strikes")
	check(boss.glint.flashes >= 1, "with a glint before")
	boss._cd.feint_chance = 1.0
	check(await _until(func() -> bool: return boss.is_feinting(), 900), "he feints")
	var before: int = boss.glint.flashes
	await _until(func() -> bool: return not boss.is_feinting(), 120)
	check_eq(boss.glint.flashes, before, "no glint")


func test_furnace_freed_midway_and_death_clean_up() -> void:
	var boss: HollowCelebrant = await _fight()
	await _phase(boss, 2)
	var marks_node: AshMarks = boss.marks
	marks_node.queue_free()
	await wait_physics(2)
	boss._send_wave(0, 300.0)
	await wait(0.6)
	boss.get_health().take_damage(999)
	await wait(0.5)
	check(GameState.world.has(GameState.CELEBRANT_FLAG), "the kill is remembered")
	check(GameState.world.has(&"mem_ruins_3") and GameState.world.has(&"root_coal_shard"), "Memory Fragment and Root Coal shard")
	check_eq(tree.get_nodes_in_group(&"ash_waves").size(), 0, "no wave left behind")
	check(not main.find_child("BossBar", true, false).visible, "boss bar gone")
