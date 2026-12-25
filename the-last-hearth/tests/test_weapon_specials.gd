extends "res://tests/test_case.gd"
## D2 (COMBAT_V2.md §8.5): the four specials: the pickaxe thrown and flown to, the three knives called
## home, the hammer's running crack, the axe let go out of a spin; and what their branches change.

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


func _forge(weapon_path: String, branch: StringName) -> void:
	var weapon: WeaponData = load(weapon_path)
	while _state().call("get_weapon_level", weapon.id) < weapon.max_forge_level():
		_state().call("upgrade_weapon", weapon, true)
	check(_state().call("choose_forge_branch", weapon, branch), "branch %s chosen" % branch)
	await wait_physics(2)


func _dummy(path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = _spawn(path, offset)
	enemy.set_target(null)
	enemy.set_physics_process(false)
	enemy.set("_facing", Vector2.LEFT)
	return enemy


## Specials let go by a release follow the pointer: in tests, straight to the right.
func _aim_right() -> void:
	_attack().aim_provider = func() -> Vector2: return _attack().global_position + Vector2(100, 0)


func test_pickaxe_sticks_in_the_floor_and_brings_maren_to_it() -> void:
	await _room(PICKAXE)
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var start: Vector2 = body.global_position
	check(body.use_special(Vector2.RIGHT), "thrown")
	await wait(0.6)
	var pick: ThrownPick = special.get("pick")
	check(pick != null and pick.is_stuck(), "the pickaxe stands in the floor")
	check(not _attack().press_attack(Vector2.LEFT) or pick == null, "empty hands: no blow")
	await wait(0.6)
	check_eq(special.get("stage"), 0, "attack whistled it home")
	check(special.cooldown_left > 0.0, "and the special cools down")
	special.cooldown_left = 0.0
	check(body.use_special(Vector2.RIGHT), "thrown again")
	await wait(0.6)
	check(body.use_special(Vector2.RIGHT), "pressed again: she goes")
	await wait(0.7)
	check(body.global_position.x > start.x + 60.0, "Maren flew to it (%s px)" % (body.global_position.x - start.x))
	check(not special.is_busy(), "free again")


func test_pickaxe_breaks_armour_and_survives_a_freed_target() -> void:
	await _room(PICKAXE)
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var beetle: Enemy = _dummy(BEETLE_SCENE, Vector2(70, -8))
	var before: int = _hp(beetle)
	check(body.use_special(Vector2.RIGHT), "thrown")
	await wait(0.5)
	check_eq((special.get("pick") as ThrownPick).get_caught(), beetle, "stuck in the beetle")
	check(body.use_special(Vector2.RIGHT), "goes")
	await wait(0.35)
	check(beetle.is_armor_broken(), "the shell is broken")
	check(beetle.is_stunned(), "and the beetle stunned")
	check(_hp(beetle) <= before - 3, "hurt (%d of %d)" % [_hp(beetle), before])
	await wait(0.6)
	special.cooldown_left = 0.0
	check(body.use_special(Vector2.RIGHT), "thrown at it again")
	await wait(0.5)
	beetle.queue_free()
	await wait_physics(3)
	check_eq((special.get("pick") as ThrownPick).get_caught(), null, "the freed beetle is forgotten")
	body.use_special(Vector2.RIGHT)
	await wait(0.8)
	check(not special.is_busy(), "no hang")


func test_anchor_drags_the_light_and_ember_tip_explodes() -> void:
	await _room(PICKAXE)
	var body: Player = player() as Player
	await _forge(PICKAXE, &"anchor")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(80, -8))
	miner.set_target(null)
	var at: Vector2 = body.global_position
	body.use_special(Vector2.RIGHT)
	await wait(0.5)
	check(body.use_special(Vector2.RIGHT), "pulled")
	await wait(0.4)
	check(miner.global_position.distance_to(body.global_position) < 45.0, "the miner came to her (%s px)" % miner.global_position.distance_to(body.global_position))
	check(body.global_position.distance_to(at) < 5.0, "she did not move")
	(_state().get("weapon_branches") as Dictionary)[&"rusty_pickaxe"] = &"ember_tip"
	await wait_physics(2)
	miner.queue_free()
	var near: Enemy = _dummy(BEETLE_SCENE, Vector2(70, -8))
	var beside: Enemy = _dummy(MINER_SCENE, Vector2(70, -36))
	var before: int = _hp(beside)
	_attack().get_special().cooldown_left = 0.0
	check(body.use_special(Vector2.RIGHT), "thrown")
	await wait(0.5)
	body.use_special(Vector2.RIGHT)
	await wait(0.4)
	check(near != null and _hp(beside) < before, "the burst reaches the one beside it")


