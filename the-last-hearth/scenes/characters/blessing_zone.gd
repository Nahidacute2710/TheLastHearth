class_name BlessingZone
extends Node2D
## A short-lived ground patch left by a Whisper of the Flame (C4.2): the Ringing Anvil hot ring
## (burns enemies every TICK) or the Ash Underfoot trail (slows enemies). Values in RunModifiers 🧪.

const TICK: float = 0.5
const HOT_COLOR: Color = Color(1.0, 0.4, 0.1)
const ASH_COLOR: Color = Color(0.55, 0.52, 0.5)

var radius: float = 32.0
var time_left: float = 2.0
## Damage every TICK to creatures inside (0 = none).
var damage: int = 0
## Speed taken from enemies inside (0..0.9, 0 = none).
var slow: float = 0.0
var source: Node2D = null
var hits: int = 0

var _tick_left: float = TICK
var _start_time: float = 2.0


static func spawn(at: Vector2, zone_radius: float, seconds: float, burn: int, slow_by: float, by: Node2D) -> BlessingZone:
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return null
	var zone: BlessingZone = BlessingZone.new()
	zone.radius = zone_radius
	zone.time_left = seconds
	zone._start_time = seconds
	zone.damage = burn
	zone.slow = slow_by
	zone.source = by
	level.add_child(zone)
	zone.global_position = at
	zone.reset_physics_interpolation()
	return zone


func _physics_process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		queue_free()
		return
	if slow > 0.0:
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node as Enemy
			if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to(global_position) <= radius:
				enemy.apply_warmth(slow, 1.0, 0.1)
	if damage > 0:
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left += TICK
			hits += CombatArea.blast(get_parent() as Node2D, global_position, radius, damage, 20.0, source)


func _draw() -> void:
	var fade: float = clampf(time_left / maxf(_start_time, 0.01), 0.0, 1.0)
	if damage > 0 and Vfx.enabled():
		# Her own fire is flames and embers, never a ring: rings on the floor are what enemies announce.
		draw_circle(Vector2.ZERO, radius, Color(HOT_COLOR, 0.12 * fade))
		SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.55, 6, time_left * 1.7 + position.x, 9.0, 0.85 * fade)
		return
	var color: Color = HOT_COLOR if damage > 0 else ASH_COLOR
	draw_circle(Vector2.ZERO, radius, Color(color, 0.18 * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(color, 0.6 * fade), 1.0)
