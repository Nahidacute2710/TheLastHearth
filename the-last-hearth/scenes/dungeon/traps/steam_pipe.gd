class_name SteamPipe
extends RoomTrap
## A steam pipe with a loose valve: struck, a jet shoots along its lane and shoves everyone in it.

const LENGTH: float = 130.0
const HALF_WIDTH: float = 15.0
const WARNING: float = 0.35
const JET: float = 1.6
const COOLDOWN: float = 6.0
const PUSH: float = 240.0
const ENEMY_CRACK: float = 30.0

## Way the jet goes.
@export var way: Vector2 = Vector2.DOWN

var _warning_left: float = -1.0
var _jet_left: float = 0.0
var _cooldown_left: float = 0.0
var _met: Array[Node] = []


func _setup() -> void:
	_add_hurtbox(10.0, Vector2(0, -8))


func is_blowing() -> bool:
	return _jet_left > 0.0


func is_ready() -> bool:
	return _cooldown_left <= 0.0 and not is_blowing() and _warning_left < 0.0


func _struck(_power: int, _direction: Vector2, _by_maren: bool) -> void:
	if not is_ready():
		return
	_warning_left = WARNING
	_met.clear()
	EventBus.sfx_requested.emit(&"lever")


func in_lane(at: Vector2, body: float = 0.0) -> bool:
	var offset: Vector2 = at - global_position
	var along: float = offset.dot(way)
	return along > 6.0 and along < LENGTH + body and absf(offset.dot(way.orthogonal())) <= HALF_WIDTH + body


func _tick(delta: float) -> void:
	queue_redraw()
	if _warning_left >= 0.0:
		_warning_left -= delta
		if _warning_left < 0.0:
			_jet_left = JET
			EventBus.sfx_requested.emit(&"wisp_puff")
		return
	if not is_blowing():
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		return
	_jet_left -= delta
	if _jet_left <= 0.0:
		_cooldown_left = COOLDOWN
	for enemy: Enemy in _enemies():
		if not in_lane(enemy.global_position, enemy.get_body_radius()):
			continue
		if not _met.has(enemy):
			_met.append(enemy)
			_hit_enemy(enemy, 1, ENEMY_CRACK, 0.0, 0.4)
		if not enemy is BossEnemy:
			enemy.move_and_collide(way * PUSH * 0.45 * delta)
	var maren: Player = _maren()
	if maren != null and in_lane(maren.global_position, 4.0):
		maren.move_and_collide(way * PUSH * 0.45 * delta)


func _draw() -> void:
	if look == &"bellows":
		_draw_bellows()
	else:
		_draw_pipe()
	_draw_jet()


## D3: the mouth of a bellows in the floor: leather, an iron grate, fire far below.
func _draw_bellows() -> void:
	draw_circle(Vector2(0, 2), 13.0, Color("16121c"))
	draw_circle(Vector2.ZERO, 12.0, Color("5a3626"))
	draw_circle(Vector2.ZERO, 9.0, Color("20141a"))
	draw_circle(Vector2.ZERO, 7.5, Color("ff7a3a") if is_ready() else Color("6a2a22"))
	for i: int in 3:
		draw_line(Vector2(-8, -4 + i * 4), Vector2(8, -4 + i * 4), Color("262a36"), 2.0)
	draw_line(way * 11.0, way * 18.0 + way.orthogonal() * 4.0, Color("d8a24a"), 1.0)
	draw_line(way * 18.0 + way.orthogonal() * 4.0, way * 18.0 - way.orthogonal() * 4.0, Color("d8a24a"), 1.0)
	draw_line(way * 18.0 - way.orthogonal() * 4.0, way * 11.0, Color("d8a24a"), 1.0)


func _draw_pipe() -> void:
	draw_rect(Rect2(-5, -18, 10, 16), Color("5c6675"))
	draw_rect(Rect2(-5, -18, 3, 16), Color("9aa3ad"))
	draw_rect(Rect2(-7, -6, 14, 5), Color("6e4a30"))
	draw_circle(Vector2(0, -20), 4.0, Color("c03a3a") if is_ready() else Color("5b3b26"))
	draw_circle(Vector2(0, -20), 1.5, Color("20141a"))


func _draw_jet() -> void:
	var side: Vector2 = way.orthogonal() * HALF_WIDTH
	if _warning_left >= 0.0:
		draw_colored_polygon(PackedVector2Array([side * 0.4, way * LENGTH + side, way * LENGTH - side, -side * 0.4]), Color(1, 1, 1, 0.14))
	if is_blowing():
		for i: int in 16:
			var t: float = fposmod(_time * 2.4 + i / 16.0, 1.0)
			var at: Vector2 = way * (6.0 + LENGTH * t) + side * (sin(i * 5.1 + _time * 9.0) * 0.7 * t)
			draw_circle(at, 4.0 + 9.0 * t, Color(0.88, 0.93, 0.97, 0.34 * (1.0 - t * 0.7)))
