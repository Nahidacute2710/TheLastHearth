class_name GasVein
extends RoomTrap
## A blister of mine gas in the floor: struck it hisses, then blows (fire sets it off at once).
## It hurts everyone near, Maren too, and swells again after a while.

const HISS: float = 0.9
const BLAST_RADIUS: float = 44.0
const DAMAGE: int = 1
const REGROW: float = 18.0
const EMPTY: Color = Color("3b3440")
const GAS: Color = Color("b6c94f")
## D2: a puffball full of spores.
const SPORE: Color = Color("d8c08a")
## D3: a torn sack whose dust hangs in the air, a censer still smoking.
const FLOUR: Color = Color("e9e2d0")
const INCENSE: Color = Color("b48ac0")

## Read by the bot: the ring that is about to blow.
var radius: float = 0.0

var _fuse: float = -1.0
var _regrow_left: float = 0.0


func _setup() -> void:
	_add_hurtbox(9.0, Vector2(0, -3))


func is_hissing() -> bool:
	return _fuse >= 0.0


func is_full() -> bool:
	return _regrow_left <= 0.0


func _struck(_power: int, _direction: Vector2, _by_maren: bool) -> void:
	_light(HISS)


func _on_fire() -> void:
	_light(0.12)


func _light(seconds: float) -> void:
	if not is_full() or (is_hissing() and _fuse <= seconds):
		return
	_fuse = seconds
	radius = BLAST_RADIUS
	add_to_group(&"danger_spots")
	EventBus.sfx_requested.emit(&"wisp_hiss")


func _tick(delta: float) -> void:
	if not is_full():
		_regrow_left -= delta
		if is_full():
			_hurtbox.set_deferred(&"monitorable", true)
	if is_hissing():
		_fuse -= delta
		if _fuse <= 0.0:
			_blow()
	queue_redraw()


func _blow() -> void:
	# Marked empty first: the blast's own fire must not light it again.
	_fuse = -1.0
	radius = 0.0
	_regrow_left = REGROW
	remove_from_group(&"danger_spots")
	_hurtbox.set_deferred(&"monitorable", false)
	KegBlast.go(self, global_position, BLAST_RADIUS, DAMAGE)


func _draw() -> void:
	var gas: Color = ({&"spore": SPORE, &"flour": FLOUR, &"incense": INCENSE} as Dictionary).get(look, GAS)
	if look == &"flour" or look == &"incense":
		_draw_dust(gas)
		return
	draw_circle(Vector2(0, 1), 10.0, Color(0, 0, 0, 0.35))
	draw_arc(Vector2(0, 0), 9.0, 0.0, TAU, 16, EMPTY, 2.0)
	if not is_full():
		draw_circle(Vector2.ZERO, 7.0, Color("0d0a12"))
		draw_circle(Vector2.ZERO, 6.0 * (1.0 - _regrow_left / REGROW), Color(gas, 0.25))
		return
	var swell: float = 1.0 + (0.35 * absf(sin(_time * 22.0)) if is_hissing() else 0.06 * sin(_time * 2.2))
	draw_circle(Vector2(0, -2), 7.0 * swell, Color(gas.darkened(0.45), 0.95))
	draw_circle(Vector2(-1, -4), 4.6 * swell, Color(gas, 0.95))
	draw_circle(Vector2(-2, -6), 1.6 * swell, Color(1, 1, 0.8, 0.9))
	for i: int in 3:
		var t: float = fposmod(_time * 0.4 + i / 3.0, 1.0)
		draw_circle(Vector2(sin((t + i) * 6.0) * 5.0, -8.0 - t * 22.0), 2.5 + t * 3.0, Color(gas, 0.22 * (1.0 - t)))
	if is_hissing():
		draw_circle(Vector2.ZERO, BLAST_RADIUS, Color(1.0, 0.45, 0.15, 0.16))
		draw_arc(Vector2.ZERO, BLAST_RADIUS, 0.0, TAU, 36, PowderKeg.RING, 1.0)


func _draw_dust(dust: Color) -> void:
	draw_circle(Vector2(0, 2), 10.0, Color(0, 0, 0, 0.35))
	var full: bool = is_full()
	if look == &"flour":
		draw_colored_polygon(PackedVector2Array([Vector2(-9, 4), Vector2(-7, -9), Vector2(-2, -12), Vector2(5, -10), Vector2(9, 4)]), Color("20141a"))
		draw_colored_polygon(PackedVector2Array([Vector2(-8, 3), Vector2(-6, -8), Vector2(-2, -11), Vector2(4, -9), Vector2(8, 3)]), Color("a79d8a"))
		draw_line(Vector2(-4, -8), Vector2(1, 2), Color("20141a"), 2.0)
		if full:
			draw_colored_polygon(PackedVector2Array([Vector2(-13, 5), Vector2(-3, -1), Vector2(12, 5), Vector2(0, 8)]), dust)
	else:
		draw_circle(Vector2(0, -5), 8.0, Color("20141a"))
		draw_circle(Vector2(0, -5), 7.0, Color("8a5a3c"))
		draw_rect(Rect2(-7, -7, 14, 2), Color("d8a24a"))
		draw_circle(Vector2(0, -5), 2.5, Color("ff9a3c") if full else Color("20141a"))
		draw_rect(Rect2(-4, 2, 8, 3), Color("5a3626"))
	if not full:
		return
	var hurry: float = 3.0 if is_hissing() else 0.5
	for i: int in 7:
		var t: float = fposmod(_time * hurry * 0.4 + i / 7.0, 1.0)
		var angle: float = i * 2.4 + _time * 0.3
		draw_circle(Vector2(cos(angle) * (6.0 + 13.0 * t), -8.0 - 13.0 * t + sin(angle) * 5.0), 3.0 + 4.0 * t, Color(dust, 0.3 * (1.0 - t)))
	if is_hissing():
		draw_circle(Vector2.ZERO, BLAST_RADIUS, Color(1.0, 0.45, 0.15, 0.16))
		draw_arc(Vector2.ZERO, BLAST_RADIUS, 0.0, TAU, 36, PowderKeg.RING, 1.0)
