class_name NameCall
extends Node2D
## Someone upstairs calls a name down the chimney (D4, the Breath's second phase): a shaft of warm
## light stands on the floor for a while. Maren in it hears the name: one thing the Breath took from her
## comes back. Ash waves do not cross it.

signal heard(slot: StringName)

const REACH: float = 20.0
const TALL: float = 190.0
const RISE: float = 0.35

## What comes back with it (SkillHud slot name; &"" = only the name itself).
var slot: StringName = &""
var life: float = 8.0

var _time: float = 0.0
var _over: float = -1.0


func _ready() -> void:
	add_to_group(&"name_calls")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING - 1
	LightPool.attach(self, Vector2.ZERO, 74.0, Vfx.FIRE_YELLOW, 0.9, func() -> bool: return _over < 0.0)


func is_waiting() -> bool:
	return _over < 0.0


func holds(at: Vector2) -> bool:
	return is_waiting() and ((at - global_position) / Vector2(1.0, 0.7)).length() <= REACH + 4.0


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _over >= 0.0:
		_over += delta
		if _over >= 0.5:
			queue_free()
		return
	if _time >= life:
		_over = 0.0
		return
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _time >= RISE and maren != null and not maren.is_dead() and holds(maren.global_position):
		_over = 0.0
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), maren.global_position + Vector2(0, -12), Vector2.UP, 18, 80.0)
		heard.emit(slot)


func _draw() -> void:
	var fade: float = minf(_time / RISE, 1.0) * (1.0 if _over < 0.0 else 1.0 - _over / 0.5)
	if life - _time < 2.0 and _over < 0.0:
		fade *= 0.65 + 0.35 * sin(_time * 12.0)
	var wide: float = REACH * 0.8
	draw_polygon(PackedVector2Array([Vector2(-wide * 0.5, -TALL), Vector2(wide * 0.5, -TALL), Vector2(wide, 0), Vector2(-wide, 0)]),
			PackedColorArray([Color(Vfx.FIRE_YELLOW, 0.0), Color(Vfx.FIRE_YELLOW, 0.0), Color(Vfx.FIRE_YELLOW, 0.3 * fade), Color(Vfx.FIRE_YELLOW, 0.3 * fade)]))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, REACH, Color(Vfx.FIRE_ORANGE, 0.22 * fade))
	draw_arc(Vector2.ZERO, REACH, 0.0, TAU, 32, Color(Vfx.FIRE_YELLOW, 0.95 * fade), 1.5)
	draw_arc(Vector2.ZERO, REACH - 4.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(1.0 - _time / life, 0.0), 28, Color(Vfx.FIRE_CORE, 0.8 * fade), 1.0)
	draw_set_transform(Vector2.ZERO)
	for i: int in 7:
		var fall: float = fposmod(_time * 0.6 + i / 7.0, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 2.3 + _time) * wide * 0.6, -TALL * (1.0 - fall)).round(), Vector2(2, 2)), Color(Vfx.FIRE_CORE, fade * sin(fall * PI)))
