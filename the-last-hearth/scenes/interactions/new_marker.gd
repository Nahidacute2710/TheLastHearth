class_name NewMarker
extends Node2D
## C4.1: a small blinking sparkle over a tavern station while `flag` (a world flag such as
## Unlocks.NEW_RECIPE) is set, i.e. something new waits there. Placeholder drawing until VS-B.

const COLOR: Color = Color(1.0, 0.9, 0.45)
const BLINK_SPEED: float = 4.0

@export var flag: StringName = &""

var _time: float = 0.0


func _ready() -> void:
	GameState.world.changed.connect(_on_world_changed)
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func is_shown() -> bool:
	return visible


func _refresh() -> void:
	visible = flag != &"" and GameState.world.has(flag)


func _on_world_changed(id: StringName, _value: int) -> void:
	if id == flag:
		_refresh()


func _draw() -> void:
	var glow: float = 0.6 + 0.4 * sin(_time * BLINK_SPEED)
	var c: Color = Color(COLOR, glow)
	draw_line(Vector2(-4, 0), Vector2(4, 0), c, 1.0)
	draw_line(Vector2(0, -4), Vector2(0, 4), c, 1.0)
	draw_circle(Vector2.ZERO, 1.5, c)
