extends "res://tests/mini_boss_case.gd"
## D1: the Coal Brood Mother.


func test_brood_mother_moves() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(70, 0)) as BroodMother
	boss.set_target(player())
	_ready_maren(boss, Vector2(-34, 0))
	await _run(boss, &"sweep")
	check_eq(_lost(), 1, "leg sweep")
	for id: StringName in [&"burrow", &"drop"]:
		_ready_maren(boss, Vector2(-70, 0))
		await _run(boss, id)
		check_eq(_lost(), 1, "%s finds one who stands still" % id)
		check(not boss.is_hidden() and (boss.get("_sprite") as Sprite2D).visible, "%s: she is back" % id)
	_ready_maren(boss, Vector2(-80, 0))
	await _run(boss, &"spit_fan")
	await wait(0.8)
	check(_lost() >= 1, "burning fan")
	# Safe before the pause: she keeps attacking, and a dead Maren would end the trip.
	(player() as Player).call("set_god_mode", true)
	await wait(3.0)
	player().global_position = boss.global_position + Vector2(-70, 0)
	await _run(boss, &"charge")
	check(not boss.is_stunned() and not boss.flipped_over, "walls no longer stop her for you")


func test_brood_mother_loses_her_legs_and_tips_over() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(40, 0)) as BroodMother
	boss.set_target(null)
	boss.set("_facing", Vector2.DOWN)
	var maren: Player = player() as Player
	var at: Vector2 = boss.global_position
	maren.global_position = at + Vector2(0, 30)
	CombatArea.hit(boss.get_hurtbox(), 7, maren.global_position, 0.0, maren)
	check_eq(boss.broken_legs(), 0, "from the front no leg gives")
	maren.global_position = at + Vector2(-30, 0)
	CombatArea.hit(boss.get_hurtbox(), 7, maren.global_position, 0.0, maren)
	check_eq(boss.broken_legs(), 1, "from the side one does")
	CombatArea.hit(boss.get_hurtbox(), 7, maren.global_position, 0.0, maren)
	check(boss.flipped_over and boss.is_stunned(), "the second tips her over")
	var hp: int = boss.get_health().current_health
	CombatArea.hit(boss.get_hurtbox(), 4, maren.global_position, 0.0, maren)
	check_eq(hp - boss.get_health().current_health, 6, "half again on her belly")
	await wait(BroodMother.FLIP_TIME + 0.3)
	check(not boss.flipped_over or boss.is_shattered(), "up again")
	check(boss.leg_health > BroodMother.LEG_HEALTH, "with tougher legs")


func test_brood_mother_chews_unless_interrupted() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(60, 0)) as BroodMother
	boss.set_target(player())
	boss.get_health().take_damage(30)
	boss.legs[0] = 0
	var hp: int = boss.get_health().current_health
	await _run(boss, &"chew")
	check(boss.get_health().current_health > hp and boss.broken_legs() == 0, "mended")
	boss.legs[0] = 0
	hp = boss.get_health().current_health
	boss.moves.start(boss.moves.get_move(&"chew"))
	await wait(0.8)
	for i: int in 3:
		CombatArea.hit(boss.get_hurtbox(), 1, boss.global_position + boss.get_facing() * 20.0, 0.0, player())
	await wait(2.0)
	check(boss.get_health().current_health <= hp and boss.broken_legs() == 1, "three blows stop it")


func test_brood_mother_lays_eggs_on_open_floor() -> void:
	var boss: Enemy = await _spawn(BROOD, Vector2(60, 0))
	boss.set_physics_process(false)
	var pillar: StaticBody2D = StaticBody2D.new()
	pillar.collision_layer = 1
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(32, 32)
	shape.shape = box
	pillar.add_child(shape)
	level().add_child(pillar)
	var laid: Array[Node2D] = []
	var count: int = 0
	for side: Vector2 in [Vector2(28, 0), Vector2(-28, 0), Vector2(0, 28), Vector2(0, -28)]:
		pillar.global_position = boss.global_position + side
		await wait_physics(3)
		for old: Node2D in laid:
			old.free()
		laid.clear()
		boss.call(&"_lay_eggs")
		for egg: Node2D in boss.call(&"get_eggs"):
			if egg in laid:
				continue
			laid.append(egg)
			count += 1
			var stone: Rect2 = Rect2(pillar.global_position - box.size * 0.5, box.size)
			check(not stone.grow(6.0).has_point(egg.global_position), "pillar at %s: egg at %s clear of it" % [side, egg.global_position - boss.global_position])
	check(count >= 8, "eggs were laid (%d)" % count)
