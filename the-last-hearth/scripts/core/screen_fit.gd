class_name ScreenFit
extends Node
## D6.1: a 16:10 window (Steam Deck 1280×800, many laptops) shows 640×400 of the game instead of
## 640×360 between two black bars. Every other window keeps the 640×360 view. The scale stays whole.

const WIDE: Vector2i = Vector2i(640, 360)
const TALL: Vector2i = Vector2i(640, 400)

var _window: Window = null


func _ready() -> void:
	name = "ScreenFit"
	_window = get_tree().root
	_window.size_changed.connect(_fit)
	_fit()


func _exit_tree() -> void:
	_window.content_scale_size = WIDE


## The part of the game a window of this size shows.
static func view_for(window_size: Vector2i) -> Vector2i:
	var times: int = mini(floori(window_size.x / float(WIDE.x)), floori(window_size.y / float(WIDE.y)))
	return TALL if times > 0 and TALL.y * times <= window_size.y else WIDE


func _fit() -> void:
	var view: Vector2i = view_for(_window.size)
	if _window.content_scale_size != view:
		_window.content_scale_size = view
