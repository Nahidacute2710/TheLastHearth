class_name StaffMember
extends Node2D
## A hired staff member standing at their station in the tavern (Lô Nhân Viên). Shown only while
## hired; greyed out with a "z" on a day off (unpaid). The cook stirs the pot (steam while the stove
## cooks, which goes faster with them there); the porter stands by the supply crate holding this
## morning's delivery. The server walks the tables (StaffServer). Placeholder drawing until VS-B.

const BOB_SPEED: float = 5.0
const OFF_MODULATE: Color = Color(0.6, 0.6, 0.6, 0.7)

@export var role: StaffData.Role = StaffData.Role.COOK
## The stove the cook stirs (cook only).
@export var stove_path: NodePath

var data: StaffData = null
var _time: float = 0.0
var _stove: Node = null


func _ready() -> void:
	data = GameState.STAFF_TABLE.get_role(role)
	if not stove_path.is_empty():
		_stove = get_node_or_null(stove_path)
	EventBus.staff_changed.connect(_refresh)
	EventBus.day_changed.connect(_refresh.unbind(1))
	_refresh()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func is_shown() -> bool:
	return visible


func is_working() -> bool:
	return data != null and GameState.staff.is_working(data.id)


func is_stove_busy() -> bool:
	return _stove != null and bool(_stove.call(&"is_cooking"))


func _refresh() -> void:
	visible = data != null and GameState.staff.is_hired(data.id)
	modulate = Color.WHITE if is_working() else OFF_MODULATE
	queue_redraw()


func _draw() -> void:
	if data == null:
		return
	if role == StaffData.Role.PORTER:
		_draw_crate(Vector2(18, -2))
	var bob: float = sin(_time * BOB_SPEED) * (1.0 if is_working() else 0.0)
	_draw_figure(Vector2(0, bob))
	if role == StaffData.Role.COOK and is_working() and is_stove_busy():
		for i: int in 3:
			var rise: float = fmod(_time * 12.0 + i * 6.0, 18.0)
			draw_circle(Vector2(-14 + i * 4, -22 - rise), 1.5, Color(0.9, 0.9, 0.9, 1.0 - rise / 18.0))
	if not is_working():
		draw_string(ThemeDB.fallback_font, Vector2(6, -24), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.8, 1.0))


func _draw_figure(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-5, -14), Vector2(10, 14)), data.color)
	draw_circle(at + Vector2(0, -18), 4.0, Color(0.92, 0.78, 0.62))
	match role:
		StaffData.Role.COOK:
			draw_rect(Rect2(at + Vector2(-4, -26), Vector2(8, 4)), Color(0.97, 0.97, 0.95))
			# The ladle stirring the pot.
			var tip: Vector2 = at + Vector2(-10, -10) + Vector2(cos(_time * BOB_SPEED), sin(_time * BOB_SPEED)) * 2.0
			draw_line(at + Vector2(-4, -10), tip, Color(0.5, 0.4, 0.3), 1.0)
		StaffData.Role.PORTER:
			draw_rect(Rect2(at + Vector2(-9, -16), Vector2(5, 8)), Color(0.55, 0.42, 0.28))


## The supply crate: logs and coal from this morning's delivery (a small generic pile otherwise).
func _draw_crate(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-9, -10), Vector2(18, 10)), Color(0.42, 0.3, 0.18))
	draw_line(at + Vector2(-9, -5), at + Vector2(9, -5), Color(0.3, 0.2, 0.12), 1.0)
	var pieces: int = 0
	for item: ItemData in GameState.staff.last_delivery:
		pieces += GameState.staff.last_delivery[item]
	pieces = clampi(pieces if pieces > 0 else 2, 1, 8)
	for i: int in pieces:
		var spot: Vector2 = at + Vector2(-7 + (i % 4) * 4, -13 - floorf(i / 4.0) * 3.0)
		draw_rect(Rect2(spot, Vector2(3, 3)), Color(0.15, 0.13, 0.12) if i % 2 == 0 else Color(0.62, 0.48, 0.3))
