class_name SkillObstacle
extends StaticBody2D
## Base of the obstacles a skill gets past (C1.5, SKILLS.md §4). A World-layer body of `size`
## (centred on the node) that blocks Maren until the right skill deals with it. Drawn placeholders
## until VS-B (shape + colour per kind).

## Emitted once when the obstacle is gone for good (wall blasted, roots burnt).
signal cleared

@export var size: Vector2 = Vector2(16, 32):
	set(value):
		size = value
		if is_node_ready():
			_apply_size()
			queue_redraw()

var is_cleared: bool = false

var _shape: CollisionShape2D = null


func _ready() -> void:
	ArtStyle.watch(self)
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_apply_size()


## Global rectangle covered by the obstacle.
func get_rect() -> Rect2:
	return Rect2(global_position - size * 0.5, size)


## Removes it for good (no collision, hidden after the drawing of the clear effect).
func clear_obstacle() -> void:
	if is_cleared:
		return
	is_cleared = true
	set_blocking(false)
	queue_redraw()
	cleared.emit()


func set_blocking(blocking: bool) -> void:
	if _shape != null:
		_shape.set_deferred(&"disabled", not blocking)


func is_blocking() -> bool:
	return _shape != null and not _shape.disabled


func _apply_size() -> void:
	(_shape.shape as RectangleShape2D).size = size
