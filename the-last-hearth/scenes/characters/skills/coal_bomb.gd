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

var _touch: Area2D = null
var _flash_left: float = 0.0
var _exploded: bool = false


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
	if not CombatArea.creatures_in(_touch).is_empty():
		explode()
		return
	var step: Vector2 = direction * minf(speed * delta, distance_left)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, WORLD_MASK)
	var result: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		global_position = (result["position"] as Vector2) - direction * 2.0
		explode()
		return
	global_position += step
	distance_left -= step.length()
	queue_redraw()
	if distance_left <= 0.0:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	_flash_left = FLASH_TIME
	var center: Vector2 = global_position
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = blast_radius
	params.shape = circle
	params.transform = Transform2D(0.0, center)
	params.collide_with_areas = true
	params.collide_with_bodies = false
	params.collision_mask = CombatArea.ENEMY_HURTBOX_MASK
	for found: Dictionary in space.intersect_shape(params, 32):
		var hurtbox: HurtboxComponent = found["collider"] as HurtboxComponent
		if hurtbox == null or hurtbox.takes_mining_damage or hurtbox.takes_chopping_damage:
			continue
		if CombatArea.hit(hurtbox, damage, center, knockback, source):
			hit_count += 1
	for node: Node in get_tree().get_nodes_in_group(CRACKED_WALL_GROUP):
		var wall: Node2D = node as Node2D
		if wall != null and wall.global_position.distance_to(center) <= blast_radius + 8.0 and wall.has_method(&"blast"):
			wall.call(&"blast")
			walls_broken += 1
	EventBus.sfx_requested.emit(&"coal_blast")
	exploded.emit(center)
	queue_redraw()


func _draw() -> void:
	if _exploded:
		var progress: float = 1.0 - clampf(_flash_left / FLASH_TIME, 0.0, 1.0)
		draw_circle(Vector2.ZERO, blast_radius * (0.5 + 0.5 * progress), Color(GLOW_COLOR, 0.5 * (1.0 - progress)))
		draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 24, Color(GLOW_COLOR, 0.8 * (1.0 - progress)), 1.0)
		return
	draw_circle(Vector2.ZERO, 3.0, COAL_COLOR)
	draw_circle(Vector2(1, -1), 1.2, GLOW_COLOR)
