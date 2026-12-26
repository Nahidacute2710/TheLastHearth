class_name ShareRing
extends Node2D
## D5 (H2-08, phase 3): the ring of light on the floor round the hungry fire: stand inside it and the
## fire can be shared. Dashes walk round it while Maren is outside; it closes and glows when she is in.

const COLOR: Color = Color(1.0, 0.78, 0.38)
const DASHES: int = 20
const FLAT: float = 0.62

var _of: TheBreath = null
var _reach: float = 46.0
var _time: float = 0.0


static func around(breath: TheBreath, reach: float) -> ShareRing:
	var ring: ShareRing = ShareRing.new()
	ring.name = "ShareRing"
	ring._of = breath
	ring._reach = reach
	ring.show_behind_parent = true
	Vfx.make_unshaded(ring)
	return ring


func is_inside() -> bool:
	return _of.target != null and is_instance_valid(_of.target) and _of.target.global_position.distance_to(_of.global_position) <= _reach


func _process(delta: float) -> void:
	_time += delta
	visible = _of.shared < _of.get_piece_count()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
	if is_inside():
		draw_circle(Vector2.ZERO, _reach, Color(COLOR, 0.12))
		draw_arc(Vector2.ZERO, _reach, 0.0, TAU, 48, COLOR, 2.0)
		return
	for i: int in DASHES:
		var from: float = TAU * i / DASHES + _time * 0.35
		draw_arc(Vector2.ZERO, _reach + 2.0 * sin(_time * 3.0), from, from + TAU / DASHES * 0.55, 4, Color(COLOR, 0.8), 2.0)
	draw_set_transform(Vector2.ZERO)
	# Arrows pointing in, from her side.
	if _of.target != null and is_instance_valid(_of.target):
		var out: Vector2 = _of.global_position.direction_to(_of.target.global_position)
		for k: int in 3:
			var tip: Vector2 = out * Vector2(1.0, FLAT) * (_reach + 10.0 + 9.0 * k)
			var side: Vector2 = out.orthogonal() * 4.0
			var shine: float = 0.35 + 0.6 * maxf(sin(_time * 5.0 + k * 1.1), 0.0)
			draw_polyline(PackedVector2Array([tip + out * 4.0 + side, tip, tip + out * 4.0 - side]), Color(COLOR, shine), 2.0)
