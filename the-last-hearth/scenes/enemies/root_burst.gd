class_name RootBurst
extends Node2D
## D2: roots about to break out of the ground: earth swells in the exact circle they hit, then they
## spear up once. Used by the Ash Root and the Elder Root. Lives on the floor and goes on after its
## owner is staggered (the roots are already on their way), but not after the owner is dead.

const LINGER: float = 0.4
const DARK: Color = Color(0.1, 0.08, 0.09)
const BARK: Color = Color(0.36, 0.26, 0.22)
const LIGHT: Color = Color(0.52, 0.4, 0.3)

var radius: float = 18.0
var fuse: float = 0.8
var damage: int = 1
var push: float = 130.0
var attacker: Enemy = null

var _age: float = 0.0
var _landed: bool = false
var _seed: float = randf() * TAU


static func at(who: Enemy, spot: Vector2, wide: float, seconds: float, hurt: int = 1) -> RootBurst:
	var burst: RootBurst = RootBurst.new()
	burst.attacker = who
	burst.radius = wide
	burst.fuse = seconds
	burst.damage = hurt
	who.get_parent().add_child(burst)
	burst.global_position = spot
	return burst


func _ready() -> void:
	add_to_group(&"danger_spots")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func has_landed() -> bool:
	return _landed


func _physics_process(delta: float) -> void:
	_age += delta / Difficulty.warning_factor()
	queue_redraw()
	if _landed:
		if _age >= fuse + LINGER:
			queue_free()
	elif attacker != null and (not is_instance_valid(attacker) or attacker.is_dead()):
		queue_free()
	elif _age >= fuse:
		_land()


func _land() -> void:
	_landed = true
	remove_from_group(&"danger_spots")
	EventBus.sfx_requested.emit(&"root_burst")
	SkillFx.rocks(get_parent(), global_position, 4)
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body == null or body.global_position.distance_to(global_position) > radius + 4.0:
				continue
			var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
			if hurtbox != null:
				hurtbox.receive_hit(damage, global_position.direction_to(body.global_position) * push, self)


func _draw() -> void:
	if not _landed:
		var ratio: float = clampf(_age / maxf(fuse, 0.01), 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(MoveTelegraph.RED, 0.12))
		draw_circle(Vector2.ZERO, radius * ratio, Color(MoveTelegraph.RED, 0.22))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(MoveTelegraph.RED, 0.9), 1.0)
		WarningPattern.circle(self, Vector2.ZERO, radius)
		for i: int in 5:
			var way: Vector2 = Vector2.from_angle(_seed + i * TAU / 5.0)
			var shake: float = sin(_age * 40.0 + i) * ratio
			draw_line(way * radius * 0.25 + Vector2(shake, 0), way * radius * (0.3 + 0.55 * ratio), DARK, 2.0)
		return
	var t: float = clampf((_age - fuse) / LINGER, 0.0, 1.0)
	var up: float = (1.0 - t * t) * minf((_age - fuse) / 0.05, 1.0)
	for i: int in 6:
		var foot: Vector2 = Vector2.from_angle(_seed + i * TAU / 6.0) * radius * (0.25 if i % 2 == 0 else 0.62)
		foot.y *= 0.7
		var tip: Vector2 = foot + Vector2(sin(_seed + i * 2.1) * 6.0, -(26.0 if i % 2 == 0 else 17.0)) * up
		draw_line(foot, tip, Color(DARK, 1.0 - t * 0.6), 6.0)
		draw_line(foot, tip, Color(BARK, 1.0 - t * 0.6), 4.0)
		draw_line(foot + Vector2(-1, 0), tip, Color(LIGHT, 1.0 - t * 0.6), 1.0)
