class_name FuseChain
extends Node2D
## C3 playtest (owner 2026-12-12), Hollow Demolisher phase 2: `barrels` powder barrels fanned out
## around a hub, each on its own side fuse, and one MAIN fuse (pale blue, thicker) from the
## Demolisher to the hub. The spark burns the main fuse first (`main_share` of `burn_time`), then
## every side fuse at once. Cut the main fuse while it burns → the whole chain goes out (`cut`).
## Cut a side fuse → only that barrel stays quiet. When every side fuse is gone, `finished` gives
## the spots of the barrels that blew up. Drawn by its FuseLine children (placeholder).

signal cut
signal finished(spots: Array[Vector2])

const MAIN_COLOR: Color = Color(0.55, 0.85, 1.0)
const FAN_DEGREES: float = 140.0

var barrels: int = 5
var burn_time: float = 4.0
var main_share: float = 0.55
## Hub → barrel (px).
var spread: float = 40.0
var stamp_time: float = 1.0
var player: Node2D = null
var main: FuseLine = null
var sides: Array[FuseLine] = []

var _blasts: Array[Vector2] = []
var _done: bool = false


## Lays it: main fuse from `from` to `hub`, the barrels fanned out beyond the hub along `toward`.
func lay(parent: Node, from: Vector2, hub: Vector2, toward: Vector2) -> void:
	parent.add_child(self)
	global_position = hub
	main = _make_fuse(from, from.direction_to(hub), from.distance_to(hub), 0, burn_time * main_share)
	main.fuse_color = MAIN_COLOR
	main.fuse_width = 2.0
	main.cut.connect(_on_main_cut)
	main.burnt.connect(_on_main_burnt)
	for i: int in barrels:
		var t: float = 0.5 if barrels <= 1 else float(i) / float(barrels - 1)
		var angle: float = toward.angle() + deg_to_rad(lerpf(-FAN_DEGREES * 0.5, FAN_DEGREES * 0.5, t))
		var side: FuseLine = _make_fuse(hub, Vector2.from_angle(angle), spread, 1, burn_time * (1.0 - main_share))
		side.lit = false
		side.cut.connect(_on_side_cut.bind(side))
		side.burnt.connect(_on_side_burnt.bind(side))
		sides.append(side)


func is_done() -> bool:
	return _done


## Side fuses still waiting (freed ones dropped first, BUG-002).
func get_sides() -> Array[FuseLine]:
	var alive: Array[FuseLine] = []
	for side: FuseLine in sides:
		if is_instance_valid(side) and not side.is_queued_for_deletion():
			alive.append(side)
	sides = alive
	return alive


## Every barrel that could still blow up (tests, bot).
func barrel_positions() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for side: FuseLine in get_sides():
		spots.append_array(side.barrel_positions())
	return spots


func _make_fuse(from: Vector2, direction: Vector2, length: float, barrel_count: int, seconds: float) -> FuseLine:
	var fuse: FuseLine = FuseLine.new()
	fuse.length = maxf(length, 4.0)
	fuse.direction = direction if direction != Vector2.ZERO else Vector2.DOWN
	fuse.barrels = barrel_count
	fuse.burn_time = seconds
	fuse.stamp_time = stamp_time
	fuse.player = player
	add_child(fuse)
	fuse.global_position = from
	return fuse


func _on_main_cut() -> void:
	if _done:
		return
	_done = true
	cut.emit()
	queue_free()


func _on_main_burnt() -> void:
	if main != null and is_instance_valid(main):
		main.visible = false
	for side: FuseLine in get_sides():
		side.lit = true


func _on_side_cut(side: FuseLine) -> void:
	EventBus.sfx_requested.emit(&"rope_snap")
	side.queue_free()
	_check_end()


func _on_side_burnt(side: FuseLine) -> void:
	_blasts.append_array(side.barrel_positions())
	side.queue_free()
	_check_end()


func _check_end() -> void:
	if _done or not get_sides().is_empty():
		return
	_done = true
	finished.emit(_blasts)
	queue_free()
