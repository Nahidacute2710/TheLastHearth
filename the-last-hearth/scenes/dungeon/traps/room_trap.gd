class_name RoomTrap
extends Node2D
## Part of a Mine room that can be turned on the enemies (D1, docs/redesign/COMBAT_V2.md): Maren's
## blows, a charging beetle or fire set it off. Every trap shows what it is about to do first.

const GROUP: StringName = &"room_traps"

## A charge or a blast must not set the same trap off twice in one go.
const REARM: float = 0.5

## D2: what it is made of here: &"" = the Mine, else &"tree", &"spore", &"sap", &"water";
## D3: &"column", &"shelf", &"flour", &"incense", &"wax", &"bellows".
@export var look: StringName = &""

var _hurtbox: HurtboxComponent = null
var _time: float = 0.0
var _rearm_left: float = 0.0
var _last_damage: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	_setup()


func _physics_process(delta: float) -> void:
	_time += delta
	_rearm_left = maxf(_rearm_left - delta, 0.0)
	_tick(delta)


## Ground it needs kept free of enemy paths (level px), empty = none.
func nav_outline() -> PackedVector2Array:
	return PackedVector2Array()


## Set off by something heavy running into it.
func ram(direction: Vector2) -> void:
	if _rearm_left <= 0.0:
		_rearm_left = REARM
		_struck(3, direction, false)


## Fire (a blast, a skill, burning ground) reached `center` within `radius`.
func touch_fire(center: Vector2, radius: float) -> void:
	if center.distance_to(global_position) <= radius + 10.0:
		_on_fire()


# --- for the kinds of trap ------------------------------------------------------------------------

func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## `power` = damage of the blow; `by_maren` false when an enemy did it.
func _struck(_power: int, _direction: Vector2, _by_maren: bool) -> void:
	pass


func _on_fire() -> void:
	pass


# --- shared ---------------------------------------------------------------------------------------

func _add_hurtbox(radius: float, at: Vector2) -> void:
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = CombatArea.ENEMY_HURTBOX_MASK
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"hit_pickaxe_armored"
	_hurtbox.add_child(_circle(radius, at))
	add_child(_hurtbox)
	_hurtbox.effects_received.connect(func(effects: HitEffects, _source: Node2D) -> void:
		if effects.burn > 0.0:
			_on_fire())
	_hurtbox.hurt.connect(func(damage: int, knockback: Vector2, source: Node2D) -> void:
		var way: Vector2 = (source as Player).get_guard_direction() if source is Player else knockback.normalized()
		_struck(damage, way, true))


## Something to stand behind: stops walkers and rocks.
func _add_body(radius: float, layer: int = 1) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = layer
	body.collision_mask = 0
	body.add_child(_circle(radius, Vector2(0, -2)))
	add_child(body)
	return body


func _circle(radius: float, at: Vector2) -> CollisionShape2D:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	shape.position = at
	return shape


func _box_outline(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([position - half, position + Vector2(half.x, -half.y), position + half, position + Vector2(-half.x, half.y)])


func _enemies() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and not enemy.is_queued_for_deletion():
			found.append(enemy)
	return found


func _maren() -> Player:
	return get_tree().get_first_node_in_group(Player.GROUP) as Player


func _hit_enemy(enemy: Enemy, damage: int, crack: float, knockback: float, flinch: float = 0.0) -> void:
	var effects: HitEffects = HitEffects.new()
	effects.crack = crack
	effects.trick = &"trap"
	effects.armored_flinch = flinch
	CombatArea.hit(enemy.get_hurtbox(), damage, global_position, knockback, self, effects)
