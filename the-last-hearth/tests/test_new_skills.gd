extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §4): the six new skills, both branches of each, bodies that vanish mid-way.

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
	player().global_position = Vector2(300, 220)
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


## Puts the skill in slot 0 with its branch and Warmth to spare.
func _take(id: StringName, branch: int = 0) -> SkillAction:
	_state().call("unlock_skill", id)
	_state().call("choose_skill_branch", id, branch, true)
	(_state().get("skills") as SkillLoadout).equip(0, id)
	tree.root.get_node("EventBus").emit_signal("skills_changed")
	_state().call("add_warmth", 200)
	var skills: PlayerSkills = _body().get_node("%Skills") as PlayerSkills
	skills.reset_cooldowns()
	return skills.get_action(0)


func _use(toward: Vector2) -> bool:
	_body().set("_pointer", _body().get_canvas_transform() * (player().global_position + toward))
	return (_body().get_node("%Skills") as PlayerSkills).use_slot(0, toward)


func test_calling_breaks_an_attack_and_makes_the_hollow_hesitate() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(40, 0))
	var beetle: Enemy = _spawn(Vector2(-40, 0), BEETLE)
	for enemy: Enemy in [miner, beetle]:
		enemy.call("_change_state", Enemy.State.WINDUP)
	_take(&"calling")
	check(_use(Vector2(40, 0)), "called")
	check(miner.state != Enemy.State.WINDUP and beetle.state != Enemy.State.WINDUP, "both lose the attack")
	await wait(0.6)
	check_eq(miner.state, Enemy.State.STUNNED, "the Hollow still hesitates")
	check(beetle.state != Enemy.State.STUNNED, "an animal does not know its name")
	check_eq(_state().call("get_warmth"), 85, "15 Warmth")
	var hud: Control = main.find_child("SkillHud", true, false) as Control
	check_eq(hud.call("get_shown_warmth"), 85, "HUD agrees")


func test_calling_branches_one_name_or_the_whole_shift() -> void:
	await _room()
	var near: Enemy = _spawn(Vector2(40, 0))
	var far: Enemy = _spawn(Vector2(110, 0))
	_take(&"calling", A)
	_use(Vector2(110, 0))
	await wait_physics(2)
	check(far.crack.value > 25.0, "the one aimed at cracks")
	check_eq(near.crack.value, 0.0, "nobody else")
	_take(&"calling", B)
	_use(Vector2(10, 0))
	await wait_physics(2)
	var before: float = near.global_position.x
	await wait(0.5)
	check(near.is_fleeing() and near.global_position.x > before + 10.0, "backs away from her")


func test_calling_a_boss_again_and_again_stops_working() -> void:
	await _room()
	var foreman: Enemy = _spawn(Vector2(50, 0), FOREMAN)
	_take(&"calling")
	var gains: Array[float] = []
	for i: int in 3:
		var had: float = foreman.crack.value
		(_body().get_node("%Skills") as PlayerSkills).reset_cooldowns()
		_state().call("add_warmth", 100)
		_use(Vector2(50, 0))
		gains.append(foreman.crack.value - had)
		await wait_physics(1)
	check(gains[0] > gains[1] and gains[1] > gains[2], "less each time: %s" % [gains])


func test_coal_leap_flies_over_and_lands_in_a_blast() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(60, 0))
	var from: Vector2 = player().global_position
	var leap: SkillAction = _take(&"coal_leap", B)
	_use(Vector2(80, 0))
	await wait(0.2)
	check(_body().get_hurtbox().is_invulnerable(), "untouchable in the air")
	check(_body().get_node("%Sprite").position.y < -8.0 if _body().has_node("%Sprite") else true, "drawn up in the air")
	await wait(0.35)
	check_eq(leap.get("landings"), 1, "landed")
	check(player().global_position.x > from.x + 50.0, "past the enemy")
	check_eq(_hp(miner), 97, "3 damage at the landing")
	check(tree.get_nodes_in_group(&"fire_patches").size() == 1, "the furnace mouth burns on")
	await wait(0.6)
	check(miner.burn.is_burning(), "and lights whoever stands there")


func test_coal_leap_twice_with_the_double_hop() -> void:
	await _room()
	var leap: SkillAction = _take(&"coal_leap", A)
	_use(Vector2(40, 0))
	var paid: int = _state().call("get_warmth")
	await wait(0.5)
	check(leap.can_chain() and _use(Vector2(-40, 0)), "a second leap right away")
	await wait(0.5)
	check_eq(leap.get("landings"), 2, "two landings")
	check_eq(_state().call("get_warmth"), paid, "the second is free")
	check(not leap.can_chain(), "never a third")


func test_ash_pull_gathers_enemies_and_the_press_crushes() -> void:
	await _room()
	var one: Enemy = _spawn(Vector2(20, -50))
	var two: Enemy = _spawn(Vector2(100, 40))
	_take(&"ash_pull", B)
	_use(Vector2(60, 0))
	var apart: float = one.global_position.distance_to(two.global_position)
	await wait(1.0)
	check(one.global_position.distance_to(two.global_position) < apart * 0.5, "drawn together")
	await wait(0.5)
	check(_hp(one) < 100 and _hp(two) < 100 and one.crack.value > 5.0, "and pressed")
	_take(&"ash_pull", A)
	_use(Vector2(60, 0))
	await wait(1.6)
	check_eq(tree.get_nodes_in_group(AshPull.GROUP).size(), 1, "the storm eye lasts longer")
	one.queue_free()
	await wait_physics(3)
	check_eq(tree.get_nodes_in_group(AshPull.GROUP).size(), 1, "a body freed inside it is no trouble")


