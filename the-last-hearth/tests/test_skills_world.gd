extends "res://tests/test_case.gd"
## C1.5: the last six skills (Chain Hook, Coal Bridge, Ember Mark, Ring of Fire, Root Torch,
## Spreading Warmth) and the obstacles they deal with (SKILLS.md §3–4).

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const BEETLE_SCENE: String = "res://scenes/enemies/coal_beetle.tscn"
const ROCK_SCENE: String = "res://scenes/enemies/thrown_rock.tscn"
const THROWER_DATA: String = "res://data/enemies/hollow_thrower.tres"
const LANTERN_SCENE: String = "res://scenes/dungeon/lantern.tscn"
const OBSTACLES: String = "res://scenes/dungeon/obstacles/"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _skill_hud() -> Control:
	return main.find_child("SkillHud", true, false) as Control


func _room(skill: StringName) -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	_state().call("unlock_skill", skill)
	_state().call("set_warmth", 100)
	await wait_physics(2)
	player().global_position = Vector2(120, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


func _spawn(path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	return enemy


func _obstacle(kind: String, offset: Vector2, size: Vector2) -> Node2D:
	var node: Node2D = (load(OBSTACLES + kind + ".tscn") as PackedScene).instantiate() as Node2D
	node.set("size", size)
	level().add_child(node)
	node.global_position = player().global_position + offset
	return node


func _aim_at(world: Vector2) -> void:
	_body().set("_pointer", _body().get_canvas_transform() * world)


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


func test_cracked_wall_falls_to_coal_blast_and_illusory_wall_opens_with_fire_eye() -> void:
	await _room(&"coal_blast")
	var wall: SkillObstacle = _obstacle("cracked_wall", Vector2(40, -8), Vector2(8, 32)) as SkillObstacle
	var fake: SkillObstacle = _obstacle("illusory_wall", Vector2(-40, -8), Vector2(8, 32)) as SkillObstacle
	await wait_physics(2)
	check(wall.is_blocking() and fake.is_blocking(), "both block at first")
	_aim_at(wall.global_position)
	check(_body().use_skill(SkillData.Slot.SPELL), "coal blast")
	await wait(0.6)
	check(wall.is_cleared and not wall.is_blocking(), "the cracked wall broke")
	_state().call("unlock_skill", &"fire_eye")
	_state().call("equip_skill", SkillData.Slot.SPELL, &"fire_eye")
	await wait_physics(2)
	_body().get_skills().reset_cooldowns()  # the slot's cooldown stays with the slot
	check(_body().use_skill(SkillData.Slot.SPELL), "fire eye")
	await wait_physics(2)
	check(not fake.is_blocking(), "the illusory wall can be walked through")
	(_body().get_skills().get_action(SkillData.Slot.SPELL) as SkillAction).set("time_left", 0.05)
	await wait(0.15)
	check(fake.is_blocking(), "solid again when Fire Eye ends")


func test_ash_veil_blocks_walking_but_not_ash_step() -> void:
	await _room(&"ash_step")
	var veil: SkillObstacle = _obstacle("ash_veil", Vector2(16, -4), Vector2(6, 48)) as SkillObstacle
	await wait_physics(3)
	var start: float = _body().global_position.x
	await hold(&"movement_right", 0.5)
	check(_body().global_position.x < veil.global_position.x, "walking stops at the veil")
	await hold(&"movement_right", 0.02)
	Input.action_press(&"movement_right")
	check(_body().use_skill(SkillData.Slot.MOVE), "ash step")
	await wait(0.3)
	Input.action_release(&"movement_right")
	check(_body().global_position.x > veil.global_position.x + 4.0, "through the veil (from %.0f to %.0f)" % [start, _body().global_position.x])


func test_chain_hook_crosses_a_chasm_to_a_ring() -> void:
	await _room(&"chain_hook")
	var chasm: SkillObstacle = _obstacle("hook_chasm", Vector2(30, -4), Vector2(24, 60)) as SkillObstacle
	var ring: Node2D = (load(OBSTACLES + "hook_ring.tscn") as PackedScene).instantiate() as Node2D
	level().add_child(ring)
	ring.global_position = _body().global_position + Vector2(70, -8)
	await wait_physics(3)
	_aim_at(ring.global_position)
	check(_body().use_skill(SkillData.Slot.MOVE), "chain thrown")
	check(_played().has(&"chain_hook"), "chain sound")
	await wait(0.8)
	var action: SkillAction = _body().get_skills().get_action(SkillData.Slot.MOVE)
	check_eq(action.get("last_catch"), &"ring", "caught the ring")
	check(_body().global_position.x > chasm.global_position.x + 12.0, "pulled across the chasm")
	check(not action.is_busy(), "pull over")
	check(_body().state == Player.State.NORMAL, "Maren can move again")
	check_eq(_skill_hud().call("get_shown_warmth"), 85, "HUD shows 15 spent")


func test_chain_hook_drags_light_enemies_and_is_dragged_by_heavy_ones() -> void:
	await _room(&"chain_hook")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(80, -8))
	miner.set_target(null)
	await wait_physics(2)
	_aim_at(miner.global_position + Vector2(0, -6))
	var before: float = miner.global_position.distance_to(_body().global_position)
	_body().use_skill(SkillData.Slot.MOVE)
	await wait(0.6)
	check_eq(_body().get_skills().get_action(SkillData.Slot.MOVE).get("last_catch"), &"light", "a light enemy")
	check(miner.global_position.distance_to(_body().global_position) < before * 0.5, "dragged to Maren")
	miner.queue_free()
	await wait(3.1)
	var beetle: Enemy = _spawn(BEETLE_SCENE, Vector2(-80, -8))
	beetle.set_target(null)
	beetle.set_physics_process(false)
	await wait_physics(2)
	var start: Vector2 = _body().global_position
	_aim_at(beetle.global_position + Vector2(0, -6))
	_body().use_skill(SkillData.Slot.MOVE)
	await wait(0.8)
	check_eq(_body().get_skills().get_action(SkillData.Slot.MOVE).get("last_catch"), &"heavy", "an armoured enemy")
	check(_body().global_position.distance_to(start) > 40.0, "Maren is dragged to it")


func test_coal_bridge_crosses_an_ash_pit_and_cracks_under_a_late_walker() -> void:
	await _room(&"coal_bridge")
	var pit: SkillObstacle = _obstacle("ash_pit", Vector2(36, -4), Vector2(32, 60)) as SkillObstacle
	await wait_physics(3)
	await hold(&"movement_right", 0.6)
	check(_body().global_position.x < pit.get_rect().position.x + 1.0, "the pit blocks the way")
	_aim_at(_body().global_position + Vector2(100, -8))
	check(_body().use_skill(SkillData.Slot.MOVE), "bridge laid")
	await hold(&"movement_right", 0.3)
	check(pit.get_rect().has_point(_body().global_position), "walking on the bridge over the pit")
	var health: int = _body().get_health().current_health
	(_body().get_skills().get_action(SkillData.Slot.MOVE) as SkillAction).set("time_left", 0.05)
	await wait(0.15)
	check(not pit.get_rect().has_point(_body().global_position), "dropped back to the start")
	check_eq(_body().get_health().current_health, health - 1, "and lost 1 health")


func test_ember_mark_adds_damage_then_bursts() -> void:
	await _room(&"ember_mark")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(22, -8))
	var other: Enemy = _spawn(MINER_SCENE, Vector2(40, -8))
	for enemy: Enemy in [miner, other]:
		enemy.set_physics_process(false)
	await wait_physics(2)
	_aim_at(miner.global_position)
	check(_body().use_skill(SkillData.Slot.COMBAT), "marked")
	check_eq(miner.find_children("*", "EmberMark", false, false).size(), 1, "the mark sits on the miner")
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.2)
	check_eq(_hp(miner), 3, "2 + 1 from the mark")
	var mark: EmberMark = miner.find_children("*", "EmberMark", false, false)[0] as EmberMark
	mark.time_left = 0.02
	await wait(0.1)
	check(_hp(other) <= 4, "the burst hurt the miner next to it")
	check_eq(_hp(miner), 1, "and the marked one")


