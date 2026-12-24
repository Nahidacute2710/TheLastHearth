class_name BurnStatus
extends Node2D
## Burning (D1, COMBAT_V2.md §4): 1 damage a second for at most MAX_TIME, drawn as flames on the
## body. Never finishes a shattered creature (Maren may still relight it). Child of an Enemy.

const MAX_TIME: float = 4.0
const TICK: float = 1.0
const DAMAGE: int = 1

var enemy: Enemy = null
var left: float = 0.0

var _tick_left: float = TICK
var _light: PointLight2D = null


func setup(of: Enemy) -> void:
	enemy = of
	name = "BurnStatus"
	Vfx.make_unshaded(self)
	z_index = 1


func is_burning() -> bool:
	return left > 0.0


func ignite(seconds: float) -> void:
	if seconds <= 0.0 or enemy.is_dead():
		return
	if left <= 0.0:
		_tick_left = TICK
		if Vfx.enabled():
			_light = Vfx.steady_light(self, Vector2(0, -14), Vfx.FIRE_ORANGE, 40.0, 0.5)
	left = minf(maxf(left, seconds), MAX_TIME)
	queue_redraw()


## Water, or the end.
func put_out() -> void:
	left = 0.0
	if is_instance_valid(_light):
		_light.queue_free()
	_light = null
	queue_redraw()


func _physics_process(delta: float) -> void:
	if left <= 0.0:
		return
	left -= delta
	_tick_left -= delta
	queue_redraw()
	if enemy.is_dead() or left <= 0.0:
		put_out()
		return
	if _tick_left <= 0.0:
		_tick_left += TICK
		if not (enemy.is_shattered() and enemy.get_health().current_health <= DAMAGE):
			enemy.get_health().take_damage(DAMAGE)


func _draw() -> void:
	if left > 0.0:
		var tall: float = enemy.get_head_height()
		SkillFx.draw_flames(self, Vector2(0, -tall * 0.4), tall * 0.22, 7, Time.get_ticks_msec() / 1000.0, 7.0, 0.9)
