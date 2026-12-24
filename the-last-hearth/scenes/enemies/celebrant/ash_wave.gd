class_name AshWave
extends Node2D
## C6.4: a ring of ash that spreads from the Celebrant. It passes over Maren once: a roll through it
## or the round of a lit furnace (`is_safe`) lets it by. Phase 2: it leaves an Ash Mark (`touched`,
## no damage). Phase 3, the Wave of Oblivion: `damage` and a hard push.

signal touched
signal passed

const BAND: float = 12.0
const GREY: Color = Color(0.72, 0.75, 0.8)

var player: Node2D = null
var attacker: Node2D = null
var speed: float = 60.0
var damage: int = 0
var max_radius: float = 230.0
var radius: float = 14.0
## `func(at: Vector2) -> bool`: ground the wave does not touch.
var is_safe: Callable = Callable()

var _met: bool = false
var _flakes: PackedFloat32Array = []


func _ready() -> void:
	add_to_group(&"ash_waves")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	for i: int in 72:
		_flakes.append(randf())
	EventBus.sfx_requested.emit(&"name_whisper")


func has_met() -> bool:
	return _met


func _physics_process(delta: float) -> void:
	radius += speed * delta
	queue_redraw()
	if radius >= max_radius:
		queue_free()
		return
	if _met or player == null or not is_instance_valid(player):
		return
	var gap: float = global_position.distance_to(player.global_position) - radius
	if gap > BAND * 0.5:
		return
	if gap < -BAND * 0.5:
		_met = true
		passed.emit()
		return
	if is_safe.is_valid() and bool(is_safe.call(player.global_position)):
		return
	var hurtbox: HurtboxComponent = player.call(&"get_hurtbox") as HurtboxComponent
	if hurtbox == null or hurtbox.is_invulnerable():
		return
	_met = true
	if damage > 0:
		hurtbox.receive_hit(damage, global_position.direction_to(player.global_position) * 260.0, attacker if attacker != null and is_instance_valid(attacker) else self)
	touched.emit()


func _draw() -> void:
	var fade: float = 1.0 - smoothstep(0.75, 1.0, radius / max_radius)
	var edge: Color = GroundMarker.LINE_COLOR if damage > 0 else GREY
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(GREY, 0.35 * fade), BAND)
	draw_arc(Vector2.ZERO, radius + BAND * 0.5, 0.0, TAU, 72, Color(edge, 0.9 * fade), 1.5)
	for i: int in _flakes.size():
		var at: Vector2 = Vector2.from_angle(TAU * float(i) / _flakes.size()) * (radius - BAND * (_flakes[i] - 0.4))
		draw_rect(Rect2(at, Vector2(2, 2)), Color(Vfx.ASH_LIGHT, 0.9 * fade))
