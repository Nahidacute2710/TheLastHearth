class_name FirePiece
extends Node2D
## A small flame that leaves the Breath in its last phase (D4): it rises from Maren's hands and out of
## the room, on its way to a place she has been to (FirePostcard shows it arrive).

signal gone

const TIME: float = 1.5
const TALL: float = 230.0

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	LightPool.attach(self, Vector2.ZERO, 60.0, Vfx.FIRE_ORANGE, 0.9)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= TIME:
		gone.emit()
		queue_free()


func _draw() -> void:
	var t: float = _time / TIME
	var at: Vector2 = Vector2(sin(t * 7.0) * 14.0 * t, -TALL * t * t - 14.0)
	for i: int in 9:
		var back: float = maxf(t - i * 0.025, 0.0)
		draw_circle(Vector2(sin(back * 7.0) * 14.0 * back, -TALL * back * back - 14.0), 3.0 - i * 0.3, Color(Vfx.FIRE_ORANGE, 0.5 - i * 0.05))
	SkillFx.draw_flames(self, at, 1.0, 3, _time, 12.0, 1.0)
	draw_circle(at, 3.0, Vfx.glow(Vfx.FIRE_CORE, 1.6))
