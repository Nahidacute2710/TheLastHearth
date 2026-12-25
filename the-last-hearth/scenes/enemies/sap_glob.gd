class_name SapGlob
extends LobbedRock
## D2: a glob of sap spat over cover by an Ash Root. Its landing hurts nobody: it leaves glue on the
## floor for a while (walking slows, dodging does not).

const STAY: float = 6.0
const AMBER: Color = Color(0.72, 0.42, 0.12)

var _landed_for: float = -1.0


static func spit(who: Enemy, from: Vector2, to: Vector2, wide: float) -> SapGlob:
	var glob: SapGlob = SapGlob.new()
	glob.thrower = who
	glob.radius = wide
	glob.flight = 0.8
	who.get_parent().add_child(glob)
	glob.launch(from, to)
	return glob


func is_glue() -> bool:
	return _landed_for >= 0.0


func _physics_process(delta: float) -> void:
	if _landed_for < 0.0:
		super._physics_process(delta)
		return
	queue_redraw()
	_landed_for += delta
	if _landed_for >= STAY:
		queue_free()
		return
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if maren != null and maren.global_position.distance_to(global_position) <= radius:
		maren.wade(ShallowPool.SAP_SLOW)


func _land() -> void:
	_landed_for = 0.0
	z_index = -1
	EventBus.sfx_requested.emit(&"wisp_puff")


func reflect(_by: Node2D, _facing: Vector2, _dealt: int) -> void:
	pass


func _draw() -> void:
	if _landed_for >= 0.0:
		var fade: float = clampf(STAY - _landed_for, 0.0, 1.0)
		var wide: float = radius * minf(_landed_for / 0.12, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.8))
		draw_circle(Vector2.ZERO, wide, Color(0.2, 0.1, 0.08, 0.8 * fade))
		draw_circle(Vector2.ZERO, wide * 0.86, Color(AMBER.darkened(0.35), 0.75 * fade))
		draw_circle(Vector2(-wide * 0.3, -wide * 0.25), wide * 0.28, Color(AMBER, 0.6 * fade))
		draw_circle(Vector2(wide * 0.35, wide * 0.2), wide * 0.14, Color(AMBER, 0.6 * fade))
		return
	var t: float = clampf(_age / flight, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(AMBER, 0.7), 1.0)
	draw_circle(Vector2.ZERO, lerpf(3.0, 7.0, t), Color(0, 0, 0, 0.5))
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 5.5, Color(0.2, 0.1, 0.08))
	draw_circle(at, 4.5, AMBER)
	draw_circle(at + Vector2(-1.5, -1.5), 1.5, Color(1.0, 0.78, 0.4))
