class_name WarningPattern
extends RefCounted
## D6, setting "Attack warnings: Clearer": a pattern over the danger zones, so that nobody needs to
## tell red from violet or from the ground. A blow a guard holds has stripes, one it does not hold has
## a grid; both get a white edge on black, and whoever winds up carries a "!" over the head.

const STRIPE_GAP: float = 9.0
const WHITE: Color = Color(1.0, 1.0, 1.0, 0.8)
const BLACK: Color = Color(0.05, 0.04, 0.08, 0.75)


static func on() -> bool:
	return GameSettings.clear_warnings


static func circle(item: CanvasItem, centre: Vector2, radius: float, grid: bool = false) -> void:
	if not on() or radius < 3.0:
		return
	var points: PackedVector2Array = []
	for i: int in 32:
		points.append(centre + Vector2.from_angle(TAU * i / 32.0) * radius)
	polygon(item, points, grid)


static func rect(item: CanvasItem, area: Rect2, grid: bool = false) -> void:
	polygon(item, [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)], grid)


static func polygon(item: CanvasItem, points: PackedVector2Array, grid: bool = false) -> void:
	if not on() or points.size() < 3:
		return
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	var tall: float = box.size.y
	var x: float = box.position.x - tall
	while x < box.end.x:
		_stripe(item, points, Vector2(x, box.end.y), Vector2(x + tall, box.position.y))
		if grid:
			_stripe(item, points, Vector2(x, box.position.y), Vector2(x + tall, box.end.y))
		x += STRIPE_GAP
	var edge: PackedVector2Array = points.duplicate()
	edge.append(points[0])
	item.draw_polyline(edge, BLACK, 3.0)
	item.draw_polyline(edge, WHITE, 1.0)


static func _stripe(item: CanvasItem, points: PackedVector2Array, from: Vector2, to: Vector2) -> void:
	for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon([from, to], points):
		if part.size() >= 2:
			item.draw_line(part[0], part[part.size() - 1], Color(WHITE, 0.4), 1.0)


## The "!" over a head at `at` (its foot).
static func mark(item: CanvasItem, at: Vector2) -> void:
	if not on():
		return
	var foot: Vector2 = at.round()
	item.draw_rect(Rect2(foot + Vector2(-3, -13), Vector2(6, 13)), Color(BLACK, 1.0))
	item.draw_rect(Rect2(foot + Vector2(-1, -12), Vector2(2, 7)), Color.WHITE)
	item.draw_rect(Rect2(foot + Vector2(-1, -3), Vector2(2, 2)), Color.WHITE)
