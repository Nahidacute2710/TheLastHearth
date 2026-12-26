class_name FreeSpot
extends RefCounted
## D3: where a creature that steps out of sight may come back: as near to the wished place as the
## walls allow, seen from `eye`, and inside the room it belongs to.

const MARGIN: float = 14.0
## D5: how deep a boss may lean on a wall before it counts as standing in it, and how fast it slides out.
const LEAN: float = 2.5
const SLIDE: float = 5.0
const RINGS: int = 16
const RING_STEP: float = 8.0


static func near(who: Enemy, eye: Vector2, wished: Vector2) -> Vector2:
	var spot: Vector2 = wished
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(eye, wished + eye.direction_to(wished) * MARGIN, Enemy.WORLD_MASK)
	var hit: Dictionary = who.get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var reach: float = maxf(eye.distance_to(hit["position"]) - MARGIN, 0.0)
		spot = eye + eye.direction_to(wished) * reach
	if who.court.has_area():
		var inner: Rect2 = who.court.grow(-Enemy.COURT_EDGE)
		spot = spot.clamp(inner.position, inner.end)
	return spot


## D5: a boss that landed, blinked or was pushed into something solid slides out to the nearest open
## floor, a few pixels a frame. Returns false when it stands free. `body` off = in the air or away.
static func slide_out(who: Enemy, body: CollisionShape2D, radius: float) -> bool:
	if body.disabled or not who.is_inside_tree():
		return false
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = maxf(radius - LEAN, 2.0)
	var space: PhysicsDirectSpaceState2D = who.get_world_2d().direct_space_state
	var from: Vector2 = body.global_position
	if _is_open(space, who, circle, from):
		return false
	circle.radius = radius
	var inner: Rect2 = who.court.grow(-Enemy.COURT_EDGE) if who.court.has_area() else Rect2()
	for ring: int in range(1, RINGS + 1):
		var best: Vector2 = Vector2.INF
		for i: int in 16:
			var spot: Vector2 = from + Vector2.from_angle(TAU * i / 16.0) * RING_STEP * ring
			if inner.has_area() and not inner.has_point(spot):
				continue
			if _is_open(space, who, circle, spot) and (best == Vector2.INF or spot.distance_squared_to(who.home_position) < best.distance_squared_to(who.home_position)):
				best = spot
		if best != Vector2.INF:
			who.global_position += from.direction_to(best) * minf(SLIDE, from.distance_to(best))
			return true
	who.global_position = who.global_position.move_toward(who.home_position, SLIDE)
	return true


static func _is_open(space: PhysicsDirectSpaceState2D, who: Enemy, circle: CircleShape2D, spot: Vector2) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = Enemy.WORLD_MASK
	query.exclude = [who.get_rid()]
	return space.intersect_shape(query, 1).is_empty()
