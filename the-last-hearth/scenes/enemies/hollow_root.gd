class_name HollowRoot
extends Enemy
## Hollow Root (R2): a rooted stump that never moves and has a lot of health (super armor: hits do
## not interrupt it). When it sees the target in range it winds up (creaks, blinks) and marks a
## circle on the ground where the target stands; after windup_time roots burst up inside the circle
## (eruption hitbox). Step out of the circle in time. The marker and the burst draw above the Ash
## Fog. Drops Sap.

## Radius of the root circle on the ground (px) 🧪.
@export var eruption_radius: float = 22.0
## How long the burst hurts (s).
@export var eruption_time: float = 0.2

var _eruption_at: Vector2 = Vector2.ZERO

@onready var _marker: GroundMarker = %Marker
@onready var _eruption: HitboxComponent = %Eruption
@onready var _eruption_shape: CollisionShape2D = %EruptionShape


func _ready() -> void:
	super._ready()
	_eruption.attacker = _eruption
	_eruption.damage = data.attack_damage
	_eruption.knockback_force = data.attack_knockback
	(_eruption_shape.shape as CircleShape2D).radius = eruption_radius
	_marker.clear()


## Where the last root circle was marked (global px). Tests and the bot read it.
func get_eruption_position() -> Vector2:
	return _eruption_at


func is_marking() -> bool:
	return state == State.WINDUP


func _process_chase(_delta: float) -> void:
	velocity = Vector2.ZERO
	if global_position.distance_to(target.global_position) <= data.attack_range and can_see_target(data.attack_range):
		_start_attack_from_chase()


## Rooted: never walks (search and return just stand).
func _walk_to(_point: Vector2, _speed: float) -> bool:
	velocity = Vector2.ZERO
	return true


func _start_attack_from_chase() -> void:
	_eruption_at = target.global_position
	_marker.global_position = _eruption_at
	_marker.show_circles([Vector3(0.0, 0.0, eruption_radius)] as Array[Vector3])
	_begin_windup()


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			if _state_time >= data.windup_time:
				_eruption.global_position = _eruption_at
				_eruption.activate(eruption_time)
				EventBus.sfx_requested.emit(&"root_burst")
				_change_state(State.ATTACK)
		State.ATTACK:
			if _state_time >= eruption_time:
				_marker.clear()
				_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


## The marked circle and the burst both count as telegraph (shown above the Ash Fog).
func _is_telegraphing() -> bool:
	return state == State.WINDUP or state == State.ATTACK


func _cancel_attack() -> void:
	_eruption.deactivate()
	_marker.clear()
