class_name PackRing
extends Node2D
## C5.2: the ring of wolves the Ash-Eyed Alpha calls around Maren. An orange line joins the wolves
## while the ring holds; one of them dying (or gone) within `time` breaks it (`ended(true)`), else
## it holds (`ended(false)`). The wolves stay and hunt either way. Drawn above the Ash Fog.

signal ended(broken: bool)

const LINE_COLOR: Color = Color(1.0, 0.55, 0.2, 0.85)

var time: float = 4.0

var _left: float = 4.0
var _wolves: Array = []
var _started: bool = false
var _done: bool = false


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	_left = time


func add_wolf(wolf: Node2D) -> void:
	_wolves.append(wolf)
	_started = true


func time_left() -> float:
	return _left


## Wolves of the ring still standing (freed ones dropped first, BUG-002).
func get_wolves() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for wolf: Variant in _wolves:
		if is_instance_valid(wolf) and not (wolf as Node).is_queued_for_deletion() and not (wolf as Enemy).is_dead():
			alive.append(wolf as Node2D)
	return alive


func is_broken_now() -> bool:
	return _started and get_wolves().size() < _wolves.size()


## Gone without a result (the alpha died).
func dissolve() -> void:
	_done = true
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_left -= delta
	if is_broken_now():
		_finish(true)
	elif _left <= 0.0:
		_finish(false)
	queue_redraw()


func _finish(broken: bool) -> void:
	_done = true
	ended.emit(broken)
	queue_free()


func _draw() -> void:
	var points: Array[Node2D] = get_wolves()
	if points.size() < 2:
		return
	for i: int in points.size():
		var a: Vector2 = to_local(points[i].global_position + Vector2(0, -6))
		var b: Vector2 = to_local(points[(i + 1) % points.size()].global_position + Vector2(0, -6))
		var length: float = a.distance_to(b)
		var d: float = 0.0
		while d < length:
			draw_line(a.lerp(b, d / length), a.lerp(b, minf(d + 5.0, length) / length), LINE_COLOR, 1.5)
			d += 9.0
