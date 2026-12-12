class_name MineStairs
extends WorldProp
## Stairs between two fixed floors (C2): down from the last room of a floor to the next floor's
## entrance, or up from an entrance to the stairs room above.

@export var target_floor: int = 2
@export var target_spawn: StringName = &"entrance"
@export var going_down: bool = true


func _init() -> void:
	body_size = Vector2.ZERO


func _ready() -> void:
	prompt_key = &"PROMPT_STAIRS_DOWN" if going_down else &"PROMPT_STAIRS_UP"
	super._ready()


func _use(_actor: Node2D) -> void:
	MineTravel.next_floor = target_floor
	SceneRouter.go_to(SceneRouter.DUNGEON, target_spawn)


func _draw() -> void:
	for i: int in 4:
		var shade: float = 0.45 - i * 0.08 if going_down else 0.2 + i * 0.08
		draw_rect(Rect2(-14, -14 + i * 7, 28, 7), Color(shade, shade * 0.9, shade * 0.8))
	draw_rect(Rect2(-14, -14, 28, 28), Color(0.6, 0.55, 0.45), false, 1.0)
