extends SkillObstacle
## Tường ảo: looks like the cave wall. While "Mắt Lửa" burns it shows a gold outline and Maren
## walks through it (group `fire_eye_reveal`, `set_revealed`).

const WALL_COLOR: Color = Color(0.22, 0.19, 0.2)
const OUTLINE_COLOR: Color = Color(1.0, 0.85, 0.35)

var revealed: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"fire_eye_reveal")


func set_revealed(value: bool) -> void:
	revealed = value
	set_blocking(not value)
	queue_redraw()


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if not ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_illusion.png", rect, Color(1, 1, 1, 0.45 if revealed else 1.0)):
		draw_rect(rect, Color(WALL_COLOR, 0.45 if revealed else 1.0))
	if revealed:
		draw_rect(rect, OUTLINE_COLOR, false, 1.0)
