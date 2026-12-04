class_name HollowThrower
extends Enemy
## Hollow Thrower (L2): keeps its distance. Too close (retreat_distance): backs off. Too far
## (keep_distance): walks closer. In between, with a clear line of sight: winds up (aim line toward
## the target, blinking, creaking sound), then throws a rock (ThrownRock) in that locked direction.
## The rock can be dodged and stops at walls.

const ROCK_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const HAND_OFFSET: Vector2 = Vector2(-6, -24)
const AIM_BLINK_INTERVAL: float = 0.08

var _aim_direction: Vector2 = Vector2.RIGHT

@onready var _aim_line: Line2D = %AimLine


func _ready() -> void:
	super._ready()
	_aim_line.visible = false


func _process_chase(_delta: float) -> void:
	var distance: float = global_position.distance_to(target.global_position)
	if distance < data.retreat_distance:
		var away: Vector2 = target.global_position.direction_to(global_position)
		_walk_to(global_position + away * 32.0, data.move_speed)
	elif distance > data.keep_distance:
		_walk_to(last_seen_position, data.move_speed)
	else:
		velocity = Vector2.ZERO
		if can_see_target(data.lose_interest_radius):
			_start_attack_from_chase()


func _start_attack_from_chase() -> void:
	_aim_direction = (global_position + HAND_OFFSET).direction_to(target.global_position + EYE_OFFSET)
	if _aim_direction == Vector2.ZERO:
		_aim_direction = Vector2.RIGHT
	_show_aim_line()
	_begin_windup()


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			_aim_line.modulate.a = 1.0 if int(_state_time / AIM_BLINK_INTERVAL) % 2 == 0 else 0.45
			if _state_time >= data.windup_time:
				_aim_line.visible = false
				_throw()
				_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _cancel_attack() -> void:
	_aim_line.visible = false


func is_aiming() -> bool:
	return _aim_line.visible


## The aim line runs from the hand toward the target, up to the first wall or the rock's range.
func _show_aim_line() -> void:
	var from: Vector2 = global_position + HAND_OFFSET
	var to: Vector2 = from + _aim_direction * data.projectile_range
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		to = hit["position"]
	_aim_line.points = PackedVector2Array([HAND_OFFSET, to - global_position])
	_aim_line.visible = true


func _throw() -> void:
	var rock: ThrownRock = ROCK_SCENE.instantiate() as ThrownRock
	get_parent().add_child(rock)
	rock.launch(global_position + HAND_OFFSET, _aim_direction, data, self)
	EventBus.sfx_requested.emit(&"rock_throw")
