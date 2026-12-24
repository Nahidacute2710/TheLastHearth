extends "res://tests/test_case.gd"
## C4.2 Whispers of the Flame (docs/redesign/BLESSINGS.md): floor altars offer 3 run-only boons.

const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _messages() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _panel() -> BlessingPanel:
	return main.find_child("BlessingPanel", true, false) as BlessingPanel


func _enter_floor_one() -> AbandonedMine:
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	return level() as AbandonedMine


func _use_altar(altar: Node2D) -> void:
	player().global_position = altar.global_position + Vector2(0, 14)
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)


func test_fifteen_whispers_with_texts_and_a_starting_pool_of_six() -> void:
	await start_main()
	var table: BlessingTable = RunModifiers.TABLE
	check_eq(table.blessings.size(), 15, "15 whispers")
	var ids: Array[StringName] = []
	for blessing: BlessingData in table.blessings:
		check(not ids.has(blessing.id), "%s unique" % blessing.id)
		ids.append(blessing.id)
		for key: StringName in [blessing.name_key, blessing.whisper_key, blessing.description_key]:
			TranslationServer.set_locale("en")
			check(tr(key) != String(key), "%s has EN text" % key)
			TranslationServer.set_locale("vi")
			check(tr(key) != String(key), "%s has VI text" % key)
	TranslationServer.set_locale("en")
	check_eq(RunModifiers.pool().size(), 6, "six whispers from the start (Returning Flame works on every parry, D1)")
	_state().call("equip_weapon", load(PICKAXE))
	GameState.world.set_flag(&"blueprint_kitchen_cleaver")
	_state().call("craft_weapon", load(CLEAVER), true)
	GameState.world.set_flag(&"miniboss_1_10")
	var pool: Array[BlessingData] = RunModifiers.pool()
	check_eq(pool.size(), 8, "forging the cleaver + the Overseer add Hidden Edge and Deep Crack")
	check(RunModifiers.fits_loadout(table.get_blessing(RunModifiers.HIDDEN_EDGE)), "Hidden Edge suits the carried cleaver")
	check_eq(RunModifiers.weight(table.get_blessing(RunModifiers.HIDDEN_EDGE)), 6.0, "common ×2 when it fits")
	check_eq(RunModifiers.weight(table.get_blessing(RunModifiers.SMOLDERING_COAL)), 3.0, "common")


func test_draw_gives_three_different_new_whispers() -> void:
	await start_main()
	var run: RunModifiers = RunModifiers.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	check(run.take(RunModifiers.LIGHT_STEP), "take one")
	check(not run.take(RunModifiers.LIGHT_STEP), "not twice")
	for i: int in 20:
		var cards: Array[BlessingData] = run.draw(rng)
		check_eq(cards.size(), 3, "three cards")
		check(cards[0] != cards[1] and cards[1] != cards[2] and cards[0] != cards[2], "all different")
		for card: BlessingData in cards:
			check(card.id != RunModifiers.LIGHT_STEP, "never one already taken")
	check(run.take(RunModifiers.HUNGRY_FIRE) and run.take(RunModifiers.NIGHT_EYES), "three in all")
	check(run.is_full(), "full at three")
	check(not run.take(RunModifiers.MINER_HANDS), "no fourth")
	run.clear()
	check(run.taken.is_empty(), "cleared")


func test_altar_is_cold_on_day_one_then_offers_three_once_per_run() -> void:
	await start_main()
	var mine: AbandonedMine = await _enter_floor_one()
	var altar: SilentAltar = mine.find_children("*", "SilentAltar", true, false)[0] as SilentAltar
	check(not altar.is_lit(), "cold on day 1")
	await _use_altar(altar)
	check(not _panel().is_open(), "no whispers on day 1")
	check(_messages().has("A cold altar. Something in it is still asleep."), "cold toast")
	_state().set("day", 2)
	altar._on_blessing_changed()
	check(altar.is_lit(), "lit from day 2")
	await _use_altar(altar)
	check(_panel().is_open(), "the panel opens")
	check(tree.paused, "world paused")
	var ids: Array[StringName] = _panel().get_choice_ids()
	check_eq(ids.size(), 3, "three cards")
	check(_panel().get_card_text(0).contains("«"), "card shows the whisper line")
	_panel().choose(0)
	check(not _panel().is_open() and not tree.paused, "choosing closes it")
	check(GameState.blessings.has(ids[0]), "kept for the run")
	check(altar.is_used() and not altar.is_lit(), "the altar goes dark for this run")
	var name: String = tr(RunModifiers.TABLE.get_blessing(ids[0]).name_key)
	check(_messages().has("The flame whispers: %s" % name), "toast names it")
	await _use_altar(altar)
	check(not _panel().is_open(), "once per run")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(GameState.blessings.taken.is_empty(), "whispers fade when the run ends")


