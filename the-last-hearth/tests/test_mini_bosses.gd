extends "res://tests/test_case.gd"
## C3.3: the three Mine mini-bosses (redesign/BOSSES.md §4.1), each with its own move, a loop
## window with a temporary result, the glint before real attacks, the boss bar while fighting and
## "freed midway" safety for the things they leave on the floor (BUG-002).

const OVERSEER: PackedScene = preload("res://scenes/enemies/minibosses/chain_overseer.tscn")
const DEMOLISHER: PackedScene = preload("res://scenes/enemies/minibosses/hollow_demolisher.tscn")
const BROOD: PackedScene = preload("res://scenes/enemies/minibosses/brood_mother.tscn")


## Floor 1, no other enemies; returns the new mini-boss next to the player (god mode).
func _spawn(scene: PackedScene, offset: Vector2) -> Enemy:
	await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var mine: AbandonedMine = level() as AbandonedMine
	var room: Rect2 = mine.rooms[mine.room_index_of(&"1-02")]["rect"]
	player().global_position = mine.to_global(room.get_center())
	player().reset_physics_interpolation()
	var enemy: Enemy = scene.instantiate() as Enemy
	(level() as Level).add_enemy(enemy, player().global_position + offset)
	await wait_physics(3)
	return enemy


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func test_chain_overseer_whips_snags_and_can_be_cut_free() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(60, 0)) as ChainOverseer
	check_eq(boss.data.max_health, 56, "56 health 🧪 (40 +40 %%, owner 2026-12-12)")
	boss.set("_whip_left", 0.0)
	for i: int in 120:
		await tree.physics_frame
		if boss.move == ChainOverseer.Move.WHIP:
			break
	check_eq(boss.move, ChainOverseer.Move.WHIP, "it cracks its chain whip at range")
	await wait((boss.data as MiniBossData).special_windup + 0.05)
	check(boss.glint.flashes >= 1, "the real whip glints first")
	check(_played().has(&"whip_snap"), "whip crack sound")
	check_eq(boss.whips, 1, "one whip")
	# The second whip snags.
	boss.set("_whip_left", 0.0)
	player().global_position = boss.global_position + Vector2(60, 0)
	for i: int in 300:
		await tree.physics_frame
		if boss.is_snagged():
			break
	check(boss.is_snagged(), "every second whip snags on a post")
	var snag: WhipSnag = boss.snag
	for i: int in 3:
		snag.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(not boss.is_snagged(), "three hits cut the chain")
	check(boss.is_stunned(), "stunned")
	check(boss.is_armor_broken(), "no armor")
	check(_played().has(&"rope_snap"), "snap sound")


func test_a_missed_snag_ends_in_a_spin() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(60, 0)) as ChainOverseer
	boss.whips = 1
	boss.set("_whip_left", 0.0)
	for i: int in 300:
		await tree.physics_frame
		if boss.is_snagged():
			break
	check(boss.is_snagged(), "snagged")
	await wait((boss.data as MiniBossData).window_time + 0.1)
	check(not boss.is_snagged(), "the window runs out")
	check_eq(boss.move, ChainOverseer.Move.SPIN, "it spins the chain all around")


func test_demolisher_fuse_cut_or_blast() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(100, 0)) as HollowDemolisher
	boss.set("_fuse_left_to_set", 0.0)
	for i: int in 200:
		await tree.physics_frame
		if boss.has_fuse():
			break
	check(boss.has_fuse(), "it lays a line of powder barrels with a fuse")
	check_eq(boss.fuse.barrel_positions().size(), 3, "three barrels")
	boss.fuse.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(not boss.has_fuse(), "one hit cuts the fuse")
	check(boss.is_stunned(), "it panics: stunned")
	check(boss.is_armor_broken(), "no armor")
	# Next fuse: let it burn.
	await wait((boss.data as MiniBossData).success_stun + 0.2)
	boss.set("_fuse_left_to_set", 0.0)
	for i: int in 300:
		await tree.physics_frame
		if boss.has_fuse():
			break
	var spot: Vector2 = boss.fuse.barrel_positions()[1]
	player().call("set_god_mode", false)
	player().global_position = spot + Vector2(0, 10)
	player().reset_physics_interpolation()
	var hp: int = player().call("get_health").get("current_health")
	var fuse: FuseLine = boss.fuse
	fuse.set("stamp_time", 99.0)
	await wait((boss.data as MiniBossData).window_time + 0.2)
	check(not is_instance_valid(fuse) or fuse.is_queued_for_deletion(), "the fuse burnt down")
	check(_played().has(&"barrel_blast"), "the barrels blow up")
	check(int(player().call("get_health").get("current_health")) < hp, "the blast hurts Maren")
	var holes: int = 0
	for child: Node in boss.get_parent().get_children():
		if child is BurnZone:
			holes += 1
	check_eq(holes, 3, "burning holes")


