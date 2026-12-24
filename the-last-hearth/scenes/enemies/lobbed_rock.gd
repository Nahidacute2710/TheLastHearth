class_name LobbedRock
extends Node2D
## A rock thrown high over cover (D1): its shadow and a red ring wait where it will land. Lands
## after `flight` seconds; whoever stands in the ring is hit. A parry in time knocks it back.

const RING: Color = Color(1.0, 0.45, 0.2, 0.9)
const PEAK: float = 62.0

var flight: float = 1.0
var radius: float = 19.0
var damage: int = 1
var thrower: Enemy = null

var _from: Vector2 = Vector2.ZERO
var _age: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func launch(from: Vector2, to: Vector2) -> void:
	_from = from - to
	global_position = to
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= flight:
		_land()


func _land() -> void:
	set_physics_process(false)
	EventBus.sfx_requested.emit(&"rock_fall")
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body != null and body.global_position.distance_to(global_position) <= radius + 4.0:
				var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
				if hurtbox != null:
					hurtbox.receive_hit(damage, global_position.direction_to(body.global_position) * 90.0, self)
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.RUBBLE, radius * 0.6, 2.5)
	SkillFx.rocks(get_parent(), global_position, 6)
	queue_free()


## Turned by a parry as it came down: whoever threw it is hit by the shards.
func reflect(by: Node2D, _facing: Vector2, dealt: int) -> void:
	if thrower == null or not is_instance_valid(thrower) or thrower.is_dead():
		return
	var effects: HitEffects = HitEffects.new()
	effects.crack = PlayerGuard.PARRY_CRACK
	effects.trick = &"reflect"
	CombatArea.hit(thrower.get_hurtbox(), dealt, global_position, 80.0, by, effects)


func _draw() -> void:
	var t: float = clampf(_age / flight, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * lerpf(0.3, 1.0, t), Color(1.0, 0.3, 0.15, 0.2))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, RING, 1.0)
	draw_circle(Vector2.ZERO, lerpf(3.0, 7.0, t), Color(0, 0, 0, 0.5))
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 5.5, Color(0.12, 0.11, 0.14))
	draw_circle(at, 4.5, Color(0.42, 0.42, 0.48))
	draw_circle(at + Vector2(-1.5, -1.5), 1.5, Color(0.62, 0.62, 0.68))
