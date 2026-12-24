class_name MemoryMote
extends Node2D
## VFX batch V4, the game's signature (Fire = Memory): when a Hollow crumbles, ONE small warm mote
## of light (what it remembered) leaves it, rises slowly with a soft sway and fades out, with a
## faint chime like a distant bell. Purely visual; in group "memory_mote" while alive (tests).

const LIFE: float = 1.9
const RISE: float = 26.0
const SWAY: float = 3.0
const RADIUS: float = 1.5
const LIGHT_RADIUS: float = 18.0

var delay: float = 0.0

var _age: float = 0.0
var _light: PointLight2D = null
var _start: Vector2 = Vector2.ZERO
var _phase: float = 0.0


## Lets one mote rise from `at` (global) after `wait` seconds. Null with "Tạm".
static func spawn(parent: Node, at: Vector2, wait: float = 0.0) -> MemoryMote:
	if not Vfx.enabled() or parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var mote: MemoryMote = MemoryMote.new()
	mote.delay = wait
	mote.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(mote)
	return mote


func _ready() -> void:
	Vfx.make_unshaded(self)
	add_to_group(&"memory_mote")
	z_as_relative = false
	z_index = Vfx.Z_FX
	_start = position
	_phase = fmod(position.x * 0.37 + position.y * 0.11, TAU)
	visible = false
	if Vfx.room_for(Vfx.GROUP_LIGHTS, Vfx.MAX_LIGHTS):
		_light = PointLight2D.new()
		_light.add_to_group(Vfx.GROUP_LIGHTS)
		_light.texture = Vfx.light_texture()
		_light.texture_scale = LIGHT_RADIUS / 32.0
		_light.color = Vfx.MEMORY
		_light.energy = 0.0
		add_child(_light)


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	if _age == 0.0:
		visible = true
		EventBus.sfx_requested.emit(&"memory_mote")
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var t: float = _age / LIFE
	position = _start + Vector2(sin(_age * 3.0 + _phase) * SWAY, -RISE * ease(t, 0.6))
	if _light != null:
		_light.energy = get_alpha() * (0.35 if GameSettings.flashes_reduced else 0.7)
	queue_redraw()


## Fades in fast, holds, then fades out over the last half.
func get_alpha() -> float:
	var t: float = _age / LIFE
	return clampf(t * 8.0, 0.0, 1.0) * clampf((1.0 - t) * 2.0, 0.0, 1.0)


func _draw() -> void:
	var alpha: float = get_alpha()
	draw_circle(Vector2.ZERO, RADIUS * 2.2, Color(Vfx.glow(Vfx.FIRE_CORE, 1.2), 0.25 * alpha))
	draw_circle(Vector2.ZERO, RADIUS, Color(Vfx.glow(Vfx.MEMORY, 2.0), alpha))