func test_standing_on_the_fuse_stamps_it_out() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(100, 0)) as HollowDemolisher
	boss.set("_fuse_left_to_set", 0.0)
	for i: int in 200:
		await tree.physics_frame
		if boss.has_fuse():
			break
	var on_fuse: Vector2 = boss.fuse.global_position + boss.fuse.direction * 30.0
	for i: int in 80:
		player().global_position = on_fuse
		await tree.physics_frame
	check(not boss.has_fuse(), "stamped out")
	check(boss.is_stunned(), "stunned")


func test_brood_mother_eggs_flip_and_belly_hit() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(0, -80)) as BroodMother
	boss.call("_lay_eggs")
	var eggs: Array[Node2D] = boss.get_eggs()
	check_eq(eggs.size(), (boss.data as MiniBossData).child_count, "a clutch of coal eggs (child_count)")
	eggs[0].queue_free()
	await wait_physics(2)
	check_eq(boss.get_eggs().size(), eggs.size() - 1, "a freed egg leaves the list (BUG-002)")
	boss.call("_change_state", Enemy.State.STUNNED)
	boss.call("_flip")
	check(boss.flipped_over, "flipped on its back")
	var before: int = boss.get_health().current_health
	var effects: HitEffects = HitEffects.new()
	effects.armor_break = 1.0
	boss.get_hurtbox().receive_hit(1, Vector2.ZERO, player(), effects)
	await wait_physics(2)
	var share: float = (boss.data as MiniBossData).success_damage_ratio
	check(before - boss.get_health().current_health >= int(round(before * share)), "a belly hit takes success_damage_ratio of its health")
	check(not boss.flipped_over, "it rolls back")
	check(boss.get_eggs().is_empty(), "every egg breaks")


func test_a_missed_flip_hatches_the_eggs() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(0, -80)) as BroodMother
	boss.call("_lay_eggs")
	boss.call("_change_state", Enemy.State.STUNNED)
	boss.call("_flip")
	await wait((boss.data as MiniBossData).window_time + 0.2)
	check(not boss.flipped_over, "the window runs out")
	await wait_physics(3)
	var young: int = 0
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is CoalBeetle and not enemy is BroodMother:
			young += 1
	check_eq(young, (boss.data as MiniBossData).child_count, "the eggs hatch into small beetles")


func test_mini_bosses_stand_in_their_rooms_with_a_boss_bar() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var spawn: MiniBossSpawn = null
	for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
		spawn = node as MiniBossSpawn
	check(spawn != null and spawn.enemy is ChainOverseer, "1-10 holds the Chain Overseer")
	check_eq(spawn.enemy.get_health().max_health, 56, "its own health, not a multiple")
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
	check_eq(bar.call("get_marks"), PackedFloat32Array([0.5]), "and a mark where phase 2 starts")
	spawn.enemy.get_health().take_damage(999)
	await wait(0.4)
	check(not bar.visible, "and hides when it falls")


# --- phase 2 (C3 playtest, owner 2026-12-12) ---------------------------------------------------------

## A copy of its data so a test can change numbers without touching the shared resource.
func _own_data(boss: Enemy) -> MiniBossData:
	var md: MiniBossData = (boss.data as MiniBossData).duplicate()
	boss.data = md
	boss.set("_md", md)
	return md


func _to_phase_2(boss: Enemy) -> void:
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * 0.5))


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in level().find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func test_each_mini_boss_roars_into_phase_2_at_half_health() -> void:
	await _spawn(OVERSEER, Vector2(70, 0))
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await wait_physics(2)
	for scene: PackedScene in [OVERSEER, DEMOLISHER, BROOD]:
		var boss: Enemy = scene.instantiate() as Enemy
		(level() as Level).add_enemy(boss, player().global_position + Vector2(70, 0))
		await wait_physics(3)
		var rage: MiniBossRage = boss.get("rage")
		check_eq(rage.phase, 1, "%s: phase 1 above half" % boss.name)
		boss.get_health().take_damage(boss.get_health().current_health - int(boss.get_health().max_health * 0.5) - 1)
		check_eq(rage.phase, 1, "%s: still phase 1 just above half" % boss.name)
		_played().clear()
		boss.get_health().take_damage(1)
		check_eq(rage.phase, 2, "%s: phase 2 at 50 %%" % boss.name)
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


