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


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	draw_rect(rect, ASH_COLOR)
	for i: int in 5:
		var x: float = rect.position.x + fmod(i * 7.3, size.x)
		var y: float = rect.end.y - fmod(_time * 14.0 + i * 11.0, size.y)
		draw_rect(Rect2(x, y, 1, 1), SPARK_COLOR)
