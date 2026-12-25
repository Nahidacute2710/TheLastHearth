class_name SwingTrail
extends Node2D
## VFX batch V2: the weapon's slash trail, child of the WeaponPivot (turns with the swing). With
## "Đồ họa: Mới" it replaces the placeholder swing sprite; the hitbox and timing are untouched.
## Styles: Pickaxe orange arc + sparks; Cleaver several thin fast silver arcs; Hammer heavy arc
## + floor cracks + dust (bigger with the charge level); Axe an ash wind ring.

enum Style { PICKAXE, CLEAVER, HAMMER, AXE, PLAIN }

const STYLE_BY_WEAPON: Dictionary[StringName, Style] = {
	&"rusty_pickaxe": Style.PICKAXE,
	&"kitchen_cleaver": Style.CLEAVER,
	&"smith_hammer": Style.HAMMER,
	&"woodcutter_axe": Style.AXE,
}
## Half the swept angle (radians) per style 🧪.
const HALF_ARC: Dictionary[Style, float] = {
	Style.PICKAXE: 1.2, Style.CLEAVER: 1.1, Style.HAMMER: 1.35, Style.AXE: 2.8, Style.PLAIN: 1.0,
}
const SEGMENTS: int = 18
const WIDE_ARC: float = 215.0
const THRUST_ARC: float = 70.0
## How long the trail lingers after the active part (the sweep itself takes the active time).
const LINGER: float = 0.1

var style: Style = Style.PLAIN
## 0 = normal step; 1..3 hammer charge level; finisher steps use 1.
var strength: int = 0

## C6.5: the weapon was tempered in the Ruins' fire (looks only).
var tempered: bool = false

## D2: edge colour of the forge branch (clear = none).
var branch_edge: Color = Color.TRANSPARENT

var _reach: float = 12.0
var _width: float = 4.0
var _sweep: float = 0.1
var _age: float = 0.0
var _life: float = 0.0
var _half: float = 0.0
var _sign: float = 1.0
var _color: Color = Color.WHITE


func _ready() -> void:
	Vfx.make_unshaded(self)
	name = "SwingTrail"
	z_as_relative = false
	z_index = Vfx.Z_FX
	visible = false


static func style_for(weapon: WeaponData) -> Style:
	return STYLE_BY_WEAPON.get(weapon.id, Style.PLAIN) if weapon != null else Style.PLAIN


## Starts a trail: `reach` and `radius` of the hit circle, `active` seconds of the sweep.
## `step_index` alternates the sweep side; `power` 0..3 (charge level, finisher = 1).
func play(weapon: WeaponData, reach: float, radius: float, active: float, step_index: int, power: int, arc_degrees: float = 0.0) -> void:
	style = style_for(weapon)
	strength = power
	tempered = weapon != null and GameState.is_weapon_tempered(weapon.id)
	branch_edge = WeaponBranchLook.tint(weapon.branch, Color.TRANSPARENT) if weapon != null else Color.TRANSPARENT
	# D1: sweeps around Maren (and narrow thrusts) draw their own width instead of the weapon's.
	_half = 0.0
	if arc_degrees >= WIDE_ARC:
		_half = deg_to_rad(minf(arc_degrees, 350.0) * 0.5)
		reach = maxf(reach, radius * 0.75)
	elif arc_degrees > 0.0 and arc_degrees <= THRUST_ARC:
		_half = deg_to_rad(arc_degrees * 0.5)
	_reach = reach
	_sweep = maxf(active, 0.05)
	_age = 0.0
	_sign = -1.0 if step_index % 2 == 1 else 1.0
	match style:
		Style.PICKAXE:
			_width = radius * (0.9 + 0.15 * power)
			_color = Vfx.glow(Vfx.FIRE_ORANGE, 1.5)
			_sweep = maxf(active, 0.07)
		Style.CLEAVER:
			_width = maxf(radius * 0.3, 2.0)
			_color = Vfx.glow(Vfx.HUSH_BRIGHT, 1.35)
			_sweep = maxf(active * 0.7, 0.05)
		Style.HAMMER:
			_width = minf(radius * (0.7 + 0.12 * power), reach * 0.8)
			_color = Color(Vfx.glow(Vfx.STONE_LIGHT, 1.0 + 0.15 * power), 0.7)
			_reach = reach + power
		Style.AXE:
			_width = maxf(radius * 0.5, 3.0) + power
			_color = Color(Vfx.ASH_LIGHT, 0.8)
		_:
			_width = radius * 0.8
			_color = Vfx.ASH_WHITE
	# Phong cách v2: thick trails with a smear ghost; the combo finisher (power ≥ 1) is much bigger.
	if ArtStyle.is_v2():
		_width *= 1.6 + 0.35 * power
		_reach += 2.0 + 3.0 * power
	_life = _sweep + LINGER + (0.06 * power if style == Style.HAMMER else 0.0) + (0.06 if ArtStyle.is_v2() else 0.0)
	visible = true
	queue_redraw()
	_impact(radius, power)
	if tempered:
		_temper_embers(radius)


