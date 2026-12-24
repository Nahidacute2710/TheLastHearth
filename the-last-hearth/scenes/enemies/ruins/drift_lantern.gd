class_name DriftLantern
extends Enemy
## Drifting Lantern (C6): a procession lantern that lost its bearer. Floats over everything, keeps a
## little distance, shakes, then drops burning oil where Maren stands: a circle warns on the floor
## while the drop falls, then the pool burns for `pool_time`. Little health; fears the Root Torch.

const DROP_HEIGHT: float = 26.0

@export var pool_radius: float = 18.0
@export var pool_time: float = 3.0
## The drop falls during the last part of the wind-up (s).
@export var fall_time: float = 0.4

var _drop_at: Vector2 = Vector2.ZERO

@onready var _marker: GroundMarker = %Marker


func _ready() -> void:
	super._ready()
	_marker.top_level = true
	_marker.clear()


func _process_chase(_delta: float) -> void:
	var distance: float = global_position.distance_to(target.global_position)
	if distance < data.retreat_distance:
		velocity = target.global_position.direction_to(global_position) * data.move_speed
	elif distance > data.attack_range:
		_walk_to(last_seen_position, data.move_speed)
	else:
		velocity = Vector2.ZERO
		_start_attack_from_chase()


func _start_attack_from_chase() -> void:
	_drop_at = target.global_position
	_marker.global_position = _drop_at
	_marker.show_circles([Vector3(0.0, 0.0, pool_radius)] as Array[Vector3])
	shake(data.windup_time)
	_begin_windup()


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			_marker.progress = clampf(_state_time / data.windup_time, 0.0, 1.0)
			queue_redraw()
			if _state_time >= data.windup_time:
				_marker.clear()
				_spill()
				_change_state(State.RECOVER)
				queue_redraw()
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _spill() -> void:
	var pool: BurnZone = BurnZone.new()
	pool.radius = pool_radius
	pool.life = pool_time
	pool.damage = data.attack_damage
	pool.player = target
	pool.add_to_group(&"fire_pools")
	get_parent().add_child(pool)
	pool.global_position = _drop_at
	EventBus.sfx_requested.emit(&"wisp_puff")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), _drop_at, Vector2.UP, 8, 50.0)


func _cancel_attack() -> void:
	_marker.clear()
	queue_redraw()


## The falling drop, from the lantern to the circle.
func _draw() -> void:
	if state != State.WINDUP:
		return
	var fallen: float = 1.0 - (data.windup_time - _state_time) / fall_time
	if fallen < 0.0:
		return
	var from: Vector2 = Vector2(0.0, -DROP_HEIGHT)
	var at: Vector2 = from.lerp(to_local(_drop_at), clampf(fallen, 0.0, 1.0))
	draw_circle(at, 2.5, Vfx.glow(Vfx.FIRE_YELLOW, 1.6))
