class_name HeldHands
extends Node2D
## D3: the ending of Dorrin and Maeve: a thread of light between their two hands, and what is left of
## them goes up together. Picture only.

const LIFE: float = 2.6

var _a: Vector2 = Vector2.ZERO
var _b: Vector2 = Vector2.ZERO
var _age: float = 0.0


static func between(one: Node2D, other: Node2D) -> void:
	var hands: HeldHands = HeldHands.new()
	one.get_parent().add_child(hands)
	hands._a = one.global_position + Vector2(0, -14)
	hands._b = other.global_position + Vector2(0, -14)


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_FX
	for i: int in 6:
		MemoryMote.spawn(get_parent(), _a.lerp(_b, i / 5.0), 0.2 + i * 0.15)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var there: float = clampf(_age / 0.5, 0.0, 1.0) * clampf((LIFE - _age) / 0.9, 0.0, 1.0)
	var rise: Vector2 = Vector2(0, -20.0 * ease(_age / LIFE, 0.6))
	var middle: Vector2 = (_a + _b) * 0.5 + rise + Vector2(0, 5.0)
	var warm: Color = Vfx.glow(Vfx.FIRE_CORE, 1.8)
	draw_polyline(PackedVector2Array([_a + rise, middle, _b + rise]), Color(warm, there), 2.0)
	draw_circle(middle, 3.0 + sin(_age * 5.0), Color(warm, there))
	draw_circle(middle, 9.0, Color(Vfx.FIRE_YELLOW, 0.25 * there))
