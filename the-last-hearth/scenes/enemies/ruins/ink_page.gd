class_name InkPage
extends Node2D
## D3: the open page over the Name-Scribe's head. It shows the weapon of Maren's he has written down
## (and a mark for the skill), and draws that weapon in ink when he strikes with it.

const PAPER: Color = Color("e3e1da")
const EDGE: Color = Color("33201a")
const INK: Color = Color(0.22, 0.4, 0.95)
const SKILL_MARKS: Array[Color] = [Color("8fe8ff"), Color("f7b54a"), Color("9fd67a")]
const SWING: float = 0.28

var _icon: Texture2D = null
var _skill: int = -1
var _wet: float = 0.0
var _run: float = -1.0
var _time: float = 0.0
var _swing_left: float = 0.0
var _swing_way: Vector2 = Vector2.RIGHT


func _ready() -> void:
	z_index = 3
	Vfx.make_unshaded(self)


func write(icon: Texture2D, skill_kind: int) -> void:
	_icon = icon
	_skill = skill_kind
	_wet = 1.0
	_run = -1.0


func blot() -> void:
	if _icon != null:
		_run = 0.0


func is_blank() -> bool:
	return _icon == null


func swing(_who: Node2D, along: Vector2) -> void:
	_swing_left = SWING
	_swing_way = along


func _process(delta: float) -> void:
	_time += delta
	_wet = maxf(_wet - delta * 0.7, 0.0)
	_swing_left = maxf(_swing_left - delta, 0.0)
	if _run >= 0.0:
		_run += delta
		if _run >= 0.7:
			_run = -1.0
			_icon = null
	queue_redraw()


func _draw() -> void:
	if _icon == null:
		return
	var bob: Vector2 = Vector2(0, roundf(sin(_time * 2.4)))
	draw_colored_polygon(PackedVector2Array([Vector2(-23, -9) + bob, Vector2(0, -6) + bob, Vector2(23, -9) + bob, Vector2(23, 12) + bob, Vector2(0, 15) + bob, Vector2(-23, 12) + bob]), EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -8) + bob, Vector2(-1, -5) + bob, Vector2(-1, 13) + bob, Vector2(-22, 11) + bob]), PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(1, -5) + bob, Vector2(22, -8) + bob, Vector2(22, 11) + bob, Vector2(1, 13) + bob]), PAPER.darkened(0.08))
	var ink: Color = INK.lerp(Vfx.glow(Vfx.HOLLOW_GLOW, 1.6), _wet)
	if _run >= 0.0:
		for i: int in 5:
			draw_line(Vector2(-19 + i * 9, 0) + bob, Vector2(-19 + i * 9, 6 + _run * (24 + 9 * (i % 3))) + bob, Color(INK, 1.0 - _run), 3.0)
	else:
		draw_texture(_icon, Vector2(-20, -6) + bob, Color(ink, 1.0))
		if _skill >= 0:
			draw_circle(Vector2(11, 3) + bob, 6.0, Color(INK, 0.9))
			draw_circle(Vector2(11, 3) + bob, 4.0, SKILL_MARKS[_skill])
		else:
			for i: int in 3:
				draw_line(Vector2(4, -1 + i * 4) + bob, Vector2(18 - i * 3, -2 + i * 4) + bob, Color(INK, 0.6), 1.0)
	if _swing_left > 0.0:
		var t: float = 1.0 - _swing_left / SWING
		var angle: float = _swing_way.angle() + lerpf(-1.5, 1.2, ease(t, 0.4))
		var middle: Vector2 = -position + Vector2(0, -16)
		for ghost: int in 3:
			draw_set_transform(middle, angle - ghost * 0.28 + PI * 0.25, Vector2(2.4, 2.4))
			draw_texture(_icon, Vector2(6, -16), Color(Vfx.glow(INK, 1.8), (0.9 - ghost * 0.3) * (1.0 - t * 0.5)))
