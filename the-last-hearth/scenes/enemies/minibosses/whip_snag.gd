class_name WhipSnag
extends HitTarget
## C3.3: the Chain Overseer's whip caught on a post (the loop window). Cut it with hits (`cut`).

signal cut

const COLOR: Color = Color(0.75, 0.75, 0.8)


func _ready() -> void:
	radius = 9.0
	super._ready()
	broken.connect(func() -> void: cut.emit())


func _draw() -> void:
	if not ArtStyle.draw(self, "res://assets/environments/mine/env_snag_post.png", Vector2(-12, -28)):
		draw_rect(Rect2(-3, -14, 6, 14), Color(0.45, 0.32, 0.2))
		draw_arc(Vector2(0, -8), 6.0, 0.0, TAU, 12, COLOR, 2.0)
	for i: int in hits:
		draw_rect(Rect2(-6 + i * 4, -30, 3, 3), Color(1.0, 0.6, 0.2))
