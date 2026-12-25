class_name EnemyMove
extends RefCounted
## One move of an enemy (D1, COMBAT_V2.md §5): when it may be used, how it is announced, how long
## each part lasts. MoveRunner picks and runs it; what it does is in the callables (without `strike`
## it simply hits whoever stands in its warning shape).
## Built with short chained calls: EnemyMove.make(&"chop", 0.6).near(0, 24).arc(26, 50).hurts(1, 140)

enum Shape { NONE, CIRCLE, ARC, LANE, RING }

var id: StringName = &""
var windup: float = 0.6
var active: float = 0.12
var recover: float = 0.6
## Distance to the target it is used at (px).
var reach_min: float = 0.0
var reach_max: float = 24.0
var weight: float = 1.0
## Same move at most this many times in a row.
var max_repeat: int = 2
## Seconds before it can be picked again.
var cooldown: float = 0.0
var needs_sight: bool = true
## A guard does not stop it (violet).
var violet: bool = false
## Move that follows at once, without a rest between them.
var next: StringName = &""
## Same pose, no glint, no hit.
var feint: bool = false
## D3: harms nobody by itself (calls, writes, steps away): no glint, so nobody braces for nothing.
var harmless: bool = false
## Trick of Maren's this move answers (HabitMemory): picked first once the enemy is wary of it.
var answers: StringName = &""
## `func(read: MarenRead) -> float`: weight factor for the situation; 0 = not now.
var liking: Callable = Callable()

var shape: Shape = Shape.NONE
## CIRCLE, ARC, RING: radius. LANE: length.
var size: float = 24.0
## ARC: half angle (degrees). LANE: half width. RING: inner safe radius.
var spread: float = 45.0
## Centre of the shape ahead of the feet (px).
var ahead: float = 0.0
var damage: int = 1
var knockback: float = 140.0
## Share of the wind-up during which the aim still follows Maren.
var track: float = 0.55
var sfx: StringName = &""

## wind(ratio), strike(), run(delta), finish(): all optional.
var on_begin: Callable = Callable()
var on_wind: Callable = Callable()
var on_strike: Callable = Callable()
var on_run: Callable = Callable()
var on_finish: Callable = Callable()


static func make(move_id: StringName, windup_time: float, active_time: float = 0.12, recover_time: float = 0.6) -> EnemyMove:
	var move: EnemyMove = EnemyMove.new()
	move.id = move_id
	move.windup = windup_time
	move.active = active_time
	move.recover = recover_time
	return move


func near(from: float, to: float) -> EnemyMove:
	reach_min = from
	reach_max = to
	return self


func weighs(value: float, wait: float = 0.0, repeat: int = 2) -> EnemyMove:
	weight = value
	cooldown = wait
	max_repeat = repeat
	return self


func hurts(amount: int, push: float) -> EnemyMove:
	damage = amount
	knockback = push
	return self


func circle(radius: float, forward: float = 0.0) -> EnemyMove:
	shape = Shape.CIRCLE
	size = radius
	ahead = forward
	return self


func arc(radius: float, half_angle: float) -> EnemyMove:
	shape = Shape.ARC
	size = radius
	spread = half_angle
	return self


func lane(length: float, half_width: float) -> EnemyMove:
	shape = Shape.LANE
	size = length
	spread = half_width
	return self


func ring(radius: float, safe_radius: float) -> EnemyMove:
	shape = Shape.RING
	size = radius
	spread = safe_radius
	return self


func unblockable() -> EnemyMove:
	violet = true
	return self


func fake() -> EnemyMove:
	feint = true
	return self


func quiet() -> EnemyMove:
	harmless = true
	return self


func then(id_of_next: StringName) -> EnemyMove:
	next = id_of_next
	return self


func answering(trick: StringName) -> EnemyMove:
	answers = trick
	return self


func when(rule: Callable) -> EnemyMove:
	liking = rule
	return self


func aims(until: float) -> EnemyMove:
	track = until
	return self


func sounds(id_of_sound: StringName) -> EnemyMove:
	sfx = id_of_sound
	return self


func blind() -> EnemyMove:
	needs_sight = false
	return self


func begins(what: Callable) -> EnemyMove:
	on_begin = what
	return self


func winds(what: Callable) -> EnemyMove:
	on_wind = what
	return self


func strikes(what: Callable) -> EnemyMove:
	on_strike = what
	return self


func runs(what: Callable) -> EnemyMove:
	on_run = what
	return self


func finishes(what: Callable) -> EnemyMove:
	on_finish = what
	return self


## True when a body of `body` px radius at `offset` from the attacker's feet is inside the shape.
func covers(offset: Vector2, aim: Vector2, body: float = 5.0) -> bool:
	match shape:
		Shape.CIRCLE:
			return offset.distance_to(aim * ahead) <= size + body
		Shape.ARC:
			var far: float = offset.length()
			if far > size + body:
				return false
			return far <= body + 3.0 or absf(rad_to_deg(aim.angle_to(offset))) <= spread + rad_to_deg(asin(minf(body / far, 1.0)))
		Shape.LANE:
			var along: float = offset.dot(aim)
			return along >= -body and along <= size + body and absf(offset.dot(aim.orthogonal())) <= spread + body
		Shape.RING:
			return offset.length() <= size + body and offset.length() >= spread - body
	return false
