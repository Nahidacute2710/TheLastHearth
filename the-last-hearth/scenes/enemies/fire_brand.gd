class_name FireBrand
extends LobbedRock
## D2: a burning stick thrown at oil: where it lands, everything that can burn catches fire.

const TOUCH: float = 12.0


static func throw_at(who: Enemy, from: Vector2, to: Vector2, seconds: float) -> FireBrand:
	var brand: FireBrand = FireBrand.new()
	brand.thrower = who
	brand.radius = TOUCH
	brand.flight = seconds
	who.get_parent().add_child(brand)
	brand.launch(from, to)
	EventBus.sfx_requested.emit(&"rock_throw")
	return brand


func _land() -> void:
	set_physics_process(false)
	Reactions.touch_with_fire(get_tree(), global_position, radius)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position, Vector2.UP, 8, 70.0)
	queue_free()


func reflect(_by: Node2D, _facing: Vector2, _dealt: int) -> void:
	pass


func _draw() -> void:
	var t: float = clampf(_age / flight, 0.0, 1.0)
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * 0.6 * sin(PI * t))
	draw_set_transform(at, _age * 14.0)
	draw_line(Vector2(-5, 0), Vector2(4, 0), Color(0.36, 0.24, 0.16), 2.0)
	SkillFx.draw_flames(self, Vector2(5, 0), 2.5, 3, _age * 3.0, 7.0, 1.0)
