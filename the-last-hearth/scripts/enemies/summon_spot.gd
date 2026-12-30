class_name SummonSpot
extends RefCounted
## C3 playtest: enemies called by a boss or mini-boss appear 80–120 px from Maren on open floor
## (never inside a wall, with a clear line to her), rise out of the ground for RISE_TIME and know
## where she is at once (Enemy.hunts). Static helpers; no state.

const MIN_DISTANCE: float = 80.0
const MAX_DISTANCE: float = 120.0
const RISE_TIME: float = 0.5
const BODY_RADIUS: float = 7.0
const EDGE: float = 12.0
const TRIES: int = 24
const NEAR_RINGS: int = 9
const NEAR_STEP: float = 3.0


## A free spot MIN..MAX px from `around` (inside `bounds` when given); `fallback` when none is found.
static func find(world_node: Node2D, around: Vector2, rng: RandomNumberGenerator, bounds: Rect2 = Rect2(), fallback: Vector2 = Vector2.INF) -> Vector2:
	var space: PhysicsDirectSpaceState2D = world_node.get_world_2d().direct_space_state
	var inner: Rect2 = bounds.grow(-EDGE) if bounds.size != Vector2.ZERO else Rect2()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = BODY_RADIUS
	for i: int in TRIES:
		var spot: Vector2 = around + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(MIN_DISTANCE, MAX_DISTANCE)
		if inner.size != Vector2.ZERO and not inner.has_point(spot):
			continue
		if is_free(space, spot, circle) and _clear_line(space, around, spot):
			return spot
	return fallback if fallback != Vector2.INF else around


static func is_free(space: PhysicsDirectSpaceState2D, spot: Vector2, circle: CircleShape2D) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = Enemy.WORLD_MASK
	return space.intersect_shape(query, 1).is_empty()


## BUG-036: the open floor nearest to `wished` for a body of `radius` that stands `lift` above its feet.
static func nearest(world_node: Node2D, wished: Vector2, radius: float, lift: Vector2 = Vector2.ZERO) -> Vector2:
	var space: PhysicsDirectSpaceState2D = world_node.get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	for ring: int in NEAR_RINGS:
		for i: int in (1 if ring == 0 else 16):
			var spot: Vector2 = wished + Vector2.from_angle(TAU * i / 16.0) * NEAR_STEP * ring
			if is_free(space, spot + lift, circle) and (ring == 0 or _clear_line(space, wished, spot)):
				return spot
	return wished


## Adds `enemy` to the level at `at`, rising, hunting `target`.
static func place(owner: Node2D, enemy: Enemy, at: Vector2, target: Node2D) -> void:
	enemy.hunts = true
	var level: Level = _level_of(owner)
	if level != null:
		level.add_enemy(enemy, at)
	else:
		owner.get_parent().add_child(enemy)
		enemy.global_position = at
	if target != null and is_instance_valid(target):
		enemy.set_target(target)
	enemy.rise(RISE_TIME)


static func _level_of(node: Node) -> Level:
	var at: Node = node.get_parent()
	while at != null:
		if at is Level:
			return at as Level
		at = at.get_parent()
	return null


static func _clear_line(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from + Enemy.EYE_OFFSET, to + Enemy.EYE_OFFSET, Enemy.WORLD_MASK)).is_empty()