func is_playing() -> bool:
	return visible and _age < _life


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age >= _life:
		visible = false
		return
	queue_redraw()


## Sparks, dust and cracks where the blow lands (in the world, so they stay when Maren moves).
func _impact(radius: float, power: int) -> void:
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return
	var tip: Vector2 = to_global(Vector2(_reach, 0.0))
	var forward: Vector2 = Vector2.from_angle(global_rotation)
	match style:
		Style.PICKAXE:
			var sparks: CPUParticles2D = Vfx.burst(level, tip, 6 + 2 * power, 0.25)
			if sparks != null:
				sparks.direction = forward.rotated(_sign * 0.6)
				sparks.spread = 50.0
				sparks.initial_velocity_min = 50.0
				sparks.initial_velocity_max = 110.0
				sparks.damping_min = 200.0
				sparks.damping_max = 300.0
				sparks.gravity = Vector2(0, 160)
				sparks.color_ramp = Vfx.fade_ramp(Vfx.glow(Vfx.FIRE_YELLOW, 1.8), Vfx.glow(Vfx.EMBER_RED, 1.2))
				Vfx.fire(sparks)
		Style.HAMMER:
			var dust: CPUParticles2D = Vfx.burst(level, tip, 6 + 5 * power, 0.5 + 0.1 * power)
			if dust != null:
				dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
				dust.emission_sphere_radius = radius * 0.5
				dust.direction = Vector2.UP
				dust.spread = 180.0
				dust.initial_velocity_min = 15.0
				dust.initial_velocity_max = 35.0 + 12.0 * power
				dust.damping_min = 40.0
				dust.damping_max = 60.0
				dust.scale_amount_min = 1.0
				dust.scale_amount_max = 2.5 + power * 0.5
				dust.color_ramp = Vfx.fade_ramp(Color(Vfx.ASH_LIGHT, 0.8))
				Vfx.fire(dust)
			if power >= 1:
				GroundMark.spawn(level, tip, GroundMark.Kind.CRACK, 6.0 + 4.0 * power, 1.6 + 0.6 * power)
			if power >= 3:
				Vfx.flash_light(level, tip, Vfx.FIRE_CORE, 40.0, 0.9, 0.2)
		Style.AXE:
			var ash: CPUParticles2D = Vfx.burst(level, global_position, 8 + 2 * power, 0.45)
			if ash != null:
				ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
				ash.emission_ring_radius = _reach
				ash.emission_ring_inner_radius = _reach * 0.7
				ash.orbit_velocity_min = 0.6 * _sign
				ash.orbit_velocity_max = 1.0 * _sign
				ash.initial_velocity_min = 5.0
				ash.initial_velocity_max = 15.0
				ash.color_ramp = Vfx.fade_ramp(Color(Vfx.ASH, 0.9))
				ash.scale_amount_max = 2.0
				Vfx.fire(ash)


