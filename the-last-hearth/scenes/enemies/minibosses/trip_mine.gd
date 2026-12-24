class_name TripMine
extends Node2D
## A small mine the Hollow Demolisher buries (D1): its lamp blinks; whoever steps on it (Maren, a
## rolling keg) sets it off TRIGGER_DELAY later. It burns out by itself after LIFE.

const GROUP: StringName = &"trip_mines"
const ART_ON: String = "res://assets/environments/mine/env_trip_mine_on.png"
const ART_OFF: String = "res://assets/environments/mine/env_trip_mine_off.png"
const TOUCH: float = 13.0
const RADIUS: float = 28.0
const TRIGGER_DELAY: float = 0.45
const ARM_TIME: float = 0.8
const LIFE: float = 14.0

var _age: float = 0.0
var _trigger_left: float = -1.0


func _ready() -> void:
	add_to_group(GROUP)


func is_triggered() -> bool:
	return _trigger_left >= 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if is_triggered():
		_trigger_left -= delta
		if _trigger_left <= 0.0:
			set_physics_process(false)
			KegBlast.go(self, global_position, RADIUS, 1)
			queue_free()
		return
	if _age >= LIFE:
		queue_free()
		return
	if _age < ARM_TIME:
		return
	for group: StringName in [Player.GROUP, PowderKeg.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if (node as Node2D).global_position.distance_to(global_position) <= TOUCH:
				_trigger_left = TRIGGER_DELAY
				EventBus.sfx_requested.emit(&"boss_ding")
				return


func _draw() -> void:
	if is_triggered():
		draw_circle(Vector2.ZERO, RADIUS * (1.0 - _trigger_left / TRIGGER_DELAY), Color(1.0, 0.3, 0.15, 0.25))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, PowderKeg.RING, 1.0)
	var lit: bool = fposmod(_age, 0.7) < 0.35 or is_triggered()
	if ArtStyle.draw(self, ART_ON if lit else ART_OFF, Vector2(-9, -8)):
		return
	draw_circle(Vector2.ZERO, 7.0, Color(0.1, 0.08, 0.09))
	draw_circle(Vector2(0, -1), 6.0, Color(0.36, 0.3, 0.28))
	draw_arc(Vector2(0, -1), 6.0, 0.0, TAU, 16, Color(0.6, 0.55, 0.5), 1.0)
	draw_circle(Vector2(0, -2), 2.2, Color(1.0, 0.3, 0.15) if lit else Color(0.35, 0.1, 0.08))
