class_name SpitCoal
extends LobbedRock
## Burning coal spat by a Coal Beetle or its mother (D1): lands like a lobbed rock and leaves the
## floor burning for a while.

const BURN_LIFE: float = 2.6


func _land() -> void:
	var zone: BurnZone = BurnZone.new()
	zone.radius = radius * 0.8
	zone.life = BURN_LIFE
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
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 4.5, Vfx.FIRE_ORANGE)
	draw_circle(at, 2.5, Vfx.FIRE_YELLOW)
