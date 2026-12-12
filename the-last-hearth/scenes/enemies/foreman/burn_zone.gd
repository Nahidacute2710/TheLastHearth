class_name BurnZone
extends Node2D
## C3.2: burning floor left by a red-hot slam (redesign/BOSSES.md §2.2): `damage` to Maren while she
## stands inside, every TICK seconds, for `life` seconds. Drawn in code (placeholder).

const TICK: float = 0.6
const COLOR: Color = Color(1.0, 0.4, 0.1, 0.45)

var radius: float = 24.0
var life: float = 4.0
var damage: int = 1
var player: Node2D = null

var _tick_left: float = 0.0


func _ready() -> void:
	z_index = -1


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	_tick_left -= delta
	if _tick_left <= 0.0 and player != null and is_instance_valid(player) \
			and player.global_position.distance_to(global_position) <= radius:
		_tick_left = TICK
		var hurtbox: HurtboxComponent = player.call(&"get_hurtbox") as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(damage, Vector2.ZERO, self)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(COLOR, COLOR.a * clampf(life, 0.2, 1.0)))
