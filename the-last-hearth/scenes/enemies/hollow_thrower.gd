class_name HollowThrower
extends Enemy
## Hollow Thrower (L2, D1 moves): keeps its distance, behind an ally when it has one.
## straight throw (aim line) · three low rocks in a fan · a rock lobbed over cover (ring where it will
## land, no clear line needed) · up close it smashes the rock down and hops back.
## Rocks can be dodged, turned by a parry, and stop at walls.

const ROCK_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const HAND_OFFSET: Vector2 = Vector2(-6, -24)
const AIM_BLINK_INTERVAL: float = 0.08
const FAN_ANGLE: float = 0.27
const LOB_TIME: float = 1.0
const LOB_RADIUS: float = 19.0
const HOP_SPEED: float = 190.0

var _aim_direction: Vector2 = Vector2.RIGHT

@onready var _aim_line: Line2D = %AimLine


func _ready() -> void:
	super._ready()
	_aim_line.visible = false
	if moves != null:
		moves.stand_at = data.keep_distance * 0.85


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	var far: float = data.projectile_range
	return [
		EnemyMove.make(&"throw", data.windup_time, 0.05, data.attack_recover_time).near(data.retreat_distance, far).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(3.0).aims(0.6).winds(_aim_along).strikes(_throw_one).finishes(_hide_line),
		EnemyMove.make(&"fan", 1.0, 0.05, 1.2).near(data.retreat_distance, far * 0.75).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(1.0, 5.0, 1).aims(0.5).winds(_aim_along).strikes(_throw_fan) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.just_dodged else 1.0),
		EnemyMove.make(&"lob", 0.7, 0.05, 1.0).near(70.0, far).hurts(data.attack_damage, 90.0).weighs(1.0, 3.5, 1).blind() \
				.when(func(read: MarenRead) -> float: return 3.0 if read.eating or read.guarding > 0.8 or not can_see_target(data.lose_interest_radius) else 1.0) \
				.strikes(_lob),
		EnemyMove.make(&"smash", 0.55, 0.22, 0.5).near(0.0, 34.0).circle(24.0, 12.0).hurts(data.attack_damage, 190.0).weighs(3.0, 2.0) \
				.strikes(_smash).runs(_hop_back),
	]


## False for those that fight with their own attack.
func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"HollowThrower"


func _aim_along(_ratio: float) -> void:
	_aim_direction = moves.aim
	_show_aim_line()
	_aim_line.modulate.a = 1.0 if int(_state_time / AIM_BLINK_INTERVAL) % 2 == 0 else 0.45


func _hide_line() -> void:
	_aim_line.visible = false


func _throw_one() -> void:
	_hide_line()
	_aim_direction = (global_position + HAND_OFFSET).direction_to(global_position + moves.aim * data.projectile_range + EYE_OFFSET)
	_throw()


func _throw_fan() -> void:
	_hide_line()
	var middle: Vector2 = (global_position + HAND_OFFSET).direction_to(global_position + moves.aim * data.projectile_range + EYE_OFFSET)
	for side: int in [-1, 0, 1]:
		_aim_direction = middle.rotated(FAN_ANGLE * side)
		_throw()


func _lob() -> void:
	if target == null or not is_instance_valid(target):
		return
	var rock: LobbedRock = LobbedRock.new()
	rock.thrower = self
	rock.damage = data.attack_damage
	rock.radius = LOB_RADIUS
	rock.flight = LOB_TIME
	get_parent().add_child(rock)
	rock.launch(global_position + HAND_OFFSET, target.global_position)
	EventBus.sfx_requested.emit(&"rock_throw")


func _smash() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"rock_fall")


func _hop_back(_delta: float) -> void:
	velocity = -moves.aim * HOP_SPEED


func _process_chase(delta: float) -> void:
	if moves != null:
		if not _take_cover():
			super._process_chase(delta)
		return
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


## Stands behind the ally closest to Maren while it waits for its turn. True when it walked there.
func _take_cover() -> bool:
	if AttackDirector.may_attack(self):
		return false
	for ally: Enemy in AttackDirector.allies_of(self, 200.0):
		if ally is HollowThrower or ally is AshBat:
			continue
		var behind: Vector2 = target.global_position.direction_to(ally.global_position)
		var spot: Vector2 = target.global_position + behind * clampf(ally.global_position.distance_to(target.global_position) + 45.0, data.retreat_distance, data.keep_distance)
		_walk_to(spot, data.move_speed)
		return true
	return false


func _process_attack(delta: float) -> void:
	if moves != null:
		super._process_attack(delta)
		return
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
	super._cancel_attack()
	_aim_line.visible = false


func clear_warnings() -> void:
	super.clear_warnings()
	if _aim_line != null:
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
