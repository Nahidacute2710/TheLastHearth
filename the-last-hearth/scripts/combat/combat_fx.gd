class_name CombatFx
extends RefCounted
## One-shot placeholder particles for hit feel (Lô Hoàn Thiện P1): sparks flying along the hit,
## and the ash an enemy crumbles into (Ash = Forgetting). Visual only: no gameplay effect.
## Particles are added to the given parent (not the enemy) so they outlive a freed enemy.

const SPARK_AMOUNT: int = 8
const SPARK_AMOUNT_ARMORED: int = 12
const SPARK_LIFETIME: float = 0.22
const SPARK_SPREAD_DEGREES: float = 28.0
const SPARK_SPEED_MIN: float = 70.0
const SPARK_SPEED_MAX: float = 140.0
const SPARK_COLOR: Color = Color(1.6, 1.5, 1.3)
## Armoured hits throw hotter, metallic sparks.
const SPARK_COLOR_ARMORED: Color = Color(1.9, 1.3, 0.55)
const ASH_AMOUNT: int = 22
const ASH_LIFETIME: float = 0.9
const ASH_COLOR: Color = Color(0.62, 0.58, 0.56)
const ASH_EMBER_COLOR: Color = Color(1.4, 0.75, 0.4)
## Body height the particles start from (sprites stand on their feet).
const BODY_OFFSET: Vector2 = Vector2(0, -8)

## Group of every particle node made here (tests count them; settings may thin them).
const GROUP: StringName = &"combat_fx"
const ASH_FLAKE_ART: String = "res://assets/effects/vfx_ash_flake.png"


## Sparks at `at` (global) flying along `direction`. Returns the node (already emitting).
static func hit_sparks(parent: Node, at: Vector2, direction: Vector2, armored: bool) -> CPUParticles2D:
	var sparks: CPUParticles2D = _make(parent, at + BODY_OFFSET)
	if sparks == null:
		return null
	sparks.name = "HitSparks"
	sparks.amount = SPARK_AMOUNT_ARMORED if armored else SPARK_AMOUNT
	if GameSettings.flashes_reduced:
		sparks.amount = maxi(sparks.amount / 2, 3)
	sparks.lifetime = SPARK_LIFETIME
	sparks.explosiveness = 1.0
	sparks.direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	sparks.spread = SPARK_SPREAD_DEGREES
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = SPARK_SPEED_MIN
	sparks.initial_velocity_max = SPARK_SPEED_MAX
	sparks.damping_min = 250.0
	sparks.damping_max = 400.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color = SPARK_COLOR_ARMORED if armored else SPARK_COLOR
	if GameSettings.flashes_reduced:
		sparks.color = sparks.color.darkened(0.35)
	sparks.color_ramp = _fade_ramp()
	sparks.emitting = true
	return sparks


## Grey ash with a few embers drifting up and fading: what a Hollow leaves when it dies.
static func ash_burst(parent: Node, at: Vector2, radius: float) -> CPUParticles2D:
	var ash: CPUParticles2D = _make(parent, at + BODY_OFFSET)
	if ash == null:
		return null
	ash.name = "AshBurst"
	ash.amount = ASH_AMOUNT
	ash.lifetime = ASH_LIFETIME
	ash.explosiveness = 0.85
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	ash.emission_sphere_radius = maxf(radius, 4.0)
	ash.direction = Vector2.UP
	ash.spread = 70.0
	ash.gravity = Vector2(0, -18)
	ash.initial_velocity_min = 6.0
	ash.initial_velocity_max = 22.0
	ash.damping_min = 8.0
	ash.damping_max = 16.0
	ash.scale_amount_min = 1.0
	ash.scale_amount_max = 2.5
	# Lô Art Thử Nghiệm: drawn flakes (white, tinted by the colour ramp) instead of square dots.
	var flake: Texture2D = ArtStyle.texture(ASH_FLAKE_ART)
	if flake != null:
		ash.texture = flake
		ash.scale_amount_min = 0.8
		ash.scale_amount_max = 1.2
	var colors: Gradient = Gradient.new()
	colors.set_color(0, ASH_EMBER_COLOR)
	colors.set_color(1, Color(ASH_COLOR, 0.0))
	colors.add_point(0.25, ASH_COLOR)
	ash.color_ramp = colors
	ash.emitting = true
	return ash


static func _make(parent: Node, at: Vector2) -> CPUParticles2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.one_shot = true
	particles.emitting = false
	particles.z_index = Vfx.Z_FX
	particles.add_to_group(GROUP)
	parent.add_child(particles)
	particles.global_position = at
	particles.reset_physics_interpolation()
	particles.finished.connect(particles.queue_free)
	return particles


static func _fade_ramp() -> Gradient:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	return fade
