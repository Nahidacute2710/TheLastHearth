class_name ChainFx
extends Node2D
## The Chain Overseer's chain, link by link (D1): flies out to a point, hangs, and comes back.
## Or wraps round his own body (bound). Pure picture; the hits are the moves'.

const LINK: float = 5.0
const DARK: Color = Color(0.11, 0.09, 0.1)
const RUST: Color = Color(0.55, 0.33, 0.22)
const STEEL: Color = Color(0.72, 0.7, 0.72)
const COLD: Color = Color(0.45, 0.8, 1.0)
const HAND: Vector2 = Vector2(8, -24)

var _to: Vector2 = Vector2.ZERO
var _left: float = 0.0
var _total: float = 0.3
var _bound_left: float = 0.0
var _spin_radius: float = 0.0
var _time: float = 0.0
var _hand: Vector2 = HAND


func _ready() -> void:
	z_index = 2


## Out to `to` (local) and back within `seconds`.
func throw_to(to: Vector2, seconds: float) -> void:
	_free_of_scale()
	_to = to
	_left = seconds
	_total = seconds
	_spin_radius = 0.0
	queue_redraw()


func spin(radius: float, seconds: float) -> void:
	_free_of_scale()
	_spin_radius = radius
	_left = seconds
	_total = seconds


func bind(seconds: float) -> void:
	scale = Vector2.ONE
	_bound_left = seconds
	_left = 0.0


## The chain reaches where the move hits, in world pixels, whatever size its owner is drawn at.
func _free_of_scale() -> void:
	scale = MoveTelegraph.unscaled(get_parent() as Node2D)
	_hand = HAND / scale


func is_bound() -> bool:
	return _bound_left > 0.0


func clear() -> void:
	_left = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _left <= 0.0 and _bound_left <= 0.0:
		return
	_time += delta
	_left = maxf(_left - delta, 0.0)
	_bound_left = maxf(_bound_left - delta, 0.0)
	queue_redraw()


func _link(at: Vector2, along: float, i: int, glow: float) -> void:
	draw_set_transform(at, along)
	draw_rect(Rect2(-3.5, -2.5, 7, 5), DARK)
	draw_rect(Rect2(-2.5, -1.5, 5, 3), RUST if i % 2 == 0 else STEEL)
	if i % 4 == 0:
		draw_rect(Rect2(-1, -1, 2, 2), Color(COLD, glow))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if _bound_left > 0.0:
		for ring: int in 4:
			for i: int in 9:
				var a: float = PI * i / 8.0
				_link(Vector2(cos(a) * 13.0, -14.0 - ring * 8.0 + sin(a) * 4.0 + sin(_time * 22.0 + ring)), 0.0, i + ring, 0.9)
		return
	if _left <= 0.0:
		return
	var t: float = 1.0 - _left / maxf(_total, 0.01)
	if _spin_radius > 0.0:
		for arm: int in 2:
			var angle: float = t * TAU * 1.5 + PI * arm
			var count: int = int(_spin_radius / LINK)
			for i: int in count:
				var far: float = LINK * (i + 1)
				_link(Vector2(0, -8) + Vector2.from_angle(angle - far * 0.006) * far, angle, i, 0.8)
		return
	# Snaps out in the first fifth, back in the last two.
	var reach: float = clampf(t / 0.2, 0.0, 1.0) * clampf((1.0 - t) / 0.4, 0.0, 1.0)
	var end: Vector2 = _hand.lerp(_to + Vector2(0, -8), reach)
	var links: int = maxi(int(_hand.distance_to(end) / LINK), 1)
	var side: Vector2 = (end - _hand).orthogonal().normalized()
	for i: int in links + 1:
		var part: float = float(i) / links
		_link(_hand.lerp(end, part) + side * sin(part * PI * 2.0 + _time * 30.0) * 3.0 * (1.0 - reach), (end - _hand).angle(), i, 0.6 + 0.4 * part)
	draw_circle(end, 4.5, DARK)
	draw_circle(end, 3.0, STEEL)
