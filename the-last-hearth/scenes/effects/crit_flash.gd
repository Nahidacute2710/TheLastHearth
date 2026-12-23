extends Node2D
## B0: placeholder burst where a critical hit lands: a bright eight-point star that grows and fades.
## In group "crit_flash" while alive (tests).

const LIFETIME: float = 0.28
const RADIUS: float = 9.0
const COLOR: Color = Color(1.6, 1.45, 0.8)
const COLOR_REDUCED: Color = Color(1.0, 0.85, 0.45)

var _age: float = 0.0


func _ready() -> void:
	add_to_group(&"crit_flash")
	z_as_relative = false
	z_index = Vfx.Z_FX
	scale = Vector2.ONE * 0.5


func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / LIFETIME, 0.0, 1.0)
	scale = Vector2.ONE * lerpf(0.5, 1.6, t)
	modulate.a = 1.0 - t * t
	rotation = t * 0.6
	if _age >= LIFETIME:
		queue_free()


func _draw() -> void:
	var points: PackedVector2Array = []
	for i: int in 16:
		var angle: float = TAU * i / 16.0
		var r: float = RADIUS if i % 2 == 0 else RADIUS * 0.35
		if i % 4 == 2:
			r = RADIUS * 0.6
		points.append(Vector2.from_angle(angle) * r)
	if GameSettings.flashes_reduced:
		# P3 reduced flashes: an outline star, no over-bright core.
		points.append(points[0])
		draw_polyline(points, COLOR_REDUCED, 1.0)
		return
	draw_colored_polygon(points, COLOR)
	draw_circle(Vector2.ZERO, RADIUS * 0.3, Color(2.0, 2.0, 2.0))
