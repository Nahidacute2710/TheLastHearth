class_name SkillFx
extends Node2D
## VFX batch V6: layered looks for the 10 Ember skills (core shape + particles + light + sound),
## "Mới" only. Static helpers spawn the pieces; an instance of this node is a short-lived drawn
## effect (afterimage, flame burst, shockwave). Visual only: no skill number changes.
## In group "skill_fx" while alive (tests).

enum Kind { AFTERIMAGE, FLAME_BURST, SHOCKWAVE }

const AFTERIMAGE_LIFE: float = 0.32
const BURST_LIFE: float = 0.45
const WAVE_LIFE: float = 0.35

var kind: Kind = Kind.FLAME_BURST
var radius: float = 20.0
var life: float = 0.4
var texture: Texture2D = null
var flip_h: bool = false
var sprite_offset: Vector2 = Vector2.ZERO

var _age: float = 0.0


## Ash afterimages of Maren along her dash, from `from` to `to` (global).
static func afterimages(player: Node2D, from: Vector2, to: Vector2, count: int) -> void:
	if not Vfx.enabled() or player == null or not player.is_inside_tree():
		return
	var level: Node = player.get_parent()
	var frame: Dictionary = _player_frame(player)
	if frame.is_empty():
		return
	for i: int in count:
		var ghost: SkillFx = SkillFx.new()
		ghost.kind = Kind.AFTERIMAGE
		ghost.life = AFTERIMAGE_LIFE * (0.6 + 0.4 * float(i) / maxf(count - 1, 1))
		ghost.texture = frame["texture"]
		ghost.flip_h = frame["flip"]
		ghost.sprite_offset = frame["offset"]
		ghost.position = (level as Node2D).to_local(from.lerp(to, float(i) / maxf(count - 1, 1))) if level is Node2D else from
		level.add_child(ghost)
	ash_puff(level, from, 8.0, 10)
	ash_puff(level, to, 6.0, 6)


## A ring of flames that bursts outward (Fire Parry success, Fire Ring start).
static func flame_burst(parent: Node, at: Vector2, burst_radius: float) -> SkillFx:
	return _spawn(parent, at, Kind.FLAME_BURST, burst_radius, BURST_LIFE)


## A pressure ring (Coal Blast).
static func shockwave(parent: Node, at: Vector2, wave_radius: float) -> SkillFx:
	return _spawn(parent, at, Kind.SHOCKWAVE, wave_radius, WAVE_LIFE)


static func ash_puff(parent: Node, at: Vector2, puff_radius: float, amount: int) -> void:
	var puff: CPUParticles2D = Vfx.burst(parent, at + Vector2(0, -6), amount, 0.5)
	if puff == null:
		return
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = puff_radius
	puff.direction = Vector2.UP
	puff.spread = 60.0
	puff.initial_velocity_min = 6.0
	puff.initial_velocity_max = 20.0
	puff.scale_amount_min = 1.0
	puff.scale_amount_max = 2.5
	puff.color_ramp = Vfx.fade_ramp(Color(Vfx.ASH, 0.85))
	Vfx.fire(puff)


## Hot sparks flying along `direction` (spread in degrees).
static func sparks(parent: Node, at: Vector2, direction: Vector2, amount: int, spread: float) -> void:
	var burst: CPUParticles2D = Vfx.burst(parent, at, roundi(amount * sqrt(Vfx.dose())), 0.4 * sqrt(Vfx.dose()))
	if burst == null:
		return
	burst.direction = direction.normalized() if direction != Vector2.ZERO else Vector2.UP
	burst.spread = spread
	burst.initial_velocity_min = 30.0 * Vfx.dose()
	burst.initial_velocity_max = 90.0 * Vfx.dose()
	burst.damping_min = 80.0
	burst.damping_max = 140.0
	burst.gravity = Vector2(0, 60)
	burst.color_ramp = Vfx.fade_ramp(Vfx.glow(Vfx.FIRE_YELLOW, 1.8), Vfx.glow(Vfx.EMBER_RED, 1.1))
	Vfx.fire(burst)


## Rocks thrown out of a blast (dark grey, fall back down).
static func rocks(parent: Node, at: Vector2, amount: int) -> void:
	var burst: CPUParticles2D = Vfx.burst(parent, at, roundi(amount * sqrt(Vfx.dose())), 0.6 * sqrt(Vfx.dose()))
	if burst == null:
		return
	burst.direction = Vector2.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 50.0 * Vfx.dose()
	burst.initial_velocity_max = 110.0 * Vfx.dose()
	burst.gravity = Vector2(0, 300)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	burst.angular_velocity_min = -400.0
	burst.angular_velocity_max = 400.0
	var colors: Gradient = Gradient.new()
	colors.set_color(0, Vfx.STONE_COLD)
	colors.set_color(1, Vfx.SLATE)
	burst.color_initial_ramp = colors
	burst.material = null  # rocks are lit by the scene like the floor
	Vfx.fire(burst)


