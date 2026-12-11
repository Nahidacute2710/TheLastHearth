class_name WeaponSpecial
extends Node2D
## Base of a weapon's special move (C1, right mouse button). PlayerAttack creates one child per
## carried weapon (WeaponData.special_id) and forwards the special presses to it. A special has its
## own cooldown and never costs Warmth. Sub-classes override the hooks below.

## Physics layer of enemy hurtboxes (TECHNICAL_ARCHITECTURE §7).
const ENEMY_HURTBOX_MASK: int = 16
## Group of enemy projectiles a special can knock out of the air (`shoot_down()`).
const PROJECTILE_GROUP: StringName = &"enemy_projectile"

## Set by PlayerAttack when it creates the special.
var attack: PlayerAttack = null
var weapon: WeaponData = null
var cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_tick(delta)


## Special button pressed toward `direction`. Returns true when something started.
func press(_direction: Vector2) -> bool:
	return false


## Special button released (hold specials).
func release() -> void:
	pass


## True while the special is running (blocks normal attacks and another special).
func is_busy() -> bool:
	return false


## True while normal attacks are impossible (also when idle, e.g. the thrown knife is away).
func blocks_attack() -> bool:
	return is_busy()


## True while hits do not stagger Maren (she still takes damage).
func is_uninterruptible() -> bool:
	return false


## Movement speed multiplier while it runs (or while it changes how Maren moves).
func move_factor() -> float:
	return 1.0


## True when a dodge may cancel it now.
func can_dodge() -> bool:
	return not is_busy()


## Maren was hit. Returns true when the special was interrupted.
func interrupt() -> bool:
	return false


## Stops everything at once (dodge, weapon change, death). No cooldown penalty by default.
func cancel() -> void:
	pass


## 0..1 of the cooldown still to wait (HUD).
func get_cooldown_ratio() -> float:
	return clampf(cooldown_left / maxf(weapon.special_cooldown if weapon != null else 1.0, 0.01), 0.0, 1.0)


func _tick(_delta: float) -> void:
	pass


## A monitoring circle that overlaps enemy hurtboxes (specials deal their hits by hand, each tick).
func make_area(radius: float) -> Area2D:
	var area: Area2D = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = ENEMY_HURTBOX_MASK
	area.monitorable = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	area.add_child(shape)
	return area


## Creature hurtboxes (not ore veins or trunks) overlapping `area` now.
static func creatures_in(area: Area2D) -> Array[HurtboxComponent]:
	var found: Array[HurtboxComponent] = []
	if area == null or not area.monitoring:
		return found
	for other: Area2D in area.get_overlapping_areas():
		var hurtbox: HurtboxComponent = other as HurtboxComponent
		if hurtbox != null and not hurtbox.takes_mining_damage and not hurtbox.takes_chopping_damage:
			found.append(hurtbox)
	return found


## One hit on a creature from `from`. Returns true when it landed.
func hit_creature(hurtbox: HurtboxComponent, damage: int, from: Vector2, knockback: float, effects: HitEffects = null, crit: bool = false) -> bool:
	if not is_instance_valid(hurtbox):
		return false
	var push: Vector2 = from.direction_to(hurtbox.global_position) * knockback
	var source: Node2D = attack.owner as Node2D if attack != null else null
	if not hurtbox.receive_hit(damage, push, source, effects):
		return false
	if attack != null:
		attack.report_special_hit(hurtbox, crit)
	return true


## Knocks enemy projectiles within `radius` of `center` out of the air. Returns how many.
func shoot_down_projectiles(center: Vector2, radius: float) -> int:
	var count: int = 0
	if not is_inside_tree():
		return 0
	for node: Node in get_tree().get_nodes_in_group(PROJECTILE_GROUP):
		var projectile: Node2D = node as Node2D
		if projectile != null and projectile.global_position.distance_to(center) <= radius and projectile.has_method(&"shoot_down"):
			projectile.call(&"shoot_down")
			count += 1
	return count
