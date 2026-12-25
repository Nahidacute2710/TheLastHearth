extends RefCounted
## D1: what a player's hands do against any creature with a MoveRunner, whatever the fight: guard,
## parry, dodge or walk out of the warned shape (violet ones are never guarded), turn missiles, raise
## the lantern to shattered ones, use the skills and the lunch box. The rest (whom to hit, where to
## walk) stays with the tactics that call think(). Acts only through BotInput.
## Loaded at runtime (never preloaded by a SceneTree script: it types game classes).

## Chances per warned blow. What is left over is a blow the player fails to answer.
const ANSWERS: Dictionary = {
	&"good": {"parry": 0.4, "guard": 0.22, "dodge": 0.32, "jitter": 0.03, "feint": 0.1, "skills": 0.9, "relight": 0.95, "eat_hp": 2},
	&"normal": {"parry": 0.16, "guard": 0.34, "dodge": 0.32, "jitter": 0.07, "feint": 0.55, "skills": 0.6, "relight": 0.85, "eat_hp": 2},
	&"poor": {"parry": 0.03, "guard": 0.3, "dodge": 0.27, "jitter": 0.12, "feint": 1.0, "skills": 0.3, "relight": 0.6, "eat_hp": 1},
}
const PARRY_AT: float = 0.08
const DODGE_AT: float = 0.14
const GUARD_AT: float = 0.35
const ROCK_AT: float = 0.2
const RELIGHT_SEEK: float = 110.0
const SKILL_RANGE: float = 72.0
const SKILL_PAUSE: float = 2.5
const LOW_STANCE: float = 30.0

var time: float = 0.0
## What was done how often (report).
var counts: Dictionary[String, int] = {"parry": 0, "guard": 0, "dodge": 0, "relight": 0, "skill": 0, "lunch": 0, "feint": 0}

var _input: RefCounted = null
var _rng: RandomNumberGenerator = null
var _style: Dictionary = {}
var _odds: Dictionary = {}
## Enemy id -> {"move", "answer", "jitter", "done"} for the wind-up it is in.
var _warned: Dictionary = {}
var _missiles: Dictionary = {}
var _spots_seen: Dictionary = {}
var _guard_until: float = -1.0
var _guard_from: Node2D = null
var _next_skill: float = 1.0
var _relight_rolls: Dictionary = {}
var _relight_tap: float = 0.0


func _init(input_ref: RefCounted, rng_ref: RandomNumberGenerator, style: Dictionary, style_name: StringName) -> void:
	_input = input_ref
	_rng = rng_ref
	_style = style
	_odds = ANSWERS.get(style_name, ANSWERS[&"normal"])


## One frame. True when the hands are busy with this and the caller should do nothing else.
## `walk` is called as walk(to: Vector2) to reach a shattered creature.
func think(player: Player, walk: Callable, delta: float) -> bool:
	time += delta
	if player.get_relight() != null and player.get_relight().is_active():
		_input.call(&"stop")
		return true
	if _answer_blows(player) or _answer_missiles(player):
		return true
	if _leave_spots(player) or _leave_burst(player):
		return true
	if time < _guard_until:
		_input.call(&"stop")
		if is_instance_valid(_guard_from):
			_input.call(&"point_world", _guard_from.global_position + Vector2(0, -6))
		return true
	if bool(_input.call(&"is_held", &"guard")):
		_input.call(&"release", &"guard")
	if _relight(player, walk):
		return true
	_use_skills(player)
	return _eat(player)


func release() -> void:
	_input.call(&"release", &"guard")
	_guard_until = -1.0


# --- blows ---------------------------------------------------------------------------------------

