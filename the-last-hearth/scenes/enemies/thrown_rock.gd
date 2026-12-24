class_name ThrownRock
extends Node2D
## A rock thrown by a Hollow Thrower. Flies straight; its hitbox hits the player hurtbox once
## (dodge i-frames let it pass). Breaks on the first World wall in its way (raycast per step), when
## it hits, or after projectile_range.

const WORLD_MASK: int = 1
const REFLECT_SPEED: float = 1.5
const REFLECT_RANGE: float = 260.0

var direction: Vector2 = Vector2.RIGHT
var speed: float = 0.0
var distance_left: float = 0.0

@onready var _hitbox: HitboxComponent = %Hitbox


func _ready() -> void:
	add_to_group(&"enemy_projectile")
	_hitbox.hit_landed.connect(_on_hit_landed)


## Direction from `from` to where `target` will be when a rock of `speed` gets there, times `lead`
## (0 = straight at it, 1 = full lead on its current velocity). C3 playtest: bosses lead lightly.
static func aim_at(from: Vector2, target: Node2D, rock_speed: float, lead: float) -> Vector2:
	var at: Vector2 = target.global_position
	if lead > 0.0 and target is CharacterBody2D and rock_speed > 0.0:
		var flight: float = from.distance_to(at) / rock_speed
		at += (target as CharacterBody2D).velocity * flight * lead
	var dir: Vector2 = from.direction_to(at)
	return dir if dir != Vector2.ZERO else Vector2.DOWN


func launch(from: Vector2, toward: Vector2, data: EnemyData, thrower: Node2D) -> void:
	global_position = from
	reset_physics_interpolation()
	direction = toward.normalized()
	speed = data.projectile_speed
	distance_left = data.projectile_range
	_hitbox.attacker = self
	_hitbox.damage = data.attack_damage
	_hitbox.knockback_force = data.attack_knockback
	_hitbox.activate(data.projectile_range / maxf(speed, 1.0) + 0.1)
	set_meta(&"thrower", thrower)


func _physics_process(delta: float) -> void:
	var step: Vector2 = direction * minf(speed * delta, distance_left)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, WORLD_MASK)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		_break()
		return
	global_position += step
	distance_left -= step.length()
	if distance_left <= 0.0:
		_break()


## C1: a thrown knife or a slam ring knocks it out of the air.
func shoot_down() -> void:
	EventBus.sfx_requested.emit(&"ore_break")
	_break()


## D1: turned by a parry: flies back at whoever threw it (else the way Maren faces) and hurts them.
func reflect(by: Node2D, facing: Vector2, damage: int) -> void:
	var thrower: Node2D = get_meta(&"thrower") as Node2D if has_meta(&"thrower") and is_instance_valid(get_meta(&"thrower")) else null
	direction = global_position.direction_to(thrower.global_position + Vector2(0, -6)) if thrower != null else facing
	speed *= REFLECT_SPEED
	distance_left = REFLECT_RANGE
	remove_from_group(&"enemy_projectile")
	_hitbox.collision_mask = CombatArea.ENEMY_HURTBOX_MASK
	_hitbox.damage = damage
	_hitbox.attacker = by
	var effects: HitEffects = HitEffects.new()
	effects.crack = PlayerGuard.PARRY_CRACK
	effects.trick = &"reflect"
	_hitbox.effects = effects
	_hitbox.deactivate()
	_hitbox.activate.call_deferred(REFLECT_RANGE / maxf(speed, 1.0) + 0.1)


func _on_hit_landed(_hurtbox: HurtboxComponent) -> void:
	_break()


func _break() -> void:
	_hitbox.deactivate()
	set_physics_process(false)
	queue_free()
