class_name AmbientFx
extends Node2D
## VFX batch V7: the air of a place, following the camera. Several drifting layers (far ash under
## the fog, near flakes above it), water dripping from the Mine ceiling, a mist band in the Ash
## Forest. Visual only, a fixed small number of particles; "Mới" only (hidden with "Tạm").
## Added by AbandonedMine / AshForest (FixedDungeon._ready). In group "ambient_fx" (tests).

enum Place { MINE, FOREST, RUINS, CELLAR }

const VIEW: Vector2 = Vector2(640, 360)
## Far layer under the ash fog (z 3), near layer above it.
const FAR_Z: int = 2
const DRIP_EVERY_MIN: float = 0.9
const DRIP_EVERY_MAX: float = 2.2
const DRIP_FALL: float = 22.0
const DRIP_TIME: float = 0.35
const SPLASH_TIME: float = 0.3

const AFTER_SHARE: float = 0.35

var place: Place = Place.MINE

var _layers: Array[CPUParticles2D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _drip_left: float = 1.0
## Live drops: x, y (global landing spot), age.
var _drops: Array[Vector3] = []


func _ready() -> void:
	name = "AmbientFx"
	add_to_group(&"ambient_fx")
	_rng.randomize()
	match place:
		Place.MINE:
			_layers.append(_layer(28, Color(Vfx.ASH, 0.35), 1.0, Vector2(4, 3), 14.0, FAR_Z))
			_layers.append(_layer(14, Color(Vfx.ASH_LIGHT, 0.6), 1.5, Vector2(9, 5), 10.0, Vfx.Z_FX))
		Place.FOREST:
			_layers.append(_layer(36, Color(Vfx.ASH, 0.4), 1.0, Vector2(6, 6), 12.0, FAR_Z))
			_layers.append(_layer(18, Color(Vfx.ASH_LIGHT, 0.65), 2.0, Vector2(12, 9), 9.0, Vfx.Z_FX))
			_layers.append(_mist())
		Place.RUINS:
			# Ash falls straight and slow, like snow: no fire makes it (LETTER_HEARTH_4).
			_layers.append(_layer(44, Color(Vfx.ASH_LIGHT, 0.45), 1.0, Vector2(2, 9), 14.0, FAR_Z))
			_layers.append(_layer(22, Color(Vfx.ASH_LIGHT, 0.75), 2.0, Vector2(3, 14), 10.0, Vfx.Z_FX))
		Place.CELLAR:
			# Dust under a floor people walk on.
			_layers.append(_layer(22, Color(Vfx.ASH_LIGHT, 0.4), 1.0, Vector2(2, 4), 14.0, FAR_Z))
	_apply_style()
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())


func _process(delta: float) -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		var center: Vector2 = camera.get_screen_center_position()
		for layer: CPUParticles2D in _layers:
			layer.global_position = center
	if not visible:
		return
	if place == Place.MINE and camera != null:
		_tick_drips(delta, camera.get_screen_center_position())


func get_drop_count() -> int:
	return _drops.size()


func _apply_style() -> void:
	visible = Vfx.enabled()
	for layer: CPUParticles2D in _layers:
		layer.emitting = visible
	if not visible:
		_drops.clear()


## A screen-wide layer of slowly drifting flakes (local_coords off: they stay in the world).
func _layer(amount: int, color: Color, size: float, drift: Vector2, lifetime: float, z: int) -> CPUParticles2D:
	var layer: CPUParticles2D = CPUParticles2D.new()
	# D4: once the fire is shared out, the ash is thinning.
	layer.amount = maxi(roundi(amount * AFTER_SHARE), 1) if Ending.is_done() else amount
	layer.lifetime = lifetime
	layer.preprocess = lifetime
	layer.local_coords = false
	layer.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	layer.emission_rect_extents = VIEW * 0.6
	layer.direction = drift.normalized()
	layer.spread = 25.0
	layer.gravity = Vector2.ZERO
	layer.initial_velocity_min = drift.length() * 0.6
	layer.initial_velocity_max = drift.length() * 1.2
	layer.scale_amount_min = size
	layer.scale_amount_max = size * 1.5
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(color, 0.0))
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.2, color)
	ramp.add_point(0.8, color)
	layer.color_ramp = ramp
	layer.z_as_relative = false
	layer.z_index = z
	add_child(layer)
	return layer


## Ash Forest: big faint mist puffs low over the ground, very slow.
func _mist() -> CPUParticles2D:
	var mist: CPUParticles2D = _layer(10, Color(Vfx.SLATE, 0.12), 14.0, Vector2(3, 0), 18.0, FAR_Z)
	mist.texture = Vfx.light_texture()
	mist.scale_amount_min = 1.2
	mist.scale_amount_max = 2.0
	return mist


func _tick_drips(delta: float, center: Vector2) -> void:
	_drip_left -= delta
	if _drip_left <= 0.0:
		_drip_left = _rng.randf_range(DRIP_EVERY_MIN, DRIP_EVERY_MAX)
		var spot: Vector2 = center + Vector2(_rng.randf_range(-VIEW.x * 0.45, VIEW.x * 0.45), _rng.randf_range(-VIEW.y * 0.4, VIEW.y * 0.45))
		_drops.append(Vector3(roundf(spot.x), roundf(spot.y), 0.0))
	for i: int in range(_drops.size() - 1, -1, -1):
		var drop: Vector3 = _drops[i]
		drop.z += delta
		if drop.z >= DRIP_TIME + SPLASH_TIME:
			_drops.remove_at(i)
		else:
			_drops[i] = drop
	queue_redraw()


func _draw() -> void:
	for drop: Vector3 in _drops:
		var land: Vector2 = to_local(Vector2(drop.x, drop.y))
		if drop.z < DRIP_TIME:
			var t: float = drop.z / DRIP_TIME
			draw_rect(Rect2((land + Vector2(0, -DRIP_FALL * (1.0 - t * t))).round(), Vector2(1, 2)), Color(Vfx.HUSH_MAGIC, 0.8))
		else:
			var s: float = (drop.z - DRIP_TIME) / SPLASH_TIME
			draw_arc(land, 1.0 + 3.0 * s, PI, TAU, 8, Color(Vfx.HUSH_BRIGHT, 0.7 * (1.0 - s)), 1.0)
