class_name AttackGlint
extends Node2D
## C3.1: the white glint on a boss or mini-boss weapon `LEAD` seconds before a REAL attack lands,
## with its own "ding" (BOSSES.md §1, settled 2026-12-11). A feint has the same pose but never
## glints. Drawn in code (placeholder): a small white four-point star.

const LEAD: float = 0.15
const SHOW_TIME: float = 0.15
const SIZE: float = 5.0
const COLOR: Color = Color(1.0, 1.0, 1.0)

## Times flashed (tests).
var flashes: int = 0

var _left: float = 0.0


func _ready() -> void:
	z_index = 6
	visible = false


func flash() -> void:
	flashes += 1
	_left = SHOW_TIME
	visible = true
	queue_redraw()
	EventBus.sfx_requested.emit(&"boss_ding")


func is_showing() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		visible = false


func _draw() -> void:
	draw_line(Vector2(-SIZE, 0), Vector2(SIZE, 0), COLOR, 1.0)
	draw_line(Vector2(0, -SIZE), Vector2(0, SIZE), COLOR, 1.0)
	draw_rect(Rect2(-1, -1, 2, 2), COLOR)
