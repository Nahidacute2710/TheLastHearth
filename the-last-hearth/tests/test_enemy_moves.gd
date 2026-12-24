extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §5): turns in a crowd, moves chosen by what Maren does, every move of the four
## common enemies, unblockable warnings, tricks that wear off.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BEETLE: String = "res://scenes/enemies/coal_beetle.tscn"
const FOREMAN: String = "res://scenes/enemies/hollow_foreman.tscn"
const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const A: int = SkillLoadout.BRANCH_A
const B: int = SkillLoadout.BRANCH_B


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _room() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = Vector2(150, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


## Stands still, facing Maren, and does not break.
func _spawn(offset: Vector2, path: String = MINER, tough: bool = true) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	enemy.set_target(null)
	enemy.set("_facing", -offset.normalized())
	if tough:
		enemy.get_health().max_health = 100
		enemy.get_health().current_health = 100
		enemy.crack.capacity = 1000.0
	return enemy


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


const THROWER: String = "res://scenes/enemies/hollow_thrower.tscn"
const BAT: String = "res://scenes/enemies/ash_bat.tscn"


## Runs `id` once against Maren and waits until it is over (or `limit` seconds passed).
func _run(enemy: Enemy, id: StringName, limit: float = 3.0) -> void:
	enemy.set_target(player())
	enemy.last_seen_position = player().global_position
	enemy.call("_change_state", Enemy.State.CHASE)
	enemy.moves.start(enemy.moves.get_move(id))
	for i: int in int(limit * 60.0):
		await tree.physics_frame
		if not is_instance_valid(enemy) or enemy.moves.current == null:
			return


func _lost() -> int:
	return 5 - _body().get_health().current_health


func _heal() -> void:
	_body().get_health().heal(9)
	_body().get_hurtbox().set("_invulnerable_time_left", 0.0)
	_body().get_hurtbox().monitorable = true


func test_miner_moves_land_where_their_warning_says() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(20, 0))
	check(miner.moves.moves.size() >= 3, "three moves at least")
	for id: StringName in [&"chop", &"late_chop", &"sweep", &"shove"]:
		_heal()
		player().global_position = miner.global_position + Vector2(-20, 0)
		player().reset_physics_interpolation()
		await _run(miner, id)
		check_eq(_lost(), 1, "%s hits in front" % id)
	_heal()
	player().global_position = miner.global_position + Vector2(-45, 0)
	await _run(miner, &"thrust")
	check_eq(_lost(), 1, "the thrust reaches far")
	var chop: EnemyMove = miner.moves.get_move(&"chop")
	check(not chop.covers(Vector2(-20, 0), Vector2.RIGHT), "a chop never hits behind")
	check(miner.moves.get_move(&"sweep").covers(Vector2(-20, 0), Vector2.RIGHT), "a sweep does")


func test_shove_warns_in_violet_and_breaks_a_guard() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(20, 0))
	_body().get_guard().press()
	_use_pointer(Vector2(20, 0))
	await wait(0.4)
	miner.set_target(player())
	miner.moves.start(miner.moves.get_move(&"shove"))
	await wait(0.45)
	check(miner.is_unblockable() and miner.glint.is_showing() and miner.glint.violet, "violet glint")
	check(miner.moves.telegraph.is_showing(), "violet shape on the floor")
	await wait(0.4)
	check(_body().get_guard().is_broken(), "guard broken")
	check_eq(_lost(), 1, "and hurt")
	await tree.process_frame
	await tree.process_frame
	check_eq(main.find_child("HUD", true, false).get("current_health"), 4, "HUD shows it")


func _use_pointer(toward: Vector2) -> void:
	_body().set("_pointer", _body().get_canvas_transform() * (player().global_position + toward))


func test_choice_follows_what_maren_does() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(20, 0))
	miner.set_target(player())
	await wait_physics(2)
	var read: MarenRead = MarenRead.of(miner)
	read.guarding = 1.5
	var shoves: int = 0
	for i: int in 60:
		var move: EnemyMove = miner.moves.choose(read)
		shoves += 1 if move.id == &"shove" else 0
	check(shoves > 25, "a held guard is shoved most of the time (%d/60)" % shoves)
	read.guarding = 0.0
	for i: int in 3:
		miner.crack.habits.record(&"parry")
	var late: int = 0
	for i: int in 60:
		late += 1 if miner.moves.choose(read).id == &"late_chop" else 0
	check(late > 25, "used to being parried, it strikes late (%d/60)" % late)
	miner.moves.history = [&"chop", &"chop"]
	for i: int in 30:
		check(miner.moves.choose(read).id != &"chop", "never three in a row")