## C6.5: embers fall along the swing, and heavy weapons leave a burning crack for a second.
func _temper_embers(radius: float) -> void:
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return
	var tip: Vector2 = to_global(Vector2(_reach, 0.0))
	var embers: CPUParticles2D = Vfx.burst(level, tip, 7, 0.7)
	if embers != null:
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		embers.emission_sphere_radius = radius
		embers.direction = Vector2.UP
		embers.spread = 70.0
		embers.initial_velocity_min = 10.0
		embers.initial_velocity_max = 30.0
		embers.gravity = Vector2(0, -25)
		embers.color_ramp = Vfx.fade_ramp(Vfx.glow(Vfx.FIRE_YELLOW, 1.8), Vfx.glow(Vfx.EMBER_RED, 1.3))
		Vfx.fire(embers)
	if style == Style.PICKAXE or style == Style.HAMMER:
		GroundMark.spawn(level, tip, GroundMark.Kind.BURNING_CRACK, 9.0, 1.0)


func _draw() -> void:
	var sweep: float = clampf(_age / _sweep, 0.0, 1.0)
	var fade: float = 1.0 if _age <= _sweep else clampf(1.0 - (_age - _sweep) / (_life - _sweep), 0.0, 1.0)
	var half: float = _half if _half > 0.0 else HALF_ARC[style]
	var head: float = lerpf(-half, half, ease(sweep, 0.5)) * _sign
	var tail: float = -half * _sign
	if style == Style.CLEAVER:
		# Three thin blades, a hair apart: fast and silver.
		for i: int in 3:
			var lag: float = i * 0.22 * _sign
			_arc(_reach - _width * 1.2 + i * _width * 1.2, tail + lag, head + lag * 0.5, _width, Color(_color.lerp(branch_edge, 0.75) if branch_edge.a > 0.0 and i != 1 else _color, (1.0 - i * 0.2) * fade))
		return
	if ArtStyle.is_v2():
		# Smear: a wide faint ghost of the sweep just behind the blade.
		_arc(_reach - _width * 0.4, tail, head - 0.25 * _sign, _width * 1.6, Color(_color, _color.a * 0.3 * fade))
	_arc(_reach, tail, head, _width, Color(_color, _color.a * fade))
	if tempered:
		_arc(_reach + _width * 0.45, lerpf(tail, head, 0.25), head, maxf(_width * 0.35, 1.5), Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.7), fade))
	if branch_edge.a > 0.0:
		_arc(_reach + _width * 0.55, lerpf(tail, head, 0.15), head, maxf(_width * 0.45, 2.0), Color(Vfx.glow(branch_edge, 1.4), fade))
	if style == Style.PICKAXE or style == Style.HAMMER:
		# A hot inner core along the leading half.
		var core: Color = Vfx.glow(Vfx.FIRE_CORE, 1.4) if style == Style.PICKAXE else Color(Vfx.glow(Vfx.ASH_WHITE, 1.2), 0.8)
		_arc(_reach, lerpf(tail, head, 0.5), head, maxf(_width * 0.3, 1.0), Color(core, core.a * fade))


## A crescent from angle `from` to `to` (radians), thickest at `to` (the blade), clear at `from`.
func _arc(radius: float, from: float, to: float, width: float, color: Color) -> void:
	if is_equal_approx(from, to):
		return
	# A strip of triangles by index: a polygon fails to triangulate when it (nearly) closes on itself.
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var indices: PackedInt32Array = []
	for i: int in SEGMENTS + 1:
		var t: float = float(i) / SEGMENTS
		var angle: float = lerpf(from, to, t)
		var w: float = width * (0.2 + 0.8 * t)
		points.append(Vector2.from_angle(angle) * (radius + w * 0.5))
		points.append(Vector2.from_angle(angle) * maxf(radius - w * 0.5, 2.0))
		var shade: Color = Color(color, color.a * t * t)
		colors.append(shade)
		colors.append(shade)
		if i > 0:
			var at: int = i * 2
			indices.append_array([at - 2, at - 1, at, at - 1, at + 1, at])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
