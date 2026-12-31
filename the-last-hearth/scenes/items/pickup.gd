class_name Pickup
extends Area2D
## Item lying on the ground. Touching it puts it in the bag (GameState.bag).
## Stays (with the remainder) when the bag is full.

const BOB_HEIGHT: float = 1.5
const BOB_SPEED: float = 3.0
const SPARKLE_PULSE_SPEED: float = 5.0
## Where nothing may lie: World (walls, trees, rocks) and Pit.
const LAND_MASK: int = 1 | 64
const PIT_MASK: int = 64
const ASHORE_STEP: float = 3.0
## Free room needed around a drop so the player's body can touch it (px).
const DROP_CLEARANCE: float = 5.0
## P1: what was picked up flies into Maren (a ghost of the icon; the item is already in the bag).
const FLY_TIME: float = 0.18
const FLY_END_SCALE: float = 0.35

@export var item: ItemData
@export var count: int = 1

var _time: float = 0.0
var _sparkle: CPUParticles2D = null

@onready var _sprite: Sprite2D = $Sprite


## A drop point clear of walls and trees: steps from `to` back toward `from` (where the source
## stood, so reachable) until the spot is free. Loot scattered into a tree could not be picked up
## (found by the forest bot). `exclude`: the source's own body (a vein, a bush).
static func clear_spot(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, exclude: Array[RID] = []) -> Vector2:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = DROP_CLEARANCE
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = LAND_MASK
	query.exclude = exclude
	# From the inside out, so that a free pocket behind a wall is never chosen (BUG-024).
	var best: Vector2 = Vector2.INF
	for i: int in 9:
		query.transform = Transform2D(0.0, from.lerp(to, i / 8.0))
		if space.intersect_shape(query, 1).is_empty():
			best = query.transform.origin
		elif best != Vector2.INF:
			break
	return best if best != Vector2.INF else from


## BUG-043: whatever dies over a pit drops its loot on the edge nearest to `walker`.
static func ashore(space: PhysicsDirectSpaceState2D, from: Vector2, walker: Vector2) -> Vector2:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = DROP_CLEARANCE
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = PIT_MASK
	query.transform = Transform2D(0.0, from)
	if space.intersect_shape(query, 1).is_empty():
		return from
	query.collision_mask = LAND_MASK
	var steps: int = ceili(from.distance_to(walker) / ASHORE_STEP)
	for i: int in range(1, steps):
		query.transform = Transform2D(0.0, from.move_toward(walker, i * ASHORE_STEP))
		if space.intersect_shape(query, 1).is_empty():
			return query.transform.origin
	return walker


func _ready() -> void:
	_sprite.texture = item.icon if item != null else null
	Vfx.make_emissive(_sprite)
	body_entered.connect(_on_body_entered)
	if item != null and item.is_quest_item:
		_add_sparkle()


func _process(delta: float) -> void:
	_time += delta
	_sprite.position.y = -8.0 - absf(sin(_time * BOB_SPEED)) * BOB_HEIGHT
	if _sparkle != null:
		var glow: float = 1.0 + 0.35 * (0.5 + 0.5 * sin(_time * SPARKLE_PULSE_SPEED))
		_sprite.modulate = Color(glow, glow, glow * 0.85)


func has_sparkle() -> bool:
	return _sparkle != null and _sparkle.emitting


## B0: quest items glitter (placeholder particles + a pulsing glow) so they stand out in the mine.
func _add_sparkle() -> void:
	_sparkle = CPUParticles2D.new()
	_sparkle.name = "Sparkle"
	_sparkle.amount = 10
	_sparkle.lifetime = 0.9
	_sparkle.position = Vector2(0.0, -8.0)
	_sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 9.0
	_sparkle.direction = Vector2.UP
	_sparkle.spread = 30.0
	_sparkle.gravity = Vector2.ZERO
	_sparkle.initial_velocity_min = 4.0
	_sparkle.initial_velocity_max = 10.0
	_sparkle.scale_amount_min = 1.0
	_sparkle.scale_amount_max = 2.0
	_sparkle.color = Color(1.6, 1.4, 0.7)
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	_sparkle.color_ramp = fade
	add_child(_sparkle)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or item == null or (body as Player).is_dead():
		return  # a dead player lying on loot must not keep it past the death penalty (BUG-006)
	var left: int = GameState.bag.add(item, count)
	if left < count:
		EventBus.sfx_requested.emit(item.get_pickup_sfx())
		_fly_to(body)
	if left == 0:
		set_deferred(&"monitoring", false)
		queue_free()
	else:
		count = left


func _fly_to(body: Node2D) -> void:
	var parent: Node = get_parent()
	if parent == null or _sprite.texture == null:
		return
	var ghost: Sprite2D = Sprite2D.new()
	ghost.name = "PickupGhost"
	ghost.texture = _sprite.texture
	ghost.z_index = 5
	parent.add_child(ghost)
	ghost.global_position = _sprite.global_position
	ghost.reset_physics_interpolation()
	var tween: Tween = ghost.create_tween().set_parallel(true)
	tween.tween_property(ghost, "global_position", body.global_position + Vector2(0, -10), FLY_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "scale", Vector2.ONE * FLY_END_SCALE, FLY_TIME)
	tween.chain().tween_callback(ghost.queue_free)
