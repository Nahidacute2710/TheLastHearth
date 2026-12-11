class_name AshWisp
extends Enemy
## Ash Wisp (R2): a floating ember of ash. It drifts toward the target; in range it winds up
## (swells, blinks, hisses, its blast circle shows on the ground) and then bursts, hurting
## everything inside explosion_radius, and is gone. Being hit during the wind-up does not stop it
## (it only stops when it dies), so kill it from range or with a charged swing, or dodge out of the
## circle. Low health, no loot.

## Blast radius (px) 🧪.
@export var explosion_radius: float = 32.0
## How long the blast hurts (s).
@export var explosion_time: float = 0.15
## Drifts toward the target at this fraction of its speed while winding up.
@export var windup_drift: float = 0.25

var exploded: bool = false

@onready var _marker: GroundMarker = %Marker
@onready var _blast: HitboxComponent = %Blast
@onready var _blast_shape: CollisionShape2D = %BlastShape


func _ready() -> void:
	super._ready()
	_blast.attacker = self
	_blast.damage = data.attack_damage
	_blast.knockback_force = data.attack_knockback
	(_blast_shape.shape as CircleShape2D).radius = explosion_radius
	_marker.clear()


func _start_attack_from_chase() -> void:
	_marker.show_circles([Vector3(0.0, 0.0, explosion_radius)] as Array[Vector3])
	_begin_windup()


## Winding up: hits do not interrupt it (only death stops the blast).
func _flinches() -> bool:
	return state != State.WINDUP and super._flinches()


func _process_attack(_delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if target != null and is_instance_valid(target):
				velocity = global_position.direction_to(target.global_position) * data.move_speed * windup_drift
			if _state_time >= data.windup_time:
				_explode()
		State.ATTACK:
			velocity = Vector2.ZERO
			if _state_time >= explosion_time:
				_blast.deactivate()
				_marker.clear()
				_vanish()
		_:
			velocity = Vector2.ZERO


func _explode() -> void:
	exploded = true
	_blast.activate(explosion_time)
	EventBus.sfx_requested.emit(&"wisp_burst")
	_change_state(State.ATTACK)


## After its own blast: gone without loot and without counting as a kill.
func _vanish() -> void:
	_change_state(State.DEAD)
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 0.0), DEATH_FADE_TIME)
	tween.tween_callback(queue_free)


## The swelling and the blast both count as telegraph (shown above the Ash Fog).
func _is_telegraphing() -> bool:
	return state == State.WINDUP or state == State.ATTACK


func _cancel_attack() -> void:
	_marker.clear()
	if state != State.ATTACK:
		_blast.deactivate()
