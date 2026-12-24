class_name ShieldGuard
extends HollowMiner
## Shield Guard (C6): a tower shield stops every hit from the front and he turns slowly, so go round
## him, or crack the shield (any armor break: Armor Piercer, a level 2+ hammer). The shield is also
## down while he recovers. Attack: draws the spear back over a straight red lane, thrusts twice.

const BLOCK_ANGLE: float = deg_to_rad(75.0)
const SHIELD_COLOR: Color = Color(0.75, 0.85, 1.0)

@export var turn_speed: float = 2.2
## Second thrust: a short pause (its lane shows again, aimed anew) 🧪.
@export var second_windup: float = 0.35
@export var lane_length: float = 38.0
@export var lane_width: float = 14.0

var thrusts: int = 0

var _shield_down_left: float = 0.0

@onready var _lane: DangerLane = %Lane


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _block
	_lane.clear()


func is_shield_up() -> bool:
	return _shield_down_left <= 0.0 and not state in [State.RECOVER, State.STUNNED, State.DEAD]


## Hits from the front clink off the shield; an armor break splits it for that long.
func _block(_damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> bool:
	if not is_shield_up():
		return false
	var from: Vector2 = -knockback
	if source != null and is_instance_valid(source):
		from = source.global_position - global_position
	if from == Vector2.ZERO or absf(_facing.angle_to(from)) > BLOCK_ANGLE:
		return false
	if effects != null and effects.armor_break > 0.0:
		_shield_down_left = effects.armor_break
		shake(ARMOR_SHAKE_TIME)
		_spawn_armor_shards()
		EventBus.sfx_requested.emit(&"armor_break")
		return false
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET + _facing * 8.0, -from, 0.4, true)
	return true


func _physics_process(delta: float) -> void:
	_shield_down_left = maxf(_shield_down_left - delta, 0.0)
	super._physics_process(delta)


func _start_attack_from_chase() -> void:
	thrusts = 0
	_aim_thrust()
	_begin_windup()


func _aim_thrust() -> void:
	# The thrust goes where the shield faces, so a dodge round him also dodges the spear.
	_attack_direction = _facing
	_attack_pivot.rotation = _attack_direction.angle()
	_lane.show_lane(_attack_direction, lane_length, lane_width)


func _process_chase(_delta: float) -> void:
	var to_target: Vector2 = target.global_position - global_position
	var facing_it: bool = absf(_facing.angle_to(to_target)) < 0.12
	if to_target.length() <= data.attack_range:
		velocity = Vector2.ZERO
		if facing_it:
			_start_attack_from_chase()
	else:
		_walk_to(last_seen_position, data.move_speed)


func _current_windup() -> float:
	return data.windup_time if thrusts == 0 else second_windup


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			_lane.progress = _state_time / _current_windup()
			if _state_time >= _current_windup():
				_lane.clear()
				_attack_sprite.visible = true
				_attack_hitbox.activate(data.attack_active_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _attack_direction * 60.0
			if _state_time >= data.attack_active_time:
				_attack_sprite.visible = false
				thrusts += 1
				if thrusts < 2:
					if target != null and is_instance_valid(target):
						_facing = Vector2.from_angle(rotate_toward(_facing.angle(), global_position.angle_to_point(target.global_position), turn_speed * second_windup))
					_aim_thrust()
					_begin_windup()
				else:
					_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


## Turns slowly toward Maren (the way round him is the answer).
func _update_facing() -> void:
	if state != State.CHASE or target == null or not is_instance_valid(target):
		super._update_facing()
		return
	var wanted: float = global_position.angle_to_point(target.global_position)
	_facing = Vector2.from_angle(rotate_toward(_facing.angle(), wanted, turn_speed * get_physics_process_delta_time()))


func _notice_target() -> void:
	super._notice_target()
	MarenHint.once(target, &"hint_shield_guard", &"MAREN_HINT_SHIELD")


func _cancel_attack() -> void:
	super._cancel_attack()
	_lane.clear()


func _draw() -> void:
	# A cold arc on the side the shield covers, so its cover reads at a glance.
	if state != State.DEAD and is_shield_up():
		draw_arc(Vector2(0, -8), 13.0, _facing.angle() - 0.7, _facing.angle() + 0.7, 10, Color(SHIELD_COLOR, 0.55), 1.0)


func _process(_delta: float) -> void:
	queue_redraw()
