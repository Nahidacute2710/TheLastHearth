class_name FireShareRow
extends Control
## D5 (H2-08, phase 3): instead of the boss's health, a row of small stone hearths. Each piece of fire
## Maren gives away lights one, left to right; the line below says where to stand and what to press.
## Another colour and another shape than any health bar: nothing here can be mistaken for healing.

const STEP: float = 24.0
const STONE: Color = Color(0.36, 0.35, 0.42)
const STONE_LIT: Color = Color(0.62, 0.5, 0.42)
const COLD: Color = Color(0.1, 0.09, 0.13)
const OUTLINE: Color = Color(0.05, 0.04, 0.07)
const TEXT: Color = Color(1.0, 0.86, 0.55)

var done: int = 0
var total: int = 0

var _time: float = 0.0
var _caught: float = 1.0


func _ready() -> void:
	custom_minimum_size = Vector2(240, 38)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.input_device_changed.connect(func(_pad: bool) -> void: queue_redraw())


func set_state(lit: int, of: int) -> void:
	if lit != done:
		_caught = 0.0
	done = lit
	total = of
	queue_redraw()


func get_hint() -> String:
	return tr(&"BOSS_SHARE_DONE") if done >= total and total > 0 else tr(&"BOSS_SHARE_HINT") % InputGlyphs.label(&"interact")


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		_caught = minf(_caught + delta * 2.0, 1.0)
		queue_redraw()


func _draw() -> void:
	var left: float = size.x * 0.5 - STEP * (total - 1) * 0.5
	for i: int in total:
		_draw_hearth(Vector2(left + STEP * i, 15.0), i < done, _caught if i == done - 1 else 1.0, i == done)
	if done > 0 and done < total:
		return  # she knows how by now: nothing over the chair by the fire
	var font: Font = get_theme_default_font()
	var words: String = get_hint()
	var font_size: int = get_theme_default_font_size()
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_style_box(HudPlate.style(), Rect2(size.x * 0.5 - wide * 0.5 - 5.0, 22.0, wide + 10.0, font_size + 5.0))
	draw_string(font, Vector2(size.x * 0.5 - wide * 0.5, 22.0 + font_size + 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT)


func _draw_hearth(at: Vector2, lit: bool, grown: float, next: bool) -> void:
	draw_rect(Rect2(at + Vector2(-8, -1), Vector2(16, 7)), OUTLINE)
	draw_rect(Rect2(at + Vector2(-7, 0), Vector2(14, 5)), STONE_LIT if lit else STONE)
	draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 2)), COLD)
	if lit:
		var tall: float = (9.0 + 1.5 * sin(_time * 9.0 + at.x)) * grown
		draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 1), at + Vector2(-1, -tall), at + Vector2(5, 1)]), Color(1.0, 0.5, 0.16))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-2.5, 1), at + Vector2(0, -tall * 0.6), at + Vector2(2.5, 1)]), Color(1.0, 0.84, 0.4))
	elif next:
		draw_rect(Rect2(at + Vector2(-9, -2), Vector2(18, 9)), Color(TEXT, 0.45 + 0.4 * sin(_time * 4.0)), false, 1.0)
