class_name ThoughtBand
extends PanelContainer
## A9: what Maren thinks aloud (EventBus.maren_spoke), on a dim band fixed at the bottom of the
## screen, right of the skill slots: never over her, an enemy or the HUD. One line at a time, the
## next one waits. The camera keeps figures above it (FightCamera reads ScreenInsets).

const WIDTH: float = 400.0
const BOTTOM_GAP: float = 5.0
## Right of the four skill slots (they end at x = 104).
const LEFT: float = 120.0
const FADE_TIME: float = 0.3
const BACK_COLOR: Color = Color(0.06, 0.05, 0.08, 0.78)
const EDGE_COLOR: Color = Color(0.78, 0.45, 0.2, 0.8)
const TEXT_COLOR: Color = Color(1.0, 0.95, 0.8)

var _label: Label = null
var _queue: Array[Dictionary] = []
var _left: float = 0.0


func _ready() -> void:
	add_to_group(ScreenInsets.BOTTOM)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACK_COLOR
	style.border_color = EDGE_COLOR
	style.border_width_left = 2
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 3.0
	add_theme_stylebox_override(&"panel", style)
	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override(&"font_color", TEXT_COLOR)
	_label.custom_minimum_size.x = WIDTH - 18.0
	add_child(_label)
	EventBus.maren_spoke.connect(say)
	EventBus.level_changed.connect(func(_id: StringName) -> void: clear())
	hide()


func say(line: String, seconds: float) -> void:
	_queue.append({"text": line, "time": seconds})
	if _left <= 0.0:
		_next()


func clear() -> void:
	_queue.clear()
	_left = 0.0
	hide()


func is_showing() -> bool:
	return _left > 0.0


func get_text() -> String:
	return _label.text if _left > 0.0 else ""


func _next() -> void:
	if _queue.is_empty():
		clear()
		return
	var line: Dictionary = _queue.pop_front()
	_label.text = str(line["text"])
	_left = float(line["time"])
	modulate.a = 1.0
	show()
	_place()


func _process(delta: float) -> void:
	if _left <= 0.0 or get_tree().paused:
		return
	_place()
	_left -= delta
	modulate.a = clampf(_left / FADE_TIME, 0.0, 1.0)
	if _left <= 0.0:
		_next()


## The band grows upwards when a line needs two rows.
func _place() -> void:
	size = Vector2(WIDTH, 0.0)
	position = Vector2(LEFT, get_viewport_rect().size.y - BOTTOM_GAP - size.y)