func test_three_knives_stay_and_come_home_through_everything() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var miner: Enemy = _dummy(MINER_SCENE, Vector2(60, -8))
	var before: int = _hp(miner)
	for i: int in 4:
		body.use_special(Vector2.RIGHT)
		_attack().release_special()
		await wait(0.27)
	check_eq((special.call("get_knives") as Array).size(), 3, "three knives and no more")
	check_eq(special.call("in_hand"), 0, "belt empty")
	check(special.get_cooldown_ratio() >= 0.99, "the HUD ring is full")
	check_eq(_hp(miner), before - 3, "each cut once and stayed in")
	check(_attack().press_attack(Vector2.LEFT), "the cleaver is still in her hand")
	_attack().release_attack(Vector2.LEFT)
	await wait(1.2)
	body.use_special(Vector2.RIGHT)
	await wait(0.35)
	_attack().release_special()
	await wait(0.6)
	check_eq((special.call("get_knives") as Array).size(), 0, "holding called all home")
	check(not is_instance_valid(miner) or _hp(miner) < before - 3, "cut again on the way back")


func test_knives_survive_a_freed_target_dodge_and_weapon_change() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var miner: Enemy = _dummy(MINER_SCENE, Vector2(50, -8))
	body.use_special(Vector2.RIGHT)
	_attack().release_special()
	await wait(0.3)
	miner.queue_free()
	await wait_physics(3)
	check_eq(((special.call("get_knives") as Array)[0] as ThrownKnife).get_body(), null, "freed target forgotten")
	body.dodge(Vector2.LEFT)
	await wait(0.4)
	check(special.call("is_knife_out"), "a dodge does not lose it")
	_state().call("equip_weapon", load(PICKAXE))
	await wait_physics(3)
	check_eq(tree.root.find_children("*", "ThrownKnife", true, false).size(), 0, "back in the belt with another weapon")


func test_knife_branches() -> void:
	await _room(CLEAVER)
	var body: Player = player() as Player
	await _forge(CLEAVER, &"five_blades")
	var special: WeaponSpecial = _attack().get_special()
	check_eq(special.call("max_knives"), 5, "five blades")
	var beetle: Enemy = _dummy(MINER_SCENE, Vector2(50, -8))
	body.use_special(Vector2.RIGHT)
	_attack().release_special()
	await wait(0.3)
	var stuck: int = _hp(beetle)
	await wait(1.2)
	check(_hp(beetle) < stuck, "the stuck knife keeps bleeding ash")
	(_state().get("weapon_branches") as Dictionary)[&"kitchen_cleaver"] = &"shadow_blade"
	special.call("recall")
	await wait(0.8)
	special = _attack().get_special()
	_attack().on_dodged()
	await wait_physics(2)
	check_eq((special.call("get_knives") as Array).size(), 1, "one flies by itself after a dodge")
	_attack().get_special().on_backstab()
	await wait(0.8)
	check_eq((special.call("get_knives") as Array).size(), 0, "a backstab brings it home")


func test_knives_knock_rocks_out_of_the_air() -> void:
	await _room(CLEAVER)
	var rock: ThrownRock = _rock_toward_player(Vector2(70, -8))
	(player() as Player).use_special(Vector2.RIGHT)
	await wait(0.5)
	check(not is_instance_valid(rock), "rock knocked down")


