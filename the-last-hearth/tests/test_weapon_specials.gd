extends "res://tests/test_case.gd"
## C1.3: the specials of the Kitchen Cleaver (throw and recall), Smith's Hammer (ground slam) and
## Woodcutter's Axe (spin). docs/redesign/WEAPONS.md §3.2–3.4.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const BEETLE_SCENE: String = "res://scenes/enemies/coal_beetle.tscn"
const WOLF_SCENE: String = "res://scenes/enemies/ash_wolf.tscn"
const ROCK_SCENE: String = "res://scenes/enemies/thrown_rock.tscn"
const THROWER_DATA: String = "res://data/enemies/hollow_thrower.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _attack() -> PlayerAttack:
	return player().get_node("WeaponPivot") as PlayerAttack


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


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


func _spawn(path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	return enemy


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


func _rock_toward_player(from_offset: Vector2) -> ThrownRock:
	var rock: ThrownRock = (load(ROCK_SCENE) as PackedScene).instantiate() as ThrownRock
	level().add_child(rock)
	var from: Vector2 = player().global_position + from_offset
	rock.launch(from, -from_offset, load(THROWER_DATA), null)
	return rock


func _knife(special: WeaponSpecial) -> ThrownKnife:
	return special.get("knife") as ThrownKnife


func test_thrown_knife_pierces_out_and_back_and_maren_is_unarmed_meanwhile() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	var near: Enemy = _spawn(MINER_SCENE, Vector2(24, -8))
	var far: Enemy = _spawn(MINER_SCENE, Vector2(44, -8))
	for miner: Enemy in [near, far]:
		miner.set_physics_process(false)
		miner.set("_facing", Vector2.LEFT)
	await wait_physics(2)
	var special: WeaponSpecial = _attack().get_special()
	check(body.use_special(Vector2.RIGHT), "knife thrown")
	check(_played().has(&"knife_throw"), "throw sound")
	check(_knife(special) != null, "knife in flight")
	check(_attack().blocks_attack_now(), "unarmed while the knife flies")
	check(not _attack().attack_towards(Vector2.RIGHT), "no normal attack while unarmed")
	check(is_equal_approx(_attack().get_move_factor(), 1.1), "10 % faster while unarmed")
	await wait(0.3)
	check_eq(_hp(near), 5, "first enemy cut on the way out")
	check_eq(_hp(far), 5, "pierces to the second")
	await wait(1.6)
	check(_knife(special) == null, "the knife came back")
	check(_played().has(&"knife_return"), "return sound")
	# On the way back the knife flies the way the miners face (left): a backstab, 1 + 2.
	check_eq(_hp(near), 2, "cut again on the way back, from behind")
	check_eq(_hp(far), 2, "both on the way back")
	check(_played().has(&"crit_hit"), "the backstab plays the crit sound")
	check(special.cooldown_left > 1.5, "cooldown starts on the catch")
	check(not _attack().blocks_attack_now(), "armed again")
	check(_attack().attack_towards(Vector2.RIGHT), "normal attacks work again")


func test_knife_recall_dodge_weapon_change_and_freed_target() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(30, -8))
	miner.set_physics_process(false)
	await wait_physics(2)
	body.use_special(Vector2.RIGHT)
	await wait(0.15)
	miner.queue_free()  # BUG-002: an enemy the knife already hit is freed mid-flight
	await wait_physics(2)
	check(_attack().can_guard(), "Maren can guard and dodge while the knife flies")
	_attack().cancel_for_dodge()
	check(_knife(special) != null, "a dodge does not recall the knife")
	body.use_special(Vector2.RIGHT)
	check_eq(_knife(special).leg, ThrownKnife.Leg.BACK, "second press recalls it early")
	await wait(1.0)
	check(_knife(special) == null, "caught")
	special.cooldown_left = 0.0
	body.use_special(Vector2.RIGHT)
	var knife: ThrownKnife = _knife(special)
	_state().call("equip_weapon", load(PICKAXE))
	await wait_physics(2)
	check(not is_instance_valid(knife), "changing weapon brings the knife back at once")
	check(not _attack().blocks_attack_now(), "not stuck unarmed")