func test_memory_shade_draws_the_blow_and_bursts() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(45, 0))
	_take(&"memory_shade", A)
	_use(Vector2(10, 0))
	var shade: MemoryShade = tree.get_first_node_in_group(MemoryShade.GROUP) as MemoryShade
	player().global_position += Vector2(-60, 40)
	player().reset_physics_interpolation()
	miner.set_target(player())
	var hp: int = _body().get_health().current_health
	await wait_physics(3)
	check(miner.target == shade, "goes for the shade")
	for i: int in 60:
		if not is_instance_valid(shade):
			break
		await wait(0.1)
	check(not is_instance_valid(shade) and _hp(miner) < 100, "it struck the shade, the shade burst")
	check_eq(_body().get_health().current_health, hp, "Maren untouched")
	await wait(0.4)
	check(miner.target == player(), "then it remembers whom it was after")


func test_memory_shade_trades_places() -> void:
	await _room()
	var there: Vector2 = player().global_position
	_take(&"memory_shade", B)
	_use(Vector2(10, 0))
	player().global_position += Vector2(50, 20)
	player().reset_physics_interpolation()
	await wait_physics(2)
	var here: Vector2 = player().global_position
	check(_use(Vector2(10, 0)), "pressed again")
	check(player().global_position.distance_to(there) < 4.0, "Maren is where the shade was")
	var shade: MemoryShade = tree.get_first_node_in_group(MemoryShade.GROUP) as MemoryShade
	check(shade.global_position.distance_to(here) < 4.0, "and the shade where she was")


func test_fire_chain_shares_damage_and_crack_and_survives_a_missing_end() -> void:
	await _room()
	_take(&"fire_chain", A)
	var one: Enemy = _spawn(Vector2(40, 0))
	await wait_physics(1)
	check(not _use(Vector2(40, 0)), "one enemy is not enough")
	check_eq(_state().call("get_warmth"), 100, "and costs nothing")
	var two: Enemy = _spawn(Vector2(40, 50))
	var three: Enemy = _spawn(Vector2(80, 20))
	await wait_physics(1)
	check(_use(Vector2(40, 0)), "chained")
	CombatArea.hit(one.get_hurtbox(), 6, player().global_position, 0.0, player())
	one.add_crack(20.0)
	check_eq(_hp(two), 97, "half the damage")
	check_eq(_hp(three), 97, "the third as well")
	check(two.crack.value >= 10.0, "half the crack")
	two.free()
	await wait_physics(2)
	CombatArea.hit(one.get_hurtbox(), 4, player().global_position, 0.0, player())
	check_eq(_hp(three), 95, "goes on with the ends that are left")
	three.free()
	await wait_physics(3)
	check_eq(tree.get_nodes_in_group(&"fire_chains").size(), 0, "one end alone: broken")


func test_fire_chain_snap_slams_them_together() -> void:
	await _room()
	var one: Enemy = _spawn(Vector2(30, -30))
	var two: Enemy = _spawn(Vector2(90, 40))
	_take(&"fire_chain", B)
	_use(Vector2(30, -30))
	await wait(0.6)
	check(one.global_position.distance_to(two.global_position) < 45.0, "together: %.0f" % one.global_position.distance_to(two.global_position))
	check_eq(one.state, Enemy.State.STUNNED, "and dazed")


func test_orbit_lanterns_circle_fly_and_come_back() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(70, 0))
	var action: SkillAction = _take(&"orbit_lantern", B)
	_use(Vector2(70, 0))
	await wait(0.3)
	check_eq(action.call("count_in", 0), 3, "three circle")
	check(_use(Vector2(70, 0)), "sent")
	await wait(0.5)
	check(_hp(miner) <= 94, "each hits once: %d" % _hp(miner))
	await wait(1.2)
	check_eq(action.call("count_in", 0), 3, "back in the circle")
	miner.free()
	_use(Vector2(70, 0))
	await wait(1.0)
	action.cancel()
	action = _take(&"orbit_lantern", A)
	_use(Vector2(70, 0))
	await wait_physics(2)
	check_eq(action.call("count_in", 0), 5, "five")


## TECH-012: the Antler's last hit unlocks Fire Ring, and that hit is an area signal: building the
## skill's own area inside it made the engine complain.
func test_skills_learnt_in_the_middle_of_a_hit_build_quietly() -> void:
	await start_main()
	var state: Node = tree.root.get_node("GameState")
	var a: Area2D = CombatArea.make_area(20.0)
	a.collision_mask = 32
	var b: Area2D = CombatArea.make_area(20.0)
	b.collision_layer = 32
	b.monitorable = true
	level().add_child(a)
	a.position = Vector2(100, 200)
	b.position = Vector2(400, 200)
	level().add_child(b)
	await wait_physics(3)
	var learnt: Array[bool] = [false]
	a.area_entered.connect(func(_other: Area2D) -> void:
		for id: StringName in [&"fire_ring", &"root_torch", &"coal_leap"]:
			state.call("unlock_skill", id)
			state.call("equip_skill", 0, id)
		learnt[0] = true)
	b.position = a.position
	await wait_physics(6)
	check(learnt[0], "learnt during the hit")
