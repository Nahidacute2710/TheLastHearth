extends "res://tests/mini_boss_case.gd"
## D1: what the three Mine mini-bosses share.


func test_every_mini_boss_has_six_real_moves_and_a_feint() -> void:
	var first: Enemy = await _spawn(OVERSEER, Vector2(90, 0))
	for scene: PackedScene in [OVERSEER, DEMOLISHER, BROOD]:
		var boss: Enemy = scene.instantiate() as Enemy
		(level() as Level).add_enemy(boss, player().global_position + Vector2(90, 0))
		await wait_physics(1)
		var real: int = boss.moves.moves.filter(func(move: EnemyMove) -> bool: return not move.feint).size()
		check(real >= 6, "%s: %d real moves" % [boss.name, real])
		check(real < boss.moves.moves.size(), "%s: a feint" % boss.name)
		boss.free()
	check(is_instance_valid(first), "ok")


func test_mini_bosses_stand_in_their_rooms_with_a_boss_bar() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var spawn: MiniBossSpawn = null
	for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
		spawn = node as MiniBossSpawn
	check(spawn != null and spawn.enemy is ChainOverseer, "1-10 holds the Chain Overseer")
	check_eq(spawn.enemy.get_health().max_health, spawn.enemy.data.max_health, "its own health, not a multiple")
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy != spawn.enemy:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	player().global_position = spawn.enemy.global_position + Vector2(40, 0)
	player().reset_physics_interpolation()
	await wait(0.6)
	var bar: Node = main.find_child("BossBar", true, false)
	check(bar.visible, "the boss bar shows during the fight")
	check_eq(bar.call("get_name_text"), "Chain Overseer", "with its name")
	check_eq(bar.call("get_marks"), PackedFloat32Array([0.66, 0.33]), "and marks where phases 2 and 3 start")
	await finish(spawn.enemy)
	await wait(0.4)
	check(not bar.visible, "and hides when it falls")


# --- phase 2 (C3 playtest, owner 2026-12-12) ---------------------------------------------------------

## A copy of its data so a test can change numbers without touching the shared resource.
func _own_data(boss: Enemy) -> MiniBossData:
	var md: MiniBossData = (boss.data as MiniBossData).duplicate()
	boss.data = md
	boss.set("_md", md)
	return md


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in level().find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func test_each_mini_boss_roars_into_phase_2_at_two_thirds() -> void:
	await _spawn(OVERSEER, Vector2(70, 0))
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await wait_physics(2)
	for scene: PackedScene in [OVERSEER, DEMOLISHER, BROOD]:
		var boss: Enemy = scene.instantiate() as Enemy
		(level() as Level).add_enemy(boss, player().global_position + Vector2(70, 0))
		await wait_physics(3)
		var rage: MiniBossRage = boss.get("rage")
		check_eq(rage.phase, 1, "%s: phase 1 above 66 %%" % boss.name)
		boss.get_health().take_damage(boss.get_health().current_health - int(boss.get_health().max_health * 0.66) - 1)
		check_eq(rage.phase, 1, "%s: still phase 1 just above 66 %%" % boss.name)
		_played().clear()
		boss.get_health().take_damage(1)
		check_eq(rage.phase, 2, "%s: phase 2 at 66 %%" % boss.name)
		check(_played().has(&"boss_roar"), "%s: roars" % boss.name)
		check(boss.get_hurtbox().is_invulnerable(), "%s: cannot be hurt while it roars" % boss.name)
		await wait_physics(2)
		check(_texts().has("RRAAARGH!"), "%s: a shout over its head" % boss.name)
		var before: int = boss.get_health().current_health
		boss.get_hurtbox().receive_hit(3, Vector2.ZERO, player())
		check_eq(boss.get_health().current_health, before, "%s: hits do nothing during the roar" % boss.name)
		await wait(MiniBossRage.ROAR_TIME + 0.1)
		check(not boss.get_hurtbox().is_invulnerable(), "%s: 1 s, then it can be hurt again" % boss.name)
		check(boss.state != Enemy.State.HURT, "%s: and fights again" % boss.name)
		boss.queue_free()
		for node: Node in level().find_children("*", "WorldText", true, false):
			node.queue_free()
		await wait_physics(2)
