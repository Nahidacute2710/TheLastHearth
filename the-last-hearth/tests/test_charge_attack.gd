extends "res://tests/test_case.gd"
## L3: hold the attack to charge, release for a charged swing; a quick tap is a normal swing.
## Charging slows walking and shows a bar + sounds; dodging or getting hit cancels it.

const HurtboxScript: Script = preload("res://scripts/components/hurtbox_component.gd")
const HealthComponentScript: Script = preload("res://scripts/components/health_component.gd")
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const SPOT: Vector2 = Vector2(384, 200)


func _game_state() -> Node:
	return tree.root.get_node("GameState")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _ready_player() -> CharacterBody2D:
	await start_main()
	_game_state().call("equip_weapon", load(PICKAXE))
	var body: CharacterBody2D = player()
	body.global_position = SPOT
	body.reset_physics_interpolation()
	await wait_physics(2)
	return body


func test_tap_is_a_normal_swing() -> void:
	var body: CharacterBody2D = await _ready_player()
	var target: Node = _dummy(body.global_position + Vector2(20, -8))
	await wait_physics(2)
	_played().clear()
	check(body.call("begin_charge"), "press starts charging")
	await wait(0.1)
	check(body.call("release_attack", Vector2.RIGHT), "a quick release swings")
	await wait(0.15)
	check_eq(target.get("current_health"), 8, "a tap deals the normal 2 damage")
	check(not body.get_node("%WeaponPivot").get("last_swing_charged"), "not a charged swing")
	check(_played().has(&"swing"), "normal swing sound")
	check(not _played().has(&"charge_ready"), "no charge-ready sound")


func test_hold_and_release_is_a_charged_swing() -> void:
	var body: CharacterBody2D = await _ready_player()
	var near: Node = _dummy(body.global_position + Vector2(20, -8))
	# Out of reach of a normal swing (14 + 11 + 6 = 31 px), in reach of a charged one.
	var far: Node = _dummy(body.global_position + Vector2(35, -8))
	await wait_physics(2)
	_played().clear()
	check(body.call("begin_charge"), "press starts charging")
	await wait(0.3)
	var bar: Node2D = body.get_node("%ChargeIndicator") as Node2D
	check(bar.visible, "charge bar shows while holding")
	check(not bar.call("is_full"), "not full after 0.3 s")
	check(_played().has(&"charge_up"), "charge sound starts")
	await wait(0.4)
	check(bar.call("is_full"), "bar is full after the charge time")
	check(_played().has(&"charge_ready"), "ready sound when full")
	check(body.call("release_attack", Vector2.RIGHT), "release swings")
	await wait(0.15)
	check(body.get_node("%WeaponPivot").get("last_swing_charged"), "charged swing")
	check(_played().has(&"swing_heavy"), "heavy swing sound")
	check_eq(near.get("current_health"), 6, "charged swing deals 4")
	check_eq(far.get("current_health"), 6, "charged swing reaches further")
	check(not bar.visible, "bar hides after the swing")


func test_attack_button_press_and_release_swings() -> void:
	var body: CharacterBody2D = await _ready_player()
	_played().clear()
	await tap(&"attack")
	check(body.get_node("%WeaponPivot").call("is_swinging"), "the attack button swings on release")
	check(not body.call("is_charging"), "no charge left over")
	check(_played().has(&"charge_up") and _played().has(&"swing"), "charge sound then swing sound")


func test_normal_swing_does_not_reach_far_target() -> void:
	var body: CharacterBody2D = await _ready_player()
	var far: Node = _dummy(body.global_position + Vector2(35, -8))
	await wait_physics(2)
	check(body.call("attack_towards", Vector2.RIGHT), "normal swing")
	await wait(0.15)
	check_eq(far.get("current_health"), 10, "a normal swing misses the far target")


func test_charging_slows_walking() -> void:
	var body: CharacterBody2D = await _ready_player()
	Input.action_press(&"movement_right")
	await wait(0.3)
	var walking: float = body.velocity.length()
	check(body.call("begin_charge"), "charging starts")
	await wait(0.3)
	var charging: float = body.velocity.length()
	Input.action_release(&"movement_right")
	check(walking > 70.0, "walks at full speed (%.0f)" % walking)
	check(charging < walking * 0.6, "walks slower while charging (%.0f)" % charging)
	body.call("release_attack", Vector2.RIGHT)


func test_dodge_and_hurt_cancel_the_charge() -> void:
	var body: CharacterBody2D = await _ready_player()
	check(body.call("begin_charge"), "charging starts")
	check(body.call("dodge", Vector2.UP), "dodge")
	check(not body.call("is_charging"), "dodging cancels the charge")
	await wait(0.8)
	check(body.call("begin_charge"), "charging again")
	body.get_node("%Hurtbox").call("receive_hit", 1, Vector2(50, 0), null)
	check(not body.call("is_charging"), "getting hit cancels the charge")
	await wait(0.4)
	check(not body.call("release_attack", Vector2.RIGHT), "release after a cancel does nothing")


func _dummy(at: Vector2) -> Node:
	var health: Node = HealthComponentScript.new()
	health.set("max_health", 10)
	var hurtbox: Area2D = HurtboxScript.new() as Area2D
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.set("health", health)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	hurtbox.add_child(shape)
	hurtbox.add_child(health)
	level().add_child(hurtbox)
	hurtbox.global_position = at
	return health
