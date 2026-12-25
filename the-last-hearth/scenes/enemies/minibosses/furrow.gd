class_name Furrow
extends Node2D
## D2: the ground something burrows under: a ridge of broken floor that runs along behind it, then
## sinks back. Lives on the floor; `follow()` every physics frame while it moves.

const STEP: float = 6.0
const LIFE: float = 1.6
const DARK: Color = Color(0.09, 0.08, 0.1)
const EARTH: Color = Color(0.32, 0.27, 0.27)
const EDGE: Color = Color(0.5, 0.42, 0.38)
const HEAT: Color = Color(1.0, 0.45, 0.15)

var _points: PackedVector2Array = PackedVector2Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _done: bool = false


func _ready() -> void:
	z_as_relative = false
	z_index = Vfx.Z_GROUND


func follow(at: Vector2) -> void:
	var here: Vector2 = to_local(at)
	if _points.is_empty() or _points[_points.size() - 1].distance_to(here) >= STEP:
		_points.append(here)
		_ages.append(0.0)


func stop() -> void:
	_done = true


func size() -> int:
	return _points.size()


func _physics_process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > LIFE:
		_ages.remove_at(0)
		_points.remove_at(0)
	if _done and _points.is_empty():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in _points.size():
		var fade: float = clampf((LIFE - _ages[i]) / 0.7, 0.0, 1.0)
		var rise: float = clampf(1.0 - _ages[i] / LIFE, 0.0, 1.0) * 6.0 + 2.0
		var at: Vector2 = _points[i]
		var side: float = 5.0 if i % 2 == 0 else -5.0
		draw_circle(at, 9.0, Color(DARK, 0.55 * fade))
		draw_rect(Rect2(at + Vector2(side - 5.0, -rise), Vector2(9, rise + 2.0)), Color(EARTH, fade))
		draw_rect(Rect2(at + Vector2(side - 5.0, -rise), Vector2(9, 1)), Color(EDGE, fade))
		draw_rect(Rect2(at + Vector2(-side - 3.0, -rise * 0.5), Vector2(6, rise * 0.5 + 2.0)), Color(EARTH.darkened(0.25), fade))
		if _ages[i] < 0.35:
			draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 2)), Color(HEAT, 0.8))
