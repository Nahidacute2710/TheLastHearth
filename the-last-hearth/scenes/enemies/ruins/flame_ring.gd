class_name FlameRing
extends Node2D
## D3: a ring of fire that runs outward along the floor. Only its edge burns: stand still inside it,
## or go through it with a dodge or a guard.

const SPEED: float = 120.0
const WIDTH: float = 7.0

var reach: float = 150.0
var damage: int = 1
var radius: float = 12.0

var _owner: Enemy = null
var _struck: bool = false
var _time: float = 0.0


static func go(who: Enemy, far: float, hurts: int) -> FlameRing:
	var ring: FlameRing = FlameRing.new()
	ring._owner = who
	ring.reach = far
	ring.damage = hurts
	who.get_parent().add_child(ring)
	ring.global_position = who.global_position
	return ring


func _ready() -> void:
	add_to_group(&"flame_rings")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func _physics_process(delta: float) -> void:
	_time += delta
	radius += SPEED * delta
	queue_redraw()
	if radius >= reach or (is_instance_valid(_owner) and (_owner.kneeling or _owner.is_dead())):
		queue_free()
		return
	if _struck:
		return
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var body: Node2D = node as Node2D
		if body == null or absf(body.global_position.distance_to(global_position) - radius) > WIDTH:
			continue
		var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
		if hurtbox != null:
			hurtbox.receive_hit(damage, global_position.direction_to(body.global_position) * 90.0, self)
			_struck = true


func _draw() -> void:
	var fade: float = clampf((reach - radius) / 30.0, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(MoveTelegraph.RED, 0.85 * fade), 2.0)
	draw_arc(Vector2.ZERO, radius + 14.0, 0.0, TAU, 56, Color(MoveTelegraph.RED, 0.3 * fade), 1.0)
	SkillFx.draw_flames(self, Vector2.ZERO, radius, int(radius * 0.28) + 6, _time, 9.0, fade)
