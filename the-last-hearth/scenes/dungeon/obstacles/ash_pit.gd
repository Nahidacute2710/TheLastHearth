extends SkillObstacle
## Hố tro sâu / đầm nhựa: black ash bubbling orange. Only "Cầu Than" gets Maren across (group
## `ash_pit`: passable while a coal bridge covers it).

const PIT_COLOR: Color = Color(0.08, 0.06, 0.06)
const BUBBLE_COLOR: Color = Color(1.0, 0.45, 0.15, 0.8)

## Only a bridge at least this long gets across (wide_pit.tscn needs the awakened one).
@export var min_bridge: float = 0.0

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"ash_pit")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if not ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_ash_pit.png", rect):
		draw_rect(rect, PIT_COLOR)
	for i: int in 3:
		var phase: float = fmod(_time * 0.8 + i * 0.37, 1.0)
		var at: Vector2 = rect.position + Vector2(fmod(i * 13.0 + 5.0, size.x), fmod(i * 9.0 + 6.0, size.y))
		draw_circle(at, 1.0 + phase * 2.0, Color(BUBBLE_COLOR, 1.0 - phase))
