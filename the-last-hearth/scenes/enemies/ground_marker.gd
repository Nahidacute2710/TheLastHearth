class_name GroundMarker
extends Node2D
## Telegraph drawn on the floor (L4): a pulsing circle (slam area) or small circles where something
## is about to appear (summon). R4: also a pulsing sector (the Ash Antler's antler sweep).
## Positions are local to this node.

const FILL_COLOR: Color = Color(1.0, 0.3, 0.15, 0.22)
const LINE_COLOR: Color = Color(1.0, 0.45, 0.2, 0.85)
const PULSE_SPEED: float = 10.0
## VFX batch V5: the spreading core of a big attack's zone (more opaque than the fill).
const SPREAD_COLOR: Color = Color(1.0, 0.3, 0.15, 0.3)
const SECTOR_SEGMENTS: int = 16

var _circles: Array[Vector3] = []
## Sector: centre x, centre y, radius, from angle, to angle (radians). Empty = none.
var _sector: PackedFloat32Array = PackedFloat32Array()
var _time: float = 0.0
## VFX batch V5: 0..1 share of the wind-up gone (set every frame by the attacker), -1 = not shown.
## A filled core spreads from the centre and reaches the edge exactly when the hit lands.
var progress: float = -1.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	# VFX batch: warning zones stay on top of every effect (only the real-attack glint is higher).
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func _process(delta: float) -> void:
	if _circles.is_empty() and _sector.is_empty():
		return
	_time += delta
	queue_redraw()


## Shows circles: x, y = centre (local), z = radius.
func show_circles(circles: Array[Vector3]) -> void:
	_circles = circles
	_time = 0.0
	progress = -1.0
	visible = true
	queue_redraw()


## Shows a sector (pie slice) from `from_angle` to `to_angle` (radians, local).
func show_sector(centre: Vector2, radius: float, from_angle: float, to_angle: float) -> void:
	_sector = PackedFloat32Array([centre.x, centre.y, radius, from_angle, to_angle])
	_time = 0.0
	progress = -1.0
	visible = true
	queue_redraw()


## The shown sector as [x, y, radius, from, to], empty when none.
func get_sector() -> PackedFloat32Array:
	return _sector


func clear() -> void:
	_circles = []
	_sector = PackedFloat32Array()
	visible = false
	queue_redraw()


func get_circles() -> Array[Vector3]:
	return _circles


func _draw() -> void:
	var pulse: float = 0.6 + 0.4 * sin(_time * PULSE_SPEED)
	var spreading: bool = progress >= 0.0 and Vfx.enabled()
	for circle: Vector3 in _circles:
		var centre: Vector2 = Vector2(circle.x, circle.y)
		draw_circle(centre, circle.z, Color(FILL_COLOR, FILL_COLOR.a * pulse))
		if spreading:
			draw_circle(centre, maxf(circle.z * progress, 1.0), SPREAD_COLOR)
		draw_arc(centre, circle.z, 0.0, TAU, 40, LINE_COLOR, 1.0)
		WarningPattern.circle(self, centre, circle.z)
	if _sector.size() == 5:
		var centre: Vector2 = Vector2(_sector[0], _sector[1])
		var points: PackedVector2Array = [centre]
		for i: int in SECTOR_SEGMENTS + 1:
			points.append(centre + Vector2.from_angle(lerpf(_sector[3], _sector[4], float(i) / SECTOR_SEGMENTS)) * _sector[2])
		draw_colored_polygon(points, Color(FILL_COLOR, FILL_COLOR.a * pulse))
		if spreading and progress > 0.02:
			var core: PackedVector2Array = [centre]
			for i: int in SECTOR_SEGMENTS + 1:
				core.append(centre + Vector2.from_angle(lerpf(_sector[3], _sector[4], float(i) / SECTOR_SEGMENTS)) * _sector[2] * progress)
			draw_colored_polygon(core, SPREAD_COLOR)
		WarningPattern.polygon(self, points)
		points.append(centre)
		draw_polyline(points, LINE_COLOR, 1.0)
