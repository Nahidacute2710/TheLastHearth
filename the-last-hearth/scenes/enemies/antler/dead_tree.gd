class_name DeadTree
extends StaticBody2D
## C5.2: a dry, cracked tree in the Ash Antler's arena (phase 2 loop). It blocks like a wall; the
## Antler charging into it knocks it down onto itself (`fall`). A fallen tree is a log Maren walks
## over; the Antler can raise the trees again (`rise`). Drawn above the fog so it can be found.

signal fell

const TRUNK: Color = Color(0.36, 0.28, 0.22)
const CRACK: Color = Color(1.0, 0.55, 0.2)
const RADIUS: float = 7.0

var standing: bool = true
var fall_direction: Vector2 = Vector2.RIGHT

var _shape: CollisionShape2D = null


func _ready() -> void:
	add_to_group(&"dead_trees")
	ArtStyle.watch(self)
	z_index = AshFog.ABOVE_FOG_Z
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = RADIUS
	_shape.shape = circle
	add_child(_shape)


func fall(direction: Vector2) -> bool:
	if not standing:
		return false
	standing = false
	fall_direction = direction if direction != Vector2.ZERO else Vector2.RIGHT
	_shape.set_deferred(&"disabled", true)
	EventBus.sfx_requested.emit(&"tree_fall")
	fell.emit()
	queue_redraw()
	return true


func rise() -> void:
	if standing:
		return
	standing = true
	_shape.set_deferred(&"disabled", false)
	EventBus.sfx_requested.emit(&"root_creak")
	queue_redraw()


func _draw() -> void:
	if not standing:
		draw_set_transform(Vector2.ZERO, fall_direction.angle())
		if ArtStyle.draw(self, "res://assets/environments/forest/env_dead_tree_fallen.png", Vector2(-7, -16)):
			return
		draw_set_transform(Vector2.ZERO)
		var end: Vector2 = fall_direction * 30.0
		draw_line(Vector2.ZERO, end, TRUNK.darkened(0.3), 6.0)
		draw_circle(end, 3.0, TRUNK.darkened(0.4))
		return
	if ArtStyle.draw(self, "res://assets/environments/forest/env_dead_tree.png", Vector2(-32, -74)):
		return
	draw_line(Vector2(0, 2), Vector2(2, -30), TRUNK, 6.0)
	draw_line(Vector2(1, -18), Vector2(-9, -28), TRUNK, 2.0)
	draw_line(Vector2(2, -24), Vector2(10, -34), TRUNK, 2.0)
	# Glowing cracks: this tree is dry enough to fall.
	draw_line(Vector2(-1, -6), Vector2(2, -12), CRACK, 1.0)
	draw_line(Vector2(2, -14), Vector2(0, -20), CRACK, 1.0)