func test_ground_slam_crack_runs_farther_when_held() -> void:
	await _room(HAMMER)
	_aim_right()
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var near: Enemy = _dummy(BEETLE_SCENE, Vector2(50, -4))
	var far: Enemy = _dummy(MINER_SCENE, Vector2(130, -4))
	var aside: Enemy = _dummy(MINER_SCENE, Vector2(40, -46))
	var hp: Array[int] = [_hp(near), _hp(far), _hp(aside)]
	check(body.use_special(Vector2.RIGHT), "gathers")
	_attack().release_special()
	await wait(0.1)
	check_eq(special.get("stage"), 1, "a tap still needs the wind-up")
	(body.get_node("%Hurtbox") as HurtboxComponent).receive_hit(1, Vector2(100, 0), null)
	check(special.is_busy(), "a hit does not stop her")
	await wait(0.9)
	check(_hp(near) < hp[0], "the near one is hit")
	check_eq(_hp(far), hp[1], "a short crack does not reach the far one")
	check_eq(special.get("last_level"), 0, "level 1")
	special.cooldown_left = 0.0
	await wait(0.3)
	check(body.use_special(Vector2.RIGHT), "gathers again")
	await wait(1.3)
	_attack().release_special()
	await wait(0.7)
	check_eq(special.get("last_level"), 2, "held to level 3")
	check(not is_instance_valid(far) or _hp(far) < hp[1], "now it reaches the far one")
	check_eq(_hp(aside), hp[2], "a line, not a circle")


func test_hammer_branches() -> void:
	await _room(HAMMER)
	_aim_right()
	var body: Player = player() as Player
	await _forge(HAMMER, &"ringing_hammer")
	body.use_special(Vector2.RIGHT)
	_attack().release_special()
	await wait(0.4)
	check_eq(tree.root.find_children("*", "CrackLine", true, false).size(), 2, "the crack rings a second time")
	(_state().get("weapon_branches") as Dictionary)[&"smith_hammer"] = &"furnace_hammer"
	_attack().get_special().cooldown_left = 0.0
	await wait(0.6)
	body.use_special(Vector2.RIGHT)
	_attack().release_special()
	await wait(0.6)
	check(tree.root.find_children("*", "BlessingZone", true, false).size() >= 2, "the furnace crack keeps burning")


func test_axe_spin_lets_go_and_a_timed_catch_keeps_the_beat() -> void:
	await _room(AXE)
	_aim_right()
	var body: Player = player() as Player
	var special: WeaponSpecial = _attack().get_special()
	var near: Enemy = _dummy(BEETLE_SCENE, Vector2(16, -8))
	var far: Enemy = _dummy(MINER_SCENE, Vector2(80, 0))
	var hp: int = _hp(far)
	check(body.use_special(Vector2.RIGHT), "spins")
	await wait(0.6)
	check(_hp(near) < 12, "ticks around her")
	check(body.get_speed_factor() < 1.0 if body.has_method("get_speed_factor") else special.move_factor() < 1.0, "walking slower")
	_attack().release_special()
	await wait_physics(2)
	var flight: AxeFlight = special.get("flight")
	check(flight != null, "let go: the axe flies")
	check(not _attack().press_attack(Vector2.RIGHT), "empty hands")
	_attack().release_attack(Vector2.RIGHT)
	for i: int in 200:
		if not is_instance_valid(flight) or flight.time_to_hand() < 0.08:
			break
		await tree.physics_frame
	_attack().press_attack(Vector2.RIGHT)
	_attack().release_attack(Vector2.RIGHT)
	await wait_physics(8)
	check(not is_instance_valid(far) or _hp(far) < hp, "the far one is cut")
	check_eq(special.get("caught_on_beat"), 1, "caught on the beat")
	check_eq(_attack().get_step_index(), 1, "the combo goes on from the second blow")
	await wait(1.0)
	special.cooldown_left = 0.0
	body.use_special(Vector2.RIGHT)
	await wait(0.2)
	_attack().release_special()
	await wait(1.6)
	check_eq(special.get("caught_on_beat"), 1, "no press: just caught")
	check(not special.blocks_attack(), "and back in hand")


