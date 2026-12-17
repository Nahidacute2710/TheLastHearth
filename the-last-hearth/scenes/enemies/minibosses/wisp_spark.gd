class_name WispSpark
extends AshWisp
## C5.2: one of the five sparks the Mother Wisp splits into. A plain spark is a small Ash Wisp that
## drifts at Maren and bursts. The `core` spark carries the Mother's light: brighter, a white ring,
## it never bursts and keeps away from Maren. `recall(point)` sends every spark back to merge.

const CORE_COLOR: Color = Color(1.0, 0.95, 0.75)
const RECALL_SPEED: float = 110.0
const CORE_KEEP_AWAY: float = 70.0

var core: bool = false
var recalled: bool = false

var _merge_at: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	z_index = AshFog.ABOVE_FOG_Z
	scale = Vector2.ONE * (0.9 if core else 0.7)
	if core:
		_sprite.modulate = Color(1.4, 1.3, 1.0)


func recall(point: Vector2) -> void:
	recalled = true
	_merge_at = point
	_cancel_attack()
	if state != State.DEAD:
		_change_state(State.CHASE)


func is_home() -> bool:
	return recalled and global_position.distance_to(_merge_at) <= 6.0


func _physics_process(delta: float) -> void:
	if recalled and state != State.DEAD:
		var step: Vector2 = global_position.direction_to(_merge_at) * RECALL_SPEED
		velocity = step if global_position.distance_to(_merge_at) > 4.0 else Vector2.ZERO
		global_position += velocity * delta
		queue_redraw()
		return
	super._physics_process(delta)
	queue_redraw()


func _process_chase(delta: float) -> void:
	if core and target != null and is_instance_valid(target):
		var away: Vector2 = target.global_position.direction_to(global_position)
		if global_position.distance_to(target.global_position) < CORE_KEEP_AWAY:
			_walk_to(global_position + away * 40.0, data.move_speed)
		else:
			velocity = Vector2.ZERO
		return
	super._process_chase(delta)


func _start_attack_from_chase() -> void:
	if core:
		return
	super._start_attack_from_chase()


func _draw() -> void:
	if core:
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		draw_arc(Vector2(0, -6), 7.0 + pulse * 2.0, 0.0, TAU, 16, CORE_COLOR, 1.5)
		draw_circle(Vector2(0, -6), 2.5, CORE_COLOR)
