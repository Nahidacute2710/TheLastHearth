class_name RootLine
extends Node2D
## C5.2: the Elder Root's chasing roots. From `start` a line of small root bursts runs toward the
## target, one step every STEP_TIME, turning at most MAX_TURN per step to follow her. Every spot is
## marked on the ground WARN_TIME before its roots burst (BURST_RADIUS, `damage`). Drawn above the
## Ash Fog. `stop()` pulls the roots back (unburst spots vanish).

const STEP: float = 18.0
const STEP_TIME: float = 0.14
const STEPS: int = 12
const WARN_TIME: float = 0.35
const BURST_TIME: float = 0.12
const BURST_RADIUS: float = 12.0
const MAX_TURN: float = 0.22
const MARK_COLOR: Color = Color(0.85, 0.3, 0.2, 0.5)
const BURST_COLOR: Color = Color(0.45, 0.3, 0.2)

var target: Node2D = null
var attacker: Node2D = null
var damage: int = 1
var direction: Vector2 = Vector2.RIGHT

## [position (global), seconds since marked, burst done]
var _spots: Array = []
var _step_left: float = 0.0
var _steps_done: int = 0
var _head: Vector2 = Vector2.ZERO
var _stopped: bool = false
var _started: bool = false


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	add_to_group(&"root_lines")


func is_running() -> bool:
	return not _stopped and (_steps_done < STEPS or not _spots.is_empty())


## Marked spots not burst yet (tests, bot).
func pending_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for spot: Array in _spots:
		if not bool(spot[2]):
			out.append(spot[0] as Vector2)
	return out


func stop() -> void:
	_stopped = true
	queue_free()


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	if not _started:
		# The owner places the line after add_child, so the start is read on the first frame.
		_started = true
		_head = global_position
	_step_left -= delta
	if _steps_done < STEPS and _step_left <= 0.0:
		_step_left = STEP_TIME
		_steps_done += 1
		if target != null and is_instance_valid(target):
			var wanted: Vector2 = _head.direction_to(target.global_position)
			if wanted != Vector2.ZERO:
				direction = direction.rotated(clampf(direction.angle_to(wanted), -MAX_TURN, MAX_TURN))
		_head += direction * STEP
		if _blocked(_head):
			_steps_done = STEPS
		else:
			_spots.append([_head, 0.0, false])
	for spot: Array in _spots:
		spot[1] = float(spot[1]) + delta
		if not bool(spot[2]) and float(spot[1]) >= WARN_TIME:
			spot[2] = true
			_burst(spot[0] as Vector2)
	_spots = _spots.filter(func(spot: Array) -> bool: return float(spot[1]) < WARN_TIME + BURST_TIME + 0.1)
	if _steps_done >= STEPS and _spots.is_empty():
		_stopped = true
		queue_free()
	queue_redraw()


func _blocked(at: Vector2) -> bool:
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = Enemy.WORLD_MASK
	return not get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _burst(at: Vector2) -> void:
	EventBus.sfx_requested.emit(&"root_burst")
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 8
	hitbox.monitoring = false
	hitbox.monitorable = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = BURST_RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	add_child(hitbox)
	hitbox.global_position = at
	hitbox.attacker = attacker if attacker != null and is_instance_valid(attacker) else hitbox
	hitbox.damage = damage
	hitbox.knockback_force = 120.0
	hitbox.activate(BURST_TIME)
	get_tree().create_timer(BURST_TIME + 0.05, false).timeout.connect(hitbox.queue_free)


func _draw() -> void:
	for spot: Array in _spots:
		var at: Vector2 = to_local(spot[0] as Vector2)
		if bool(spot[2]):
			for k: int in 3:
				var angle: float = -PI * 0.5 + (k - 1) * 0.5
				draw_line(at, at + Vector2.from_angle(angle) * 10.0, BURST_COLOR, 3.0)
		else:
			var grown: float = clampf(float(spot[1]) / WARN_TIME, 0.0, 1.0)
			draw_circle(at, BURST_RADIUS * (0.4 + 0.6 * grown), MARK_COLOR)
			draw_arc(at, BURST_RADIUS, 0.0, TAU, 12, Color(MARK_COLOR, 0.9), 1.0)
