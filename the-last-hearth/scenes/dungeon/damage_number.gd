class_name DamageNumber
extends Node2D
## A number that floats up and fades. Damage numbers: debug test room only (C1.6; the art direction
## keeps damage numbers off). Heal numbers (Spreading Warmth, 2026-12-12) show in the real game.

const RISE_SPEED: float = 22.0
const LIFE: float = 0.7
const COLOR: Color = Color(1.0, 0.95, 0.75)
const BIG_COLOR: Color = Color(1.0, 0.55, 0.2)
## Damage at or above this is drawn in the "big hit" colour.
const BIG_HIT: int = 4

var amount: int = 0
## Drawn before the number (heals use "+").
var prefix: String = ""
## Alpha 0 = use the damage colours.
var color_override: Color = Color(0, 0, 0, 0)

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
	var color: Color = color_override if color_override.a > 0.0 else (BIG_COLOR if amount >= BIG_HIT else COLOR)
	color.a = clampf(_left / LIFE * 1.5, 0.0, 1.0)
	var text: String = prefix + str(amount)
	draw_string_outline(font, Vector2(-4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 3, Color(0.08, 0.07, 0.1, color.a))
	draw_string(font, Vector2(-4, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, color)
