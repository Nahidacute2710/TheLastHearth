class_name ChargeIndicator
extends Node2D
## Small bar above the player's head that fills while the attack is charging. When full it turns
## ember-gold and blinks: releasing now gives a charged swing.

const WIDTH: float = 14.0
const HEIGHT: float = 3.0
const BACK_COLOR: Color = Color(0.09, 0.08, 0.11, 0.85)
const FILL_COLOR: Color = Color(0.85, 0.82, 0.75)
const FULL_COLOR: Color = Color(1.0, 0.72, 0.25)
const BLINK_INTERVAL: float = 0.1

var ratio: float = 0.0

var _blink_time: float = 0.0


## ratio 0..1; hidden when not charging.
func show_progress(value: float, charging: bool, delta: float) -> void:
	visible = charging
	if not charging:
		_blink_time = 0.0
		return
	_blink_time += delta
	if not is_equal_approx(value, ratio) or value >= 1.0:
		ratio = value
		queue_redraw()


func is_full() -> bool:
	return visible and ratio >= 1.0


func _draw() -> void:
	var back: Rect2 = Rect2(-WIDTH * 0.5 - 1.0, -1.0, WIDTH + 2.0, HEIGHT + 2.0)
	draw_rect(back, BACK_COLOR)
	var full: bool = ratio >= 1.0
	var color: Color = FULL_COLOR if full else FILL_COLOR
	if full and int(_blink_time / BLINK_INTERVAL) % 2 == 1:
		color = color.lightened(0.5)
	draw_rect(Rect2(-WIDTH * 0.5, 0.0, WIDTH * ratio, HEIGHT), color)
