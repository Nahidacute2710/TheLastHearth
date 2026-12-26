class_name PlayerRelight
extends Node2D
## Raising the lantern to a shattered creature (D1, COMBAT_V2.md §3.2): `interact` close to one.
## Maren stands still and cannot be hurt for RELIGHT_TIME, light pours from the lantern into the
## cracks, then Enemy.relit() answers: a person comes back, an animal goes down. A boss on his knees takes
## ENDING_TIME: it is how the fight ends (D2, §8.2).

signal finished(enemy: Enemy)

const RANGE: float = 38.0
const RELIGHT_TIME: float = 0.5
## D2: the end of a fight with a person: slow, once, and nothing can go wrong in it.
const ENDING_TIME: float = 2.8
const ENDING_RANGE: float = 60.0
const AFTER: float = 0.35
const LIGHT: Color = Color(1.0, 0.82, 0.5)

var player: Player = null
## Whose crack is being lit; cleared when it is gone (BUG-002).
var subject: Enemy = null

var _left: float = 0.0
var _total: float = RELIGHT_TIME


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_FX


## The closest shattered creature in reach, or null.
func find_subject() -> Enemy:
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or not enemy.can_be_relit():
			continue
		var reach: float = (ENDING_RANGE if enemy.kneeling else RANGE) + enemy.get_body_radius()
		var distance: float = enemy.global_position.distance_to(player.global_position)
		if distance <= reach and (best == null or distance < best.global_position.distance_to(player.global_position)):
			best = enemy
	return best


func start() -> bool:
	if is_active() or player.is_dead():
		return false
	subject = find_subject()
	if subject == null:
		return false
	_total = ENDING_TIME if subject.kneeling else RELIGHT_TIME
	_left = _total
	player.hold_for_skill(_total + 0.05)
	player.get_hurtbox().start_invulnerability(_total + AFTER)
	subject.begin_relight(_total + 0.2)
	EventBus.sfx_requested.emit(&"relight_breath")
	if Vfx.enabled():
		Vfx.flash_light(player.get_parent(), subject.global_position + Vector2(0, -14), LIGHT, 130.0, 1.5, _total + 0.5)
	queue_redraw()
	return true


func is_active() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	queue_redraw()
	if not is_instance_valid(subject) or subject.is_dead():
		_stop()
	elif _left <= 0.0:
		var enemy: Enemy = subject
		_stop()
		enemy.relit(player)
		Reactions.after_relight(player)
		finished.emit(enemy)


func _stop() -> void:
	_left = 0.0
	subject = null
	player.release_skill_hold()
	queue_redraw()


## The raised lantern, its beam, a stream of sparks into the cracks and the light that grows there.
func _draw() -> void:
	if _left <= 0.0 or not is_instance_valid(subject):
		return
	var t: float = 1.0 - _left / _total
	var toward: Vector2 = subject.global_position - player.global_position
	var lamp: Vector2 = Vector2(signf(toward.x) * 7.0 if absf(toward.x) > 1.0 else 5.0, -34.0 - 4.0 * ease(minf(t * 3.0, 1.0), 0.4))
	var tall: float = subject.get_head_height()
	var heart: Vector2 = toward + Vector2(0, -tall * 0.55)
	var glow: Color = Vfx.glow(LIGHT, 1.8) if Vfx.enabled() else LIGHT
	if not subject.data.hollow:
		_draw_offered(lamp, toward, t, glow)
		return
	var across: Vector2 = (heart - lamp).orthogonal().normalized()
	draw_polygon(PackedVector2Array([lamp + across * 2.0, lamp - across * 2.0, heart - across * tall * 0.5, heart + across * tall * 0.5]),
			PackedColorArray([Color(LIGHT, 0.5), Color(LIGHT, 0.5), Color(LIGHT, 0.1), Color(LIGHT, 0.1)]))
	for i: int in 10:
		var angle: float = TAU * i / 10.0 + t * 0.9
		var far: float = tall * (0.5 + 0.9 * t) * (1.0 if i % 2 == 0 else 0.65)
		var side: Vector2 = Vector2.from_angle(angle + PI * 0.5) * 1.8
		draw_polygon(PackedVector2Array([heart + side, heart - side, heart + Vector2.from_angle(angle) * far]),
				PackedColorArray([Color(glow, 0.55 * t), Color(glow, 0.55 * t), Color(glow, 0.0)]))
	for i: int in 18:
		var along: float = fposmod(t * 2.3 * _total + i / 18.0, 1.0)
		var middle: Vector2 = lamp.lerp(heart, 0.5) + Vector2(0, -16)
		var at: Vector2 = lamp.lerp(middle, along).lerp(middle.lerp(heart, along), along)
		draw_rect(Rect2(at + Vector2(0, 3.0 * sin(i * 2.1 + t * 9.0)), Vector2(2, 2)), Color(glow, 1.0 - 0.4 * along))
	draw_arc(heart, lerpf(46.0, 6.0, ease(t, 0.5)), 0.0, TAU, 40, Color(glow, 0.25 + 0.6 * t), 1.5)
	draw_circle(heart, 3.0 + 5.0 * t, Color(LIGHT, 0.3 * t))
	draw_circle(heart, 1.0 + 2.5 * t, Color(glow, 0.9))
	_draw_lamp(lamp, t, glow)


## D2.1: held out to a beast that knows it: the light stays at the lantern and warms the ground, and
## nothing lies over him while he lowers his head.
func _draw_offered(lamp: Vector2, toward: Vector2, t: float, glow: Color) -> void:
	draw_set_transform(toward * 0.5, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0 + 14.0 * t, Color(LIGHT, 0.05 + 0.05 * t))
	draw_set_transform(Vector2.ZERO)
	for i: int in 8:
		var along: float = fposmod(t * 1.6 + i / 8.0, 1.0)
		var at: Vector2 = Vector2(lamp.x + sin(i * 2.1 + t * 5.0) * 9.0, lamp.y + 30.0 * along)
		draw_rect(Rect2(at, Vector2.ONE), Color(glow, 0.8 * (1.0 - along)))
	draw_circle(lamp, 12.0 + 6.0 * t, Color(LIGHT, 0.10 + 0.08 * t))
	_draw_lamp(lamp, t, glow)


## The lantern itself: ring, cap, glass, base.
func _draw_lamp(lamp: Vector2, t: float, glow: Color) -> void:
	draw_circle(lamp, 9.0 + 2.0 * sin(t * 20.0), Color(LIGHT, 0.2))
	draw_rect(Rect2(lamp + Vector2(-3, -5), Vector2(7, 10)), Color(0.24, 0.15, 0.1))
	draw_rect(Rect2(lamp + Vector2(-2, -3), Vector2(5, 6)), glow)
	draw_rect(Rect2(lamp + Vector2(-1, -7), Vector2(3, 2)), Color(0.24, 0.15, 0.1))
