class_name ScribeBook
extends HitTarget
## C6.3: the open book in the Name-Scribe's hands while he reads (the loop window). Close blows
## count one each; a hit from afar (thrown knife, skill) knocks it out of his hands at once.

const FAR: float = 56.0

var _time: float = 0.0


func _ready() -> void:
	radius = 15.0
	super._ready()
	z_index = 2
	Vfx.make_unshaded(self)


func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	if source != null and is_instance_valid(source) and source.global_position.distance_to(global_position) > FAR:
		_strong = true
	super._on_hurt(damage, knockback, source)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 8.0)
	draw_circle(Vector2.ZERO, 13.0 + pulse * 2.0, Color(Vfx.FIRE_YELLOW, 0.22))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Vfx.glow(Vfx.FIRE_YELLOW, 1.5), 1.5)
	for i: int in hits_needed:
		draw_rect(Rect2(-float(hits_needed) * 3.0 + i * 6.0, 17.0, 4, 4), Color(0.15, 0.12, 0.16) if i < hits else Vfx.FIRE_YELLOW)
