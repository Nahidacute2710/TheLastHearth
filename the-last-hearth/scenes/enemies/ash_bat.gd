class_name AshBat
extends Enemy
## Ash Bat (L2): fast, 1 health, comes in flocks (AshBatFlock). While chasing it circles the
## target at keep_distance for a few seconds, then winds up (hovers, blinks, screeches) and dashes
## in a straight line with its body hitbox. Bumping into a wall ends the dash early.

var _dash_direction: Vector2 = Vector2.RIGHT
var _circle_time: float = 0.0
## +1 or -1: which way it circles.
var _orbit_sign: float = 1.0

@onready var _body_hitbox: HitboxComponent = %BodyHitbox


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_orbit_sign = 1.0 if randf() < 0.5 else -1.0
	_circle_time = randf_range(data.circle_time_min, data.circle_time_max)


func _process_chase(_delta: float) -> void:
	var from_target: Vector2 = last_seen_position.direction_to(global_position)
	if from_target == Vector2.ZERO:
		from_target = Vector2.RIGHT
	var orbit_point: Vector2 = last_seen_position + from_target.rotated(_orbit_sign * 0.7) * data.keep_distance
	_walk_to(orbit_point, data.move_speed)
	if _state_time >= _circle_time and can_see_target(data.detection_radius):
		_start_attack_from_chase()


func _start_attack_from_chase() -> void:
	_dash_direction = global_position.direction_to(target.global_position)
	if _dash_direction == Vector2.ZERO:
		_dash_direction = Vector2.RIGHT
	_circle_time = randf_range(data.circle_time_min, data.circle_time_max)
	_begin_windup()


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= data.windup_time:
				_body_hitbox.activate(data.dash_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _dash_direction * data.dash_speed
			if _state_time >= data.dash_time:
				_end_dash()
		_:
			velocity = velocity.move_toward(Vector2.ZERO, data.knockback_friction * delta)
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _after_move(_delta: float) -> void:
	if state == State.ATTACK and get_slide_collision_count() > 0:
		_end_dash()


func _end_dash() -> void:
	_body_hitbox.deactivate()
	velocity = _dash_direction * data.move_speed
	_change_state(State.RECOVER)


func _cancel_attack() -> void:
	_body_hitbox.deactivate()
