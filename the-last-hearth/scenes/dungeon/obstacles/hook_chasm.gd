extends SkillObstacle
## Vực có vòng móc: a collapsed shaft Maren cannot walk over. "Móc Xích" aimed at a HookRing on the
## far side pulls her across (group `chasm`: passable while being pulled).

const PIT_COLOR: Color = Color(0.05, 0.04, 0.06)
const EDGE_COLOR: Color = Color(0.35, 0.3, 0.28)


func _ready() -> void:
	super._ready()
	add_to_group(&"chasm")


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_chasm.png", rect):
		return
	draw_rect(rect, PIT_COLOR)
	draw_rect(rect, EDGE_COLOR, false, 1.0)
