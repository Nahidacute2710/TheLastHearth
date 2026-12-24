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
var _flame_time: float = randf() * 5.0


func _ready() -> void:
	z_index = -1
	add_to_group(&"danger_spots")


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
	var fade: float = clampf(life, 0.2, 1.0)
	_flame_time += get_process_delta_time()
	draw_circle(Vector2.ZERO, radius, Color(0.12, 0.05, 0.04, 0.7 * fade))
	draw_circle(Vector2.ZERO, radius * (0.8 + 0.06 * sin(_flame_time * 7.0)), Color(COLOR, COLOR.a * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.55, 0.2, 0.9 * fade), 1.0)
	SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.75, 7, _flame_time, 9.0, fade)
	SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.35, 4, _flame_time + 1.7, 11.0, fade)
