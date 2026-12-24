class_name WarmthChunk
extends Node2D
## C3.2: a lump of red coal knocked off the Foreman's chest (redesign/BOSSES.md §2.4). Walking over
## it gives `warmth` Warmth. Drawn in code (placeholder).

const PICK_RADIUS: float = 12.0
const LIFE: float = 15.0
const COLOR: Color = Color(1.0, 0.35, 0.1)

var warmth: int = 20
var player: Node2D = null

var _life: float = LIFE


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if player != null and is_instance_valid(player) and player.global_position.distance_to(global_position) <= PICK_RADIUS:
		GameState.add_warmth(warmth)
		EventBus.sfx_requested.emit(&"pickup")
		queue_free()


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/mine/env_warmth_chunk.png", Vector2(-8, -12)):
		return
	draw_rect(Rect2(-3, -5, 6, 5), COLOR)
