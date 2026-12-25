class_name FlungShield
extends Node2D
## D3: the Guard-Captain's gate, thrown. Hits whoever is in its way once, stops at a wall or after
## REACH, and stays there on the floor. When he is relit, light comes through its cracks.

const ART: Texture2D = preload("res://assets/enemies/guard_captain/enm_guard_captain_gate.png")
const SPEED: float = 420.0
const REACH: float = 330.0
const WIDTH: float = 18.0

var direction: Vector2 = Vector2.RIGHT
var flying: bool = true

var _thrower: Enemy = null
var _gone: float = 0.0
var _spin: float = 0.0
var _struck: bool = false
var _light: float = -1.0


static func throw_from(who: Enemy, along: Vector2) -> FlungShield:
	var gate: FlungShield = FlungShield.new()
	gate._thrower = who
	gate.direction = along.normalized()
	who.get_parent().add_child(gate)
	gate.global_position = who.global_position + gate.direction * 14.0
	gate.reset_physics_interpolation()
	return gate


func open_up() -> void:
	_light = 0.0
	EventBus.sfx_requested.emit(&"hearth_kindle")
	for i: int in 6:
		MemoryMote.spawn(get_parent(), global_position + Vector2(randf_range(-16, 16), randf_range(-12, 2)), 0.3 + i * 0.22)


func _physics_process(delta: float) -> void:
	if _light >= 0.0:
		_light += delta
		queue_redraw()
	if not flying:
		return
	var step: Vector2 = direction * SPEED * delta
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step + direction * 12.0, Enemy.WORLD_MASK)
	_gone += step.length()
	_spin += delta * 14.0
	if _gone >= REACH or not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		flying = false
		z_index = -1
		EventBus.sfx_requested.emit(&"beetle_crash")
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), global_position, -direction, 12, 70.0)
		queue_redraw()
		return
	global_position += step
	_hit_her()
	queue_redraw()


func _hit_her() -> void:
	if _struck:
		return
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body == null or body.global_position.distance_to(global_position) > WIDTH:
				continue
			var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
			if hurtbox != null and hurtbox.receive_hit(1, direction * 260.0, self):
				_struck = true


func _draw() -> void:
	if flying:
		draw_set_transform(Vector2(0, -12), _spin, Vector2.ONE)
		draw_texture(ART, -ART.get_size() * 0.5)
		return
	draw_set_transform(Vector2(0, -3), 0.12, Vector2(1.0, 0.62))
	draw_texture(ART, -ART.get_size() * 0.5, Color(0.8, 0.82, 0.9))
	if _light >= 0.0:
		var glow: float = minf(_light * 1.2, 1.0) * clampf((3.4 - _light), 0.0, 1.0)
		for x: float in [-7.0, -1.0, 6.0]:
			draw_line(Vector2(x, -15), Vector2(x + 2.0, 15), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.8), glow), 2.0)
