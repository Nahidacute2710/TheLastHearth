extends SkillObstacle
## C6.5 khe vực rộng: too wide for one Ash Step; the awakened skill dashes twice across it (group
## `wide_chasm`). Light ash drifts up from the bottom, stone teeth along the edges.

const DEEP: Color = Color(0.05, 0.05, 0.08)
const EDGE: Color = Color(0.24, 0.25, 0.32)
const MOTE: Color = Color(0.62, 0.66, 0.72)

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"wide_chasm")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	var drawn: bool = ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_chasm.png", rect)
	if not drawn:
		draw_rect(rect, DEEP)
	var along: bool = size.x >= size.y
	var count: int = int((size.y if along else size.x) / 8.0)
	for i: int in count if not drawn else 0:
		var deep: float = 4.0 + float((i * 5) % 7)
		for side: int in 2:
			if along:
				draw_rect(Rect2(rect.position.x if side == 0 else rect.end.x - deep, rect.position.y + i * 8.0, deep, 8.0), EDGE)
			else:
				draw_rect(Rect2(rect.position.x + i * 8.0, rect.position.y if side == 0 else rect.end.y - deep, 8.0, deep), EDGE)
	for i: int in 8:
		var phase: float = fmod(_time * 0.25 + i * 0.13, 1.0)
		var at: Vector2 = rect.position + Vector2(fmod(i * 23.0 + 9.0, size.x), size.y * (1.0 - phase))
		draw_rect(Rect2(at.round(), Vector2.ONE), Color(MOTE, sin(phase * PI) * 0.8))
