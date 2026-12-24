class_name PushCart
extends RoomTrap
## An ore cart on its rail: struck, it runs the whole rail and knocks down every enemy on it. An
## enemy that rams it sends it at Maren just as well.

const SPEED: float = 230.0
const ENEMY_DAMAGE: int = 3
const ENEMY_CRACK: float = 45.0
const REACH: float = 13.0
const ART: String = "res://assets/environments/mine/env_push_cart.png"

## Length of the rail to the right of where it stands (px).
@export var run: float = 200.0

var rolling: float = 0.0

var _start: float = 0.0
var _by_maren: bool = true
var _met: Array[Node] = []
var _body: StaticBody2D = null


func _setup() -> void:
	_start = position.x
	_add_hurtbox(11.0, Vector2(0, -8))
	_body = _add_body(9.0)


func is_rolling() -> bool:
	return rolling != 0.0


func _struck(_power: int, direction: Vector2, by_maren: bool) -> void:
	if is_rolling():
		return
	var way: float = signf(direction.x) if absf(direction.x) > 0.25 else 0.0
	if way == 0.0 or (way > 0.0 and position.x > _start + run - 8.0) or (way < 0.0 and position.x < _start + 8.0):
		way = 1.0 if position.x < _start + run * 0.5 else -1.0
	rolling = way
	_by_maren = by_maren
	_met.clear()
	_body.process_mode = Node.PROCESS_MODE_DISABLED
	_body.collision_layer = 0
	EventBus.sfx_requested.emit(&"beetle_flip")


func _tick(delta: float) -> void:
	if not is_rolling():
		return
	position.x = clampf(position.x + rolling * SPEED * delta, _start, _start + run)
	queue_redraw()
	if Vfx.enabled() and Engine.get_physics_frames() % 6 == 0:
		SkillFx.sparks(get_parent(), global_position, Vector2(-rolling, -0.4), 2, 40.0)
	for enemy: Enemy in _enemies():
		if not _met.has(enemy) and _reaches(enemy.global_position, enemy.get_body_radius()):
			_met.append(enemy)
			_hit_enemy(enemy, ENEMY_DAMAGE, ENEMY_CRACK, 190.0, 0.4)
			EventBus.sfx_requested.emit(&"impact_heavy_low")
	var maren: Player = _maren()
	if not _by_maren and maren != null and not _met.has(maren) and _reaches(maren.global_position, 5.0):
		_met.append(maren)
		maren.get_hurtbox().receive_hit(1, Vector2(rolling * 160.0, 60.0), self)
	if position.x <= _start or position.x >= _start + run:
		_stop()


func _reaches(at: Vector2, body: float) -> bool:
	return absf(at.x - global_position.x) <= REACH + body and absf(at.y - global_position.y) <= 9.0 + body


func _stop() -> void:
	rolling = 0.0
	_met.clear()
	_body.process_mode = Node.PROCESS_MODE_INHERIT
	_body.collision_layer = 1
	EventBus.sfx_requested.emit(&"beetle_crash")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position, Vector2.UP, 8, 90.0)


func _draw() -> void:
	draw_circle(Vector2(0, 2), 12.0, Color(0, 0, 0, 0.35))
	var bump: float = float(int(_time * 24.0) % 2) if is_rolling() else 0.0
	var art: Texture2D = ArtStyle.texture(ART) if ResourceLoader.exists(ART) else null
	if art != null:
		draw_texture(art, Vector2(-art.get_width() * 0.5, 5.0 - art.get_height() - bump))
		return
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -16 - bump), Vector2(14, -16 - bump), Vector2(10, -bump), Vector2(-10, -bump)]), Color("5c6675"))
	draw_rect(Rect2(-14, -17 - bump, 28, 3), Color("9aa3ad"))
	draw_circle(Vector2(-7, 1), 3.5, Color("20141a"))
	draw_circle(Vector2(7, 1), 3.5, Color("20141a"))
