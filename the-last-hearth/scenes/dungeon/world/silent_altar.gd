class_name SilentAltar
extends WorldProp
## The Whispers of the Flame altar of a floor (BLESSINGS.md), still asleep until C4: a cold stone
## that says so. Kept as a prop so the room layout already has its place.


func _init() -> void:
	body_size = Vector2(20, 10)
	prompt_key = &"PROMPT_EXAMINE"


func _use(_actor: Node2D) -> void:
	EventBus.toast_requested.emit(tr(&"TOAST_ALTAR_SILENT"))


func _draw() -> void:
	draw_rect(Rect2(-10, -16, 20, 16), Color(0.32, 0.3, 0.34))
	draw_rect(Rect2(-6, -22, 12, 6), Color(0.4, 0.38, 0.42))
	draw_circle(Vector2(0, -24), 2.0, Color(0.5, 0.4, 0.35))