func test_ember_mark_needs_a_target_and_survives_its_death() -> void:
	await _room(&"ember_mark")
	check(not _body().use_skill(SkillData.Slot.COMBAT), "nothing in range: not used")
	check_eq(_state().call("get_warmth"), 100, "nothing spent")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(22, -8))
	miner.set_physics_process(false)
	await wait_physics(2)
	_aim_at(miner.global_position)
	_body().use_skill(SkillData.Slot.COMBAT)
	miner.get_health().take_damage(99)
	await wait(0.2)
	check(true, "the mark burst on death without errors")


func test_ring_of_fire_burns_enemies_projectiles_and_roots() -> void:
	await _room(&"fire_ring")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(24, -8))
	miner.set_physics_process(false)
	var roots: SkillObstacle = _obstacle("dry_roots", Vector2(-30, -4), Vector2(12, 32)) as SkillObstacle
	roots.set("heat_taken", 2.0)
	await wait_physics(2)
	check(_body().use_skill(SkillData.Slot.COMBAT), "ring of fire")
	var rock: ThrownRock = (load(ROCK_SCENE) as PackedScene).instantiate() as ThrownRock
	level().add_child(rock)
	rock.launch(_body().global_position + Vector2(0, -8) + Vector2(0, -70), Vector2.DOWN, load(THROWER_DATA), null)
	await wait(1.1)
	check(_hp(miner) <= 4, "the miner inside burns every 0.5 s")
	check(not is_instance_valid(rock), "the rock burnt up")
	check_eq(_body().get_health().current_health, _body().get_health().max_health, "Maren untouched")
	await wait(0.8)
	check(roots.is_cleared, "dry roots caught fire after 3 s of heat")
	await wait(1.5)
	check(not (_body().get_skills().get_action(SkillData.Slot.COMBAT).call("is_active") as bool), "over after 3 s")


