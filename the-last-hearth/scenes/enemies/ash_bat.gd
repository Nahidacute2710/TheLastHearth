class_name AshBat
extends Enemy
## Ash Bat (L2, D1 moves): fast, weak, comes in flocks (AshBatFlock). Circles the target at
## keep_distance for a few seconds, then hovers, screeches and picks:
## dive straight in · loop round and dive at her back (when she holds her guard) · shriek (shakes her
## Stance, stops her eating) · pincer: a second bat dives from the other side at the same moment.
## Bumping into a wall ends a dive early.

const LOOP_SPEED: float = 190.0
const SHRIEK_STANCE: float = 30.0
const SHRIEK_RADIUS: float = 58.0

var _circle_time: float = 0.0
## +1 or -1: which way it circles.
var _orbit_sign: float = 1.0
var _loop_to: Vector2 = Vector2.ZERO

@onready var _body_hitbox: HitboxComponent = %BodyHitbox


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_orbit_sign = 1.0 if randf() < 0.5 else -1.0
	_circle_time = randf_range(data.circle_time_min, data.circle_time_max)


func _make_moves() -> Array[EnemyMove]:
	var near_her: Callable = func(read: MarenRead) -> float: return 0.3 if read.guarding > 0.4 else 1.0
	return [
		EnemyMove.make(&"dive", data.windup_time, data.dash_time, data.attack_recover_time).near(0, 90.0).lane(70.0, 6.0) \
				.hurts(data.attack_damage, data.attack_knockback).weighs(3.0).when(near_her).runs(_dive),
		EnemyMove.make(&"loop", 0.3, 0.75, data.attack_recover_time).near(0, 90.0).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(0.8, 3.0, 1).when(func(read: MarenRead) -> float: return 6.0 if read.guarding > 0.4 else 1.0) \
				.begins(func() -> void: _loop_to = Vector2.INF).runs(_loop),
		EnemyMove.make(&"shriek", 0.6, 0.2, 0.9).near(0, 60.0).circle(SHRIEK_RADIUS).weighs(0.5, 6.0, 1) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.eating else (2.0 if read.guarding > 0.8 else 1.0)).strikes(_shriek),
		EnemyMove.make(&"pincer", data.windup_time + 0.1, data.dash_time, data.attack_recover_time).near(0, 90.0).lane(70.0, 6.0) \
				.hurts(data.attack_damage, data.attack_knockback).weighs(1.5, 4.0, 1) \
				.when(func(_read: MarenRead) -> float: return 1.0 if _partner() != null else 0.0).begins(_call_partner).runs(_dive),
	]


func _process_chase(_delta: float) -> void:
	var from_target: Vector2 = last_seen_position.direction_to(global_position)
	if from_target == Vector2.ZERO:
		from_target = Vector2.RIGHT
	var orbit_point: Vector2 = last_seen_position + from_target.rotated(_orbit_sign * 0.7) * data.keep_distance
	_walk_to(orbit_point, data.move_speed)
	if (_state_time >= _circle_time or moves.forced != &"") and can_see_target(data.detection_radius) and AttackDirector.may_attack(self):
		_circle_time = randf_range(data.circle_time_min, data.circle_time_max)
		moves.chase(_delta)


func _dive(_delta: float) -> void:
	velocity = moves.aim * data.dash_speed
	moves.hit_touching(9.0)


## Half a turn round her, then in from behind.
func _loop(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if _loop_to == Vector2.INF:
		_loop_to = target.global_position + moves.aim.rotated(0.5 * _orbit_sign) * 40.0
	if _state_time < 0.42:
		var around: Vector2 = target.global_position.direction_to(global_position).orthogonal() * _orbit_sign
		velocity = (around + global_position.direction_to(_loop_to) * 0.9).normalized() * LOOP_SPEED
		moves.aim = global_position.direction_to(target.global_position)
		face(moves.aim)
		return
	_dive(_delta)


func _shriek() -> void:
	EventBus.sfx_requested.emit(&"bat_screech")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position + Vector2(0, -8), SHRIEK_RADIUS)
	var maren: Player = target as Player
	if maren != null and is_instance_valid(maren) and maren.global_position.distance_to(global_position) <= SHRIEK_RADIUS + 6.0:
		maren.get_guard().drain(SHRIEK_STANCE)
		maren.get_lunch().interrupt()


## Another bat free to dive with this one.
func _partner() -> AshBat:
	for ally: Enemy in AttackDirector.allies_of(self, 120.0):
		if ally is AshBat and ally.state == State.CHASE and ally.can_see_target(data.detection_radius):
			return ally as AshBat
	return null


## The partner starts the same dive a moment later: together they are one attack.
func _call_partner() -> void:
	var other: AshBat = _partner()
	if other == null or AttackDirector.busy_around(self) >= AttackDirector.MAX_ATTACKERS - 1:
		return
	other.moves.start(other.moves.get_move(&"dive"))


func _after_move(_delta: float) -> void:
	if state == State.ATTACK and get_slide_collision_count() > 0:
		moves.finish()


func _cancel_attack() -> void:
	super._cancel_attack()
	_body_hitbox.deactivate()
