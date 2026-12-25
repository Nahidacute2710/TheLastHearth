class_name OilFlask
extends LobbedRock
## D2: a flask of lamp oil thrown over cover. Breaks into an OilPuddle; the glass itself hurts nobody.

static func throw_at(who: Enemy, from: Vector2, to: Vector2, wide: float, seconds: float) -> OilFlask:
	var flask: OilFlask = OilFlask.new()
	flask.thrower = who
	flask.radius = wide
	flask.flight = seconds
	who.get_parent().add_child(flask)
	flask.launch(from, to)
	EventBus.sfx_requested.emit(&"rock_throw")
	return flask


func _land() -> void:
	set_physics_process(false)
	EventBus.sfx_requested.emit(&"ore_break")
	OilPuddle.spill(get_parent(), global_position, radius)
	queue_free()


func reflect(_by: Node2D, _facing: Vector2, _dealt: int) -> void:
	pass


func _draw() -> void:
	var t: float = clampf(_age / flight, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(OilPuddle.SHEEN, 0.9), 1.0)
	draw_circle(Vector2.ZERO, lerpf(3.0, 6.0, t), Color(0, 0, 0, 0.5))
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_set_transform(at, _age * 11.0)
	draw_rect(Rect2(-3, -3, 6, 8), Color(0.1, 0.09, 0.12))
	draw_rect(Rect2(-2, -2, 4, 6), Color(0.36, 0.38, 0.46))
	draw_rect(Rect2(-2, 1, 4, 3), Color(0.55, 0.36, 0.14))
	draw_rect(Rect2(-1, -6, 2, 3), Color(0.72, 0.52, 0.32))
