class_name HollowMiner
extends Enemy
## Hollow Miner: slow melee enemy. Sight, chase, search and death come from Enemy.
## In range: WindUp (visible, audible) -> Attack (short hitbox) -> Recover -> Chase.
## Touching its body never hurts; only the attack after the wind-up does.

var _attack_direction: Vector2 = Vector2.RIGHT

@onready var _attack_pivot: Node2D = %AttackPivot
@onready var _attack_sprite: Sprite2D = %AttackSprite
@onready var _attack_hitbox: HitboxComponent = %AttackHitbox


func _ready() -> void:
	super._ready()
	_attack_hitbox.attacker = self
	_attack_hitbox.damage = data.attack_damage
	_attack_hitbox.knockback_force = data.attack_knockback
	_attack_sprite.visible = false


func _start_attack_from_chase() -> void:
	_attack_direction = global_position.direction_to(target.global_position)
	if _attack_direction == Vector2.ZERO:
		_attack_direction = Vector2.RIGHT
	_attack_pivot.rotation = _attack_direction.angle()
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"enemy_windup")


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			if _state_time >= data.windup_time:
				_attack_sprite.visible = true
				_attack_hitbox.activate(data.attack_active_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			if _state_time >= data.attack_active_time:
				_attack_sprite.visible = false
				_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _cancel_attack() -> void:
	_attack_hitbox.deactivate()
	_attack_sprite.visible = false
