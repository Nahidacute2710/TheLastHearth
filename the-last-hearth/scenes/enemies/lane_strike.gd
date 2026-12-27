class_name LaneStrike
extends Node2D
## D2: a straight strip across the floor that is announced, fills up and then hits once (taut chains,
## roots, falling trunks). Lives on the floor, not on the attacker: it lands even if they turn round.
## `picture` draws what lands: &"chain" (default), &"root", &"trunk", &"shade", &"paper", &"fire", &"none".

const REACH_BODY: float = 5.0
const LINGER: float = 0.32

var direction: Vector2 = Vector2.RIGHT
var length: float = 200.0
var half_width: float = 8.0
var fuse: float = 1.0
var damage: int = 1
var push: float = 170.0
var picture: StringName = &"chain"
var sound: StringName = &"whip_snap"
var attacker: Enemy = null
## Set for a strip announced by the wind-up itself: it goes out when that move is broken off.
var tied_to: EnemyMove = null

var _age: float = 0.0
var _landed: bool = false


## A strip through `middle` (global) along `along`, landing after `seconds`.
static func across(who: Enemy, middle: Vector2, along: Vector2, reach: float, seconds: float, look: StringName = &"chain") -> LaneStrike:
	var lane: LaneStrike = LaneStrike.new()
	lane.attacker = who
	lane.direction = along.normalized() if along != Vector2.ZERO else Vector2.RIGHT
	lane.length = reach
	lane.fuse = seconds
	lane.picture = look
	who.get_parent().add_child(lane)
	lane.global_position = middle - lane.direction * reach * 0.5
	return lane


func _ready() -> void:
	add_to_group(&"danger_spots")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


## How far `point` stands from the edge of the strip (negative = on it) and which way is out (bot).
func gap_to(point: Vector2) -> float:
	var offset: Vector2 = point - global_position
	var along: float = offset.dot(direction)
	return maxf(absf(offset.dot(direction.orthogonal())) - half_width, maxf(-along, along - length))


func way_out(point: Vector2) -> Vector2:
	var side: float = (point - global_position).dot(direction.orthogonal())
	return direction.orthogonal() * (1.0 if side >= 0.0 else -1.0)


func has_landed() -> bool:
	return _landed


func _physics_process(delta: float) -> void:
	_age += delta / Difficulty.warning_factor()
	queue_redraw()
	if not _landed:
		if attacker != null and (not is_instance_valid(attacker) or attacker.is_dead() or attacker.kneeling or _broken_off()):
			queue_free()
		elif _age >= fuse:
			_land()
	elif _age >= fuse + LINGER:
		queue_free()


func _broken_off() -> bool:
	return tied_to != null and (attacker.moves == null or attacker.moves.current != tied_to)


func _land() -> void:
	_landed = true
	remove_from_group(&"danger_spots")
	EventBus.sfx_requested.emit(sound)
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body == null or gap_to(body.global_position) > REACH_BODY:
				continue
			var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
			if hurtbox != null:
				hurtbox.receive_hit(damage, way_out(body.global_position) * push, self)
	for i: int in int(length / 34.0):
		SkillFx.sparks(get_parent(), global_position + direction * (17.0 + i * 34.0), Vector2.UP, 2, 50.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, direction.angle())
	if not _landed:
		var ratio: float = clampf(_age / maxf(fuse, 0.01), 0.0, 1.0)
		var strip: Rect2 = Rect2(0, -half_width, length, half_width * 2.0)
		draw_rect(strip, Color(MoveTelegraph.RED, 0.13))
		draw_rect(Rect2(0, -half_width * ratio, length, half_width * 2.0 * ratio), Color(MoveTelegraph.RED, 0.22))
		draw_rect(strip, Color(MoveTelegraph.RED, 0.9), false, 1.0)
		WarningPattern.rect(self, strip)
		return
	var fade: float = 1.0 - (_age - fuse) / LINGER
	draw_rect(Rect2(0, -half_width * fade, length, half_width * 2.0 * fade), Color(1.0, 0.75, 0.6, 0.5 * fade))
	match picture:
		&"chain":
			_links(fade)
		&"root":
			_root(fade)
		&"none":
			pass
		&"shade":
			draw_rect(Rect2(0, -5 * fade, length, 10 * fade), Color(0.08, 0.1, 0.18, fade))
			draw_line(Vector2.ZERO, Vector2(length, 0), Color(Vfx.HOLLOW_GLOW, fade), 2.0)
		&"paper":
			for i: int in int(length / 9.0):
				draw_set_transform_matrix(Transform2D(direction.angle(), Vector2.ZERO) * Transform2D(sin(i * 2.7 + _age * 30.0), Vector2(5.0 + i * 9.0, sin(i * 1.9) * half_width * 0.5)))
				draw_rect(Rect2(-4, -3, 8, 6), Color(0.2, 0.16, 0.2, fade))
				draw_rect(Rect2(-3, -2, 6, 4), Color(0.89, 0.88, 0.85, fade))
		&"trunk":
			draw_rect(Rect2(0, -7, length, 14), Color(0.12, 0.09, 0.1, fade))
			draw_rect(Rect2(0, -5, length, 6), Color(0.36, 0.25, 0.2, fade))
			draw_rect(Rect2(0, -5, length, 2), Color(0.52, 0.38, 0.28, fade))
		_:
			for i: int in int(length / 13.0):
				var foot: Vector2 = Vector2(6.5 + i * 13.0, (3.0 if i % 2 == 0 else -3.0))
				# Flames stand up on the screen whichever way the strip runs.
				draw_set_transform(foot.rotated(direction.angle()))
				var tall: float = (13.0 + 5.0 * sin(_age * 40.0 + i * 1.7)) * fade
				draw_colored_polygon(PackedVector2Array([Vector2(-5, 2), Vector2(0, -tall), Vector2(5, 2)]), Vfx.glow(Vfx.FIRE_ORANGE, 1.5))
				if tall > 5.0:
					draw_colored_polygon(PackedVector2Array([Vector2(-2.5, 2), Vector2(0, -tall * 0.6), Vector2(2.5, 2)]), Vfx.glow(Vfx.FIRE_YELLOW, 1.7))


func _links(fade: float) -> void:
	var count: int = int(length / 7.0)
	for i: int in count:
		var at: Vector2 = Vector2(3.5 + i * 7.0, sin(i * 1.7 + _age * 60.0) * 1.5 * fade)
		draw_rect(Rect2(at - Vector2(4, 2.5 if i % 2 == 0 else 1.5), Vector2(8, 5 if i % 2 == 0 else 3)), Color(ChainFx.DARK, fade))
		draw_rect(Rect2(at - Vector2(3, 1.5 if i % 2 == 0 else 0.5), Vector2(6, 3 if i % 2 == 0 else 1)), Color(ChainFx.STEEL if i % 2 == 0 else ChainFx.RUST, fade))


func _root(fade: float) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for i: int in int(length / 10.0) + 1:
		line.append(Vector2(i * 10.0, sin(i * 1.3) * 3.0))
	draw_polyline(line, Color(0.1, 0.08, 0.09, fade), 9.0)
	draw_polyline(line, Color(0.34, 0.25, 0.22, fade), 6.0)
	for i: int in range(1, line.size(), 2):
		draw_line(line[i], line[i] + Vector2(4, -9 if i % 4 == 1 else 9), Color(0.4, 0.3, 0.26, fade), 2.0)
