class_name HollowMiner
extends Enemy
## Hollow Miner: slow melee enemy. Sight, chase, search and death come from Enemy; D1: its moves are
## picked by MoveRunner (COMBAT_V2.md §5.2):
## chop · late chop (when Maren keeps turning the ordinary one) · wide sweep all round (when she keeps
## slipping behind it) · handle thrust from further away · shove (violet: breaks a held guard).
## Touching its body never hurts; only the hit after the wind-up does.
## The Ruins' miners (townsfolk, guards, statues) keep their own single attack.

const THRUST_SPEED: float = 230.0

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


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	return [
		EnemyMove.make(&"chop", data.windup_time, data.attack_active_time, data.attack_recover_time).near(0, data.attack_range) \
				.arc(27.0, 48.0).hurts(data.attack_damage, data.attack_knockback).weighs(3.0) \
				.when(func(read: MarenRead) -> float: return 0.4 if read.guarding > 1.2 else 1.0).strikes(_swing.bind(1.0)),
		EnemyMove.make(&"late_chop", data.windup_time * 1.75, 0.12, 0.5).near(0, data.attack_range + 2.0) \
				.arc(27.0, 48.0).hurts(data.attack_damage, data.attack_knockback).weighs(0.25).aims(0.8) \
				.answering(&"parry").strikes(_swing.bind(1.0)),
		EnemyMove.make(&"sweep", 0.75, 0.14, 0.8).near(0, 24.0).circle(30.0).hurts(data.attack_damage, 170.0).weighs(0.8, 3.0, 1) \
				.answering(&"backstab").when(func(read: MarenRead) -> float: return 2.5 if read.just_dodged or read.side > 100.0 else 1.0) \
				.strikes(_swing.bind(1.5)),
		EnemyMove.make(&"thrust", 0.6, 0.16, 0.75).near(26.0, 52.0).lane(48.0, 7.0).hurts(data.attack_damage, 160.0).weighs(1.2, 2.0, 1) \
				.when(func(read: MarenRead) -> float: return 3.0 if read.eating else 1.0).runs(_thrust),
		EnemyMove.make(&"shove", 0.65, 0.12, 0.7).near(0, 24.0).arc(26.0, 40.0).hurts(data.attack_damage, 300.0).weighs(1.0, 4.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 6.0 if read.guarding > 0.6 else 0.0).strikes(_swing.bind(0.8)),
	]


## False for those that fight with their own single attack.
func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"HollowMiner"


func _swing(picture: float) -> void:
	_attack_pivot.rotation = moves.aim.angle()
	_attack_sprite.scale = Vector2.ONE * picture
	_attack_sprite.visible = true
	moves.land_shape()
	EventBus.sfx_requested.emit(&"swing")
	get_tree().create_timer(0.12, false).timeout.connect(_attack_sprite.hide)


func _thrust(_delta: float) -> void:
	velocity = moves.aim * THRUST_SPEED
	moves.hit_touching(15.0)


func _start_attack_from_chase() -> void:
	_attack_direction = global_position.direction_to(target.global_position)
	if _attack_direction == Vector2.ZERO:
		_attack_direction = Vector2.RIGHT
	_attack_pivot.rotation = _attack_direction.angle()
	_begin_windup()


func _process_attack(delta: float) -> void:
	if moves != null:
		super._process_attack(delta)
		return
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
	super._cancel_attack()
	_attack_hitbox.deactivate()
	_attack_sprite.visible = false
