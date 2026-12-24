class_name AshPull
extends Node2D
## The knot of ash left by "Kéo Tro" (D1): drags creatures around it together. Walls stop them;
## heavy ones come slowly, bosses do not move. An explosion inside it is a Coal Storm (Reactions).

const GROUP: StringName = &"ash_pulls"
const RADIUS: float = 84.0
const SPEED: float = 125.0
const CORE: float = 12.0
const PRESS_RADIUS: float = 36.0
const PRESS_DAMAGE: int = 2
const PRESS_CRACK: float = 30.0

var time_left: float = 1.3
var slows: bool = false
var presses: bool = false
var source: Node2D = null
var _age: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 1


func is_pulling() -> bool:
	return time_left > 0.0 and not is_queued_for_deletion()


func finish() -> void:
	time_left = 0.0
	queue_free()


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	queue_redraw()
	for enemy: Enemy in SkillAction.enemies_near(get_tree(), global_position, RADIUS):
		_drag(enemy, delta)
	if time_left <= 0.0:
		if presses:
			_press()
		finish()


func _drag(enemy: Enemy, delta: float) -> void:
	if enemy.data is BossData:
		return
	var weight: float = 0.35 if enemy.data is MiniBossData or enemy.has_active_armor() else 1.0
	var offset: Vector2 = global_position - enemy.global_position
	if offset.length() > CORE:
		enemy.move_and_collide(offset.normalized() * minf(SPEED * weight * delta, offset.length() - CORE))
	if slows:
		enemy.apply_warmth(0.5, 1.2, 0.12)


func _press() -> void:
	var effects: HitEffects = HitEffects.new()
	effects.crack = PRESS_CRACK
	effects.trick = &"ash_press"
	CombatArea.blast(self, global_position, PRESS_RADIUS, PRESS_DAMAGE, 0.0, source, effects)
	EventBus.sfx_requested.emit(&"ground_slam")
	if Vfx.enabled():
		SkillFx.ash_puff(get_parent(), global_position, 30.0, 26)
		SkillFx.shockwave(get_parent(), global_position, PRESS_RADIUS)


## Streaks of ash spiralling in to a dark knot.
func _draw() -> void:
	var fade: float = clampf(minf(_age * 5.0, time_left * 5.0), 0.0, 1.0)
	for i: int in 40:
		var phase: float = fposmod(_age * 1.1 + i * 0.137, 1.0)
		var far: float = RADIUS * (1.0 - phase)
		var angle: float = i * 2.4 + phase * 3.2
		var at: Vector2 = Vector2(cos(angle), sin(angle) * 0.75) * far
		var tail: Vector2 = Vector2(cos(angle - 0.3), sin(angle - 0.3) * 0.75) * minf(far + 9.0, RADIUS)
		draw_line(at, tail, Color(0.72, 0.72, 0.78, minf(0.25 + phase, 0.95) * fade), 1.5 if i % 3 else 3.0)
	draw_circle(Vector2.ZERO, 15.0 + sin(_age * 9.0) * 2.0, Color(0.2, 0.19, 0.24, 0.45 * fade))
	draw_circle(Vector2.ZERO, 7.0 + sin(_age * 18.0), Color(0.12, 0.11, 0.14, 0.85 * fade))
	draw_arc(Vector2.ZERO, 9.0, _age * 7.0, _age * 7.0 + 4.0, 16, Color(0.8, 0.8, 0.86, fade), 1.5)
