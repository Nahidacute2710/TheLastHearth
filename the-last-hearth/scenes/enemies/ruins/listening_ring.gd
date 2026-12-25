class_name ListeningRing
extends Node2D
## D3: the ring that runs out from the Blind Librarian's stave. It hurts nobody; it only tells her
## who stands inside. Pale and dotted, so it cannot be taken for a warning.

const TIME: float = 0.5

var _reach: float = 120.0
var _age: float = 0.0


static func go(who: Node2D, reach: float) -> void:
	var ring: ListeningRing = ListeningRing.new()
	ring._reach = reach
	who.get_parent().add_child(ring)
	ring.global_position = who.global_position


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME + 0.3:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var far: float = _reach * clampf(_age / TIME, 0.0, 1.0)
	var fade: float = 1.0 - clampf((_age - TIME) / 0.3, 0.0, 1.0)
	for i: int in 40:
		var way: Vector2 = Vector2.from_angle(TAU * i / 40.0)
		draw_circle(way * far, 1.5, Color(Vfx.HUSH_BRIGHT, 0.75 * fade))