func test_overseer_phase_2_double_whip_then_snag() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 0.0
	md.summon_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.1)
	boss.set("_summon_left", 999.0)
	boss.set("_whip_left", 0.0)
	player().global_position = boss.global_position + Vector2(70, 0)
	for i: int in 200:
		await tree.physics_frame
		if boss.move == ChainOverseer.Move.WHIP:
			break
	var flashes: int = boss.glint.flashes
	for i: int in 300:
		await tree.physics_frame
		if boss.is_snagged():
			break
	check_eq(boss.whips, 2, "two whips in a row")
	check(boss.glint.flashes - flashes >= 2, "both real whips glint")
	check(boss.is_snagged(), "the chain snags after the pair")


func test_overseer_chain_spin_rings_close_maren() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(25, 0)) as ChainOverseer
	var md: MiniBossData = _own_data(boss)
	md.summon_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_summon_left", 999.0)
	boss.set("_kick_next", false)
	for i: int in 120:
		player().global_position = boss.global_position + Vector2(20, 0)
		await tree.physics_frame
		if boss.move == ChainOverseer.Move.SPIN:
			break
	check_eq(boss.move, ChainOverseer.Move.SPIN, "Maren close: Chain Spin")
	check_eq(boss.state, Enemy.State.WINDUP, "a red ring first")
	var flashes: int = boss.glint.flashes
	await wait(md.spin_windup + 0.05)
	check(boss.glint.flashes > flashes, "a real spin glints")


func test_overseer_feint_whip_has_no_glint_and_a_real_move_follows() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 1.0
	md.summon_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.1)
	boss.set("_summon_left", 999.0)
	boss.set("_whip_left", 0.0)
	_played().clear()
	for i: int in 200:
		player().global_position = boss.global_position + Vector2(70, 0)
		await tree.physics_frame
		if boss.is_feinting():
			break
	check(boss.is_feinting(), "phase 2: a feint whip")
	var flashes: int = boss.glint.flashes
	await wait(md.special_windup + 0.05)
	check_eq(boss.glint.flashes, flashes, "a feint never glints")
	check(not _played().has(&"whip_windup"), "nor makes the whip sound")
	check_eq(boss.whips, 0, "and never cracks")
	await wait(md.feint_pause + md.follow_windup + 0.1)
	check(boss.glint.flashes > flashes, "then a real move comes, glinting")


func test_overseer_calls_miners_near_maren_in_phase_2() -> void:
	var boss: ChainOverseer = await _spawn(OVERSEER, Vector2(70, 0)) as ChainOverseer
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.7)
	var miners: Array[Node2D] = boss.get_minions()
	check_eq(miners.size(), 2, "two Hollow Miners every 15 s")
	for miner: Node2D in miners:
		var d: float = miner.global_position.distance_to(player().global_position)
		check(d >= 70.0 and d <= 130.0, "near Maren (%d px)" % d)
		check((miner as Enemy).hunts, "and hunting her")
	miners[0].queue_free()
	await wait_physics(2)
	check_eq(boss.get_minions().size(), 1, "a freed miner leaves the list (BUG-002)")


func test_demolisher_phase_2_chain_main_fuse_puts_all_out() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(100, 0)) as HollowDemolisher
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.1)
	boss.set("_fuse_left_to_set", 0.0)
	for i: int in 200:
		await tree.physics_frame
		if boss.has_chain():
			break
	check(boss.has_chain(), "phase 2: a chain of barrels")
	var chain: FuseChain = boss.chain
	check_eq(chain.barrel_positions().size(), 5, "five barrels")
	check(chain.main.fuse_color != chain.get_sides()[0].fuse_color, "the main fuse has its own colour")
	chain.main.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(not boss.has_fuse(), "cutting the main fuse puts the whole chain out")
	check(boss.is_stunned(), "and stuns it")


