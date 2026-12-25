class_name FreeSpot
extends RefCounted
## D3: where a creature that steps out of sight may come back: as near to the wished place as the
## walls allow, seen from `eye`, and inside the room it belongs to.

const MARGIN: float = 14.0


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
