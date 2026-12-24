extends SkillObstacle
## Tường nứt: rock with a faint orange crack. A "Nổ Than" blast nearby breaks it (group
## `cracked_wall`, `blast()`); the way behind stays open.

const ROCK_COLOR: Color = Color(0.3, 0.26, 0.24)
const CRACK_COLOR: Color = Color(0.95, 0.5, 0.2, 0.7)
const RUBBLE_COLOR: Color = Color(0.25, 0.22, 0.2)


func _ready() -> void:
	super._ready()
	add_to_group(&"cracked_wall")


func blast() -> void:
	if is_cleared:
		return
	EventBus.sfx_requested.emit(&"ore_break")
	clear_obstacle()


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if is_cleared:
		if ArtStyle.draw(self, "res://assets/environments/world/env_rubble_low.png", Vector2(-12, size.y * 0.5 - 14.0)):
			return
		for i: int in 4:
			draw_rect(Rect2(rect.position + Vector2(i * size.x / 4.0, size.y - 4.0), Vector2(3, 3)), RUBBLE_COLOR)
		return
	if ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_cracked.png", rect):
		return
	draw_rect(rect, ROCK_COLOR)
	var a: Vector2 = Vector2(0, -size.y * 0.4)
	draw_polyline(PackedVector2Array([a, Vector2(-3, -2), Vector2(2, 3), Vector2(-1, size.y * 0.4)]), CRACK_COLOR, 1.0)