func test_demolisher_side_fuse_saves_one_barrel() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(110, 0)) as HollowDemolisher
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.1)
	boss.set("_fuse_left_to_set", 0.0)
	for i: int in 200:
		await tree.physics_frame
		if boss.has_chain():
			break
	var chain: FuseChain = boss.chain
	chain.get_sides()[0].get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check_eq(chain.barrel_positions().size(), 4, "a side fuse saves only its barrel")
	check(boss.has_fuse() and not boss.is_stunned(), "the rest still burns, no stun")
	player().global_position = boss.global_position + Vector2(0, -150)
	player().reset_physics_interpolation()
	await wait((boss.data as MiniBossData).window_time + 0.3)
	var holes: int = 0
	for child: Node in boss.get_parent().get_children():
		if child is BurnZone:
			holes += 1
	check_eq(holes, 4, "the other four blow up")


func test_demolisher_phase_2_throws_a_fan_and_feints() -> void:
	var boss: HollowDemolisher = await _spawn(DEMOLISHER, Vector2(100, 0)) as HollowDemolisher
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 1.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_fuse_left_to_set", 999.0)
	for i: int in 200:
		await tree.physics_frame
		if boss.is_feinting():
			break
	check(boss.is_feinting(), "a feint throw")
	var flashes: int = boss.glint.flashes
	await wait(boss.data.windup_time + 0.05)
	check_eq(boss.glint.flashes, flashes, "no glint")
	check_eq(tree.get_nodes_in_group(&"enemy_projectile").size(), 0, "and no rock")
	await wait(md.feint_pause + md.follow_windup + 0.05)
	check(boss.glint.flashes > flashes, "the real throw glints")
	check_eq(tree.get_nodes_in_group(&"enemy_projectile").size(), 3, "a fan of three rocks")


func test_brood_mother_phase_2_charges_twice() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(0, -70)) as BroodMother
	var md: MiniBossData = _own_data(boss)
	md.feint_chance = 0.0
	md.special_interval = 999.0
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.set("_lay_left", 999.0)
	var charges: Array[int] = [0]
	var was: Array[int] = [-1]
	for i: int in 360:
		await tree.physics_frame
		if boss.state == Enemy.State.ATTACK and was[0] != Enemy.State.ATTACK:
			charges[0] += 1
		was[0] = boss.state
		if charges[0] >= 2 or boss.flipped_over:
			break
	check(charges[0] >= 2 or boss.flipped_over, "two charges in a row (or a flip on a wall)")


func test_brood_mother_phase_2_hatchlings_burst_on_touch() -> void:
	var boss: BroodMother = await _spawn(BROOD, Vector2(0, -90)) as BroodMother
	_to_phase_2(boss)
	await wait(MiniBossRage.ROAR_TIME + 0.05)
	boss.call("_lay_eggs")
	var egg: CoalEgg = boss.get_eggs()[0]
	check_eq(egg.hatch_time, 4.0, "eggs hatch after 4 s in phase 2")
	check(egg.bursts, "into bursting hatchlings")
	egg.hatch()
	await wait(SummonSpot.RISE_TIME + 0.1)
	var young: CoalHatchling = null
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is CoalHatchling:
			young = enemy
	check(young != null, "a hatchling")
	if young == null:
		return
	boss.stun(10.0, true)  # only the hatchling may touch Maren here
	player().call("set_god_mode", false)
	var hp: int = player().call("get_health").get("current_health")
	young.global_position = player().global_position + Vector2(12, 0)
	young.reset_physics_interpolation()
	for i: int in 30:
		await tree.physics_frame
		if young.state == Enemy.State.WINDUP:
			break
	check_eq(young.state, Enemy.State.WINDUP, "close to Maren it swells")
	await wait(CoalHatchling.FUSE_TIME + 0.05)
	check(young.glint.flashes >= 1, "glinting first")
	check(young.burst, "then bursts")
	check_eq(int(player().call("get_health").get("current_health")), hp - 1, "1 damage")


## TECH-013: laid beside a pillar, the eggs (and what hatches from them) stay out of the stone.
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
	for side: Vector2 in [Vector2(28, 0), Vector2(-28, 0), Vector2(0, 28), Vector2(0, -28)]:
		pillar.global_position = boss.global_position + side
		await wait_physics(3)
		boss.call(&"_lay_eggs")
		for egg: Node2D in boss.call(&"get_eggs"):
			if egg in laid:
				continue
			laid.append(egg)
			var stone: Rect2 = Rect2(pillar.global_position - box.size * 0.5, box.size)
			check(not stone.grow(6.0).has_point(egg.global_position), "pillar at %s: egg at %s clear of it" % [side, egg.global_position - boss.global_position])
	check(laid.size() >= 8, "eggs were laid (%d)" % laid.size())
