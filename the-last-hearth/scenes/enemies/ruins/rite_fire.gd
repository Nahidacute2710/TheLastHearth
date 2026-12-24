class_name RiteFire
extends BurnZone
## C6: BurnZone as it looks in the Ruins: a lit patch with small tongues of flame that shrink before
## it goes out. Same rules as BurnZone (damage every TICK while Maren stands inside). Used by the
## Drifting Lantern, the Torchbearer and the Hollow Celebrant.

const TONGUES: int = 5
## Seconds the flames need to catch: nobody is burnt before that, so stepping off is always possible.
const CATCH_TIME: float = 0.4

var _time: float = 0.0


static func light(parent: Node, at: Vector2, size: float, seconds: float, damage_per_tick: int, victim: Node2D) -> RiteFire:
	var fire: RiteFire = RiteFire.new()
	fire.radius = size
	fire.life = seconds
	fire.damage = damage_per_tick
	fire.player = victim
	parent.add_child(fire)
	fire.global_position = at
	return fire


func _ready() -> void:
	super._ready()
	add_to_group(&"rite_fires")
	Vfx.make_unshaded(self)


func _physics_process(delta: float) -> void:
	_time += delta
	if _time < CATCH_TIME:
		life -= delta
		queue_redraw()
		return
	super._physics_process(delta)


func _draw() -> void:
	var strength: float = clampf(life / 0.5, 0.0, 1.0) * clampf(_time / CATCH_TIME, 0.15, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(Vfx.EMBER_RED, 0.3 * strength))
	draw_circle(Vector2.ZERO, radius * 0.7, Color(Vfx.FIRE_ORANGE, 0.35 * strength))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(Vfx.FIRE_ORANGE, 0.8 * strength), 1.0)
	for i: int in TONGUES:
		var angle: float = TAU * float(i) / TONGUES + float(int(position.x) % 7)
		var foot: Vector2 = Vector2.from_angle(angle) * radius * (0.62 if i % 2 == 0 else 0.3)
		var height: float = (7.0 + 3.0 * sin(_time * 9.0 + i * 1.9)) * strength
		var lean: float = sin(_time * 7.0 + i) * 1.5
		if height > 1.0:
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-2.5, 0), foot + Vector2(lean, -height), foot + Vector2(2.5, 0)]), Vfx.glow(Vfx.FIRE_ORANGE, 1.4))
		if height > 3.0:
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-1.2, 0), foot + Vector2(lean * 0.6, -height * 0.55), foot + Vector2(1.2, 0)]), Vfx.glow(Vfx.FIRE_YELLOW, 1.6))
