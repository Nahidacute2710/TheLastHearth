class_name TorchPole
extends HitTarget
## C6.3: the Torchbearer's torch planted in the floor (the loop window). Ground Slam or Axe Spin
## knock it over at once; the hammer and the axe count double; every other blow counts one.

const HEAVY: Array[StringName] = [&"smith_hammer", &"woodcutter_axe"]
const WOOD: Color = Color("6e4a3a")
const WOOD_LIGHT: Color = Color("c98e5a")

var maren: Node2D = null

var _time: float = 0.0


func _ready() -> void:
	radius = 13.0
	super._ready()
	get_hurtbox().position = Vector2(0, -8)
	LightPool.attach(self, Vector2(0, -44), 70.0, Vfx.FIRE_ORANGE, 0.8)


func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon != null and weapon.id in HEAVY:
		var attack: Node = maren.get_node_or_null(^"%WeaponPivot") if maren != null and is_instance_valid(maren) else null
		var special: Node = attack.call(&"get_special") as Node if attack != null else null
		if special != null and bool(special.call(&"is_busy")):
			_strong = true
		else:
			hits += 1
	super._on_hurt(damage, knockback, source)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# It leans further with every blow, orange along the edge: this thing can fall.
	var lean: float = 0.12 + 0.12 * float(hits)
	draw_set_transform(Vector2.ZERO, lean + sin(_time * 5.0) * 0.02)
	draw_rect(Rect2(-3, -44, 6, 46), Color(0.1, 0.08, 0.1))
	draw_rect(Rect2(-2, -44, 4, 45), WOOD)
	draw_rect(Rect2(-2, -44, 1, 45), WOOD_LIGHT)
	draw_rect(Rect2(-4, -46, 1, 46), Vfx.glow(Vfx.FIRE_ORANGE, 1.4))
	for k: int in 3:
		var height: float = 16.0 - k * 4.0 + 2.5 * sin(_time * 9.0 + k)
		var tint: Color = [Vfx.EMBER_RED, Vfx.FIRE_ORANGE, Vfx.FIRE_YELLOW][k]
		draw_colored_polygon(PackedVector2Array([Vector2(-6 + k * 1.6, -43), Vector2(sin(_time * 7.0) * 2.0, -44 - height), Vector2(6 - k * 1.6, -43)]), Vfx.glow(tint, 1.4))
	draw_set_transform(Vector2.ZERO)
	for i: int in hits_needed:
		draw_rect(Rect2(-float(hits_needed) * 3.0 + i * 6.0, 6.0, 4, 4), Color(0.15, 0.12, 0.16) if i < hits else Vfx.FIRE_YELLOW)
