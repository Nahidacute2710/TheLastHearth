class_name MoveRunner
extends RefCounted
## Picks and runs the moves of one enemy (D1, COMBAT_V2.md §5). The enemy calls chase() while it sees
## its target and tick() while attacking.
## - Choosing: moves whose distance fits, weighted by what Maren is doing (MarenRead), never the
##   same one more than max_repeat times; one that answers a trick the enemy is wary of comes first.
## - Turns: when two others already attack (AttackDirector) it circles and trades places.

signal started(move: EnemyMove)
signal landed(move: EnemyMove, hit: bool)

const REST_NEAR: float = 58.0
const REST_FAR: float = 88.0
const ANSWER_FACTOR: float = 8.0
const FEINT_RECOVER: float = 0.3
const LINK_PAUSE: float = 0.08

var enemy: Enemy = null
var moves: Array[EnemyMove] = []
var current: EnemyMove = null
var aim: Vector2 = Vector2.RIGHT
var telegraph: MoveTelegraph = null
## Walks to this distance when no move fits (px); 0 = straight at her.
var stand_at: float = 0.0
## Pause between two of its moves when it fights alone (s).
var breath: float = 0.0
## Speed-up of every wind-up (phases): 0.85 = 15 % shorter.
var tempo: float = 1.0
## Tests and the capture tool: this move next, whatever the situation.
var forced: StringName = &""
var _encore: StringName = &""
var history: Array[StringName] = []

var _cooling: Dictionary[StringName, float] = {}
var _wait: float = 0.0
var _ease: float = 0.0
var _orbit: float = 1.0
var _orbit_time: float = 0.0
var _struck: bool = false


func _init(who: Enemy, list: Array[EnemyMove]) -> void:
	enemy = who
	moves = list
	telegraph = MoveTelegraph.new()
	telegraph.name = "MoveTelegraph"
	who.add_child(telegraph)
	_orbit = 1.0 if randf() < 0.5 else -1.0


func get_move(id: StringName) -> EnemyMove:
	for move: EnemyMove in moves:
		if move.id == id:
			return move
	return null


