class_name ThrownKnife
extends Node2D
## The Kitchen Cleaver in flight (special "Ném Dao Rồi Gọi Về", C1). Flies straight, piercing every
## creature once on the way out; stops on a wall or at max range, hangs for a moment, then flies back
## to Maren cutting everything on the way back too. Knocks thrown rocks out of the air.

signal caught

enum Leg { OUT, HANG, BACK }

const WORLD_MASK: int = 1
const HIT_RADIUS: float = 6.0
const CATCH_DISTANCE: float = 8.0
## Safety: a knife that cannot reach Maren (teleport) snaps back after this long.
const MAX_RETURN_TIME: float = 3.0
const BLADE_COLOR: Color = Color(0.85, 0.88, 0.95)

var special: WeaponSpecial = null
var holder: Node2D = null
var leg: Leg = Leg.OUT
var direction: Vector2 = Vector2.RIGHT
var speed: float = 260.0
var distance_left: float = 120.0
var hang_time: float = 0.2
var damage: int = 1
var backstab_bonus: int = 2
var backstab_cone: float = 120.0
## Creatures hit on this leg (each leg may hit everyone once).
var hit_this_leg: Array[HurtboxComponent] = []
var total_hits: int = 0
var total_backstabs: int = 0

var _left: float = 0.0
var _spin: float = 0.0
var _area: Area2D = null


func _ready() -> void:
	_area = special.make_area(HIT_RADIUS)
	add_child(_area)


func launch(from: Vector2, toward: Vector2) -> void:
	global_position = from
	reset_physics_interpolation()
	direction = toward.normalized() if toward != Vector2.ZERO else Vector2.RIGHT
	leg = Leg.OUT


## Recall early (special pressed again): stop and fly back now.
func recall() -> void:
	if leg != Leg.BACK:
		_start_back()


func _physics_process(delta: float) -> void:
	_spin += delta * 20.0
	queue_redraw()
	special.shoot_down_projectiles(global_position, HIT_RADIUS + 3.0)
	match leg:
		Leg.OUT:
			_hit_overlaps(direction)
			var step: Vector2 = direction * minf(speed * delta, distance_left)
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, WORLD_MASK)
			if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
				_start_hang()
				return
			global_position += step
			distance_left -= step.length()
			if distance_left <= 0.0:
				_start_hang()
		Leg.HANG:
			_left -= delta
			if _left <= 0.0:
				_start_back()
		Leg.BACK:
			_left += delta
			if holder == null or not is_instance_valid(holder) or _left >= MAX_RETURN_TIME:
				_catch()
				return
			var to_holder: Vector2 = holder.global_position + Vector2(0, -8) - global_position
			_hit_overlaps(to_holder.normalized())
			if to_holder.length() <= CATCH_DISTANCE + speed * delta:
				_catch()
				return
			global_position += to_holder.normalized() * speed * delta


func _start_hang() -> void:
	leg = Leg.HANG
	_left = hang_time


func _start_back() -> void:
	leg = Leg.BACK
	_left = 0.0
	hit_this_leg.clear()
	EventBus.sfx_requested.emit(&"knife_return")


func _catch() -> void:
	set_physics_process(false)
	caught.emit()
	queue_free()


func _hit_overlaps(travel: Vector2) -> void:
	for hurtbox: HurtboxComponent in WeaponSpecial.creatures_in(_area):
		if hit_this_leg.has(hurtbox):
			continue
		hit_this_leg.append(hurtbox)
		var backstab: bool = _is_backstab(hurtbox, travel)
		if special.hit_creature(hurtbox, damage + (backstab_bonus if backstab else 0), global_position - travel * 4.0, 60.0, null, backstab):
			total_hits += 1
			if backstab:
				total_backstabs += 1


## Coming from behind: the knife travels the way the enemy faces.
func _is_backstab(hurtbox: HurtboxComponent, travel: Vector2) -> bool:
	var enemy: Enemy = hurtbox.owner as Enemy
	if backstab_bonus <= 0 or enemy == null or enemy.has_active_armor():
		return false
	return travel.dot(enemy.get_facing()) >= cos(deg_to_rad(backstab_cone * 0.5))


func _draw() -> void:
	var tip: Vector2 = Vector2.RIGHT.rotated(_spin) * 5.0
	draw_line(-tip, tip, BLADE_COLOR, 2.0)
	draw_circle(-tip, 1.5, Color(0.45, 0.3, 0.2))
