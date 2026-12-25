class_name ShieldGuard
extends Enemy
## Shield Guard (C6, D3 moves): a tower shield stops every hit from the front and he turns slowly, so
## go round him, turn one of his blows (a parry opens the shield for OPENED_TIME), or crack it (Armor
## Piercer, a heavy hammer). Down while he recovers.
## shield bash · two spear thrusts · a run behind the shield · a stamp that clears everyone off his back.

const BLOCK_ANGLE: float = deg_to_rad(75.0)
const SHIELD_COLOR: Color = Color(0.75, 0.85, 1.0)
const OPENED_TIME: float = 2.5
const LANE_LENGTH: float = 44.0
const LANE_HALF: float = 7.0
const RUN_SPEED: float = 175.0
const RUN_TIME: float = 0.55

@export var turn_speed: float = 2.2

var _shield_down_left: float = 0.0


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _block


func _make_moves() -> Array[EnemyMove]:
	var in_front: Callable = func(read: MarenRead) -> float: return 1.0 if read.side < 35.0 else 0.0
	return [
		EnemyMove.make(&"thrust", data.windup_time, 0.12, 0.08).near(0.0, LANE_LENGTH + 2.0).lane(LANE_LENGTH, LANE_HALF).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(3.0).aims(0.0).when(in_front).then(&"thrust_again"),
		EnemyMove.make(&"thrust_again", 0.42, 0.12, data.attack_recover_time).near(INF, 0.0).lane(LANE_LENGTH + 6.0, LANE_HALF).hurts(data.attack_damage, data.attack_knockback).aims(0.0),
		EnemyMove.make(&"bash", 0.52, 0.12, 0.8).near(0.0, 27.0).arc(28.0, 55.0).hurts(data.attack_damage, 280.0).weighs(1.6, 2.0, 1).aims(0.0).sounds(&"boss_bash_windup") \
				.when(func(read: MarenRead) -> float: return 0.0 if read.side > 40.0 else (2.0 if read.swinging else 1.0)),
		EnemyMove.make(&"run", 0.8, RUN_TIME, 1.1).near(62.0, 150.0).lane(RUN_SPEED * RUN_TIME, 11.0).hurts(data.attack_damage, 260.0).weighs(1.6, 5.0, 1).aims(0.4) \
				.when(in_front).runs(_run),
		EnemyMove.make(&"stamp", 0.72, 0.12, 0.9).near(0.0, 34.0).circle(34.0).hurts(data.attack_damage, 240.0).weighs(1.0, 3.0, 1).answering(&"backstab").sounds(&"antler_stomp") \
				.when(func(read: MarenRead) -> float: return 3.0 if read.side > 80.0 else 0.0).strikes(_stamp),
	]


## He strikes where the shield faces: a step round him is also a step out of the spear's way.
func begin_move(move: EnemyMove) -> void:
	var turned: float = turn_speed * (0.45 if move.id == &"thrust_again" else 0.2)
	moves.aim = Vector2.from_angle(rotate_toward(_facing.angle(), moves.aim.angle(), turned))
	super.begin_move(move)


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
		_open_shield(effects.armor_break)
		return false
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET + _facing * 8.0, -from, 0.4, true)
	return true


func _open_shield(seconds: float) -> void:
	_shield_down_left = maxf(_shield_down_left, seconds)
	shake(ARMOR_SHAKE_TIME)
	_spawn_armor_shards()
	EventBus.sfx_requested.emit(&"armor_break")


## D3: turned blow = the shield swings wide and stays there.
func on_parried(by: Player, crack_amount: float, seconds: float) -> void:
	super.on_parried(by, crack_amount, seconds)
	if not is_dead():
		_open_shield(OPENED_TIME)


func _physics_process(delta: float) -> void:
	_shield_down_left = maxf(_shield_down_left - delta, 0.0)
	super._physics_process(delta)


func _run(_delta: float) -> void:
	velocity = moves.aim * RUN_SPEED
	moves.hit_touching(14.0)


func _stamp() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"ground_slam")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 34.0)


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


func _draw() -> void:
	# A cold arc on the side the shield covers, so its cover reads at a glance.
	if state != State.DEAD and is_shield_up():
		draw_arc(Vector2(0, -8), 13.0, _facing.angle() - 0.7, _facing.angle() + 0.7, 10, Color(SHIELD_COLOR, 0.55), 1.0)


func _process(_delta: float) -> void:
	queue_redraw()
