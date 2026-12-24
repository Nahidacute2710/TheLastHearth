class_name HookRing
extends Node2D
## Vòng móc sắt on a wall: the anchor "Móc Xích" pulls Maren to (group `hook_ring`).

const RING_COLOR: Color = Color(0.6, 0.6, 0.65)


func _ready() -> void:
	ArtStyle.watch(self)
	add_to_group(&"hook_ring")


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/world/env_hook_ring.png", Vector2(-8, -14)):
		return
	draw_arc(Vector2.ZERO, 4.0, 0.0, TAU, 12, RING_COLOR, 2.0)
