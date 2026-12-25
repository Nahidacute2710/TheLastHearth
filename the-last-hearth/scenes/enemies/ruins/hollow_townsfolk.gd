class_name HollowTownsfolk
extends Enemy
## Hollow Townsfolk (C6, D3 moves): one of the procession. Marches to and fro in line and pays Maren
## no heed until she comes within `wake_radius` or one of the line is hurt: then the whole line turns.
## bows and strikes with the dead candle · shoulders through · throws the candle · holds on to her
## sleeve (violet, a dodge tears it loose).
## D3 (STORY_AUDIT_D1 §3): when one of them is relit, the rest of the line stops and looks back.

const LINE_GROUP_PREFIX: String = "procession_line_"
## How close two of a waking line may stand, and how fast they part (px, px/s; below their speed) 🧪.
const ELBOW_DISTANCE: float = 20.0
const ELBOW_SPEED: float = 16.0
const LOOK_BACK_TIME: float = 4.0
const SHOULDER_SPEED: float = 150.0
const HOLD_TIME: float = 1.5
const HOLD_REACH: float = 24.0
const HOLD_FACTOR: float = 0.22
const TORN_LOOSE: float = 0.9
const HAND_OFFSET: Vector2 = Vector2(4, -24)

## Walks this far one way before the line turns around (px); 0 = stands.
@export var march_distance: float = 0.0
@export var march_speed: float = 14.0
## Comes awake when Maren is this close (px) 🧪.
@export var wake_radius: float = 30.0

## Set by HollowProcession; the same for the whole line.
var march_direction: Vector2 = Vector2.RIGHT
var holding: bool = false

var _calm: bool = true
var _marched: float = 0.0
var _look_left: float = 0.0
var _look_at: Vector2 = Vector2.ZERO
## Freed-safe on purpose: the line is a tree group, not a list of node references (BUG-002).
var _line: StringName = &""


func _ready() -> void:
	super._ready()
	freed.connect(_on_one_freed)


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"candle", data.windup_time, 0.12, data.attack_recover_time).near(0.0, data.attack_range).arc(25.0, 50.0) \
				.hurts(data.attack_damage, data.attack_knockback).weighs(3.0),
		EnemyMove.make(&"shoulder", 0.62, 0.3, 0.9).near(26.0, 58.0).lane(SHOULDER_SPEED * 0.3, 7.0).hurts(data.attack_damage, 190.0).weighs(1.0, 4.0, 1) \
				.runs(_shoulder),
		EnemyMove.make(&"throw", 0.7, 0.05, 0.9).near(56.0, 130.0).weighs(0.6, 7.0, 1) \
				.when(func(read: MarenRead) -> float: return 3.0 if read.eating else 1.0).strikes(_throw_candle),
		EnemyMove.make(&"hold", 0.68, HOLD_TIME, 0.8).near(0.0, HOLD_REACH).arc(HOLD_REACH, 45.0).hurts(0, 0.0).weighs(0.5, 6.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 1.0) \
				.strikes(_take_hold).runs(_keep_hold).finishes(_let_go),
	]


func join_line(id: int) -> void:
	_line = StringName(LINE_GROUP_PREFIX + str(id))
	add_to_group(_line)


func is_calm() -> bool:
	return _calm


func is_looking_back() -> bool:
	return _look_left > 0.0


func _shoulder(_delta: float) -> void:
	velocity = moves.aim * SHOULDER_SPEED
	moves.hit_touching(11.0)


func _throw_candle() -> void:
	if target != null and is_instance_valid(target):
		LobbedEmber.throw_at(self, global_position + HAND_OFFSET, target.global_position, 14.0, 0.8, 1.2)
		EventBus.sfx_requested.emit(&"rock_throw")


func _take_hold() -> void:
	var maren: Player = target as Player
	holding = maren != null and not maren.is_dead() and maren.time_since_dodge > 0.25 \
			and moves.current.covers(maren.global_position - global_position, moves.aim)
	if not holding:
		moves.finish()


