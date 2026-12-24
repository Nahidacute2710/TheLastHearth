extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §3): the crack bar, shattering, relighting a person, finishing an animal, a
## boss that only remembers, repeated tricks, burning. Data and what is shown.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BAT: String = "res://scenes/enemies/ash_bat.tscn"
const OVERSEER: String = "res://scenes/enemies/minibosses/chain_overseer.tscn"
const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _room(weapon_path: String) -> void:
	await start_main()
	_state().call("equip_weapon", load(weapon_path))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = Vector2(120, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


## A creature facing Maren (no sneak bonus) that does nothing by itself but still runs its timers.
func _spawn(path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	enemy.set_target(null)
	enemy.set("_facing", -offset.normalized())
	return enemy


func _press_interact() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await wait_physics(2)
	var up: InputEventKey = key.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await wait_physics(1)


func test_crack_fills_by_kind_of_blow_and_closes_again() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _spawn(MINER, Vector2(20, 0))
	await wait_physics(1)
	var hurtbox: HurtboxComponent = miner.get_hurtbox()
	hurtbox.receive_hit(2, Vector2.ZERO, _body())
	check_eq(miner.crack.value, 12.0, "a plain blow: 6 per damage")
	miner.set("_facing", Vector2.RIGHT)
	miner.state = Enemy.State.IDLE
	var effects: HitEffects = HitEffects.new()
	effects.weapon_id = &"woodcutter_axe"
	hurtbox.receive_hit(1, Vector2.ZERO, _body(), effects)
	check_eq(miner.crack.value, 36.0, "from behind ×2, the right weapon ×2")
	check(miner.crack.ratio() > 0.3, "the bar shows it")
	await wait(3.6)
	check(miner.crack.value < 28.0, "closes when left alone (%.0f)" % miner.crack.value)


func test_same_trick_again_is_worth_less() -> void:
	var memory: HabitMemory = HabitMemory.new()
	check_eq(memory.record(&"parry"), 1.0, "first")
	check_eq(memory.record(&"parry"), 0.6, "second")
	check(memory.is_wary(&"parry") and memory.wariest() == &"parry", "it knows the trick")
	check_eq(memory.record(&"parry"), 0.3, "third")
	check_eq(memory.record(&"parry"), 0.0, "fourth")
	memory.record(&"backstab")
	memory.record(&"backstab")
	check(memory.factor(&"parry") > 0.0, "other tricks make it forget")
	memory.tick(13.0)
	check_eq(memory.factor(&"parry"), 1.0, "and time")


func test_shattered_person_is_relit_with_e() -> void:
	await _room(PICKAXE)
	_state().call("set_warmth", 0)
	_body().get_health().take_damage(2)
	var miner: Enemy = _spawn(MINER, Vector2(22, 0))
	await wait_physics(1)
	miner.add_crack(49.0)
	miner.get_health().take_damage(5)
	miner.get_hurtbox().receive_hit(3, Vector2.ZERO, _body())
	check(miner.is_shattered() and not miner.is_dead(), "the last blow shatters instead of killing")
	check_eq(miner.get_health().current_health, 1, "one health left")
	await wait(0.4)
	var souls: int = tree.get_nodes_in_group(&"freed_souls").size()
	await _press_interact()
	check(_body().get_relight().is_active(), "the lantern goes up")
	check(not _body().get_hurtbox().receive_hit(3, Vector2.ZERO, null), "nothing hurts her meanwhile")
	await wait(0.8)
	check(miner.is_dead(), "freed")
	check(tree.get_nodes_in_group(&"freed_souls").size() > souls, "the person's shape rises")
	check_eq(_state().call("get_warmth"), 25, "+25 Warmth")
	check_eq((_state().get("world") as WorldFlags).get_value(&"relit_count"), 1, "counted for the Name Wall")
	check_eq(_body().heart_shards, 1, "half a heart")
	check_eq(main.find_child("HUD", true, false).get("heart_shards"), 1, "HUD shows the half heart")
	var health: int = _body().get_health().current_health
	_body().on_soul_freed()
	check_eq(_body().get_health().current_health, health + 1, "two halves heal one")


func test_shatter_runs_out_and_a_freed_subject_does_no_harm() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _spawn(MINER, Vector2(22, 0))
	await wait_physics(1)
	miner.add_crack(100.0)
	check(miner.is_shattered(), "shattered")
	await wait(4.2)
	check(not miner.is_shattered() and miner.crack.value == 0.0, "the ash closed")
	await wait(0.6)
	miner.add_crack(100.0)
	check(_body().get_relight().start(), "relighting")
	miner.free()  # BUG-002: gone in the middle of it
	await wait(0.3)
	check(not _body().get_relight().is_active(), "stopped")
	check_eq(_body().state, Player.State.NORMAL, "Maren moves again")


func test_animal_goes_down_without_a_soul() -> void:
	await _room(PICKAXE)
	var bat: Enemy = _spawn(BAT, Vector2(20, 0))
	await wait_physics(1)
	bat.add_crack(30.0)
	check(_body().get_relight().start(), "finisher")
	await wait(0.8)
	check(not is_instance_valid(bat) or bat.is_dead(), "down")
	check_eq(tree.get_nodes_in_group(&"freed_souls").size(), 0, "nobody was inside")
	check_eq(_body().heart_shards, 0, "no half heart")


func test_mini_boss_remembers_but_is_never_finished_by_it() -> void:
	await _room(PICKAXE)
	var boss: Enemy = _spawn(OVERSEER, Vector2(26, 0))
	await wait_physics(1)
	var full: int = boss.get_health().current_health
	boss.add_crack(500.0)
	check(_body().get_relight().start(), "relight")
	await wait(0.8)
	check(not boss.is_dead(), "still standing")
	check_eq(boss.get_health().current_health, full - ceili(full * 0.12), "12 % of its health")
	check(not boss.is_shattered(), "closed again")
	boss.add_crack(500.0)
	check(not boss.is_shattered(), "cannot crack again at once")
	check(tree.get_nodes_in_group(WorldText.GROUP).size() >= 1, "says what it remembered")
	boss.get_health().current_health = 2
	boss.crack.set("_immune_left", 0.0)
	boss.add_crack(900.0)
	await wait(0.4)
	boss.relit(_body())
	check_eq(boss.get_health().current_health, 1, "never the killing blow")


func test_parry_cracks_and_burning_does_not_kill_the_shattered() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _spawn(MINER, Vector2(20, 0))
	await wait_physics(1)
	miner.on_parried(_body(), 45.0, 0.9)
	check_eq(miner.crack.value, 45.0, "parry")
	var fire: HitEffects = HitEffects.new()
	fire.burn = 3.0
	miner.get_hurtbox().receive_hit(1, Vector2.ZERO, null, fire)
	check(miner.burn.is_burning(), "on fire")
	var health: int = miner.get_health().current_health
	await wait(1.2)
	check_eq(miner.get_health().current_health, health - 1, "1 a second")
	miner.get_health().current_health = 1
	miner.add_crack(200.0)
	await wait(1.2)
	check(not miner.is_dead(), "the shattered do not burn to death")
