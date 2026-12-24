class_name CoalBomb
extends Node2D
## The "Nổ Than" coal lump in flight (C1). Flies straight; bursts on a wall, on the first enemy it
## touches or at max range: hurts every creature in the blast radius and breaks cracked walls
## (group `cracked_wall`, `blast()`).

signal exploded(at: Vector2)

const WORLD_MASK: int = 1
const TOUCH_RADIUS: float = 5.0
const CRACKED_WALL_GROUP: StringName = &"cracked_wall"
const COAL_COLOR: Color = Color(0.25, 0.18, 0.15)
const GLOW_COLOR: Color = Color(1.0, 0.45, 0.15)
const FLASH_TIME: float = 0.2
const TRAIL_POINTS: int = 6

var direction: Vector2 = Vector2.RIGHT
var speed: float = 160.0
var distance_left: float = 96.0
var blast_radius: float = 28.0
var damage: int = 3
var knockback: float = 180.0
var source: Node2D = null
## Creatures hurt by the blast (tests).
var hit_count: int = 0
var walls_broken: int = 0

## D1 "Than Dính": sticks where it lands for STICK_TIME, until set off (or the time runs out).
const STICK_TIME: float = 5.0
var sticky: bool = false
var stuck: bool = false
var _stuck_left: float = 0.0
var _stuck_to: Node2D = null
var _stuck_offset: Vector2 = Vector2.ZERO

var _touch: Area2D = null
var _flash_left: float = 0.0
var _exploded: bool = false
## VFX batch V6: last positions of the flying coal (global), drawn as a spark trail.
var _trail: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	_touch = CombatArea.make_area(TOUCH_RADIUS)
	add_child(_touch)


func launch(from: Vector2, toward: Vector2) -> void:
	global_position = from
	reset_physics_interpolation()
	direction = toward.normalized() if toward != Vector2.ZERO else Vector2.RIGHT


func _physics_process(delta: float) -> void:
	if _exploded:
		_flash_left -= delta
		queue_redraw()
		if _flash_left <= 0.0:
			queue_free()
		return
	if stuck:
		_stuck_left -= delta
		if is_instance_valid(_stuck_to):
			global_position = _stuck_to.global_position + _stuck_offset
		queue_redraw()
		if _stuck_left <= 0.0:
			explode()
		return
	var touched: Array[HurtboxComponent] = CombatArea.creatures_in(_touch)
	if not touched.is_empty():
		_arrive(touched[0].owner as Node2D)
		return
	var step: Vector2 = direction * minf(speed * delta, distance_left)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, WORLD_MASK)
	var result: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		global_position = (result["position"] as Vector2) - direction * 2.0
		_arrive(null)
		return
	_trail.insert(0, global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.resize(TRAIL_POINTS)
	global_position += step
	distance_left -= step.length()
	queue_redraw()
	if distance_left <= 0.0:
		_arrive(null)


func is_armed() -> bool:
	return stuck and not _exploded


func _arrive(on: Node2D) -> void:
	if not sticky:
		explode()
		return
	stuck = true
	_stuck_left = STICK_TIME
	_stuck_to = on
	if on != null:
		_stuck_offset = global_position - on.global_position
	_trail.clear()
	EventBus.sfx_requested.emit(&"fuse_burn")


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	_flash_left = FLASH_TIME
	var center: Vector2 = global_position
	for node: Node in get_tree().get_nodes_in_group(CRACKED_WALL_GROUP):
		var wall: Node2D = node as Node2D
		if wall != null and wall.global_position.distance_to(center) <= blast_radius + 8.0 and wall.has_method(&"blast"):
			walls_broken += 1
	hit_count = Reactions.explode(get_parent() as Node2D, center, blast_radius, damage, knockback, source)
	exploded.emit(center)
	queue_redraw()


func _draw() -> void:
	if _exploded:
		var progress: float = 1.0 - clampf(_flash_left / FLASH_TIME, 0.0, 1.0)
		draw_circle(Vector2.ZERO, blast_radius * (0.5 + 0.5 * progress), Color(GLOW_COLOR, 0.5 * (1.0 - progress)))
		draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 24, Color(GLOW_COLOR, 0.8 * (1.0 - progress)), 1.0)
		return
	if Vfx.enabled():
		for i: int in _trail.size():
			var fade: float = 1.0 - float(i + 1) / (TRAIL_POINTS + 1)
			draw_rect(Rect2((to_local(_trail[i]) - Vector2.ONE).round(), Vector2.ONE * (2.0 if i < 2 else 1.0)), Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.6), fade))
	if stuck:
		var beat: float = 0.5 + 0.5 * sin(_stuck_left * 14.0)
		draw_arc(Vector2.ZERO, 5.0 + 3.0 * beat, 0.0, TAU, 16, Color(GLOW_COLOR, 0.9 - 0.5 * beat), 1.5)
	draw_circle(Vector2.ZERO, 3.0, COAL_COLOR)
	draw_circle(Vector2(1, -1), 1.2, Vfx.glow(GLOW_COLOR, 1.8) if Vfx.enabled() else GLOW_COLOR)