func test_axe_branches() -> void:
	await _room(AXE)
	_aim_right()
	var body: Player = player() as Player
	await _forge(AXE, &"wind_axe")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(92, -45))
	miner.set_target(null)
	miner.set_physics_process(false)
	var before: Vector2 = miner.global_position
	body.use_special(Vector2.RIGHT)
	await wait(0.1)
	_attack().release_special()
	await wait(1.1)
	check(miner.global_position.y > before.y + 12.0, "the whirl draws it in (%s)" % (miner.global_position - before))
	await wait(1.4)
	(_state().get("weapon_branches") as Dictionary)[&"woodcutter_axe"] = &"beat_axe"
	await wait_physics(2)
	var special: WeaponSpecial = _attack().get_special()
	special.set("stage", 3)
	special.set("_left", 0.2)
	_attack().press_attack(Vector2.RIGHT)
	check_eq(_attack().beats, 1, "a beat kept")


func test_finishers_by_blow_and_a_lone_press_is_the_special() -> void:
	for path: String in [PICKAXE, CLEAVER, AXE]:
		await _room(path)
		for blows: int in [1, 2, 3]:
			await wait(1.3)
			_attack().last_finisher = 0
			_attack().press_attack(Vector2.RIGHT)
			_attack().release_attack(Vector2.RIGHT)
			for frame: int in 300:
				if _attack().get_step_index() == blows - 1 and _attack().get_phase() == PlayerAttack.Phase.RECOVERY:
					break
				if _attack().get_phase() == PlayerAttack.Phase.RECOVERY:
					_attack().press_attack(Vector2.RIGHT)
					_attack().release_attack(Vector2.RIGHT)
				await tree.physics_frame
			check_eq(_attack().get_step_index(), blows - 1, "%s blow %d reached" % [path.get_file(), blows])
			(player() as Player).use_special(Vector2.RIGHT)
			_attack().release_special()
			check_eq(_attack().last_finisher, blows, "%s: finisher %d" % [path.get_file(), blows])
			check(not _attack().get_special().is_busy(), "the special did not start")
			await wait(1.0)
		var used: int = _attack().last_finisher
		check(_attack().finisher_ready() == 0, "a pause ends the combo")
		(player() as Player).use_special(Vector2.RIGHT)
		_attack().release_special()
		await wait_physics(4)
		check_eq(_attack().last_finisher, used, "alone it is the special")


func test_every_weapon_has_three_named_finishers_and_two_branches() -> void:
	TranslationServer.set_locale("vi")
	for path: String in [PICKAXE, CLEAVER, HAMMER, AXE]:
		var weapon: WeaponData = load(path)
		check_eq(weapon.finishers.size(), 3, "%s: three finishers" % weapon.id)
		check_eq(weapon.branches.size(), 2, "%s: two branches" % weapon.id)
		var keys: Array[String] = ["SPECIAL_" + String(weapon.special_id).to_upper()]
		for step: AttackStep in weapon.finishers:
			keys.append(String(step.name_key))
		for branch: StringName in weapon.branches:
			keys.append("BRANCH_" + String(branch).to_upper())
			keys.append("BRANCH_%s_DESC" % String(branch).to_upper())
		for key: String in keys:
			check(TranslationServer.translate(StringName(key)) != StringName(key), "%s translated" % key)
	TranslationServer.set_locale("en")


func test_forge_branch_first_free_then_paid_and_saved() -> void:
	await _room(PICKAXE)
	var weapon: WeaponData = load(PICKAXE)
	check(not _state().call("can_choose_forge_branch", weapon, &"anchor"), "not before level 3")
	_state().set("gold", 0)
	await _forge(PICKAXE, &"anchor")
	check_eq((_state().call("get_active_weapon") as WeaponData).branch, &"anchor", "the weapon in hand has it")
	check(not _state().call("choose_forge_branch", weapon, &"ember_tip"), "changing costs gold")
	_state().call("add_gold", 100)
	check(_state().call("choose_forge_branch", weapon, &"ember_tip"), "paid")
	check_eq(_state().get("gold"), 100 - int(_state().get("FORGE_BRANCH_GOLD")), "gold taken")
	check(not _state().call("choose_forge_branch", weapon, &"five_blades"), "not another weapon's branch")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	var saves: Node = tree.root.get_node("SaveManager")
	check(saves.call("save_game"), "saved")
	(_state().get("weapon_branches") as Dictionary).clear()
	check_eq(saves.call("load_game"), 0, "loaded")
	check_eq(_state().call("get_weapon_branch", weapon), &"ember_tip", "the branch came back")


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
