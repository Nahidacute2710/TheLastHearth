class_name AshWolf
extends Enemy
## Ash Wolf (R2): hunts in packs of 2–3 (AshWolfPack). While chasing, each wolf runs to its own
## flank spot around the target at keep_distance: behind its back, its left or its right (by
## pack_slot, measured from the way the target faces). At the spot, or after circle_time_max, it
## winds up (crouches, blinks, growls, a short line shows the pounce) and pounces in a straight line
## with its body hitbox. Bumping into a tree ends the pounce. Drops Ash Wolf meat sometimes.

const POUNCE_LINE_LENGTH: float = 44.0
const AT_SPOT_DISTANCE: float = 12.0
## Flank angles from the target's facing, by pack slot: behind, left, right.
const SLOT_ANGLES: Array[float] = [PI, PI * 0.5, -PI * 0.5]

## Which flank spot this wolf takes (set by the pack; 0 = behind).
@export var pack_slot: int = 0

var _pounce_direction: Vector2 = Vector2.RIGHT

@onready var _body_hitbox: HitboxComponent = %BodyHitbox
@onready var _pounce_line: Line2D = %PounceLine


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_pounce_line.visible = false


## Where this wolf wants to stand: around the target, on its flank (global px).
func get_flank_point() -> Vector2:
	var facing: Vector2 = Vector2.DOWN
	if target != null and is_instance_valid(target) and target.has_method(&"get_aim_position"):
		var aim: Vector2 = target.call(&"get_aim_position")
		if aim.distance_to(target.global_position) > 1.0:
			facing = target.global_position.direction_to(aim)
	var angle: float = SLOT_ANGLES[pack_slot % SLOT_ANGLES.size()]
	return last_seen_position + facing.rotated(angle) * data.keep_distance


func _process_chase(_delta: float) -> void:
	var at_spot: bool = _walk_to(get_flank_point(), data.move_speed) \
		or global_position.distance_to(get_flank_point()) <= AT_SPOT_DISTANCE
	var close_enough: bool = global_position.distance_to(target.global_position) <= data.attack_range
	if (at_spot or _state_time >= data.circle_time_max) and close_enough and can_see_target(data.attack_range):
		_start_attack_from_chase()


func _start_attack_from_chase() -> void:
	_pounce_direction = global_position.direction_to(target.global_position)
	if _pounce_direction == Vector2.ZERO:
		_pounce_direction = Vector2.RIGHT
	_pounce_line.points = PackedVector2Array([Vector2(0, -6), Vector2(0, -6) + _pounce_direction * POUNCE_LINE_LENGTH])
	_pounce_line.visible = true
	_begin_windup()


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= data.windup_time:
				_pounce_line.visible = false
				_body_hitbox.activate(data.dash_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _pounce_direction * data.dash_speed
			if _state_time >= data.dash_time:
				_end_pounce()
		_:
			velocity = velocity.move_toward(Vector2.ZERO, data.knockback_friction * delta)
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _after_move(_delta: float) -> void:
	if state == State.ATTACK and get_slide_collision_count() > 0:
		_end_pounce()


func _end_pounce() -> void:
	_body_hitbox.deactivate()
	velocity = _pounce_direction * data.move_speed * 0.5
	_change_state(State.RECOVER)


func _cancel_attack() -> void:
	_body_hitbox.deactivate()
	_pounce_line.visible = false