func cool(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	for id: StringName in _cooling.keys():
		_cooling[id] -= delta
		if _cooling[id] <= 0.0:
			_cooling.erase(id)


func rest(seconds: float) -> void:
	_wait = maxf(_wait, seconds)


## D6: a blow of this fight has just landed. The phrase ends there (no linked second blow) and the
## next move waits this much longer, counted from when this one is over.
func let_up(seconds: float) -> void:
	_ease = maxf(_ease, seconds)
	if current == null:
		rest(seconds)
		_ease = 0.0


## This one next, as soon as its turn comes, whatever the distance; `encore` right after it.
func queue(id: StringName, encore: StringName = &"") -> void:
	forced = id
	_encore = encore


func chase(_delta: float) -> void:
	var read: MarenRead = MarenRead.of(enemy)
	if forced != &"":
		var ordered: EnemyMove = get_move(forced)
		forced = _encore
		_encore = &""
		if ordered != null:
			start(ordered)
			return
	if _wait <= 0.0 and AttackDirector.may_attack(enemy):
		var move: EnemyMove = choose(read)
		if move != null:
			start(move)
			return
		approach(read)
		return
	circle(read)


## Weighted choice among the moves that fit now; null when none does.
func choose(read: MarenRead) -> EnemyMove:
	var fits: Array[EnemyMove] = []
	var weights: Array[float] = []
	var total: float = 0.0
	var sees: bool = enemy.can_see_target(enemy.data.lose_interest_radius)
	for move: EnemyMove in moves:
		if move.reach_min == INF or read.distance < move.reach_min or read.distance > move.reach_max or _cooling.has(move.id):
			continue
		if move.needs_sight and not sees:
			continue
		if _repeats(move.id) >= move.max_repeat:
			continue
		var value: float = move.weight
		if move.liking.is_valid():
			value *= float(move.liking.call(read))
		if move.answers != &"" and enemy.crack != null:
			if enemy.crack.habits.is_wary(move.answers):
				value = maxf(value, 1.0) * ANSWER_FACTOR
				enemy.crack.show_wary()
		if value <= 0.0:
			continue
		fits.append(move)
		weights.append(value)
		total += value
	if fits.is_empty():
		return null
	var pick: float = randf() * total
	for i: int in fits.size():
		pick -= weights[i]
		if pick <= 0.0:
			return fits[i]
	return fits.back()


func _repeats(id: StringName) -> int:
	var count: int = 0
	for i: int in range(history.size() - 1, -1, -1):
		if history[i] != id:
			break
		count += 1
	return count


func start(move: EnemyMove) -> void:
	# D2: whatever the last one still showed goes out first, however this one came to start.
	if current != null and current != move:
		cancel()
	enemy.clear_warnings()
	current = move
	history.append(move.id)
	if history.size() > 12:
		history.pop_front()
	if move.cooldown > 0.0:
		_cooling[move.id] = move.cooldown
	_struck = false
	_track(1.0)
	enemy.begin_move(move)
	telegraph.show_move(move, aim)
	if move.sfx != &"":
		EventBus.sfx_requested.emit(move.sfx)
	if move.on_begin.is_valid():
		move.on_begin.call()
	started.emit(move)


## Turns the aim toward the target (at once with `share` 1).
func _track(share: float) -> void:
	if enemy.target == null or not is_instance_valid(enemy.target):
		return
	var to: Vector2 = enemy.global_position.direction_to(enemy.target.global_position)
	if to != Vector2.ZERO:
		aim = to if share >= 1.0 else Vector2.from_angle(lerp_angle(aim.angle(), to.angle(), share))


func windup_time() -> float:
	return (current.windup if current != null else enemy.data.windup_time) * tempo


## WINDUP, ATTACK, RECOVER, STUNNED of the enemy. `time` = seconds in the state.
func tick(delta: float, time: float) -> void:
	if current == null:
		enemy.velocity = Vector2.ZERO
		if enemy.state != Enemy.State.RECOVER or time >= enemy.data.attack_recover_time:
			enemy.end_move()
		return
	match enemy.state:
		Enemy.State.WINDUP:
			enemy.velocity = Vector2.ZERO
			var ratio: float = time / maxf(windup_time(), 0.01)
			if ratio < current.track:
				_track(minf(delta * 12.0, 1.0))
				enemy.face(aim)
			telegraph.set_progress(ratio, aim)
			if current.on_wind.is_valid():
				current.on_wind.call(ratio)
			if ratio >= 1.0:
				_land()
		Enemy.State.ATTACK:
			enemy.velocity = Vector2.ZERO
			if current.on_run.is_valid():
				current.on_run.call(delta)
			# What it ran into may have ended the move (parried, bound, blown up).
			if current != null and time >= current.active and enemy.state == Enemy.State.ATTACK:
				finish()
		_:
			enemy.velocity = enemy.velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			var link: EnemyMove = get_move(current.next) if current.next != &"" and _ease <= 0.0 else null
			if link != null and time >= LINK_PAUSE:
				current = null
				enemy.end_move()
				start(link)
				return
			if time >= (FEINT_RECOVER if current.feint else current.recover):
				_wait = breath * randf_range(0.7, 1.3) + _ease
				_ease = 0.0
				if AttackDirector.busy_around(enemy) >= 1 or AttackDirector.allies_of(enemy, 160.0).size() >= 2:
					_wait = maxf(_wait, randf_range(0.5, 1.1))
				current = null
				enemy.end_move()


func _land() -> void:
	if current.feint:
		telegraph.clear()
		enemy.go_to_recover()
		return
	telegraph.land()
	enemy.go_to_strike()
	if current.on_strike.is_valid():
		current.on_strike.call()
	elif current.shape != EnemyMove.Shape.NONE and not current.on_run.is_valid():
		# D2: a move that travels hits what it touches, not its whole path at once.
		land_shape()


## Ends the striking part early (a dash that arrived).
func finish() -> void:
	if current == null:
		return
	if current.on_finish.is_valid():
		current.on_finish.call()
	if enemy.state == Enemy.State.ATTACK:
		enemy.go_to_recover()


func cancel() -> void:
	telegraph.clear()
	enemy.clear_warnings()
	if current != null and current.on_finish.is_valid() and enemy.state == Enemy.State.ATTACK:
		current.on_finish.call()
	current = null


## The current move strikes everyone in its warning shape. A parry may end the move meanwhile.
func land_shape() -> bool:
	var move: EnemyMove = current
	var hit: bool = hit_shape(move)
	landed.emit(move, hit)
	return hit


## Hits every victim inside `move`'s shape once. True when Maren (or what she left) was there.
func hit_shape(move: EnemyMove) -> bool:
	var any: bool = false
	for victim: Node2D in victims():
		if move.covers(victim.global_position - enemy.global_position, aim):
			any = strike(victim, move.damage, move.knockback) or any
	return any


## For moves that travel: hits a victim within `radius` of the enemy, once per move.
func hit_touching(radius: float) -> bool:
	if _struck or current == null:
		return false
	for victim: Node2D in victims():
		if victim.global_position.distance_to(enemy.global_position) <= radius + 5.0:
			_struck = strike(victim, current.damage, current.knockback) or _struck
			if enemy.state != Enemy.State.ATTACK:
				return _struck
	return _struck


func strike(victim: Node2D, damage: int, push: float, from: Vector2 = Vector2.INF) -> bool:
	var hurtbox: HurtboxComponent = hurtbox_of(victim)
	if hurtbox == null:
		return false
	var origin: Vector2 = enemy.global_position if from == Vector2.INF else from
	var away: Vector2 = origin.direction_to(victim.global_position)
	return hurtbox.receive_hit(damage, (away if away != Vector2.ZERO else aim) * push, enemy, enemy.blow_effects())


## Maren, the target and any Memory Shade.
func victims() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in enemy.get_tree().get_nodes_in_group(group):
			if node is Node2D and not node.is_queued_for_deletion():
				found.append(node as Node2D)
	if enemy.target != null and is_instance_valid(enemy.target) and not found.has(enemy.target):
		found.append(enemy.target)
	return found


static func hurtbox_of(body: Node2D) -> HurtboxComponent:
	if body.has_method(&"get_hurtbox"):
		return body.call(&"get_hurtbox") as HurtboxComponent
	for child: Node in body.get_children():
		if child is HurtboxComponent:
			return child as HurtboxComponent
	return null


## No move fits: close in (or back off) to where one does.
func approach(read: MarenRead) -> void:
	if stand_at > 0.0 and read.distance < stand_at * 0.75:
		enemy.walk_to(enemy.global_position - read.toward * 32.0, enemy.data.move_speed)
	elif stand_at > 0.0 and read.distance <= stand_at * 1.15:
		_go_round(read, stand_at)
	else:
		enemy.walk_to(enemy.last_seen_position, enemy.data.move_speed)


## Not its turn: round her at a distance, away from the nearest other one that waits.
func circle(read: MarenRead) -> void:
	_go_round(read, clampf(maxf(read.distance, stand_at * 0.9), REST_NEAR, maxf(REST_FAR, stand_at)))


func _go_round(read: MarenRead, radius: float) -> void:
	_orbit_time -= enemy.get_physics_process_delta_time()
	if _orbit_time <= 0.0 or enemy.is_on_wall():
		_orbit_time = randf_range(1.2, 2.6)
		if enemy.is_on_wall():
			_orbit = -_orbit
		else:
			var near: Array[Enemy] = AttackDirector.allies_of(enemy, 60.0)
			if not near.is_empty():
				var other: Vector2 = near[0].global_position - enemy.last_seen_position
				_orbit = -signf((-read.toward).angle_to(other)) if other != Vector2.ZERO else _orbit
				_orbit = 1.0 if _orbit == 0.0 else _orbit
	var spot: Vector2 = enemy.last_seen_position + (-read.toward).rotated(_orbit * 0.5) * radius
	enemy.walk_to(spot, enemy.data.move_speed * 0.8)
