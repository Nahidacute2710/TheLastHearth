class_name RoomPit
extends StaticBody2D
## A hole in the floor of a Mine room (D1): walkers stop at its edge, bats, thrown rocks and glances
## cross it (physics layer 7, "Pit"). Enemies' navigation goes around it (AbandonedMine).

const LAYER: int = 64
const EDGE: Color = Color("5b4636")
const DEPTHS: Array[Color] = [Color("231a20"), Color("17121a"), Color("0d0a12"), Color("060509")]

@export var size: Vector2 = Vector2(48, 48)


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	z_as_relative = false
	z_index = Level.Z_FLOOR
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: queue_redraw())


func outline() -> PackedVector2Array:
	var half: Vector2 = size * 0.5
	return PackedVector2Array([position - half, position + Vector2(half.x, -half.y), position + half, position + Vector2(-half.x, half.y)])


## The painted rooms show the hole themselves.
func _draw() -> void:
	if ArtStyle.is_v2():
		return
	var box: Rect2 = Rect2(-size * 0.5, size)
	draw_rect(box, EDGE)
	for i: int in DEPTHS.size():
		var inset: float = 1.0 + 4.0 * i
		if inset * 2.0 < minf(size.x, size.y):
			draw_rect(box.grow(-inset), DEPTHS[i])
