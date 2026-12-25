class_name AshWolf
extends Enemy
## Ash Wolf (R2): hunts in packs of 2–3 (AshWolfPack). While chasing, each wolf runs to its own
## flank spot around the target at keep_distance: behind its back, its left or its right (by
## pack_slot, measured from the way the target faces). At the spot, or after circle_time_max, it
## winds up (crouches, blinks, growls, a short line shows the pounce) and pounces in a straight line
## with its body hitbox. Bumping into a tree ends the pounce. Drops Ash Wolf meat sometimes.
## D2 moves: pounce · snap up close (twice) · a feinted crouch that turns into a run round her side ·
## a howl that sends the others in · a low run at the heels of someone who hides behind her guard.

const POUNCE_LINE_LENGTH: float = 44.0
const AT_SPOT_DISTANCE: float = 12.0
const TOUCH: float = 8.0
const SIDE_RUN_SPEED: float = 165.0
const HOWL_REACH: float = 220.0
## Flank angles from the target's facing, by pack slot: behind, left, right.
const SLOT_ANGLES: Array[float] = [PI, PI * 0.5, -PI * 0.5]

## Which flank spot this wolf takes (set by the pack; 0 = behind).
@export var pack_slot: int = 0

var _pounce_direction: Vector2 = Vector2.RIGHT
var _side: float = 1.0

@onready var _body_hitbox: HitboxComponent = %BodyHitbox
@onready var _pounce_line: Line2D = %PounceLine


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_pounce_line.visible = false


func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"AshWolf"


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	var length: float = data.dash_speed * data.dash_time
	return [
		EnemyMove.make(&"pounce", data.windup_time, data.dash_time, data.attack_recover_time).near(28.0, data.attack_range + 10.0) \
				.lane(length, TOUCH).hurts(data.attack_damage, data.attack_knockback).weighs(3.0, 0.8).aims(0.7).runs(_pounce),
		EnemyMove.make(&"snap", 0.34, 0.1, 0.22).near(0.0, 26.0).arc(25.0, 42.0).hurts(data.attack_damage, 90.0).weighs(3.0, 1.4).then(&"snap_again"),
		EnemyMove.make(&"snap_again", 0.26, 0.1, 0.7).near(INF, INF).arc(27.0, 42.0).hurts(data.attack_damage, 150.0),
		EnemyMove.make(&"side_run", 0.26, 0.34, 0.05).near(24.0, 84.0).weighs(1.4, 3.0, 1).begins(_pick_side).runs(_side_run) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.guarding > 0.4 or read.side < 60.0 else 1.0).then(&"pounce"),
		EnemyMove.make(&"heel_bite", 0.42, 0.3, 0.8).near(20.0, 60.0).lane(62.0, TOUCH).hurts(data.attack_damage, 60.0).weighs(0.8, 4.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 6.0 if read.guarding > 0.7 else 0.0).runs(_pounce),
		EnemyMove.make(&"howl", 0.8, 0.1, 0.5).near(40.0, 170.0).weighs(1.6, 9.0, 1).blind().sounds(&"alpha_howl") \
				.when(func(_read: MarenRead) -> float: return 1.0 if not _pack().is_empty() else 0.0).strikes(_call_pack),
	]


func _pounce(_delta: float) -> void:
	_pounce_direction = moves.aim
	velocity = moves.aim * data.dash_speed
	moves.hit_touching(TOUCH + 2.0)


func _pick_side() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0


## Round her in an arc, never closer than a leap.
func _side_run(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var out: Vector2 = target.global_position.direction_to(global_position)
	var pull: float = clampf((global_position.distance_to(target.global_position) - 46.0) / 20.0, -1.0, 1.0)
	velocity = (out.orthogonal() * _side - out * pull * 0.6).normalized() * SIDE_RUN_SPEED


func _pack() -> Array[Enemy]:
	return AttackDirector.allies_of(self, HOWL_REACH).filter(func(ally: Enemy) -> bool: return ally is AshWolf and not ally is AshAlpha)


## The others go in now, one after the other.
func _call_pack() -> void:
	var turn: float = 0.0
	for wolf: Enemy in _pack():
		if wolf.state == State.CHASE and wolf.moves != null:
			wolf.moves.rest(turn)
			wolf.moves.queue(&"pounce")
			turn += 0.45


## Where this wolf wants to stand: around the target, on its flank (global px).
func get_flank_point() -> Vector2:
	var facing: Vector2 = Vector2.DOWN
	if target != null and is_instance_valid(target) and target.has_method(&"get_aim_position"):
		var aim: Vector2 = target.call(&"get_aim_position")
		if aim.distance_to(target.global_position) > 1.0:
			facing = target.global_position.direction_to(aim)
	var angle: float = SLOT_ANGLES[pack_slot % SLOT_ANGLES.size()]
	return last_seen_position + facing.rotated(angle) * data.keep_distance


func _process_chase(delta: float) -> void:
	if moves != null:
		# While others attack it takes its own side; its moves start from there.
		if moves.forced == &"" and not AttackDirector.may_attack(self):
			_walk_to(get_flank_point(), data.move_speed)
		else:
			super._process_chase(delta)
		return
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
	if moves != null:
		super._process_attack(delta)
		return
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
	if state != State.ATTACK or get_slide_collision_count() == 0:
		return
	if moves == null:
		_end_pounce()
	elif moves.current != null and moves.current.on_run == Callable(self, &"_pounce") and is_on_wall():
		moves.finish()


func _end_pounce() -> void:
	_body_hitbox.deactivate()
	velocity = _pounce_direction * data.move_speed * 0.5
	_change_state(State.RECOVER)


func _cancel_attack() -> void:
	super._cancel_attack()
	_body_hitbox.deactivate()
	_pounce_line.visible = false
