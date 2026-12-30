extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §3): the crack bar, shattering, relighting a person, finishing an animal, a
## boss that only remembers, repeated tricks, burning. Data and what is shown.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BAT: String = "res://scenes/enemies/ash_bat.tscn"
const OVERSEER: String = "res://scenes/enemies/minibosses/chain_overseer.tscn"
const BROOD: String = "res://scenes/enemies/minibosses/brood_mother.tscn"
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
	check(not is_instance_valid(miner) or miner.is_dead(), "freed")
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
	await wait(0.2)
	check_eq((_body().get_node("%Sprite") as Sprite2D).modulate.a, 1.0, "D6.1: nobody sees through her while she relights")
	check_eq((_body().get_node("%Sprite").get_node(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator).current_action(), &"idle", "D6.1: she stands with the lantern, no roll")
	await wait(0.6)
	check(not is_instance_valid(bat) or bat.is_dead(), "down")
	check_eq(tree.get_nodes_in_group(&"freed_souls").size(), 0, "nobody was inside")
	check_eq(_body().heart_shards, 0, "no half heart")


func test_boss_crack_is_an_opening_without_the_key() -> void:
	await _room(PICKAXE)
	var boss: Enemy = _spawn(OVERSEER, Vector2(26, 0))
	await wait_physics(1)
	var full: int = boss.get_health().current_health
	boss.add_crack(500.0)
	check(boss.is_shattered(), "open")
	check(not boss.can_be_relit() and not _body().get_relight().start(), "no E in the middle of a fight")
	check_eq(boss.get_health().current_health, full, "no health lost by it")
	boss.get_hurtbox().receive_hit(10, Vector2.ZERO, _body())
	check(full - boss.get_health().current_health <= 12, "at most a fifth more (%d)" % (full - boss.get_health().current_health))
	_body().call("set_god_mode", true)
	await wait(Enemy.OPENING_TIME + 0.1)
	check(not boss.is_shattered(), "about two seconds")
	check_eq(level().find_children("*", "CrackBurst", true, false).size(), 1, "then the ash bursts off him, announced")
	boss.add_crack(500.0)
	check(not boss.is_shattered(), "cannot crack again at once")


func test_burst_after_an_opening_pushes_and_can_be_dodged() -> void:
	await _room(PICKAXE)
	var boss: Enemy = _spawn(OVERSEER, Vector2(26, 0))
	await wait_physics(1)
	boss.add_crack(500.0)
	await wait(Enemy.OPENING_TIME + 0.1)
	var burst: Node2D = level().find_children("*", "CrackBurst", true, false)[0] as Node2D
	check(burst != null, "announced")
	var hp: int = _body().get_health().current_health
	_body().global_position = boss.global_position + Vector2(CrackBurst.RADIUS + 30.0, 0)
	_body().reset_physics_interpolation()
	boss.set_physics_process(false)
	await wait(CrackBurst.WARN + 0.1)
	check_eq(_body().get_health().current_health, hp, "out of the ring nothing happens")


func test_a_person_kneels_and_is_lit_once_and_maren_is_safe() -> void:
	await _room(PICKAXE)
	var boss: Enemy = _spawn(OVERSEER, Vector2(26, 0))
	var died: Array[bool] = [false]
	(tree.root.get_node("EventBus") as Node).connect(&"enemy_died", func(_d: EnemyData, _at: Vector2) -> void: died[0] = true)
	await wait_physics(1)
	boss.get_health().take_damage(9999)
	await wait_physics(3)
	check(boss.kneeling and not boss.is_dead() and not died[0], "on his knees, not dead")
	check(level().find_children("*", "KneelMark", true, false).size() == 1, "the key shows, without a clock")
	check(not _body().get_hurtbox().receive_hit(3, Vector2.ZERO, null), "nothing hurts Maren any more")
	await wait(1.0)
	check(boss.kneeling, "he waits")
	check(_body().get_relight().start(), "the lantern goes up")
	await wait(PlayerRelight.ENDING_TIME + 0.1)
	check(died[0], "that is the end of the fight")
	check(tree.get_nodes_in_group(WorldText.GROUP).size() >= 1, "with what he remembered")
	await wait(0.6)
	check(_body().get_hurtbox().receive_hit(1, Vector2.ZERO, null), "the shelter is gone with him")


func test_a_beast_has_no_key_at_the_end() -> void:
	await _room(PICKAXE)
	var beast: Enemy = _spawn(BROOD, Vector2(40, 0))
	await wait_physics(1)
	beast.get_health().take_damage(9999)
	await wait_physics(2)
	check(beast.is_dead() and not beast.kneeling, "she falls at once")
	check(not _body().get_relight().start(), "and there is nothing to light")
	await wait(2.6)
	check(not is_instance_valid(beast), "her own death scene ends")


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
