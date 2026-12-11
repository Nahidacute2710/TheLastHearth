class_name DamageNumber
extends Node2D
## Debug test room only (C1.6): a number that floats up from a hit and fades. Never shown in the
## real game (the art direction keeps damage numbers off).

const RISE_SPEED: float = 22.0
const LIFE: float = 0.7
const COLOR: Color = Color(1.0, 0.95, 0.75)
const BIG_COLOR: Color = Color(1.0, 0.55, 0.2)
## Damage at or above this is drawn in the "big hit" colour.
const BIG_HIT: int = 4

var amount: int = 0

var _left: float = LIFE


func _ready() -> void:
	z_index = 20


func _process(delta: float) -> void:
	_left -= delta
	position.y -= RISE_SPEED * delta
	queue_redraw()
	if _left <= 0.0:
		queue_free()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var color: Color = BIG_COLOR if amount >= BIG_HIT else COLOR
	color.a = clampf(_left / LIFE * 1.5, 0.0, 1.0)
	var text: String = str(amount)
	draw_string_outline(font, Vector2(-4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 3, Color(0.08, 0.07, 0.1, color.a))
	draw_string(font, Vector2(-4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, color)
