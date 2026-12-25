class_name CombatArea
extends RefCounted
## Helpers shared by weapon specials and skills (C1): overlap circles that deal hits by hand, and
## knocking enemy projectiles out of the air.

## Physics layer of enemy hurtboxes (TECHNICAL_ARCHITECTURE §7).
const ENEMY_HURTBOX_MASK: int = 16
## Group of enemy projectiles that can be knocked out of the air (`shoot_down()`).
const PROJECTILE_GROUP: StringName = &"enemy_projectile"


## A monitoring circle that overlaps enemy hurtboxes.
static func make_area(radius: float) -> Area2D:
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


## One hit on a creature, pushed away from `from`. Returns true when it landed.
static func hit(hurtbox: HurtboxComponent, damage: int, from: Vector2, knockback: float, source: Node2D, effects: HitEffects = null) -> bool:
	if not is_instance_valid(hurtbox):
		return false
	var push: Vector2 = from.direction_to(hurtbox.global_position) * knockback
	return hurtbox.receive_hit(damage, push, source, effects)


## Hits every creature within `radius` of `center` once (an explosion). `spare(hurtbox)` true = not that one.
## Returns how many were hit.
static func blast(world: Node2D, center: Vector2, radius: float, damage: int, knockback: float, source: Node2D, effects: HitEffects = null, spare: Callable = Callable()) -> int:
	if world == null or not world.is_inside_tree():
		return 0
	var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	params.shape = circle
	params.transform = Transform2D(0.0, center)
	params.collide_with_areas = true
	params.collide_with_bodies = false
	params.collision_mask = ENEMY_HURTBOX_MASK
	var count: int = 0
	for found: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(params, 32):
		var hurtbox: HurtboxComponent = found["collider"] as HurtboxComponent
		if hurtbox == null or hurtbox.takes_mining_damage or hurtbox.takes_chopping_damage or spare.is_valid() and bool(spare.call(hurtbox)):
			continue
		if hit(hurtbox, damage, center, knockback, source, effects):
			count += 1
	return count


## Knocks enemy projectiles within `radius` of `center` out of the air. Returns how many.
static func shoot_down_projectiles(tree: SceneTree, center: Vector2, radius: float) -> int:
	var count: int = 0
	if tree == null:
		return 0
	for node: Node in tree.get_nodes_in_group(PROJECTILE_GROUP):
		var projectile: Node2D = node as Node2D
		if projectile != null and projectile.global_position.distance_to(center) <= radius and projectile.has_method(&"shoot_down"):
			projectile.call(&"shoot_down")
			count += 1
	return count
