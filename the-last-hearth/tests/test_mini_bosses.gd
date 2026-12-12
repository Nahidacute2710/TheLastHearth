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
	check_eq(boss.data.max_health, 40, "40 health 🧪")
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
	check_eq(eggs.size(), 3, "three coal eggs")
	eggs[0].queue_free()
	await wait_physics(2)
	check_eq(boss.get_eggs().size(), 2, "a freed egg leaves the list (BUG-002)")
	boss.call("_change_state", Enemy.State.STUNNED)
	boss.call("_flip")
	check(boss.flipped_over, "flipped on its back")
	var before: int = boss.get_health().current_health
	var effects: HitEffects = HitEffects.new()
	effects.armor_break = 1.0
	boss.get_hurtbox().receive_hit(1, Vector2.ZERO, player(), effects)
	await wait_physics(2)
	check(before - boss.get_health().current_health >= int(round(before * 0.25)), "a belly hit takes a quarter of its health")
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
	check_eq(young, 3, "the eggs hatch into small beetles")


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
	check_eq(spawn.enemy.get_health().max_health, 40, "its own health, not a multiple")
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
	spawn.enemy.get_health().take_damage(999)
	await wait(0.4)
	check(not bar.visible, "and hides when it falls")
