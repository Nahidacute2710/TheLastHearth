class_name LastTorch
extends Node2D
## D3: the torch the Torchbearer gave away, in a stand by the inn door. An ordinary fire now, tended
## like one. Shown once Maren has it (`relic_last_torch`). Picture only.

const FLAG: StringName = &"relic_last_torch"

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	LightPool.attach(self, Vector2(0, -34), 84.0, Vfx.FIRE_YELLOW, 0.6, is_lit)
	GameState.world.changed.connect(_refresh.unbind(2))
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


func is_lit() -> bool:
	return GameState.world.has(FLAG)


func _refresh() -> void:
	visible = is_lit()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 0), 6.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-6, -3, 12, 3), Color("3d434c"))
	draw_rect(Rect2(-2, -10, 4, 8), Color("5f6670"))
	draw_line(Vector2(0, -6), Vector2(0, -28), Color("33201a"), 5.0)
	draw_line(Vector2(0, -7), Vector2(0, -27), Color("8a5a3b"), 3.0)
	draw_rect(Rect2(-4, -31, 8, 4), Color("5f6670"))
	SkillFx.draw_flames(self, Vector2(0, -32), 2.5, 3, _time, 11.0, 1.0)
