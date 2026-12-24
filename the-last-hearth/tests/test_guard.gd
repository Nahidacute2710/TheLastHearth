extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §2): striking steps forward, a dodge cancels anything, early presses are
## remembered, the guard and its Stance, parry, unblockable blows, the openings after dodge and
## parry, and Fire Parry as an upgrade. The bar Maren carries is checked with the numbers.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const ROCK_SCENE: String = "res://scenes/enemies/thrown_rock.tscn"
const THROWER_DATA: String = "res://data/enemies/hollow_thrower.tres"
const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _guard() -> PlayerGuard:
	return _body().get_guard()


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
	_aim(Vector2(80, 0))


func _aim(offset: Vector2) -> void:
	_body().set("_pointer", _body().get_canvas_transform() * (_body().get_attack().global_position + offset))


func _miner(offset: Vector2, still: bool = true) -> Enemy:
	var enemy: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	if still:
		enemy.set_physics_process(false)
	return enemy


func _raise() -> void:
	_guard().press()
	await wait_physics(1)


func _hit(damage: int, source: Node2D, effects: HitEffects = null) -> bool:
	return _body().get_hurtbox().receive_hit(damage, Vector2(-100, 0), source, effects)


func _hp() -> int:
	return _body().get_health().current_health


func test_block_costs_stance_not_health_and_the_bar_shows() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _miner(Vector2(16, 0))
	await _raise()
	await wait(0.3)  # past the parry window
	check(_guard().is_up() and not _guard().in_parry_window(), "holding")
	var health: int = _hp()
	check(not _hit(1, miner), "held")
	check_eq(_hp(), health, "no health lost")
	check_eq(roundi(_guard().stance), 70, "30 Stance for a 1-damage blow")
	check(_guard().is_bar_shown(), "the Stance bar shows")
	check(_hit(2, miner), "half of a heavy blow gets through")
	check_eq(_hp(), health - 1, "2 -> 1")
	await wait(2.2)
	_guard().release()
	await wait(1.4)
	check(_guard().stance > 45.0, "Stance comes back (%d)" % roundi(_guard().stance))


func test_blows_from_behind_pass_the_guard() -> void:
	await _room(PICKAXE)
	var behind: Enemy = _miner(Vector2(-16, 0))
	await _raise()
	var health: int = _hp()
	check(_hit(1, behind), "not from behind")
	check_eq(_hp(), health - 1, "hurt")


func test_guard_breaks_when_stance_runs_out_and_on_unblockable_blows() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _miner(Vector2(16, 0))
	await _raise()
	await wait(0.3)
	_guard().stance = 20.0
	var health: int = _hp()
	check(_hit(1, miner), "the blow that breaks it lands")
	check_eq(_hp(), health - 1, "in full")
	check(_guard().is_broken() and not _guard().is_up(), "broken")
	check_eq(_body().state, Player.State.KNOCKBACK, "off balance")
	await wait(0.5)
	check_eq(_body().state, Player.State.KNOCKBACK, "still off balance after 0.5 s")
	await wait(1.2)
	check(not _guard().is_broken(), "recovered")
	_guard().add_stance(100.0)
	_guard().release()
	await wait(0.4)
	await _raise()
	var violet: HitEffects = HitEffects.new()
	violet.unblockable = true
	health = _hp()
	check(_hit(1, miner, violet), "even inside the parry window")
	check_eq(_hp(), health - 1, "hurt")
	check_eq(roundi(_guard().stance), 0, "all Stance gone")


func test_parry_turns_the_blow_opens_the_attacker_and_a_blow_of_its_own() -> void:
	await _room(PICKAXE)
	_state().call("set_warmth", 20)
	var miner: Enemy = _miner(Vector2(16, 0))
	_guard().stance = 50.0
	await _raise()
	check(_guard().in_parry_window(), "the first moment")
	var health: int = _hp()
	check(not _hit(2, miner), "turned")
	check_eq(_hp(), health, "nothing gets through")
	check(_guard().stance >= 75.0, "Stance back")
	check_eq(_state().call("get_warmth"), 30, "+10 Warmth")
	check(miner.is_stunned(), "the attacker is thrown off")
	check(_body().get_attack().has_opening(PlayerAttack.OPEN_PARRY), "an opening")
	check(_body().attack_towards(Vector2.RIGHT), "strike")
	check_eq(_body().get_attack().last_opening, PlayerAttack.OPEN_PARRY, "the parry blow")
	await wait(0.45)
	check(miner.get_health().current_health <= 1, "5 damage (%d left, %s)" % [miner.get_health().current_health, miner.global_position - _body().global_position])
	check(miner.is_dead() or miner.get_health().current_health == 1, "alive or down")
	_guard().release()
	await wait(0.4)
	await _raise()
	check(_guard().in_parry_window(), "rested: a new window")
	_guard().release()
	await wait_physics(2)
	await _raise()
	check(not _guard().in_parry_window(), "mashing does not open a new window")


