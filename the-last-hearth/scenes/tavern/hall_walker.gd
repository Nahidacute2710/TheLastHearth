class_name HallWalker
extends RefCounted
## D7: takes one person through the hall on HallRoads without walking through anybody. Whoever is in
## the way makes them wait a moment, then look for a way round. Maren counts as somebody too: people
## go round her, never the other way.

const GROUP: StringName = &"hall_people"
## Two people closer than this are bumping into each other.
const GAP: float = 13.0
const SHOULDERS: float = 8.0
const BRUSH: float = 10.0
## A neighbour at the same table is no obstacle for sitting down.
const AT_THE_SEAT: float = 30.0
const PATIENCE: float = 0.35
const GIVE_UP: float = 6.0
## Nobody waits for Maren that long: she may stand in the doorway all morning.
const PAST_HER: float = 1.2
## Once pushing past, so long: enough to be through.
const PUSH_FOR: float = 0.7

## Times somebody had to squeeze past after all (tests want 0).
static var squeezed: int = 0

var way: PackedVector2Array = []
var heading: Vector2 = Vector2.DOWN
## Standing still because somebody is in the way.
var waiting: bool = false

var _who: Node2D
var _goal: Vector2 = Vector2.ZERO
var _then: PackedVector2Array = []
var _held: float = 0.0
var _held_in_all: float = 0.0
var _push_left: float = 0.0
var _by_her: bool = false


func _init(who: Node2D) -> void:
	_who = who
	who.add_to_group(GROUP)


## Sets off for `goal`; `then` are points after it that lie off the roads (the threshold). Global.
func go(goal: Vector2, then: PackedVector2Array = []) -> void:
	_goal = goal
	_then = then
	_held = 0.0
	_held_in_all = 0.0
	_push_left = 0.0
	way = _plan(false)


func stop() -> void:
	way = []
	waiting = false


func is_walking() -> bool:
	return not way.is_empty()


## One frame further. True when the way is done.
func step(delta: float, speed: float) -> bool:
	if way.is_empty():
		return true
	heading = _who.global_position.direction_to(way[0]) if _who.global_position.distance_to(way[0]) > 0.5 else heading
	_push_left -= delta
	waiting = _push_left <= 0.0 and _somebody_ahead()
	if waiting:
		_held += delta
		_held_in_all += delta
		if _held_in_all >= (PAST_HER if _by_her else GIVE_UP):
			squeezed += 0 if _by_her else 1
			_held_in_all = 0.0
			_push_left = PUSH_FOR
			waiting = false
		elif _held >= PATIENCE + 0.09 * (_who.get_instance_id() % 7):  # not both at the same moment
			_held = 0.0
			way = _plan(true)
			return way.is_empty()
		else:
			return false
	else:
		_held = 0.0
		_held_in_all = maxf(_held_in_all - delta * 0.5, 0.0)
	var left: float = speed * delta
	while left > 0.0 and not way.is_empty():
		var part: float = minf(left, _who.global_position.distance_to(way[0]))
		_who.global_position = _who.global_position.move_toward(way[0], part)
		left -= maxf(part, 0.01)
		if _who.global_position.is_equal_approx(way[0]):
			way.remove_at(0)
	return way.is_empty()


func _somebody_ahead() -> bool:
	for other: Node2D in _others():
		var to_them: Vector2 = other.global_position - _who.global_position
		if to_them.length() >= GAP or to_them.dot(heading) <= 0.0:
			continue
		# The road leads past them, a shoulder's width to the side (BUG-041: waited for a seated guest).
		if absf(to_them.cross(heading)) >= BRUSH:
			continue
		var mine: float = _who.global_position.distance_to(_goal)
		if mine < AT_THE_SEAT and _then.is_empty():
			continue
		# At a crowded door the nearest goes first.
		if not _then.is_empty() and mine < other.global_position.distance_to(_goal) and to_them.length() > SHOULDERS:
			continue
		_by_her = other is Player
		return true
	return false


## `round_all`: also round those who are walking themselves.
func _plan(round_all: bool) -> PackedVector2Array:
	var avoid: PackedVector2Array = []
	for other: Node2D in _others():
		if round_all or not other.has_method(&"is_walking") or not other.call(&"is_walking"):
			avoid.append(other.global_position)
	var out: PackedVector2Array = HallRoads.of(_who).way(_who.global_position, _goal, avoid)
	out.append_array(_then)
	return out


func _others() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node: Node in _who.get_tree().get_nodes_in_group(GROUP):
		var other: Node2D = node as Node2D
		if other != _who and other.is_visible_in_tree() and other.modulate.a > 0.3:
			out.append(other)
	var maren: Node2D = _who.get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if maren != null:
		out.append(maren)
	return out
