class_name RevealOutline
extends Node2D
## The Night Eyes whisper (C4.2): an enemy that hit Maren shows an outline above the Ash Fog for
## a few seconds.

const COLOR: Color = Color(1.0, 0.85, 0.4)

var time_left: float = 5.0


static func mark(enemy: Node2D, seconds: float) -> void:
	var existing: RevealOutline = enemy.get_node_or_null(^"RevealOutline") as RevealOutline
	if existing != null:
		existing.time_left = seconds
		return
	var outline: RevealOutline = RevealOutline.new()
	outline.name = "RevealOutline"
	outline.time_left = seconds
	outline.z_index = AshFog.ABOVE_FOG_Z
	outline.z_as_relative = false
	enemy.add_child(outline)


func _process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		queue_free()


func _draw() -> void:
	var pulse: float = 0.6 + 0.4 * sin(time_left * 6.0)
	draw_arc(Vector2(0, -6), 11.0, 0.0, TAU, 20, Color(COLOR, pulse), 1.0)
