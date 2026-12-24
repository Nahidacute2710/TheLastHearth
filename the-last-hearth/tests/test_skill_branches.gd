extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §4): the two branches of the ten older skills change how each is used.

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


func test_ash_step_bursts_behind_or_cuts_through() -> void:
	await _room()
	var behind: Enemy = _spawn(Vector2(-18, 0))
	_take(&"ash_step", A)
	await wait_physics(2)
	check(_use(Vector2(60, 0)), "dash A")
	await wait_physics(2)
	check_eq(_hp(behind), 99, "the ash she leaves bursts")
	check(behind.crack.value > 15.0, "and cracks")
	player().global_position = Vector2(300, 220)
	await wait(0.4)
	player().global_position = Vector2(300, 220)
	var ahead: Enemy = _spawn(Vector2(35, 0))
	var action: SkillAction = _take(&"ash_step", B)
	await wait_physics(2)
	check(_use(Vector2(60, 0)), "dash B")
	await wait_physics(2)
	check_eq(_hp(ahead), 98, "cut in passing")
	check(action.get_cooldown_time() < action.skill.cooldown, "ready again sooner")


func test_fire_eye_sees_cracks_or_dazzles() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(40, 0))
	var action: SkillAction = _take(&"fire_eye", A)
	_use(Vector2(40, 0))
	await wait_physics(2)
	check(miner.crack.gain_factor > 1.4, "cracks faster while seen")
	action.cancel()
	check_eq(miner.crack.gain_factor, 1.0, "only while seen")
	_take(&"fire_eye", B)
	_use(Vector2(40, 0))
	await wait_physics(1)
	check_eq(miner.state, Enemy.State.STUNNED, "dazzled")


func test_coal_blast_sticks_or_scatters() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(50, 0))
	var action: SkillAction = _take(&"coal_blast", A)
	_use(Vector2(50, 0))
	await wait(0.6)
	check(action.can_chain() and _hp(miner) == 100, "stuck, waiting")
	check(_use(Vector2(50, 0)), "set off")
	check_eq(_hp(miner), 95, "5 damage")
	_use(Vector2(50, 0))
	(_body().get_node("%Skills") as PlayerSkills).reset_cooldowns()
	_use(Vector2(50, 0))
	await wait(0.6)
	miner.free()
	await wait_physics(3)
	check(action.can_chain(), "still armed after its enemy vanished")
	action.chain(Vector2.RIGHT)
	await wait(0.8)
	_take(&"coal_blast", B)
	_use(Vector2(50, 0))
	await wait_physics(1)
	check_eq(level().find_children("*", "CoalBomb", true, false).size(), 3, "three lumps")


func test_chain_hook_tears_heavy_ones_or_flies_and_kicks() -> void:
	await _room()
	var beetle: Enemy = _spawn(Vector2(80, 0), BEETLE)
	var hook: SkillAction = _take(&"chain_hook", A)
	_use(Vector2(80, 0))
	await wait(0.7)
	check_eq(hook.get("last_catch"), &"torn", "dragged in spite of its armour")
	check(beetle.global_position.distance_to(player().global_position) < 60.0 and beetle.crack.value > 0.0, "and cracked")
	beetle.free()
	await wait_physics(2)
	player().global_position = Vector2(300, 220)
	var miner: Enemy = _spawn(Vector2(80, 0))
	_take(&"chain_hook", B)
	_use(Vector2(80, 0))
	await wait(0.8)
	check(_hp(miner) <= 97, "kicked")
	check(player().global_position.x > 180.0, "she flew to it")


func test_coal_bridge_burns_or_stands_as_a_wall() -> void:
	await _room()
	_take(&"coal_bridge", A)
	_use(Vector2(60, 0))
	await wait_physics(2)
	check(tree.get_nodes_in_group(&"fire_patches").size() >= 3, "a burning road")
	_take(&"coal_bridge", B)
	_use(Vector2(60, 0))
	await wait_physics(3)
	var walls: Array[Node] = tree.get_nodes_in_group(&"coal_walls")
	check_eq(walls.size(), 1, "one wall")
	var from: Vector2 = player().global_position
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + Vector2(50, 0), 1)
	check(not player().get_world_2d().direct_space_state.intersect_ray(ray).is_empty(), "it blocks")
	_take(&"ash_step")
	await wait_physics(2)
	check_eq(tree.get_nodes_in_group(&"coal_walls").size(), 0, "gone with the skill")


