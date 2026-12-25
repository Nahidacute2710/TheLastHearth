class_name InkSplash
extends Node2D
## D3: ink that has landed (spots, or one long stroke) and dries away. Only a picture.

const LIFE: float = 2.2
const INK: Color = Color(0.09, 0.12, 0.26)
const WET: Color = Color(0.32, 0.5, 0.95)

var _to: Vector2 = Vector2.ZERO
var _age: float = 0.0


static func spill(parent: Node, at: Vector2) -> void:
	_add(parent, at, Vector2.ZERO)


static func line(parent: Node, from: Vector2, to: Vector2) -> void:
	_add(parent, from, to - from)


static func _add(parent: Node, at: Vector2, to: Vector2) -> void:
	var splash: InkSplash = InkSplash.new()
	splash._to = to
	splash.z_index = -1
	parent.add_child(splash)
	splash.global_position = at


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var dry: float = clampf((LIFE - _age) / 0.8, 0.0, 1.0)
	if _to != Vector2.ZERO:
		draw_line(Vector2.ZERO, _to, Color(INK, 0.8 * dry), 7.0)
		draw_line(Vector2.ZERO, _to, Color(WET, 0.7 * dry * clampf(1.0 - _age * 2.0, 0.0, 1.0)), 2.0)
		return
	draw_circle(Vector2.ZERO, 4.5, Color(INK, 0.85 * dry))
	draw_circle(Vector2(5, 2), 2.0, Color(INK, 0.8 * dry))
	draw_circle(Vector2(-1, -1), 1.5, Color(WET, 0.7 * dry))