func test_parry_sends_a_rock_back() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _miner(Vector2(70, 0))
	var rock: ThrownRock = (load(ROCK_SCENE) as PackedScene).instantiate() as ThrownRock
	level().add_child(rock)
	rock.launch(_body().global_position + Vector2(40, -8), Vector2.LEFT, load(THROWER_DATA) as EnemyData, miner)
	for i: int in 60:
		if rock.global_position.distance_to(_body().global_position) < 26.0:
			break
		await wait_physics(1)
	await _raise()
	var health: int = _hp()
	await wait(0.7)
	check_eq(_guard().parries, 1, "parried")
	check_eq(_hp(), health, "Maren unhurt")
	check(miner.get_health().current_health < 6, "the rock hit whoever threw it")


func test_rock_whose_thrower_was_freed_still_flies_back() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _miner(Vector2(70, 0))
	var rock: ThrownRock = (load(ROCK_SCENE) as PackedScene).instantiate() as ThrownRock
	level().add_child(rock)
	rock.launch(_body().global_position + Vector2(60, -8), Vector2.LEFT, load(THROWER_DATA) as EnemyData, miner)
	miner.free()
	rock.reflect(_body(), Vector2.RIGHT, 2)
	check_eq(rock.direction, Vector2.RIGHT, "the way Maren faces")
	await wait(0.3)


func test_dodge_cancels_every_part_and_gives_the_dodge_blow() -> void:
	for path: String in [PICKAXE, CLEAVER, HAMMER, AXE]:
		await _room(path)
		var attack: PlayerAttack = _body().get_attack()
		var weapon: WeaponData = load(path)
		if weapon.can_charge():
			attack.release_charge(Vector2.RIGHT) if attack.begin_charge() else null
		else:
			_body().attack_towards(Vector2.RIGHT)
		check_eq(attack.get_phase(), PlayerAttack.Phase.STARTUP, "%s winds up" % weapon.id)
		check(_body().dodge(Vector2.RIGHT), "%s: dodge out of the wind-up" % weapon.id)
		check_eq(attack.get_phase(), PlayerAttack.Phase.IDLE, "cancelled")
		await wait(0.3)
		check(attack.has_opening(PlayerAttack.OPEN_DODGE), "opening after the dodge")
		_body().attack_towards(Vector2.RIGHT)
		check_eq(attack.last_opening, PlayerAttack.OPEN_DODGE, "%s dodge blow" % weapon.id)
		var left: int = 60
		while attack.get_phase() == PlayerAttack.Phase.STARTUP and left > 0:
			left -= 1
			await wait_physics(1)
		check_eq(attack.get_phase(), PlayerAttack.Phase.ACTIVE, "landing")
		_body().set("_dodge_cooldown_left", 0.0)
		check(_body().dodge(Vector2.LEFT), "%s: dodge out of the blow itself" % weapon.id)


func test_blow_steps_forward_stops_at_enemies_and_flurry_hits_three_times() -> void:
	await _room(PICKAXE)
	var from: float = _body().global_position.x
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.4)
	check(_body().global_position.x - from > 5.0, "a step forward (%.1f px)" % (_body().global_position.x - from))
	var miner: Enemy = _miner(Vector2(11, 0))
	await wait_physics(2)
	from = _body().global_position.x
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.4)
	check(_body().global_position.x - from < 1.0, "not into the enemy")
	miner.queue_free()
	_state().call("equip_weapon", load(CLEAVER))
	await wait_physics(2)
	var beetle: Enemy = (load("res://scenes/enemies/coal_beetle.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", beetle, player().global_position + Vector2(15, 0))
	beetle.set_physics_process(false)
	await wait_physics(2)
	_body().get_attack().open_follow_up(PlayerAttack.OPEN_PARRY, 1.0)
	var hits: Array[int] = [0]
	_body().attack_landed.connect(func(_h: HurtboxComponent) -> void: hits[0] += 1)
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.8)
	check_eq(hits[0], 3, "three quick cuts")


func test_early_press_is_remembered_through_a_dodge() -> void:
	await _room(PICKAXE)
	_body().dodge(Vector2.UP)
	await wait(0.05)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(400, 180)
	Input.parse_input_event(press)
	await wait_physics(2)
	check(_body().has_queued_press(), "kept while rolling")
	await wait(0.18)
	check(_body().get_attack().is_swinging(), "struck as soon as the roll ended")
	var release: InputEventMouseButton = press.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	await wait_physics(2)


func test_fire_parry_is_a_guard_upgrade() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"fire_parry")
	check(is_equal_approx(FireParry.window_bonus(), 0.05), "a longer moment")
	var miner: Enemy = _miner(Vector2(16, 0))
	await _raise()
	check(not _hit(1, miner), "turned")
	check_eq(miner.get_health().current_health, 3, "burnt for 3")
	check(_body().get_guard().is_up(), "the guard stays up")


func test_shift_raises_the_guard_and_attack_drops_it() -> void:
	await _room(PICKAXE)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_SHIFT
	key.pressed = true
	Input.parse_input_event(key)
	await wait_physics(2)
	check(_guard().is_up(), "Shift guards")
	check(_body().attack_towards(Vector2.RIGHT), "attack out of the guard")
	check(not _guard().is_up(), "lowered")
	await wait(0.5)
	check(_guard().is_up(), "back up while the key stays down")
	var up: InputEventKey = key.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await wait_physics(2)
	check(not _guard().is_up(), "released")
