class_name BossLoopClock
extends Control
## C3.1: the boss loop clock right of the boss bar (redesign/BOSSES.md §1): a small circle that
## fills through the loop's cycle (orange while the window is open) and the loop's short label.

const RADIUS: float = 5.0
const BACK_COLOR: Color = Color(0.09, 0.08, 0.11, 0.85)
const FILL_COLOR: Color = Color(0.78, 0.72, 0.62)
const WINDOW_COLOR: Color = Color(1.0, 0.55, 0.15)
const SEGMENTS: int = 24

var label_text: String = ""
var progress: float = 0.0
var window_open: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2.0, RADIUS * 2.0)


func set_state(label: String, value: float, open: bool) -> void:
	label_text = label
	progress = clampf(value, 0.0, 1.0)
	window_open = open
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(RADIUS, RADIUS)
	draw_circle(center, RADIUS, BACK_COLOR)
	if progress > 0.0:
		var points: PackedVector2Array = PackedVector2Array([center])
		var steps: int = maxi(int(SEGMENTS * progress), 1)
		for i: int in steps + 1:
			var angle: float = -PI * 0.5 + TAU * progress * float(i) / float(steps)
			points.append(center + Vector2.from_angle(angle) * RADIUS)
		draw_colored_polygon(points, WINDOW_COLOR if window_open else FILL_COLOR)
	if label_text != "":
		var font: Font = get_theme_default_font()
		var font_size: int = get_theme_default_font_size()
		draw_string(font, Vector2(RADIUS * 2.0 + 3.0, RADIUS + 4.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, WINDOW_COLOR if window_open else FILL_COLOR)