func test_knife_and_slam_knock_rocks_out_of_the_air() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	var rock: ThrownRock = _rock_toward_player(Vector2(60, 0))
	await wait_physics(1)
	body.use_special(Vector2.RIGHT)
	await wait(0.3)
	check(not is_instance_valid(rock), "the knife broke the rock")
	check_eq(body.get_health().current_health, body.get_health().max_health, "Maren was not hit")
	_state().call("equip_weapon", load(HAMMER))
	await wait(1.5)
	_attack().press_special(Vector2.RIGHT)
	var special: WeaponSpecial = _attack().get_special()
	var second: ThrownRock = _rock_toward_player(Vector2(0, 80))
	await wait(0.62)
	check(special.get("rocks_shot_down") as int >= 1 or not is_instance_valid(second), "the slam ring broke the rock")


func test_ground_slam_pushes_everyone_out_and_cannot_be_interrupted() -> void:
	await _room(HAMMER)
	var body: Player = player() as Player
	var left: Enemy = _spawn(MINER_SCENE, Vector2(-20, -8))
	var right: Enemy = _spawn(MINER_SCENE, Vector2(30, -8))
	var beetle: Enemy = _spawn(BEETLE_SCENE, Vector2(0, -36))
	await wait_physics(2)
	for enemy: Enemy in [left, right, beetle]:
		enemy.set_target(null)
	var special: WeaponSpecial = _attack().get_special()
	check(body.use_special(Vector2.RIGHT), "slam starts")
	check(_played().has(&"ground_slam_windup"), "wind-up sound")
	check(special.is_uninterruptible(), "wind-up cannot be interrupted")
	await wait(0.2)
	var hp_before: int = body.get_health().current_health
	(body.get_node("%Hurtbox") as HurtboxComponent).receive_hit(1, Vector2(200, 0), null)
	check_eq(body.get_health().current_health, hp_before - 1, "Maren still loses health")
	check(special.is_busy(), "but the slam goes on")
	var left_distance: float = left.global_position.distance_to(body.global_position)
	await wait(0.65)
	check(_played().has(&"ground_slam"), "slam sound")
	check_eq(_hp(left), 3, "3 damage behind Maren")
	check_eq(_hp(right), 3, "3 damage in front")
	check(_hp(beetle) < 12, "the beetle is hit too")
	check(not beetle.is_armor_broken(), "the slam does not break armor")
	check(left.global_position.distance_to(body.global_position) > left_distance, "pushed outwards")
	check(special.cooldown_left > 6.0, "7 s cooldown")
	await wait(0.6)
	check(not special.is_busy(), "slam over")


func test_axe_spin_hits_around_slows_and_staggers_on_release() -> void:
	await _room(AXE)
	var body: Player = player() as Player
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(-14, -8))
	miner.set_physics_process(false)
	await wait_physics(2)
	var special: WeaponSpecial = _attack().get_special()
	check(body.use_special(Vector2.RIGHT), "spin starts")
	check(is_equal_approx(_attack().get_move_factor(), 0.4), "slow walk while spinning")
	check(not _attack().can_guard(), "no guard while spinning (a dodge cancels it, D1)")
	await wait(0.8)
	check(special.get("ticks") as int >= 3, "a hit every 0.25 s")
	check(_hp(miner) <= 3, "the miner behind is hit again and again")
	_attack().release_special()
	check(is_equal_approx(_attack().get_move_factor(), 0.0), "off balance after release")
	check(special.cooldown_left > 7.0, "8 s cooldown from the release")
	await wait(0.4)
	check(not special.is_busy(), "stagger over")
	special.cooldown_left = 0.0
	body.use_special(Vector2.RIGHT)
	await wait(2.7)
	check(not special.is_busy() or special.get("stage") != 1, "the spin stops by itself after 2.5 s")


func test_axe_spin_throws_back_a_pouncing_wolf() -> void:
	await _room(AXE)
	var body: Player = player() as Player
	var wolf: Enemy = _spawn(WOLF_SCENE, Vector2(16, -8))
	await wait_physics(2)
	wolf.set_target(null)
	body.use_special(Vector2.RIGHT)
	wolf.call("_change_state", Enemy.State.ATTACK)
	await wait_physics(3)
	check_eq(_attack().get_special().get("wolves_repelled"), 1, "the pouncing wolf bounced off the spin")
	check(wolf.is_stunned(), "and is stunned")
