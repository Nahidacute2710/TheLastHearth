class_name KneelMark
extends Node2D
## D2 (COMBAT_V2.md §8.2): the place where a boss kneels: a warm ring breathing on the floor, flakes
## of ash leaving him upward, and the `interact` key over his head for as long as it takes.

const WARM: Color = Color(1.0, 0.78, 0.42)
const RING: float = 30.0

var _time: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	scale = MoveTelegraph.unscaled(get_parent() as Node2D)


func _process(delta: float) -> void:
	_time += delta
	var enemy: Enemy = get_parent() as Enemy
	if enemy == null or not enemy.kneeling:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var enemy: Enemy = get_parent() as Enemy
	var breath: float = 0.5 + 0.5 * sin(_time * 2.2)
	var glow: Color = Vfx.glow(WARM, 1.4) if Vfx.enabled() else WARM
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	var waiting: bool = enemy.can_be_relit() and (maren == null or not maren.get_relight().is_active())
	if waiting:  # once she raises the lantern its own light tells the story
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, RING + 3.0 * breath, 0.0, TAU, 40, Color(glow, 0.35 + 0.35 * breath), 1.0)
		draw_circle(Vector2.ZERO, RING, Color(WARM, 0.05 + 0.05 * breath))
		draw_set_transform(Vector2.ZERO)
	for i: int in 12:
		var rise: float = fposmod(_time * 0.35 + i * 0.29, 1.0)
		var at: Vector2 = Vector2(sin(i * 2.4 + _time) * 16.0, -6.0 - rise * 46.0)
		draw_rect(Rect2(at.round(), Vector2(1, 1) * (2.0 if i % 3 == 0 else 1.0)), Color(glow, 0.8 * (1.0 - rise)))
	if waiting:
		CrackMeter.draw_key(self, Vector2(0, -enemy.get_head_height() * enemy.global_scale.y - 12.0), _time, WARM)
