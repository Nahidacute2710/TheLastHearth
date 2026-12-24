extends SkillObstacle
## C6.5: a loaded mine cart wedged in a doorway, with an iron ring on it. Only the awakened Chain
## Hook drags it out (group `hook_haul`); it stays out of the way for good.

const HAUL_TIME: float = 0.5
const RING: Color = Color(1.0, 0.8, 0.4)

var _hauled: float = 0.0
var _pull: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	add_to_group(&"hook_haul")
	set_process(false)


## Dragged a little toward `toward`, then breaks up.
func haul(toward: Vector2) -> void:
	if is_cleared or is_processing():
		return
	_pull = global_position.direction_to(toward) * 14.0
	remove_from_group(&"hook_haul")
	EventBus.sfx_requested.emit(&"gate_open")
	set_process(true)


func _process(delta: float) -> void:
	_hauled += delta
	queue_redraw()
	if _hauled >= HAUL_TIME:
		set_process(false)
		CombatFx.ash_burst(get_parent(), global_position, 14.0)
		EventBus.sfx_requested.emit(&"ore_break")
		clear_obstacle()


func _draw() -> void:
	if is_cleared:
		return
	draw_set_transform(_pull * clampf(_hauled / HAUL_TIME, 0.0, 1.0))
	if ArtStyle.draw(self, "res://assets/environments/mine/env_stuck_cart.png", Vector2(-24, -36)):
		return
	draw_rect(Rect2(-14, -26, 28, 44), Color(0.24, 0.19, 0.18))
	draw_rect(Rect2(-14, -26, 28, 44), Color(0.42, 0.35, 0.3), false, 2.0)
	for i: int in 9:
		draw_circle(Vector2(-8 + (i % 3) * 8, -18 + (i / 3) * 13), 6.0, Color(0.14, 0.14, 0.19) if i % 2 == 0 else Color(0.2, 0.2, 0.26))
	for side: int in [-1, 1]:
		draw_circle(Vector2(side * 15, -18), 4.0, Color(0.36, 0.38, 0.44))
		draw_circle(Vector2(side * 15, 10), 4.0, Color(0.36, 0.38, 0.44))
		draw_arc(Vector2(side * 10, -4), 5.0, 0.0, TAU, 14, RING, 2.0)
