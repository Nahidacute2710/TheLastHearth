class_name CoalBeetle
extends Enemy
## Coal Beetle (L2): armoured, slow, lots of health. Hits do not interrupt or push it (super armor).
## In range with a clear line: winds up (stamps, blinks, rumbles, a line shows the charge path),
## then charges straight with its body hitbox. Charging into a wall stuns it for wall_stun_time:
## then it flinches and takes stunned_damage_factor times the damage. Drops Ember Coal.

const STUNNED_COLOR: Color = Color(0.55, 0.75, 1.0)
const CHARGE_LINE_RANGE: float = 160.0

var _charge_direction: Vector2 = Vector2.RIGHT

@onready var _body_hitbox: HitboxComponent = %BodyHitbox
@onready var _charge_line: Line2D = %ChargeLine


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_charge_line.visible = false


func _process_chase(_delta: float) -> void:
	if global_position.distance_to(target.global_position) <= data.attack_range and can_see_target(data.attack_range):
		_start_attack_from_chase()
	else:
		_walk_to(last_seen_position, data.move_speed)


func _start_attack_from_chase() -> void:
	_charge_direction = global_position.direction_to(target.global_position)
	if _charge_direction == Vector2.ZERO:
		_charge_direction = Vector2.RIGHT
	var from: Vector2 = global_position + Vector2(0, -6)
	var to: Vector2 = from + _charge_direction * CHARGE_LINE_RANGE
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()]))
	if not hit.is_empty():
		to = hit["position"]
	_charge_line.points = PackedVector2Array([Vector2(0, -6), to - global_position])
	_charge_line.visible = true
	_begin_windup()


func _process_attack(_delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= data.windup_time:
				_charge_line.visible = false
				_body_hitbox.activate(data.dash_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _charge_direction * data.dash_speed
			if _state_time >= data.dash_time:
				_body_hitbox.deactivate()
				_change_state(State.RECOVER)
		State.STUNNED:
			velocity = Vector2.ZERO
			if _state_time >= data.wall_stun_time:
				_change_state(State.CHASE)
		_:
			velocity = Vector2.ZERO
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _after_move(_delta: float) -> void:
	if state != State.ATTACK:
		return
	for i: int in get_slide_collision_count():
		var collider: Object = get_slide_collision(i).get_collider()
		if collider is TileMapLayer or collider is StaticBody2D:
			_body_hitbox.deactivate()
			velocity = Vector2.ZERO
			_change_state(State.STUNNED)
			EventBus.sfx_requested.emit(&"beetle_crash")
			return


func is_stunned() -> bool:
	return state == State.STUNNED


func _cancel_attack() -> void:
	_body_hitbox.deactivate()
	_charge_line.visible = false


func _update_tint() -> void:
	if state == State.STUNNED and _flash_time_left <= 0.0:
		_sprite.modulate = STUNNED_COLOR
	else:
		super._update_tint()
