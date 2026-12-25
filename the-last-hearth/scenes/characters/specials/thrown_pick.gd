class_name ThrownPick
extends Node2D
## D2: the Rusty Pickaxe in flight and stuck (special "Cắm Mỏ"). Stops in the first creature, at a wall
## or at the end of its range; rides along with a creature it is stuck in; comes home when called or
## after STICK_TIME. Knocks thrown rocks out of the air.

signal came_home

enum Leg { OUT, STUCK, BACK }

const HIT_RADIUS: float = 7.0
const HOME_SPEED: float = 420.0
const HOME_DISTANCE: float = 10.0
const HOME_LIMIT: float = 2.0
const HANDLE: Color = Color(0.45, 0.3, 0.2)
const HEAD: Color = Color(0.62, 0.62, 0.68)
const HOT: Color = Color(1.0, 0.55, 0.2)

var special: WeaponSpecial = null
var holder: Node2D = null
var damage: int = 2
var leg: Leg = Leg.OUT

var _direction: Vector2 = Vector2.RIGHT
var _distance: float = 0.0
var _spin: float = 0.0
var _time: float = 0.0
var _caught: Enemy = null
var _offset: Vector2 = Vector2.ZERO
var _area: Area2D = null


func _ready() -> void:
	_area = special.make_area(HIT_RADIUS)
	add_child(_area)
	z_index = 1


func launch(from: Vector2, toward: Vector2) -> void:
	global_position = from
	reset_physics_interpolation()
	_direction = toward


func is_stuck() -> bool:
	return leg == Leg.STUCK


## The creature it is stuck in, or null (freed ones included, BUG-002).
func get_caught() -> Enemy:
	return _caught if is_instance_valid(_caught) and not _caught.is_dead() else null


func come_home() -> void:
	if leg != Leg.BACK:
		leg = Leg.BACK
		_time = 0.0
		EventBus.sfx_requested.emit(&"knife_return")


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	match leg:
		Leg.OUT:
			_spin += delta * 26.0
			special.shoot_down_projectiles(global_position, HIT_RADIUS + 3.0)
			if _bite():
				return
			var step: Vector2 = _direction * 380.0 * delta
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step + _direction * 4.0, 1)
			var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
			if not wall.is_empty():
				global_position = (wall["position"] as Vector2) - _direction * 4.0
				_stick()
				return
			global_position += step
			_distance += step.length()
			if _distance >= 135.0:
				_stick()
		Leg.STUCK:
			var caught: Enemy = get_caught()
			if caught != null:
				global_position = caught.global_position + _offset
			if _time >= 3.0:
				come_home()
		Leg.BACK:
			_spin -= delta * 26.0
			if holder == null or not is_instance_valid(holder) or _time >= HOME_LIMIT:
				_arrive()
				return
			var to: Vector2 = holder.global_position + Vector2(0, -8) - global_position
			if to.length() <= HOME_DISTANCE + HOME_SPEED * delta:
				_arrive()
				return
			global_position += to.normalized() * HOME_SPEED * delta


func _bite() -> bool:
	for hurtbox: HurtboxComponent in WeaponSpecial.creatures_in(_area):
		var effects: HitEffects = HitEffects.new()
		effects.crack = 8.0
		effects.weapon_id = &"rusty_pickaxe"
		if not special.hit_creature(hurtbox, damage, global_position - _direction * 8.0, 60.0, effects):
			continue
		_caught = hurtbox.owner as Enemy
		if _caught != null:
			_offset = global_position - _caught.global_position
		_stick()
		return true
	return false


func _stick() -> void:
	leg = Leg.STUCK
	_time = 0.0
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	SkillFx.sparks(get_parent(), global_position, -_direction, 8, 90.0)


func _arrive() -> void:
	set_physics_process(false)
	came_home.emit()
	queue_free()


func _draw() -> void:
	var angle: float = _spin if leg != Leg.STUCK else _direction.angle() + 2.5 + 0.12 * sin(_time * 50.0) * maxf(0.4 - _time, 0.0)
	draw_set_transform(Vector2.ZERO, angle)
	draw_line(Vector2(-9, 0), Vector2(7, 0), Color(0.1, 0.07, 0.08), 4.0)
	draw_line(Vector2(-8, 0), Vector2(6, 0), HANDLE, 2.0)
	var head: PackedVector2Array = [Vector2(4, -9), Vector2(8, -4), Vector2(8, 4), Vector2(4, 9), Vector2(5, 0)]
	draw_colored_polygon(head, WeaponBranchLook.tint(special.weapon.branch, HEAD) if is_instance_valid(special) else HEAD)
	draw_polyline(head, Color(0.1, 0.07, 0.08), 1.0)
	draw_set_transform(Vector2.ZERO)
	if leg == Leg.STUCK:
		# It glows while Maren may still fly to it, thinner and thinner.
		var left: float = clampf(1.0 - _time / 3.0, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 13.0, -PI * 0.5, -PI * 0.5 + TAU * left, 24, Color(HOT, 0.85), 1.5)
