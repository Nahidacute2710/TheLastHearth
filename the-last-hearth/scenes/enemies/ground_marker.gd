class_name GroundMarker
extends Node2D
## Telegraph drawn on the floor (L4): a pulsing circle (slam area) or small circles where something
## is about to appear (summon). Positions are local to this node.

const FILL_COLOR: Color = Color(1.0, 0.3, 0.15, 0.22)
const LINE_COLOR: Color = Color(1.0, 0.45, 0.2, 0.85)
const PULSE_SPEED: float = 10.0

var _circles: Array[Vector3] = []
var _time: float = 0.0


func _process(delta: float) -> void:
	if _circles.is_empty():
		return
	_time += delta
	queue_redraw()


## Shows circles: x, y = centre (local), z = radius.
func show_circles(circles: Array[Vector3]) -> void:
	_circles = circles
	_time = 0.0
	visible = true
	queue_redraw()


func clear() -> void:
	_circles = []
	visible = false
	queue_redraw()


func get_circles() -> Array[Vector3]:
	return _circles


func _draw() -> void:
	var pulse: float = 0.6 + 0.4 * sin(_time * PULSE_SPEED)
	for circle: Vector3 in _circles:
		var centre: Vector2 = Vector2(circle.x, circle.y)
		draw_circle(centre, circle.z, Color(FILL_COLOR, FILL_COLOR.a * pulse))
		draw_arc(centre, circle.z, 0.0, TAU, 40, LINE_COLOR, 1.0)
