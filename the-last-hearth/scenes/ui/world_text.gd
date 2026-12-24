class_name WorldText
extends Node2D
## C3 playtest: a short line of text in the world (a boss prompt over the furnace, Maren thinking
## aloud). Floats up a little, then fades. Uses the main theme font (Vietnamese glyphs).

const THEME: Theme = preload("res://resources/ui/main_theme.tres")
const OUTLINE: Color = Color(0.08, 0.07, 0.1)

var text: String = ""
var color: Color = Color(1.0, 0.95, 0.8)
var life: float = 2.0
var rise_speed: float = 6.0
var font_size: int = 10
## Blinks (on/off every BLINK seconds) instead of a steady fade-in.
var blink: bool = false

var _left: float = 0.0

const BLINK: float = 0.18


static func show_at(parent: Node, at: Vector2, line: String, tint: Color, seconds: float, blinking: bool = false) -> WorldText:
	var label: WorldText = WorldText.new()
	label.text = line
	label.color = tint
	label.life = seconds
	label.blink = blinking
	parent.add_child(label)
	label.global_position = at
	return label


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_index = 30
	_left = life


func _process(delta: float) -> void:
	_left -= delta
	position.y -= rise_speed * delta
	queue_redraw()
	if _left <= 0.0:
		queue_free()


func _draw() -> void:
	if blink and not GameSettings.flashes_reduced and int((life - _left) / BLINK) % 2 == 1:
		return
	var font: Font = THEME.default_font
	var alpha: float = clampf(_left / 0.4, 0.0, 1.0)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at: Vector2 = Vector2(-width * 0.5, 0.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 3, Color(OUTLINE, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(color, alpha))
