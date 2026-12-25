class_name SpitCoal
extends LobbedRock
## Burning coal spat by a Coal Beetle or its mother (D1): lands like a lobbed rock and leaves the
## floor burning for a while.

const BURN_LIFE: float = 2.6
const TAIL: int = 7

## Seconds the puddle it leaves stays hot.
var burn_life: float = BURN_LIFE


func _land() -> void:
	var zone: BurnZone = BurnZone.new()
	zone.radius = radius * 0.8
	zone.life = burn_life
	zone.player = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	# The landing itself hurts; the ground only from the next beat on.
	zone._tick_left = BurnZone.TICK
	get_parent().add_child(zone)
	zone.global_position = global_position
	SkillFx.sparks(get_parent(), global_position, Vector2.UP, 10, 120.0)
	super._land()


func _draw() -> void:
	super._draw()
	var t: float = clampf(_age / flight, 0.0, 1.0)
	# The tail burns along the way it came.
	for i: int in range(TAIL, 0, -1):
		var back: float = t - i * 0.035
		if back > 0.0:
			var spot: Vector2 = _from.lerp(Vector2.ZERO, back) + Vector2(sin(_age * 40.0 + i) * 1.2, -PEAK * sin(PI * back))
			draw_circle(spot, lerpf(4.6, 1.2, float(i) / TAIL), Color(Vfx.FIRE_ORANGE.lerp(Color(0.7, 0.15, 0.08), float(i) / TAIL), 0.85 - 0.09 * i))
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 4.5, Vfx.FIRE_ORANGE)
	draw_circle(at, 2.5, Vfx.FIRE_YELLOW)
