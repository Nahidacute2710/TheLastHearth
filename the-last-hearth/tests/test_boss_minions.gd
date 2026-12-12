extends "res://tests/test_case.gd"
## BUG-002: the Hollow Foreman keeps references to the miners it summons. A miner freed (killed and
## faded, or removed) must drop out of that list without any engine error, in every boss state.
## Rule: every list that holds node references gets a "node freed in the middle" test.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SEED: int = 5


func _boss() -> HollowForeman:
	return level().get("boss") as HollowForeman


## Mine with seed SEED, other enemies removed, player (god mode) inside the arena.
func _in_arena() -> HollowForeman:
	await start_main()
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)  # C2: the Foreman is on floor 3
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowForeman:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	var boss: HollowForeman = _boss()
	player().global_position = boss.arena.get_center() + Vector2(-70, 0)
	player().reset_physics_interpolation()
	await wait_physics(3)
	return boss


## Summons `count` miners at once, beside the boss.
func _summon(boss: HollowForeman, count: int) -> Array[Node2D]:
	var made: Array[Node2D] = []
	for i: int in count:
		boss.call("_summon_minion", boss.global_position + Vector2(-30, -30 + 30 * i))
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is HollowMiner:
			made.append(enemy as Node2D)
	return made


## Kills a miner and waits until its death fade has freed it.
func _kill_and_wait_free(miner: Node2D) -> void:
	(miner.call("get_health") as HealthComponent).take_damage(999)
	for i: int in 120:
		if not is_instance_valid(miner):
			return
		await tree.physics_frame


func test_a_freed_minion_leaves_the_list_and_summons_continue() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	var miners: Array[Node2D] = _summon(boss, 2)
	check_eq(miners.size(), 2, "two miners summoned")
	await _kill_and_wait_free(miners[0])
	check(not is_instance_valid(miners[0]), "the killed miner is freed")
	await wait_physics(10)
	check_eq(boss.get_alive_minions(), 1, "one miner left")
	miners[1].queue_free()
	await wait_physics(10)
	check_eq(boss.get_alive_minions(), 0, "a removed miner leaves the list too")
	boss.set("_summon_cooldown_left", 0.0)
	for i: int in 360:  # the boss may first finish an attack and its 1.5 s recovery
		await tree.physics_frame
		if boss.get_alive_minions() > 0:
			break
	check_eq(boss.get_alive_minions(), (boss.get("_boss") as BossData).summon_count, "the next summon still works")


func test_all_minions_dead() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	var miners: Array[Node2D] = _summon(boss, 2)
	# Killed and freed in the same frame, before the boss looks at its list again.
	for miner: Node2D in miners:
		(miner.call("get_health") as HealthComponent).take_damage(999)
		miner.free()
	check_eq(boss.get_alive_minions(), 0, "no miners")
	await wait_physics(10)
	check_eq(boss.get_alive_minions(), 0, "still no miners")


func test_minion_freed_in_phase_two() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	var miners: Array[Node2D] = _summon(boss, 2)
	boss.get_health().take_damage(boss.get_health().max_health / 2)
	check_eq(boss.phase, 2, "phase 2")
	miners[1].free()
	check_eq(boss.get_alive_minions(), 1, "one miner left in phase 2")
	await wait_physics(20)
	check(not boss.call("is_dead"), "the boss keeps fighting")


func test_player_leaves_the_arena_while_minions_live() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	var miners: Array[Node2D] = _summon(boss, 2)
	level().call("move_player_to_boss_gate")
	await wait_physics(5)
	miners[0].queue_free()
	await wait_physics(20)
	check_eq(boss.get_alive_minions(), 1, "one miner left while the player is outside")


func test_player_dies_while_minions_live() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	_summon(boss, 2)
	player().call("set_god_mode", false)
	player().call("get_health").call("take_damage", 999)
	await wait(2.5)
	check_eq(level().name, &"TavernMainHall", "woke up in the tavern")
	await wait_physics(10)


func test_boss_dies_after_a_minion_was_freed() -> void:
	var boss: HollowForeman = await _in_arena()
	boss.set("_summon_cooldown_left", 99.0)
	var miners: Array[Node2D] = _summon(boss, 2)
	miners[0].free()
	boss.get_health().take_damage(999)
	check(miners[1].call("is_dead"), "the living miner dies with the boss")
	await wait_physics(10)
