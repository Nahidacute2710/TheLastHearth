class_name LightPool
extends Node2D
## VFX batch V7: the light of a flame (lantern, altar, furnace, campfire) flickering on the floor,
## with dust motes floating in it. Child of the fire; `lit` says when it burns (empty = always).
## "Mới" only. In group "light_pool" (tests).

const FLICKER_SPEED: float = 7.0
const MOTES: int = 8

var radius: float = 40.0
var color: Color = Color.WHITE
var energy: float = 0.6
var lit: Callable = Callable()

var _light: PointLight2D = null
var _motes: CPUParticles2D = null
var _time: float = 0.0


## Adds a light pool to `fire` at `offset`. `is_lit` returns whether it burns now.
static func attach(fire: Node2D, offset: Vector2, pool_radius: float, pool_color: Color, pool_energy: float, is_lit: Callable = Callable()) -> LightPool:
	var pool: LightPool = LightPool.new()
	pool.radius = pool_radius
	pool.color = pool_color
	pool.energy = pool_energy
	pool.lit = is_lit
	pool.position = offset
	fire.add_child(pool)
	return pool


func _ready() -> void:
	name = "LightPool"
	add_to_group(&"light_pool")
	_time = randf() * 10.0
	_light = PointLight2D.new()
	_light.texture = Vfx.light_texture()
	_light.texture_scale = radius / 32.0
	_light.color = color
	add_child(_light)
	_motes = CPUParticles2D.new()
	_motes.amount = MOTES
	_motes.lifetime = 4.0
	_motes.preprocess = 4.0
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = radius * 0.6
	_motes.direction = Vector2.UP
	_motes.spread = 180.0
	_motes.gravity = Vector2(0, -2)
	_motes.initial_velocity_min = 1.0
	_motes.initial_velocity_max = 4.0
	var ramp: Gradient = Gradient.new()
	var mote: Color = Vfx.glow(Vfx.FIRE_CORE, 1.15)
	ramp.set_color(0, Color(mote, 0.0))
	ramp.set_color(1, Color(mote, 0.0))
	ramp.add_point(0.3, Color(mote, 0.7))
	ramp.add_point(0.7, Color(mote, 0.7))
	_motes.color_ramp = ramp
	_motes.z_as_relative = false
	_motes.z_index = Vfx.Z_FX
	add_child(_motes)
	_update()


func is_burning() -> bool:
	return Vfx.enabled() and (not lit.is_valid() or bool(lit.call()))


func _process(delta: float) -> void:
	_time += delta
	_update()


func _update() -> void:
	var burning: bool = is_burning()
	_light.visible = burning
	_motes.emitting = burning
	_motes.visible = burning
	if burning:
		# Two sines out of step: an uneven, living flicker (shadows "breathe" on the floor).
		var flicker: float = 0.82 + 0.1 * sin(_time * FLICKER_SPEED) + 0.08 * sin(_time * FLICKER_SPEED * 2.3 + 1.3)
		_light.energy = energy * flicker * (0.6 if GameSettings.flashes_reduced else 1.0) * (1.4 if ArtStyle.is_v2() else 1.0)
		# Phong cách v2: fire lights a wide pool in the dark (≥ 96 px).
		var reach: float = maxf(radius * 2.0, 96.0) if ArtStyle.is_v2() else radius
		_light.texture_scale = reach / 32.0 * (0.96 + 0.04 * flicker)
