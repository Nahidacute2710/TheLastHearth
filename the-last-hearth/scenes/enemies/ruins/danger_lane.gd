class_name DangerLane
extends Node2D
## C6: straight red warning strip on the floor (spear thrusts, shield charge, torch lanes). Starts at
## this node, runs `length` px along `direction`, `width` px wide. `progress` 0..1 fills it from the
## start so the hit lands when it is full. Positions are local; the owner decides what it hurts.

const FILL: Color = Color(1.0, 0.3, 0.15, 0.22)
const CORE: Color = Color(1.0, 0.3, 0.15, 0.32)
const EDGE: Color = Color(1.0, 0.45, 0.2, 0.85)
const PULSE_SPEED: float = 10.0

var direction: Vector2 = Vector2.RIGHT
var length: float = 0.0
var width: float = 10.0
var progress: float = 0.0

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	visible = length > 0.0


func show_lane(along: Vector2, lane_length: float, lane_width: float) -> void:
	direction = along.normalized() if along != Vector2.ZERO else Vector2.RIGHT
	length = lane_length
	width = lane_width
	progress = 0.0
	visible = true
	queue_redraw()


func clear() -> void:
	length = 0.0
	visible = false


func is_shown() -> bool:
	return visible and length > 0.0


## True when `point` (global) stands on the strip (`margin` px wider on every side).
func covers(point: Vector2, margin: float = 0.0) -> bool:
	return point_in_lane(point - global_position, direction, length, width, margin)


static func point_in_lane(offset: Vector2, along: Vector2, lane_length: float, lane_width: float, margin: float = 0.0) -> bool:
	var forward: float = offset.dot(along)
	return forward >= -margin and forward <= lane_length + margin \
			and absf(offset.dot(along.orthogonal())) <= lane_width * 0.5 + margin


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if length <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, direction.angle())
	var pulse: float = 0.6 + 0.4 * sin(_time * PULSE_SPEED)
	var strip: Rect2 = Rect2(0.0, -width * 0.5, length, width)
	draw_rect(strip, Color(FILL, FILL.a * pulse))
	draw_rect(Rect2(strip.position, Vector2(length * clampf(progress, 0.0, 1.0), width)), CORE)
	draw_rect(strip, EDGE, false, 1.0)
