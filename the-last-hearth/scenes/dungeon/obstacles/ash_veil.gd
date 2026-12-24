extends SkillObstacle
## Màn tro: a thin wall of grey ash with sparks drifting up. Only "Bước Tro" passes through it
## (group `ash_veil`, the skill adds a collision exception).

const ASH_COLOR: Color = Color(0.6, 0.6, 0.65, 0.55)
const SPARK_COLOR: Color = Color(0.9, 0.9, 0.95, 0.8)

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"ash_veil")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## A9: hanging ash in soft folds that sway, thicker at the floor (no flat grey box).
func _draw_curtain(rect: Rect2) -> void:
	var folds: int = maxi(int(rect.size.x / 4.0), 2)
	for i: int in folds:
		var x: float = rect.position.x + rect.size.x * (i + 0.5) / folds
		var sway: float = sin(_time * 1.6 + i * 1.3) * 1.5
		var alpha: float = 0.34 + 0.16 * sin(i * 2.4 + _time)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, rect.position.y), Vector2(x + 1.5, rect.position.y),
				Vector2(x + 4.0 + sway, rect.end.y), Vector2(x - 4.0 + sway, rect.end.y)]), Color(Vfx.ASH_LIGHT if i % 2 == 0 else Vfx.ASH, alpha))
	draw_rect(Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0), Color(Vfx.ASH_LIGHT, 0.5))


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if ArtStyle.is_v2():
		_draw_curtain(rect)
	else:
		draw_rect(rect, ASH_COLOR)
	for i: int in 5:
		var x: float = rect.position.x + fmod(i * 7.3, size.x)
		var y: float = rect.end.y - fmod(_time * 14.0 + i * 11.0, size.y)
		draw_rect(Rect2(x, y, 1, 1), SPARK_COLOR)
