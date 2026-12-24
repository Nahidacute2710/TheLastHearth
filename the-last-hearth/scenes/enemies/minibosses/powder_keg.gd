class_name PowderKeg
extends Node2D
## A powder keg (D1): the Hollow Demolisher's piece on the board, and Maren's too. Any blow of hers
## kicks it the way she aims; fire lights its fuse. It goes off when the fuse ends, when it rolls
## into the Demolisher, or a moment after another blast nearby. The blast hurts everyone in the ring.

signal exploded(at: Vector2)

const GROUP: StringName = &"powder_kegs"
const ART: String = "res://assets/environments/mine/env_powder_barrel.png"
const RADIUS: float = 36.0
const DAMAGE: int = 2
const ENEMY_DAMAGE: int = 5
const ENEMY_CRACK: float = 50.0
const ROLL_SPEED: float = 230.0
const ROLL_DRAG: float = 150.0
const CHAIN_FUSE: float = 0.16
const TOSS_TIME: float = 0.35
const RING: Color = Color(1.0, 0.45, 0.2, 0.9)

var fuse_left: float = -1.0
var fuse_total: float = 1.0
var velocity: Vector2 = Vector2.ZERO
## Rolled by Maren: it goes off against the first enemy it meets.
var by_maren: bool = false
var _hurtbox: HurtboxComponent = null
var _burnt: bool = false
var _toss_from: Vector2 = Vector2.ZERO
var _toss_left: float = 0.0
var _time: float = 0.0
var _spin: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"hit_pickaxe_armored"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	shape.position = Vector2(0, -6)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)
	_hurtbox.effects_received.connect(_on_effects)


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


## Thrown in from `from` (global) to where it stands.
func toss(from: Vector2) -> void:
	_toss_from = from - global_position
	_toss_left = TOSS_TIME


func is_lit() -> bool:
	return fuse_left >= 0.0


func light(seconds: float) -> void:
	if _burnt or (is_lit() and fuse_left <= seconds):
		return
	fuse_left = seconds
	fuse_total = maxf(seconds, 0.05)
	EventBus.sfx_requested.emit(&"fuse_burn")


func roll(direction: Vector2, maren: bool, speed: float = ROLL_SPEED) -> void:
	velocity = direction.normalized() * speed
	by_maren = maren
	EventBus.sfx_requested.emit(&"beetle_flip")


func _on_effects(effects: HitEffects, _source: Node2D) -> void:
	if effects.burn > 0.0:
		light(0.35)


func _on_hurt(_damage: int, knockback: Vector2, source: Node2D) -> void:
	var way: Vector2 = knockback
	if source is Player:
		way = (source as Player).get_guard_direction()
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	roll(way, true)


func _physics_process(delta: float) -> void:
	_time += delta
	_toss_left = maxf(_toss_left - delta, 0.0)
	queue_redraw()
	if velocity != Vector2.ZERO:
		_roll_on(delta)
	if is_lit() and not _burnt:
		fuse_left -= delta
		if fuse_left <= 0.0:
			explode()


func _roll_on(delta: float) -> void:
	var step: Vector2 = velocity * delta
	_spin += step.length() * 0.12 * signf(step.x if step.x != 0.0 else 1.0)
	var from: Vector2 = global_position + Vector2(0, -4)
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + step + step.normalized() * 7.0, 1)
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		velocity = velocity.bounce(wall["normal"]) * 0.35
		return
	global_position += step
	velocity = velocity.move_toward(Vector2.ZERO, ROLL_DRAG * delta)
	if by_maren:
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node as Enemy
			if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to(global_position) <= enemy.get_body_radius() + 11.0:
				explode()
				return
	elif is_lit():
		var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
		if maren != null and maren.global_position.distance_to(global_position) <= 12.0:
			velocity *= 0.3


func explode() -> void:
	if _burnt:
		return
	_burnt = true
	fuse_left = -1.0
	KegBlast.go(self, global_position, RADIUS, DAMAGE)
	exploded.emit(global_position)
	queue_free()


func _draw() -> void:
	var at: Vector2 = Vector2.ZERO
	if _toss_left > 0.0:
		var t: float = 1.0 - _toss_left / TOSS_TIME
		at = _toss_from.lerp(Vector2.ZERO, t) + Vector2(0, -26.0 * sin(PI * t))
	if is_lit():
		var ratio: float = clampf(1.0 - fuse_left / fuse_total, 0.0, 1.0)
		draw_circle(Vector2.ZERO, RADIUS * ratio, Color(1.0, 0.3, 0.15, 0.22))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 36, RING, 1.0)
	draw_circle(Vector2.ZERO, 6.5, Color(0, 0, 0, 0.35))
	var turned: bool = velocity.length() > 30.0
	draw_set_transform(at + Vector2(0, -8), _spin if turned else 0.0)
	var art: Texture2D = ArtStyle.texture(ART)
	if art != null:
		draw_texture(art, -art.get_size() * 0.5 + Vector2(0, 2))
	else:
		draw_rect(Rect2(-6, -8, 12, 15), Color(0.45, 0.24, 0.14))
		draw_rect(Rect2(-6, -4, 12, 2), Color(0.7, 0.7, 0.72))
	draw_set_transform(Vector2.ZERO)
	if is_lit():
		var spark: Vector2 = at + Vector2(3, -19)
		draw_circle(spark, 2.0 + 1.5 * sin(_time * 40.0), Vfx.FIRE_YELLOW)
		draw_circle(spark, 1.2, Color.WHITE)