## Slow grey smoke rising from a blast.
static func smoke(parent: Node, at: Vector2, smoke_radius: float) -> void:
	# v2: bigger, slower smoke that takes its time to clear.
	var burst: CPUParticles2D = Vfx.burst(parent, at, 12 if Vfx.dose() <= 1.0 else 18, 1.2 * Vfx.dose() * 1.2 if Vfx.dose() > 1.0 else 1.2)
	if burst == null:
		return
	burst.explosiveness = 0.6
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = smoke_radius * 0.5 * Vfx.dose()
	burst.direction = Vector2.UP
	burst.spread = 30.0
	burst.initial_velocity_min = 6.0
	burst.initial_velocity_max = 16.0
	burst.scale_amount_min = 3.0 * Vfx.dose()
	burst.scale_amount_max = 5.0 * Vfx.dose()
	burst.color_ramp = Vfx.fade_ramp(Color(Vfx.SLATE, 0.55))
	burst.material = null  # smoke is matter, lit by the scene
	Vfx.fire(burst)


## Small flame tongues dancing around a circle (Warm ring, Fire Ring, the parry hand).
static func draw_flames(item: CanvasItem, center: Vector2, ring_radius: float, count: int, time: float, height: float, alpha: float) -> void:
	for i: int in count:
		var angle: float = TAU * i / count + sin(time * 0.7 + i) * 0.08
		var base: Vector2 = center + Vector2(cos(angle), sin(angle) * 0.6) * ring_radius
		var dance: float = 0.6 + 0.4 * sin(time * 9.0 + i * 1.9)
		var tall: float = height * dance
		var half: float = 1.5 + 0.5 * dance
		var outer: PackedVector2Array = [base + Vector2(-half, 0), base + Vector2(0, -tall), base + Vector2(half, 0)]
		item.draw_colored_polygon(outer, Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.5), alpha))
		var inner: PackedVector2Array = [base + Vector2(-half * 0.5, 0), base + Vector2(0, -tall * 0.55), base + Vector2(half * 0.5, 0)]
		item.draw_colored_polygon(inner, Color(Vfx.glow(Vfx.FIRE_CORE, 1.6), alpha))


static func _spawn(parent: Node, at: Vector2, fx_kind: Kind, fx_radius: float, seconds: float) -> SkillFx:
	if not Vfx.enabled() or parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var fx: SkillFx = SkillFx.new()
	fx.kind = fx_kind
	fx.radius = fx_radius * Vfx.dose()
	fx.life = seconds
	fx.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(fx)
	return fx


## The texture Maren shows now (new art frame or placeholder), for afterimages.
## The frame a body shows now ({texture, flip, offset}): Maren, or an enemy.
static func picture_of(body: Node2D) -> Dictionary:
	return _player_frame(body)


static func _player_frame(player: Node2D) -> Dictionary:
	var sprite: Sprite2D = player.get_node_or_null(^"Sprite") as Sprite2D
	if sprite == null:
		return {}
	var art: AnimatedSprite2D = sprite.get_node_or_null(^"ArtSprite") as AnimatedSprite2D
	if art != null and art.visible and art.sprite_frames != null and art.sprite_frames.has_animation(art.animation):
		return {"texture": art.sprite_frames.get_frame_texture(art.animation, art.frame), "flip": art.flip_h, "offset": art.offset}
	return {"texture": sprite.texture, "flip": sprite.flip_h, "offset": sprite.offset}


func _ready() -> void:
	Vfx.make_unshaded(self)
	add_to_group(&"skill_fx")
	z_as_relative = false
	z_index = Vfx.Z_FX if kind != Kind.AFTERIMAGE else 0


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / life, 0.0, 1.0)
	match kind:
		Kind.AFTERIMAGE:
			if texture != null:
				var size: Vector2 = texture.get_size()
				var rect: Rect2 = Rect2(sprite_offset - size * 0.5, size)
				if flip_h:
					rect = Rect2(Vector2(rect.position.x + size.x, rect.position.y), Vector2(-size.x, size.y))
				draw_texture_rect(texture, rect, false, Color(Vfx.ASH_LIGHT.r * 0.8, Vfx.ASH_LIGHT.g * 0.8, Vfx.ASH_LIGHT.b * 0.85, 0.55 * (1.0 - t)))
		Kind.FLAME_BURST:
			var r: float = radius * ease(t, 0.35)
			draw_flames(self, Vector2(0, -6), r, 14, _age * 2.0, 8.0 * (1.0 - t) + 2.0, 1.0 - t)
			draw_arc(Vector2(0, -6), r, 0.0, TAU, 40, Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.6), 1.0 - t), 2.0)
		Kind.SHOCKWAVE:
			var r: float = radius * ease(t, 0.3)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(Vfx.glow(Vfx.ASH_WHITE, 1.3), 0.9 * (1.0 - t)), 4.0 * (1.0 - t) + 1.0)
			draw_arc(Vector2.ZERO, r * 0.75, 0.0, TAU, 40, Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.4), 0.6 * (1.0 - t)), 2.0)
