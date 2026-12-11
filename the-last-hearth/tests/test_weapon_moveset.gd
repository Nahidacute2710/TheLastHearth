extends "res://tests/test_case.gd"
## C1.2: step-based combos (startup / active / recovery), the hammer's 3-level charge, armor break,
## stun, the pickaxe's Armor Break special, backstabs, dodge cancels. docs/redesign/WEAPONS.md.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const BEETLE_SCENE: String = "res://scenes/enemies/coal_beetle.tscn"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const FOREMAN_DATA: String = "res://data/enemies/hollow_foreman.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _attack() -> PlayerAttack:
	return player().get_node("WeaponPivot") as PlayerAttack


func _hitbox() -> HitboxComponent:
	return _attack().get_node("Hitbox") as HitboxComponent


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


## Mine start room without enemies, player at `at`, carrying `weapon_path`.
func _room(at: Vector2, weapon_path: String) -> void:
	await start_main()
	_state().call("equip_weapon", load(weapon_path))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = at
	player().reset_physics_interpolation()
	await wait_physics(2)


func _spawn(path: String, at: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, at)
	return enemy


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


func test_steps_have_startup_then_hit_then_recovery() -> void:
	await _room(Vector2(120, 140), PICKAXE)
	var miner: Enemy = _spawn(MINER_SCENE, player().global_position + Vector2(22, -8))
	miner.set_physics_process(false)
	await wait_physics(2)
	check(_attack().attack_towards(Vector2.RIGHT), "step 1 starts")
	check_eq(_attack().get_phase(), PlayerAttack.Phase.STARTUP, "startup first")
	check(not _hitbox().is_active(), "no hitbox during startup")
	check_eq(_hp(miner), 6, "no damage during startup")
	await wait(0.13)
	check_eq(_hp(miner), 4, "the hit lands after the startup (2 damage)")
	check(not _attack().attack_towards(Vector2.RIGHT), "no new step while one runs")
	await wait(0.3)
	check_eq(_attack().get_phase(), PlayerAttack.Phase.IDLE, "step over")


func test_presses_chain_the_pickaxe_combo_and_a_pause_resets_it() -> void:
	await _room(Vector2(120, 140), PICKAXE)
	var attack: PlayerAttack = _attack()
	attack.press_attack(Vector2.RIGHT)
	await wait(0.05)
	attack.press_attack(Vector2.RIGHT)  # buffered during step 1
	attack.release_attack(Vector2.RIGHT)
	await wait(0.45)
	check_eq(attack.last_step_index, 1, "a buffered press continues to step 2")
	await wait(0.9)
	attack.attack_towards(Vector2.RIGHT)
	await wait(0.2)
	check_eq(attack.last_step_index, 0, "after the chain window the combo starts over")


func test_hammer_charges_three_levels_with_rising_sounds_and_bar() -> void:
	await _room(Vector2(120, 140), HAMMER)
	var attack: PlayerAttack = _attack()
	var bar: ChargeIndicator = player().get_node("%ChargeIndicator") as ChargeIndicator
	check(attack.press_attack(Vector2.RIGHT), "the hammer charges on press")
	check(attack.is_charging(), "charging")
	await wait(0.55)
	check_eq(attack.get_charge_level(), 1, "level 1 after 0.5 s")
	check(bar.visible and bar.level == 1, "bar shows level 1")
	await wait(0.5)
	check_eq(attack.get_charge_level(), 2, "level 2 after 1.0 s")
	await wait(0.65)
	check_eq(attack.get_charge_level(), 3, "level 3 after 1.6 s")
	check(bar.level == 3, "bar shows level 3")
	for id: StringName in [&"charge_lv1", &"charge_lv2", &"charge_lv3"]:
		check(_played().has(id), "%s sound" % id)
	attack.release_attack(Vector2.RIGHT)
	await wait(0.05)
	check(attack.last_swing_charged and attack.last_charge_level == 3, "level 3 swing")
	check_eq(_hitbox().damage, 11, "4 + 7 at level 3")
	check(not bar.visible, "bar hidden after release")