func test_smoldering_coal_kiln_and_last_breath() -> void:
	await start_main()
	await _enter_floor_one()
	var hud: Node = main.find_child("HUD", true, false)
	var before: int = player().call("get_max_health")
	player().get_health().take_damage(1)
	check(_state().call("take_blessing", RunModifiers.SMOLDERING_COAL, "test"), "take Smoldering Coal")
	check_eq(player().call("get_max_health"), before + 1, "+1 max health")
	check_eq(player().get_health().current_health, before, "and healed 1")
	check_eq(int(hud.get("max_health")), before + 1, "HUD shows the new max")
	check(_state().call("take_blessing", RunModifiers.KILN, "test2"), "take Kiln")
	check_eq(GameState.skills.warmth_max, 150, "Warmth max 150")
	GameState.add_warmth(200)
	check_eq(GameState.get_warmth(), 150, "fills to 150")
	check_eq(main.find_child("SkillHud", true, false).get("warmth_max"), 150, "HUD bar max 150")
	check_eq(GameState.blessings.skill_cost(load("res://data/skills/coal_blast.tres")), roundi((load("res://data/skills/coal_blast.tres") as SkillData).warmth_cost * 0.8), "spells cost less")
	check(_state().call("take_blessing", RunModifiers.LAST_BREATH, "test3"), "take Last Breath")
	player().get_health().take_damage(99)
	check_eq(player().get_health().current_health, 1, "Last Breath leaves 1 HP")
	check_eq(GameState.get_warmth(), 150, "and fills Warmth")
	check_eq(int(hud.get("current_health")), 1, "HUD shows 1")
	await wait(1.6)
	player().get_health().take_damage(99)
	check(player().get_health().is_dead(), "only once per run")
	await wait(2.5)
	check(GameState.blessings.taken.is_empty(), "death drops the whispers")
	check_eq(GameState.skills.warmth_max, 100, "Warmth max back to 100")


func test_light_step_and_keeper_memory_speed_cooldowns() -> void:
	await start_main()
	var run: RunModifiers = GameState.blessings
	check_eq(run.dodge_cooldown_factor(), 1.0, "normal dodge")
	run.take(RunModifiers.LIGHT_STEP)
	check_eq(run.dodge_cooldown_factor(), 0.75, "-25% dodge cooldown")
	check_eq(run.special_cooldown_speed(), 1.0, "normal special")
	run.take(RunModifiers.KEEPER_MEMORY)
	check(absf(run.special_cooldown_speed() - 1.0 / 0.65) < 0.001, "specials recover 35% faster")
	run.take(RunModifiers.HUNGRY_FIRE)
	check_eq(run.kill_warmth(), 5, "+5 Warmth a kill")
	run.clear()


## D1: the altar's fire gives two hearts back, once per run, and the HUD shows it.
func test_resting_at_the_altar_heals_once() -> void:
	await start_main()
	_state().set("day", 2)
	var mine: AbandonedMine = await _enter_floor_one()
	var altar: SilentAltar = mine.find_children("*", "SilentAltar", true, false)[0] as SilentAltar
	var health: HealthComponent = (player() as Player).get_health()
	check(altar.can_rest(), "the fire is warm")
	health.take_damage(3)
	var hurt: int = health.current_health
	altar._use(player())
	await wait(0.2)
	check_eq(health.current_health, hurt + SilentAltar.REST_HEAL, "two hearts back")
	check_eq(int(main.find_child("HUD", true, false).get("current_health") if main.find_child("HUD", true, false) != null else -1), health.current_health, "the HUD shows them")
	check(not altar.can_rest(), "once per run")
	health.take_damage(1)
	altar._use(player())
	check_eq(health.current_health, hurt + SilentAltar.REST_HEAL - 1, "no second rest")
