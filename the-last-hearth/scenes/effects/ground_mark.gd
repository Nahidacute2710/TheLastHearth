class_name GroundMark
extends Node2D
## VFX batch V2/V5: a mark left on the floor after a heavy blow (cracks, a scorch, rubble) that
## fades away. Drawn under bodies and under warning zones (Vfx.Z_GROUND); visual only.

enum Kind { CRACK, SCORCH, RUBBLE, BURNING_CRACK }

const FADE_PART: float = 0.4

var kind: Kind = Kind.CRACK
var radius: float = 10.0
var life: float = 2.5

var _age: float = 0.0
var _lines: Array[PackedVector2Array] = []
var _dots: PackedVector3Array = PackedVector3Array()


## Adds a mark at `at` (global) under `parent`; null when the mark budget is full or new art is off.
static func spawn(parent: Node, at: Vector2, mark_kind: Kind, mark_radius: float, seconds: float) -> GroundMark:
	if not Vfx.enabled() or parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	if not Vfx.room_for(Vfx.GROUP_MARKS, Vfx.MAX_MARKS):
		return null
	var mark: GroundMark = GroundMark.new()
	mark.kind = mark_kind
	mark.radius = mark_radius
	mark.life = seconds
	mark.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(mark)
	return mark


func _ready() -> void:
	add_to_group(Vfx.GROUP_MARKS)
	z_as_relative = false
	z_index = Vfx.Z_GROUND
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(position)
	match kind:
		Kind.CRACK, Kind.BURNING_CRACK:
			var count: int = clampi(int(radius / 3.0), 3, 8)
			for i: int in count:
				var angle: float = TAU * i / count + rng.randf_range(-0.3, 0.3)
				var line: PackedVector2Array = [Vector2.ZERO]
				var point: Vector2 = Vector2.ZERO
				var length: float = radius * rng.randf_range(0.6, 1.0)
				for step: int in 3:
					angle += rng.randf_range(-0.5, 0.5)
					point += Vector2.from_angle(angle) * length / 3.0
					line.append(point.round())
				_lines.append(line)
		Kind.RUBBLE, Kind.SCORCH:
			var count: int = clampi(int(radius), 4, 18)
			for i: int in count:
				var spot: Vector2 = Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf())
				_dots.append(Vector3(roundf(spot.x), roundf(spot.y), rng.randf_range(1.0, 2.0)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func get_alpha() -> float:
	var fade_from: float = life * (1.0 - FADE_PART)
	return 1.0 if _age < fade_from else clampf(1.0 - (_age - fade_from) / (life * FADE_PART), 0.0, 1.0)


func _draw() -> void:
	var alpha: float = get_alpha()
	match kind:
		Kind.CRACK:
			for line: PackedVector2Array in _lines:
				draw_polyline(line, Color(Vfx.ASH_BLACK, 0.85 * alpha), 1.0)
			draw_circle(Vector2.ZERO, radius * 0.35, Color(Vfx.ASH_BLACK, 0.35 * alpha))
		Kind.BURNING_CRACK:
			for line: PackedVector2Array in _lines:
				draw_polyline(line, Color(Vfx.EMBER_RED, 0.8 * alpha), 3.0)
				draw_polyline(line, Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.6), alpha), 1.0)
		Kind.SCORCH:
			draw_circle(Vector2.ZERO, radius, Color(Vfx.ASH_BLACK, 0.4 * alpha))
			for dot: Vector3 in _dots:
				# A few embers still glowing in the scorch for the first part of its life.
				var hot: float = clampf(1.0 - _age / (life * 0.5), 0.0, 1.0)
				var color: Color = Vfx.ASH_BLACK.lerp(Vfx.glow(Vfx.FIRE_ORANGE, 1.6), hot * 0.8)
				draw_rect(Rect2(Vector2(dot.x, dot.y), Vector2.ONE), Color(color, alpha))
		Kind.RUBBLE:
			for dot: Vector3 in _dots:
				draw_rect(Rect2(Vector2(dot.x, dot.y), Vector2.ONE * dot.z), Color(Vfx.SLATE, alpha))
				draw_rect(Rect2(Vector2(dot.x, dot.y), Vector2.ONE), Color(Vfx.STONE_LIGHT, alpha))
