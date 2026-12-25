extends "res://tests/test_case.gd"
## D2.1 (COMBAT_V2.md §8.10): what each weapon is good and bad at, beside its numbers. Hammer: the
## floor jumps around the one it hit. Cleaver: one at a time, skids off armour, no rhythm in a ring.
## Pickaxe: made for shells. Axe: made for wood.

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const ROOT: String = "res://scenes/enemies/hollow_root.tscn"
const BEETLE: String = "res://scenes/enemies/coal_beetle.tscn"


func _body() -> Player:
	return player() as Player


func _room(weapon_path: String) -> void:
	await start_main()
	(tree.root.get_node("GameState") as Node).call("equip_weapon", load(weapon_path))
	router().call("go_to", &"test_room")
	await wait(0.4)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)


func _spawn(path: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	enemy.set_target(null)
	enemy.set("_facing", -offset.normalized())
	enemy.set_physics_process(false)
	return enemy


func _lost(enemy: Enemy) -> int:
	return enemy.get_health().max_health - enemy.get_health().current_health


func _swing() -> void:
	var attack: PlayerAttack = _body().get_attack()
	attack.press_attack(Vector2.RIGHT)
	await wait(0.05)
	attack.release_attack(Vector2.RIGHT)  # the hammer: a short press is the plain blow
	await wait(0.6)


func test_the_hammer_shakes_the_floor_around_its_target() -> void:
	await _room(HAMMER)
	var hit: Enemy = _spawn(MINER, Vector2(24, 0))
	var near: Enemy = _spawn(MINER, Vector2(54, 8))
	var far: Enemy = _spawn(MINER, Vector2(110, 0))
	await wait_physics(3)
	await _swing()
	var hammer: WeaponData = load(HAMMER) as WeaponData
	check_eq(_lost(hit), hammer.damage, "the one she hit: the blow, not the quake too")
	check_eq(_lost(near), hammer.quake_damage, "its neighbour: the quake")
	check(near.crack.value > 0.0, "and a crack")
	check_eq(_lost(far), 0, "nobody further off")


func test_an_empty_swing_shakes_nothing() -> void:
	await _room(HAMMER)
	var near: Enemy = _spawn(MINER, Vector2(70, 0))
	await wait_physics(3)
	await _swing()
	check_eq(_lost(near), 0, "the quake needs a blow that lands")


func test_the_cleaver_cuts_one_at_a_time() -> void:
	for path: String in [CLEAVER, PICKAXE]:
		await _room(path)
		var a: Enemy = _spawn(MINER, Vector2(17, -6))
		var b: Enemy = _spawn(MINER, Vector2(17, 6))
		await wait_physics(3)
		_body().get_attack().attack_towards(Vector2.RIGHT)
		await wait(0.12 if path == CLEAVER else 0.6)
		var touched: int = (1 if _lost(a) > 0 else 0) + (1 if _lost(b) > 0 else 0)
		check_eq(touched, 1 if path == CLEAVER else 2, "%s: how many one blow reaches" % path.get_file())


func test_armour_and_who_bites_it() -> void:
	await _room(PICKAXE)
	var beetle: Enemy = _spawn(BEETLE, Vector2(24, 0))
	await wait_physics(2)
	check(beetle.has_active_armor(), "its shell holds")
	var step: AttackStep = (load(PICKAXE) as WeaponData).combo[0]
	var plain: HitEffects = HitEffects.new()
	plain.crack = 10.0
	var base: float = beetle.crack.worth(2, false, plain)
	var with: Callable = func(path: String) -> float:
		var weapon: WeaponData = load(path) as WeaponData
		plain.armor_crack_factor = SwingStats.step_effects(weapon, step, 0).armor_crack_factor
		return beetle.crack.worth(2, false, plain)
	check(with.call(CLEAVER) < base * 0.5, "the cleaver skids off")
	check(with.call(PICKAXE) > base * 1.2, "the pickaxe is made for it")
	check_eq(with.call(HAMMER), base, "the hammer: as it is")


func test_the_axe_loves_wood() -> void:
	await _room(AXE)
	var root: Enemy = _spawn(ROOT, Vector2(24, 0))
	await wait_physics(3)
	await _swing()
	var axe: WeaponData = load(AXE) as WeaponData
	check_eq(_lost(root), axe.damage + axe.wood_bonus, "bites deeper into a root")
	var before: int = _lost(root)
	var spin: WeaponSpecial = _body().get_attack().get(&"_special") as WeaponSpecial
	check(spin != null, "the axe's special")
	check_eq(spin.call(&"_wood_bite", root.find_child("Hurtbox*", true, false)), 1, "the spin too")
	check_eq(_lost(root), before, "asking costs it nothing")


func test_a_ring_of_them_breaks_the_cleavers_rhythm() -> void:
	await _room(CLEAVER)
	var attack: PlayerAttack = _body().get_attack()
	var cleaver: WeaponData = load(CLEAVER) as WeaponData
	attack.set(&"_step", cleaver.combo[0])
	_spawn(MINER, Vector2(40, 0))
	_spawn(MINER, Vector2(-40, 0))
	await wait_physics(2)
	check_eq(attack.call(&"_crowd_factor", cleaver), 1.0, "two: she keeps up")
	_spawn(MINER, Vector2(0, 40))
	await wait_physics(2)
	check_eq(attack.call(&"_crowd_factor", cleaver), cleaver.crowd_factor, "three: slower")
	var pickaxe: WeaponData = load(PICKAXE) as WeaponData
	check_eq(attack.call(&"_crowd_factor", pickaxe), 1.0, "only the cleaver")


func test_the_axe_bites_harder_in_a_pack() -> void:
	await _room(AXE)
	var axe: WeaponData = load(AXE) as WeaponData
	var one: Enemy = _spawn(MINER, Vector2(22, 0))
	await wait_physics(3)
	await _swing()
	check_eq(_lost(one), axe.damage, "alone: the plain blow")
	one.get_health().heal(20)
	_body().get_attack().cancel_all()
	await wait(1.2)
	_spawn(MINER, Vector2(-45, 0))
	await wait_physics(3)
	await _swing()
	check_eq(_lost(one), axe.damage + axe.crowd_damage, "two around her: one more")