func test_hammer_auto_releases_and_a_short_press_is_a_normal_swing() -> void:
	await _room(Vector2(120, 140), HAMMER)
	var attack: PlayerAttack = _attack()
	attack.press_attack(Vector2.RIGHT)
	await wait(0.1)
	attack.release_attack(Vector2.RIGHT)
	check(not attack.is_charging(), "released")
	await wait(0.35)
	check(not attack.last_swing_charged, "a short press is the normal swing")
	check_eq(_hitbox().damage, 4, "normal hammer damage")
	await wait(0.6)
	attack.press_attack(Vector2.RIGHT)
	await wait(2.6)
	check(not attack.is_charging(), "auto-released after 2.4 s")
	check_eq(attack.last_charge_level, 3, "at the top level")


func test_level_two_breaks_armor_and_level_three_stuns() -> void:
	await _room(Vector2(120, 140), HAMMER)
	var beetle: Enemy = _spawn(BEETLE_SCENE, player().global_position + Vector2(24, -8))
	beetle.set_target(null)
	await wait_physics(2)
	beetle.get_health().reset(99)
	check(beetle.has_active_armor(), "the beetle starts armoured")
	_attack().press_attack(Vector2.RIGHT)
	await wait(1.1)
	_attack().release_attack(Vector2.RIGHT)
	await wait(0.1)
	check(beetle.is_armor_broken(), "level 2 breaks the armor")
	check(not beetle.is_stunned(), "level 2 does not stun")
	await wait_physics(2)
	check((beetle.get_node("%Sprite") as Sprite2D).modulate.is_equal_approx(Enemy.ARMOR_BROKEN_TINT) or beetle.state == Enemy.State.HURT, "broken armor is shown (tint) or it flinches")
	await wait(2.2)
	check(not beetle.is_armor_broken(), "armor back after 2 s")
	beetle.global_position = player().global_position + Vector2(24, -8)
	_attack().press_attack(Vector2.RIGHT)
	await wait(1.7)
	_attack().release_attack(Vector2.RIGHT)
	await wait(0.1)
	check(beetle.is_stunned(), "level 3 stuns")
	check(beetle.is_armor_broken(), "and breaks the armor")
	await wait(1.6)
	check(not beetle.is_stunned(), "the stun ends")


func test_hit_while_charging_loses_the_charge_but_level_three_stands() -> void:
	await _room(Vector2(120, 140), HAMMER)
	var body: Player = player() as Player
	_attack().press_attack(Vector2.RIGHT)
	await wait(0.6)
	(body.get_node("%Hurtbox") as HurtboxComponent).receive_hit(1, Vector2(200, 0), null)
	check(not _attack().is_charging(), "a hit loses the charge")
	check_eq(body.state, Player.State.KNOCKBACK, "below level 3 she staggers")
	await wait(1.0)
	_attack().press_attack(Vector2.RIGHT)
	await wait(1.7)
	(body.get_node("%Hurtbox") as HurtboxComponent).receive_hit(1, Vector2(200, 0), null)
	check(not _attack().is_charging(), "charge lost")
	check_eq(body.state, Player.State.NORMAL, "at level 3 she does not stagger")


func test_dodge_cancels_recovery_but_not_startup_except_the_cleaver() -> void:
	await _room(Vector2(120, 140), PICKAXE)
	var body: Player = player() as Player
	_attack().attack_towards(Vector2.RIGHT)
	check(not body.dodge(Vector2.LEFT), "no dodge during the pickaxe startup")
	await wait(0.2)
	check_eq(_attack().get_phase(), PlayerAttack.Phase.RECOVERY, "in recovery")
	check(body.dodge(Vector2.LEFT), "a dodge cancels the recovery")
	check_eq(_attack().get_phase(), PlayerAttack.Phase.IDLE, "step cancelled")
	await wait(1.0)
	_state().call("equip_weapon", load(CLEAVER))
	await wait_physics(2)
	_attack().attack_towards(Vector2.RIGHT)
	check_eq(_attack().get_phase(), PlayerAttack.Phase.STARTUP, "cleaver startup")
	check(body.dodge(Vector2.LEFT), "the cleaver's dodge cancels the startup too")


