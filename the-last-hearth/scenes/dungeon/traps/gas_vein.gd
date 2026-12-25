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
	var gas: Color = SPORE if look == &"spore" else GAS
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
