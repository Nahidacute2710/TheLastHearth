class_name Rubble
extends StaticBody2D
## C3.2: broken rock on the floor after a rock missed the Foreman (redesign/BOSSES.md §2.4). Blocks
## like a wall (a charge into it stuns the boss) and crumbles after `life` seconds. Placeholder.

const SIZE: Vector2 = Vector2(14.0, 10.0)
const COLOR: Color = Color(0.4, 0.36, 0.33)

var life: float = 10.0


func _ready() -> void:
	ArtStyle.watch(self)
	collision_layer = 1
	collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	shape.position = Vector2(0.0, -SIZE.y * 0.5)
	add_child(shape)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/world/env_rubble.png", Vector2(-12, -14)):
		return
	draw_rect(Rect2(Vector2(-SIZE.x * 0.5, -SIZE.y), SIZE), COLOR)
