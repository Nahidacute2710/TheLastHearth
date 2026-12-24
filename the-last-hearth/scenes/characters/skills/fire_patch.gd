class_name FirePatch
extends Node2D
## Ground that keeps burning for a while (D1): whoever stands in it burns. Left by Coal Leap's
## Furnace Mouth and laid along Coal Road.

const IGNITE: float = 1.6
const EVERY: float = 0.4

var radius: float = 24.0
var time_left: float = 4.0
var _next: float = 0.0


static func spawn(parent: Node, at: Vector2, patch_radius: float, seconds: float) -> FirePatch:
	var patch: FirePatch = FirePatch.new()
	patch.radius = patch_radius
	patch.time_left = seconds
	parent.add_child(patch)
	patch.global_position = at
	patch.reset_physics_interpolation()
	return patch


func _ready() -> void:
	add_to_group(&"fire_patches")
	Vfx.make_emissive(self)
	if Vfx.enabled():
		Vfx.steady_light(self, Vector2.ZERO, Vfx.FIRE_ORANGE, radius * 2.0, 0.55)


func _physics_process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		queue_free()
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	for enemy: Enemy in SkillAction.enemies_near(get_tree(), global_position, radius):
		enemy.burn.ignite(IGNITE)
	Reactions.touch_with_fire(get_tree(), global_position, radius)


func _draw() -> void:
	var fade: float = clampf(time_left / 0.6, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(Vfx.FIRE_ORANGE, 0.18 * fade))
	draw_circle(Vector2.ZERO, radius * 0.6, Color(Vfx.FIRE_ORANGE, 0.16 * fade))
	SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.85, 9, time_left, 8.0, fade)
	SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.4, 5, -time_left, 10.0, fade)