func test_ember_mark_spreads_or_remembers() -> void:
	await _room()
	var one: Enemy = _spawn(Vector2(60, 0))
	var two: Enemy = _spawn(Vector2(60, 60))
	_take(&"ember_mark", A)
	_use(Vector2(60, 0))
	await wait(0.4)
	var mark: EmberMark = one.find_children("*", "EmberMark", true, false)[0] as EmberMark
	check(mark.spreads, "spreading mark")
	mark.bloom()
	await wait_physics(3)
	check_eq(two.find_children("*", "EmberMark", true, false).size(), 1, "jumped to the neighbour")
	var three: Enemy = _spawn(Vector2(-60, 0))
	_take(&"ember_mark", B)
	_use(Vector2(-60, 0))
	await wait(0.4)
	mark = three.find_children("*", "EmberMark", true, false)[0] as EmberMark
	CombatArea.hit(three.get_hurtbox(), 10, player().global_position, 0.0, player())
	check(mark.debt >= 5.0, "remembers half: %.1f" % mark.debt)
	var had: int = _hp(three)
	mark.bloom()
	check(had - _hp(three) >= 5, "and asks for it")


func test_fire_ring_sweeps_or_clings() -> void:
	await _room()
	var far: Enemy = _spawn(Vector2(75, 0))
	_take(&"fire_ring", A)
	_use(Vector2(10, 0))
	await wait(1.0)
	check_eq(_hp(far), 97, "the wave passes once")
	check(far.burn.is_burning(), "and leaves it burning")
	var action: SkillAction = _take(&"fire_ring", B)
	_use(Vector2(10, 0))
	check(action.get("time_left") > 6.0, "stays far longer")
	far.burn.put_out()
	_body().get_hurtbox().hurt.emit(1, Vector2.ZERO, far)
	check(far.burn.is_burning(), "whoever hurts her burns")
	action.cancel()
	check_eq(_body().thorns_burn, 0.0, "only while it lasts")


func test_root_torch_three_or_in_the_hand() -> void:
	await _room()
	_take(&"root_torch", A)
	_use(Vector2(60, 0))
	await wait(0.6)
	check_eq(level().find_children("*", "RootTorch", true, false).size(), 3, "three torches")
	_take(&"root_torch", B)
	_use(Vector2(60, 0))
	await wait(0.6)
	check(_body().blow_burn > 0.0, "her blows burn")
	var miner: Enemy = _spawn(Vector2(-22, 0))
	var effects: HitEffects = HitEffects.new()
	effects.weapon_id = &"rusty_pickaxe"
	CombatArea.hit(miner.get_hurtbox(), 1, player().global_position, 0.0, player(), effects)
	check(miner.burn.is_burning(), "a weapon blow sets it alight")


func test_warm_ring_little_hearth_or_calls_them_home() -> void:
	await _room()
	var miner: Enemy = _spawn(Vector2(30, 0))
	_body().get_health().take_damage(3)
	_take(&"warm_spread", A)
	_use(Vector2(10, 0))
	await wait(1.1)
	check_eq(_body().get_health().current_health, 3, "heals within a second")
	check_eq(_body().stance_regen_factor, 2.0, "steadier")
	(tree.get_first_node_in_group(WarmRing.GROUP) as Node).queue_free()
	await wait_physics(2)
	check_eq(_body().stance_regen_factor, 1.0, "only inside")
	_take(&"warm_spread", B)
	_use(Vector2(10, 0))
	await wait(1.0)
	check(miner.crack.value > 5.0, "the Hollow inside crack by themselves")