func test_armor_break_special_breaks_armor_and_stuns() -> void:
	await _room(Vector2(120, 140), PICKAXE)
	var beetle: Enemy = _spawn(BEETLE_SCENE, player().global_position + Vector2(24, -8))
	beetle.set_target(null)
	await wait_physics(2)
	var special: WeaponSpecial = _attack().get_special()
	check(special != null, "the pickaxe has its special")
	check((player() as Player).use_special(Vector2.RIGHT), "special starts")
	check(_played().has(&"armor_break_windup"), "wind-up rasp")
	check_eq(_hp(beetle), 12, "no damage during the wind-up")
	await wait(0.45)
	check_eq(_hp(beetle), 9, "3 damage")
	check(beetle.is_armor_broken(), "armor broken")
	check(beetle.is_stunned(), "stunned")
	check(_played().has(&"armor_break"), "armor crack sound")
	check(not (player() as Player).use_special(Vector2.RIGHT), "on cooldown")
	check(special.cooldown_left > 5.0, "6 s cooldown")
	check(special.get_cooldown_ratio() > 0.8, "cooldown ratio for the HUD")
	await wait(1.4)
	check(not beetle.is_stunned(), "stun over after 1.2 s")
	check(beetle.is_armor_broken(), "armor still broken (4 s)")


func test_armor_break_windup_interrupted_gives_a_short_cooldown() -> void:
	await _room(Vector2(120, 140), PICKAXE)
	var body: Player = player() as Player
	body.use_special(Vector2.RIGHT)
	await wait(0.1)
	(body.get_node("%Hurtbox") as HurtboxComponent).receive_hit(1, Vector2(100, 0), null)
	var special: WeaponSpecial = _attack().get_special()
	check(not special.is_busy(), "the wind-up is cancelled")
	check(special.cooldown_left > 1.5 and special.cooldown_left <= 2.0, "2 s cooldown")


func test_bosses_cap_armor_break_and_ignore_stun() -> void:
	var foreman: EnemyData = load(FOREMAN_DATA)
	check(foreman.stun_immune, "boss is stun immune (until C3)")
	check(is_equal_approx(foreman.max_armor_break, 1.5), "boss armor break capped at 1.5 s")


func test_cleaver_backstab_from_behind_only() -> void:
	await _room(Vector2(120, 140), CLEAVER)
	var body: Player = player() as Player
	var miner: Enemy = _spawn(MINER_SCENE, body.global_position + Vector2(14, 0))
	await wait_physics(2)
	miner.set_target(null)
	miner.set("_facing", Vector2.RIGHT)  # looks away from Maren: she is behind it
	miner.set_physics_process(false)
	_attack().attack_towards(Vector2.RIGHT)
	await wait(0.08)
	check_eq(_hp(miner), 3, "1 + 2 backstab")
	check_eq(_attack().last_backstabs, 1, "counted as a backstab")
	check(_played().has(&"crit_hit"), "backstab plays the crit sound")
	miner.set("_facing", Vector2.LEFT)  # facing Maren
	await wait(0.25)
	_attack().attack_towards(Vector2.RIGHT)
	await wait(0.08)
	check_eq(_hp(miner), 2, "1 from the front")


func test_cleaver_has_no_backstab_on_armour_and_survives_a_freed_target() -> void:
	await _room(Vector2(120, 140), CLEAVER)
	var body: Player = player() as Player
	var beetle: Enemy = _spawn(BEETLE_SCENE, body.global_position + Vector2(14, 0))
	await wait_physics(2)
	beetle.set_target(null)
	beetle.set("_facing", Vector2.RIGHT)
	beetle.set_physics_process(false)
	_attack().attack_towards(Vector2.RIGHT)
	await wait(0.08)
	check_eq(_hp(beetle), 11, "armour: only 1, no backstab")
	beetle.queue_free()
	await wait_physics(2)
	_attack().press_attack(Vector2.RIGHT)
	_attack().release_attack(Vector2.RIGHT)
	await wait(0.4)
	check(true, "no error after the target was freed")