func _answer_blows(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.moves == null or enemy.is_dead():
			continue
		var id: int = enemy.get_instance_id()
		var move: EnemyMove = enemy.moves.current
		if move == null or enemy.state != Enemy.State.WINDUP:
			_warned.erase(id)
			if move != null and enemy.state == Enemy.State.ATTACK and move.violet and move.active > 0.3 and _is_in_danger(player, enemy, move):
				_input.call(&"release", &"guard")
				_input.call(&"move", _way_out(player, enemy, move))  # a breath goes on: out of it
				return true
			continue
		var plan: Dictionary = _warned.get(id, {})
		if plan.is_empty() or plan["move"] != move:
			plan = {"move": move, "answer": _choose(player, move), "jitter": _rng.randf_range(-1.0, 1.0) * float(_odds["jitter"]), "seen": time, "done": false}
			_warned[id] = plan
		if bool(plan["done"]) or plan["answer"] == &"" or time - float(plan["seen"]) < float(_style["react"]):
			continue
		if not _is_in_danger(player, enemy, move):
			continue
		var left: float = enemy.moves.windup_time() - float(enemy.get(&"_state_time")) + float(plan["jitter"])
		if move.shape == EnemyMove.Shape.LANE and move.active > 0.3:  # a charge: until he gets here
			left += move.active * player.global_position.distance_to(enemy.global_position) / maxf(move.size, 1.0)
		if _answer(player, enemy, move, plan, left):
			return true
	return false


func _choose(player: Player, move: EnemyMove) -> StringName:
	if move.feint and _rng.randf() > float(_odds["feint"]):
		return &""
	var roll: float = _rng.randf()
	if move.violet:
		return &"dodge" if roll < float(_style["dodge"]) else &""
	if roll < float(_odds["parry"]):
		return &"parry"
	roll -= float(_odds["parry"])
	if roll < float(_odds["guard"]):
		return &"guard" if player.get_guard().stance > LOW_STANCE else &"dodge"
	roll -= float(_odds["guard"])
	return &"dodge" if roll < float(_odds["dodge"]) else &""


## The warned shape covers Maren (or she stands where a travelling blow would go).
func _is_in_danger(player: Player, enemy: Enemy, move: EnemyMove) -> bool:
	var offset: Vector2 = player.global_position - enemy.global_position
	if move.shape != EnemyMove.Shape.NONE:
		return move.covers(offset, enemy.moves.aim, 9.0)
	if move.feint:
		return offset.length() < 90.0
	return false


func _answer(player: Player, enemy: Enemy, move: EnemyMove, plan: Dictionary, left: float) -> bool:
	match plan["answer"]:
		&"parry":
			if left > PARRY_AT:
				return false
			_raise(enemy, 0.22)
			counts["parry"] += 1
		&"guard":
			if left > GUARD_AT:
				return false
			_raise(enemy, left + 0.2)
			counts["guard"] += 1
		_:
			if left > DODGE_AT:
				return false
			_input.call(&"release", &"guard")
			_input.call(&"move", _way_out(player, enemy, move))
			_input.call(&"tap", &"dodge")
			counts["dodge"] += 1
	if move.feint:
		counts["feint"] += 1
	plan["done"] = true
	return true


func _raise(from: Node2D, seconds: float) -> void:
	_guard_from = from
	_guard_until = time + seconds
	_input.call(&"stop")
	_input.call(&"release", &"attack")
	_input.call(&"point_world", from.global_position + Vector2(0, -6))
	_input.call(&"press", &"guard")


func _way_out(player: Player, enemy: Enemy, move: EnemyMove) -> Vector2:
	var offset: Vector2 = player.global_position - enemy.global_position
	var aim: Vector2 = enemy.moves.aim
	var side: float = signf(offset.dot(aim.orthogonal()))
	if side == 0.0:
		side = 1.0 if _rng.randf() < 0.5 else -1.0
	match move.shape:
		EnemyMove.Shape.LANE:
			return aim.orthogonal() * side
		EnemyMove.Shape.ARC:
			return (offset.normalized() + aim.orthogonal() * side).normalized()
		EnemyMove.Shape.RING:
			return -offset if offset.length() < (move.size + move.spread) * 0.5 else offset
		_:
			var from_center: Vector2 = offset - aim * move.ahead
			return from_center if from_center.length() > 1.0 else aim.orthogonal() * side


## Lit kegs and sticks, burning floor, falling rocks, the row of a cart: walk off them once seen.
func _leave_spots(player: Player) -> bool:
	var worst: Node2D = null
	var worst_gap: float = 6.0
	for group: StringName in [&"danger_spots", PowderKeg.GROUP, TripMine.GROUP]:
		for node: Node in player.get_tree().get_nodes_in_group(group):
			var spot: Node2D = node as Node2D
			if spot.has_method(&"gap_to"):
				var off: float = float(spot.call(&"gap_to", player.global_position))
				if off < worst_gap and _noticed(spot):
					worst_gap = off
					worst = spot
				continue
			var radius: float = _spot_radius(spot)
			if radius <= 0.0 or not _noticed(spot):
				continue
			var gap: float = absf(player.global_position.y - (spot as OreCartRun).y) if spot is OreCartRun else spot.global_position.distance_to(player.global_position)
			if gap - radius < worst_gap:
				worst_gap = gap - radius
				worst = spot
	if worst == null:
		return false
	var away: Vector2 = player.global_position - worst.global_position
	if worst.has_method(&"way_out"):
		away = worst.call(&"way_out", player.global_position)
	if worst is OreCartRun:
		away = Vector2(0, signf(player.global_position.y - (worst as OreCartRun).y + 0.01))
	if player.is_on_wall():
		away = away.orthogonal()
	_input.call(&"release", &"guard")
	_input.call(&"move", away if away != Vector2.ZERO else Vector2.RIGHT)
	return true


func _spot_radius(spot: Node2D) -> float:
	if spot is PowderKeg:
		return PowderKeg.RADIUS if (spot as PowderKeg).is_lit() else 0.0
	if spot is TripMine:
		return TripMine.RADIUS if (spot as TripMine).is_triggered() else 0.0
	if spot is DynamiteStick:
		return DynamiteStick.RADIUS if (spot as DynamiteStick).is_lying() else 0.0
	if spot is OreCartRun:
		return 14.0
	return float(spot.get(&"radius"))


func _noticed(spot: Node2D) -> bool:
	var id: int = spot.get_instance_id()
	if not _spots_seen.has(id):
		_spots_seen[id] = time if _rng.randf() < maxf(float(_style["dodge"]), 0.75) else INF
	return time - float(_spots_seen[id]) >= float(_style["react"])


# --- missiles --------------------------------------------------------------------------------------

func _answer_missiles(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemy_projectile"):
		var rock: Node2D = node as Node2D
		var id: int = rock.get_instance_id()
		if _missiles.get(id, &"new") == &"":
			continue
		var direction: Vector2 = rock.get(&"direction") if rock.get(&"direction") is Vector2 else Vector2.ZERO
		var speed: float = float(rock.get(&"speed")) if rock.get(&"speed") != null else 0.0
		var to_player: Vector2 = player.global_position + Vector2(0, -6) - rock.global_position
		var along: float = to_player.dot(direction)
		if along <= 0.0 or speed <= 0.0 or absf(to_player.dot(direction.orthogonal())) > 12.0:
			continue
		if not _missiles.has(id):
			var roll: float = _rng.randf()
			var parry: float = float(_odds["parry"])
			var guard: float = parry + float(_odds["guard"])
			_missiles[id] = &"parry" if roll < parry else (&"guard" if roll < guard else (&"dodge" if roll < guard + float(_odds["dodge"]) else &""))
			if _missiles[id] == &"":
				continue
		var left: float = along / speed
		var answer: StringName = _missiles[id]
		if left > (PARRY_AT if answer == &"parry" else ROCK_AT):
			continue
		_missiles[id] = &""
		if answer == &"dodge":
			_input.call(&"move", direction.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0))
			_input.call(&"tap", &"dodge")
		else:
			_raise(rock, 0.2 if answer == &"parry" else 0.35)
		counts[String(answer)] += 1
		return true
	return false


# --- lantern, skills, lunch --------------------------------------------------------------------------

func _relight(player: Player, walk: Callable) -> bool:
	var best: Enemy = null
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or not enemy.can_be_relit():
			continue
		var id: int = enemy.get_instance_id()
		var serial: int = enemy.crack.times_shattered if enemy.crack != null else 0
		if (_relight_rolls.get(id, [0, false]) as Array)[0] != serial:
			_relight_rolls[id] = [serial, _rng.randf() < float(_odds["relight"])]
		if not enemy.kneeling and not bool((_relight_rolls[id] as Array)[1]):
			continue
		var distance: float = enemy.global_position.distance_to(player.global_position)
		if (distance < RELIGHT_SEEK or enemy.kneeling) and (best == null or distance < best.global_position.distance_to(player.global_position)):
			best = enemy
	if best == null:
		return false
	if best.global_position.distance_to(player.global_position) > PlayerRelight.RANGE + best.get_body_radius() - 6.0:
		walk.call(best.global_position)
		return true
	_input.call(&"stop")
	if time >= _relight_tap:
		_relight_tap = time + 0.3
		_input.call(&"tap", &"interact")
		counts["relight"] += 1
	return true


## D2: a boss about to throw its ash off: out of the ring, or roll as it lands.
func _leave_burst(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var burst: CrackBurst = node.get_node_or_null(^"CrackBurst") as CrackBurst
		if burst == null:
			continue
		var id: int = burst.get_instance_id()
		if not _spots_seen.has(id):
			_spots_seen[id] = [time, _rng.randf() < float(_style["dodge"]) + float(_odds["guard"])]
		var seen: Array = _spots_seen[id]
		var away: Vector2 = player.global_position - (node as Node2D).global_position
		if not bool(seen[1]) or time - float(seen[0]) < float(_style["react"]) or away.length() > CrackBurst.RADIUS + 8.0:
			continue
		_input.call(&"move", away)
		if CrackBurst.WARN - (time - float(seen[0])) < DODGE_AT:
			_input.call(&"tap", &"dodge")
		return true
	return false


func _use_skills(player: Player) -> void:
	if time < _next_skill or player.get_attack().is_swinging():
		return
	var target: Enemy = _closest(player, SKILL_RANGE)
	if target == null:
		return
	_next_skill = time + SKILL_PAUSE * _rng.randf_range(0.6, 1.4)
	if _rng.randf() > float(_odds["skills"]):
		return
	for slot: int in [2, 1, 0]:
		var action: SkillAction = player.get_skills().get_action(slot)
		if action == null or player.get_skills().get_cooldown(slot) > 0.0 or not GameState.can_afford_warmth(GameState.blessings.skill_cost(action.skill)):
			continue
		_input.call(&"point_world", target.global_position + Vector2(0, -6))
		_input.call(&"tap", StringName("skill_%d" % (slot + 1)))
		counts["skill"] += 1
		return


## A bite from the lunch box when hurt and nobody is close.
func _eat(player: Player) -> bool:
	if player.get_lunch() != null and player.get_lunch().is_eating():
		_input.call(&"stop")
		return true
	if GameState.lunchbox.is_empty() or player.get_health().current_health > int(_odds["eat_hp"]) or not _may_eat(player):
		return false
	_input.call(&"stop")
	_input.call(&"tap", &"lunch")
	counts["lunch"] += 1
	return true


## Nobody close, or the only one close is busy being down, stunned or underground.
func _may_eat(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead():
			continue
		var gap: float = enemy.global_position.distance_to(player.global_position)
		var down: bool = enemy.is_shattered() or enemy.state in [Enemy.State.STUNNED, Enemy.State.RECOVER]
		if gap < (24.0 if down else 90.0) and not (enemy is BroodMother and (enemy as BroodMother).is_hidden()):
			return false
	return true


func _closest(player: Player, reach: float) -> Enemy:
	var best: Enemy = null
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.state == Enemy.State.IDLE:
			continue
		var distance: float = enemy.global_position.distance_to(player.global_position)
		if distance <= reach and (best == null or distance < best.global_position.distance_to(player.global_position)):
			best = enemy
	return best