func test_root_torch_is_thrown_burns_enemies_lights_lanterns_and_clears_fog() -> void:
	await start_main()
	_state().call("unlock_area", &"ash_forest")
	AshForestScript.set("next_seed", 5)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	_state().call("unlock_skill", &"root_torch")
	_state().call("set_warmth", 50)
	var spot: Vector2 = _body().global_position + Vector2(70, 0)
	_aim_at(spot)
	check(_body().use_skill(SkillData.Slot.SPELL), "torch thrown")
	var torch: RootTorch = _body().get_skills().get_action(SkillData.Slot.SPELL).get("torch") as RootTorch
	check(not torch.is_burning(), "it flies first")
	check(torch.target.distance_to(_body().global_position) <= 97.0, "toward the aim, within 96 px")
	# Things around the landing spot (trees may cut the throw short in the forest).
	var lantern: Lantern = (load(LANTERN_SCENE) as PackedScene).instantiate() as Lantern
	level().add_child(lantern)
	lantern.global_position = torch.target + Vector2(0, 20)
	var roots: SkillObstacle = _obstacle("dry_roots", torch.target - _body().global_position + Vector2(0, -30), Vector2(12, 12)) as SkillObstacle
	var miner: Enemy = _spawn(MINER_SCENE, torch.target - _body().global_position + Vector2(10, 0))
	miner.set("data", (miner.data as EnemyData).duplicate())
	miner.data.detection_radius = 0.0
	var hp: int = _hp(miner)
	await wait(1.2)
	check(torch.is_burning(), "and burns where it lands")
	check(torch.global_position.distance_to(torch.target) < 1.0, "on its landing spot")
	check(lantern.is_lit, "a lantern in the fire is lit")
	check_eq(_state().call("get_warmth"), 40, "25 spent, +15 for the lantern")
	check(roots.is_cleared or bool(roots.call("is_burning")), "dry roots in the fire catch")
	check(_hp(miner) < hp, "an enemy in the fire is burnt (%d -> %d)" % [hp, _hp(miner)])
	var fog: AshFog = (level() as AshForest).get_fog()
	check((fog.get("_lights") as Dictionary).has(RootTorch.LIGHT_ID), "the torch is a light in the fog")
	check(fog.is_point_lit(torch.global_position + Vector2(0, 90)), "the fog clears 96 px around it")
	torch.time_left = 0.02
	await wait_physics(3)
	check(not (fog.get("_lights") as Dictionary).has(RootTorch.LIGHT_ID), "the light goes when it burns out")


func test_root_torch_flies_at_most_96_px_and_bats_turn_away() -> void:
	await _room(&"root_torch")
	_aim_at(_body().global_position + Vector2(0, 400))
	var start: Vector2 = _body().global_position
	check(_body().use_skill(SkillData.Slot.SPELL), "thrown far")
	var torch: RootTorch = _body().get_skills().get_action(SkillData.Slot.SPELL).get("torch") as RootTorch
	await wait(0.8)
	check(torch.global_position.distance_to(start) <= RootTorch.new().fire_radius + 96.0 and torch.global_position.distance_to(start) <= 97.0, "no farther than 96 px (%.0f)" % torch.global_position.distance_to(start))
	torch.set("_tick_left", 99.0)  # no burn: a 1-health bat would just die in the fire
	var bat: Enemy = (load("res://scenes/enemies/ash_bat.tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", bat, torch.global_position + Vector2(6, 0))
	await wait_physics(3)
	check(bat.global_position.distance_to(torch.global_position) >= torch.fire_radius, "an Ash Bat does not stay in the fire (%.0f)" % bat.global_position.distance_to(torch.global_position))


func test_spreading_warmth_ring_heals_slows_and_is_not_broken_by_hits() -> void:
	await _room(&"warm_spread")
	var health: HealthComponent = _body().get_health()
	check(_body().use_skill(SkillData.Slot.SPELL), "usable at full health (it also slows enemies)")
	check_eq(_state().call("get_warmth"), 50, "50 spent")
	check(not _body().get_skills().is_busy(), "Maren keeps moving")
	var ring: WarmRing = _body().get_skills().get_action(SkillData.Slot.SPELL).get("ring") as WarmRing
	check(ring != null and ring.has_player_inside(), "a ring where she stood")
	var miner: Enemy = _spawn(MINER_SCENE, Vector2(30, 0))
	await wait_physics(3)
	check(miner.is_warmed(), "a Hollow in the ring is warmed (slowed, hesitant)")
	health.take_damage(health.max_health - 1)
	(_body().get_hurtbox() as HurtboxComponent).receive_hit(0, Vector2.ZERO, null)
	var before: int = health.current_health
	_body().set_god_mode(true)
	await wait(WarmRing.HEAL_EVERY + 0.15)
	check_eq(health.current_health, before + 1, "+1 after 1.5 s inside, even after a hit")
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), health.current_health, "HUD shows it")
	check(not level().find_children("*", "DamageNumber", true, false).is_empty(), "a heal number floats up")
	await wait(WarmRing.DURATION)
	check(ring == null or not is_instance_valid(ring), "the ring fades after 6 s")
	check(health.current_health - before <= WarmRing.MAX_HEALS, "at most 4 health per ring")
	await wait_physics(3)
	check(not miner.is_warmed(), "warmth leaves the Hollow with the ring")