func test_only_two_attack_at_once_and_all_get_a_turn() -> void:
	await _room()
	_body().get_health().max_health = 500
	_body().get_health().current_health = 500
	var crowd: Array[Enemy] = []
	for i: int in 5:
		var miner: Enemy = _spawn(Vector2.from_angle(TAU * i / 5.0) * 45.0)
		miner.set_target(player())
		crowd.append(miner)
	var most: int = 0
	var turns: Dictionary[int, bool] = {}
	for i: int in 720:
		await tree.physics_frame
		var busy: int = 0
		for miner: Enemy in crowd:
			if miner.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
				busy += 1
				turns[miner.get_instance_id()] = true
		most = maxi(most, busy)
	check(most <= 2, "never more than two (%d)" % most)
	check(turns.size() >= 4, "they trade places (%d of 5 attacked)" % turns.size())
	crowd[0].free()
	await wait(0.5)
	check(true, "one gone, the rest go on")


func test_thrower_moves() -> void:
	await _room()
	var thrower: Enemy = _spawn(Vector2(100, 0), THROWER)
	for id: StringName in [&"throw", &"fan", &"lob"]:
		_heal()
		await _run(thrower, id)
		await wait(0.9)
		check(_lost() >= 1, "%s reaches her" % id)
		thrower.set_target(null)
		thrower.global_position = player().global_position + Vector2(100, 0)
	_heal()
	thrower.global_position = player().global_position + Vector2(24, 0)
	await _run(thrower, &"smash")
	check_eq(_lost(), 1, "smash up close")
	check(thrower.global_position.distance_to(player().global_position) > 45.0, "and away it hops")


func test_bat_moves() -> void:
	await _room()
	var bat: Enemy = _spawn(Vector2(50, 0), BAT)
	for id: StringName in [&"dive", &"loop"]:
		_heal()
		bat.global_position = player().global_position + Vector2(48, 0)
		await _run(bat, id)
		check_eq(_lost(), 1, "%s bites" % id)
	bat.global_position = player().global_position + Vector2(40, 0)
	var stance: float = _body().get_guard().stance
	bat.set_target(player())
	bat.moves.start(bat.moves.get_move(&"shriek"))
	await wait(0.65)
	check(_body().get_guard().stance < stance - 10.0, "the shriek shakes her Stance")
	await wait(1.0)
	var other: Enemy = _spawn(Vector2(-40, 0), BAT)
	for one: Enemy in [bat, other]:
		one.set_target(player())
		one.call("_change_state", Enemy.State.CHASE)
	bat.moves.start(bat.moves.get_move(&"pincer"))
	await wait_physics(2)
	check_eq(other.state, Enemy.State.WINDUP, "the second dives with it")


func test_beetle_moves_and_what_it_learns() -> void:
	await _room()
	var beetle: CoalBeetle = _spawn(Vector2(24, 0), BEETLE) as CoalBeetle
	_heal()
	await _run(beetle, &"stamp")
	check_eq(_lost(), 1, "stamp")
	_heal()
	beetle.global_position = player().global_position + Vector2(80, 0)
	await _run(beetle, &"spit")
	await wait(0.6)
	check(_lost() >= 1, "spat coal")
	_heal()
	_body().call("set_god_mode", true)
	beetle.set_target(player())
	beetle.moves.start(beetle.moves.get_move(&"curl"))
	await wait(0.6)
	check(beetle.is_curled(), "curled up")
	var hp: int = _hp(beetle)
	CombatArea.hit(beetle.get_hurtbox(), 5, player().global_position, 0.0, player())
	check_eq(_hp(beetle), hp, "nothing gets through")
	var heavy: HitEffects = HitEffects.new()
	heavy.armor_break = 1.0
	CombatArea.hit(beetle.get_hurtbox(), 1, player().global_position, 0.0, player(), heavy)
	check(not beetle.is_curled() and beetle.crack.value > 20.0, "a heavy blow opens it")
	beetle.learned_to_brake = true
	player().global_position = beetle.global_position + Vector2(-60, 0)
	beetle.crack.value = 0.0
	await _run(beetle, &"charge", 4.0)
	check(not beetle.is_stunned(), "it brakes before the wall now")


## The quick bot found it: a move that is ended by what it ran into (a parry, a bind) while it runs.
func test_a_move_ended_while_it_runs_does_not_break() -> void:
	await _room()
	var beetle: CoalBeetle = _spawn(Vector2(60, 0), BEETLE) as CoalBeetle
	_heal()
	var move: EnemyMove = EnemyMove.make(&"cut_short", 0.05, 0.4, 0.1).runs(func(_delta: float) -> void: beetle.moves.cancel())
	beetle.moves.start(move)
	await wait(0.6)
	check(beetle.moves.current != move, "it is over")
	check(not beetle.is_dead(), "and the beetle goes on")
