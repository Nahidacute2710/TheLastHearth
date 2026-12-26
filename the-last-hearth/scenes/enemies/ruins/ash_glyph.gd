class_name AshGlyph
extends Node2D
## C6: a letter of ash written on the floor (Lesser Scribe, Name-Scribe). It brightens for `delay`
## seconds inside its circle, then bursts: `damage` to Maren if she still stands in it, and a
## Name-Scribe's letter also erases `warmth_loss` Warmth. A false letter (`is_real` false) stays a pale
## grey without a circle, and only crumbles.

const HIT_TIME: float = 0.25
const STROKE_A: PackedVector2Array = [Vector2(-0.45, 0.4), Vector2(-0.1, -0.5), Vector2(0.35, 0.4)]
const STROKE_B: PackedVector2Array = [Vector2(-0.3, 0.1), Vector2(0.25, 0.1)]
const STROKE_C: PackedVector2Array = [Vector2(0.05, -0.55), Vector2(0.5, -0.25)]

var radius: float = 24.0
var delay: float = 1.0
var damage: int = 1
var warmth_loss: int = 0
var is_real: bool = true
var player: Node2D = null
var has_burst: bool = false

var _time: float = 0.0


func _ready() -> void:
	add_to_group(&"ash_glyphs")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


func _physics_process(delta: float) -> void:
	_time += delta / Difficulty.warning_factor()
	if not has_burst and _time >= delay:
		_burst()
	elif has_burst and _time >= delay + HIT_TIME:
		queue_free()
	queue_redraw()


func _burst() -> void:
	has_burst = true
	if not is_real:
		return
	EventBus.sfx_requested.emit(&"wisp_burst")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position, Vector2.UP, 8, 60.0)
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, radius * 2.2, 0.8, 0.25)
	if player == null or not is_instance_valid(player) or player.global_position.distance_to(global_position) > radius:
		return
	var hurtbox: HurtboxComponent = player.call(&"get_hurtbox") as HurtboxComponent
	if hurtbox != null and hurtbox.receive_hit(damage, global_position.direction_to(player.global_position) * 120.0, self) and warmth_loss > 0:
		GameState.set_warmth(GameState.skills.warmth - warmth_loss)


func _draw() -> void:
	var grown: float = clampf(_time / maxf(delay, 0.01), 0.0, 1.0)
	if has_burst:
		var fade: float = 1.0 - clampf((_time - delay) / HIT_TIME, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(Vfx.FIRE_YELLOW if is_real else Vfx.ASH_LIGHT, 0.5 * fade))
		return
	var ink: Color = Vfx.ASH_LIGHT.lerp(Vfx.FIRE_YELLOW, grown) if is_real else Color(Vfx.ASH_LIGHT, 0.7)
	if is_real:
		draw_circle(Vector2.ZERO, radius, GroundMarker.FILL_COLOR)
		draw_circle(Vector2.ZERO, maxf(radius * grown, 1.0), GroundMarker.SPREAD_COLOR)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, GroundMarker.LINE_COLOR, 1.0)
	for stroke: PackedVector2Array in strokes():
		var points: PackedVector2Array = []
		for point: Vector2 in stroke:
			points.append(point * radius * 0.8)
		draw_polyline(points, ink, 2.0)


## The letter's lines, in shares of the radius. (A const Array of PackedVector2Array comes out with
## garbage points in Godot 4.7: it drew a line across the whole room.)
static func strokes() -> Array[PackedVector2Array]:
	return [STROKE_A, STROKE_B, STROKE_C]
