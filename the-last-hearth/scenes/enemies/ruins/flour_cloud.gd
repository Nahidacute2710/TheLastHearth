class_name FlourCloud
extends RoomTrap
## D3: flour thrown into the air by Maeve the baker. Harmless until fire touches it: then the whole
## cloud goes up, and it does not ask who is standing in it.

const RADIUS: float = 34.0
const LIFE: float = 7.0
const FUSE: float = 0.42
const DAMAGE: int = 1
const DUST: Color = Color("e9e2d0")

## Read by the bot (danger_spots): the ring about to blow.
var radius: float = 0.0
var left: float = LIFE

var _fuse: float = -1.0


static func at(who: Node2D, where: Vector2) -> FlourCloud:
	var cloud: FlourCloud = FlourCloud.new()
	who.get_parent().add_child(cloud)
	cloud.global_position = where
	return cloud


func _setup() -> void:
	z_index = 1


func is_lit() -> bool:
	return _fuse >= 0.0


func _on_fire() -> void:
	if is_lit():
		return
	_fuse = FUSE
	radius = RADIUS
	add_to_group(&"danger_spots")
	EventBus.sfx_requested.emit(&"wisp_hiss")


func _tick(delta: float) -> void:
	queue_redraw()
	if is_lit():
		_fuse -= delta
		if _fuse <= 0.0:
			remove_from_group(GROUP)
			KegBlast.go(self, global_position, RADIUS, DAMAGE)
			queue_free()
		return
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	for node: Node in get_tree().get_nodes_in_group(&"rite_fires"):
		var fire: RiteFire = node as RiteFire
		if fire != null and fire.global_position.distance_to(global_position) <= RADIUS * 0.7 + fire.radius:
			_on_fire()
			return


func _draw() -> void:
	var there: float = clampf(left / 0.8, 0.0, 1.0) * clampf(_time / 0.3, 0.0, 1.0)
	for i: int in 13:
		var angle: float = i * 2.4 + _time * (0.25 if i % 2 == 0 else -0.2)
		var far: float = RADIUS * (0.25 + 0.65 * fposmod(i * 0.381, 1.0))
		draw_circle(Vector2(cos(angle) * far, sin(angle) * far * 0.7 - 6.0 - 3.0 * sin(_time * 1.5 + i)), 7.0 + 3.0 * fposmod(i * 0.27, 1.0), Color(DUST, 0.17 * there))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, Color(DUST, 0.25 * there), 1.0)
	if is_lit():
		var hot: float = 1.0 - _fuse / FUSE
		draw_circle(Vector2.ZERO, RADIUS, Color(1.0, 0.45, 0.15, 0.14 + 0.25 * hot))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 36, PowderKeg.RING, 1.5)