func _keep_hold(_delta: float) -> void:
	var maren: Player = target as Player
	if not holding:
		return
	if maren == null or maren.is_dead():
		moves.finish()
	elif maren.time_since_dodge < 0.12 or maren.global_position.distance_to(global_position) > HOLD_REACH * 2.0:
		# Torn loose: it stumbles after her and stands open.
		moves.cancel()
		holding = false
		stun(TORN_LOOSE, true)
	else:
		maren.wade(HOLD_FACTOR)
		var gap: Vector2 = maren.global_position - global_position
		velocity = gap.normalized() * data.move_speed if gap.length() > 16.0 else Vector2.ZERO
		queue_redraw()


func _let_go() -> void:
	holding = false
	queue_redraw()


func _cancel_attack() -> void:
	super._cancel_attack()
	_let_go()


## The arm that holds her sleeve.
func _draw() -> void:
	if holding and target != null and is_instance_valid(target):
		var hand: Vector2 = to_local(target.global_position) + Vector2(0, -12)
		draw_line(Vector2(0, -20), hand, Color(0.18, 0.2, 0.28), 4.0)
		draw_line(Vector2(0, -20), hand, Color(0.55, 0.62, 0.72), 2.0)


## One of them has remembered: the others stop where they are and turn to look.
func _on_one_freed() -> void:
	if _line == &"" or not is_inside_tree():
		return
	var spoke: bool = false
	for node: Node in get_tree().get_nodes_in_group(_line):
		var other: HollowTownsfolk = node as HollowTownsfolk
		if other == null or other == self or other.is_dead():
			continue
		other.look_back(global_position)
		if not spoke:
			spoke = true
			WorldText.over(other, tr(&"PROCESSION_LOOKS_BACK"), MEMORY_COLOR, 2.4)


func look_back(at: Vector2) -> void:
	if is_dead() or is_shattered():
		return
	_cancel_attack()
	_look_at = at
	_look_left = LOOK_BACK_TIME
	velocity = Vector2.ZERO
	if state in [State.WINDUP, State.ATTACK, State.RECOVER]:
		_change_state(State.CHASE)


func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	if _stand_and_look(delta):
		return
	if can_see_target(wake_radius):
		_notice_target()
		return
	if not _calm or march_distance <= 0.0:
		return
	velocity = march_direction * march_speed
	_marched += march_speed * delta
	if _marched >= march_distance or is_on_wall():
		_marched = 0.0
		march_direction = -march_direction


func _process_chase(delta: float) -> void:
	if _stand_and_look(delta):
		return
	super._process_chase(delta)
	velocity += _elbow_room()


func _stand_and_look(delta: float) -> bool:
	if _look_left <= 0.0:
		return false
	_look_left -= delta
	velocity = Vector2.ZERO
	return true


func _update_facing() -> void:
	if _look_left > 0.0 and state in [State.IDLE, State.CHASE]:
		face(_look_at - global_position)
		return
	super._update_facing()


## A9: once awake they press on her side by side instead of standing inside each other.
func _elbow_room() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	if _line == &"" or velocity == Vector2.ZERO:
		return push
	for node: Node in get_tree().get_nodes_in_group(_line):
		var other: HollowTownsfolk = node as HollowTownsfolk
		if other == null or other == self or other.is_dead():
			continue
		var apart: Vector2 = global_position - other.global_position
		if apart.length() < ELBOW_DISTANCE:
			var away: Vector2 = apart.normalized() if apart != Vector2.ZERO else Vector2.from_angle(float(get_index()))
			push += away * (1.0 - apart.length() / ELBOW_DISTANCE)
	return push.limit_length(1.0) * ELBOW_SPEED


func _change_state(new_state: State) -> void:
	super._change_state(new_state)
	if new_state == State.IDLE:
		_calm = true
	elif _calm:
		_wake_line()


## The whole line turns on Maren.
func _wake_line() -> void:
	_calm = false
	if _line == &"" or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(_line):
		var other: HollowTownsfolk = node as HollowTownsfolk
		if other != null and other != self and other.is_calm() and not other.is_dead():
			other.join_fight(target)


func join_fight(enemy_target: Node2D) -> void:
	if enemy_target == null or not is_instance_valid(enemy_target):
		return
	target = enemy_target
	_calm = false
	_notice_target()
