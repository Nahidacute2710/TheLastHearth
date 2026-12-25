class_name AxeFlight
extends Node2D
## D2: the Woodcutter's Axe let go out of a spin: flies out in a curve, cutting, and comes back to
## Maren's hand. `hovers` (wind axe): stays whirling at the far point and draws creatures in.

signal returned

const OUT_TIME: float = 0.42
const BACK_SPEED: float = 270.0
const CATCH_DISTANCE: float = 11.0
const RADIUS: float = 13.0
const HOVER_TIME: float = 1.0
const HOVER_EVERY: float = 0.25
const PULL_RADIUS: float = 62.0
const PULL: float = 70.0
const BACK_LIMIT: float = 2.5

var special: WeaponSpecial = null
var holder: Node2D = null
var direction: Vector2 = Vector2.RIGHT
var reach: float = 92.0
var damage: int = 2
var hovers: bool = false
var hits: int = 0

var _from: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _hover_left: float = 0.0
var _tick_left: float = 0.0
var _back: bool = false
var _back_time: float = 0.0
var _spin: float = 0.0
var _hit: Array[HurtboxComponent] = []
var _area: Area2D = null


func _ready() -> void:
	_area = special.make_area(RADIUS)
	add_child(_area)
	z_index = 1


func launch(from: Vector2, toward: Vector2) -> void:
	_from = from
	global_position = from
	reset_physics_interpolation()
	direction = toward.normalized() if toward != Vector2.ZERO else Vector2.RIGHT
	_hover_left = HOVER_TIME if hovers else 0.0


func is_coming_back() -> bool:
	return _back


## Seconds until it reaches her hand at its present speed (INF on the way out).
func time_to_hand() -> float:
	if not _back or not is_instance_valid(holder):
		return INF
	return maxf(global_position.distance_to(holder.global_position + Vector2(0, -8)) - CATCH_DISTANCE, 0.0) / BACK_SPEED


func _physics_process(delta: float) -> void:
	_spin += delta * 22.0
	queue_redraw()
	special.shoot_down_projectiles(global_position, RADIUS)
	if _back:
		_fly_home(delta)
		return
	if _time < OUT_TIME:
		_time += delta
		var t: float = minf(_time / OUT_TIME, 1.0)
		var next: Vector2 = _from + direction * reach * ease(t, 0.55) + direction.orthogonal() * sin(PI * t) * 20.0
		if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, next, 1)).is_empty():
			_time = OUT_TIME
		else:
			global_position = next
		_cut()
		return
	if _hover_left > 0.0:
		_hover(delta)
		return
	_back = true
	_hit.clear()
	EventBus.sfx_requested.emit(&"knife_return")


func _hover(delta: float) -> void:
	_hover_left -= delta
	_tick_left -= delta
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and not enemy.is_big() and enemy.can_process() and enemy.global_position.distance_to(global_position) < PULL_RADIUS:
			enemy.move_and_collide(enemy.global_position.direction_to(global_position) * PULL * delta)
	if _tick_left <= 0.0:
		_tick_left = HOVER_EVERY
		_hit.clear()
		_cut(maxi(damage - 1, 1))
		EventBus.sfx_requested.emit(&"swing")


func _fly_home(delta: float) -> void:
	_back_time += delta
	if holder == null or not is_instance_valid(holder) or _back_time > BACK_LIMIT:
		_arrive()
		return
	var to: Vector2 = holder.global_position + Vector2(0, -8) - global_position
	if to.length() <= CATCH_DISTANCE + BACK_SPEED * delta:
		_arrive()
		return
	global_position += to.normalized() * BACK_SPEED * delta
	_cut()


func _cut(amount: int = -1) -> void:
	for hurtbox: HurtboxComponent in WeaponSpecial.creatures_in(_area):
		if _hit.has(hurtbox):
			continue
		_hit.append(hurtbox)
		if special.hit_creature(hurtbox, amount if amount > 0 else damage, global_position, 40.0 if hovers else 110.0):
			hits += 1


func _arrive() -> void:
	set_physics_process(false)
	returned.emit()
	queue_free()


func _draw() -> void:
	if hovers and not _back and _time >= OUT_TIME:
		for ring: int in 3:
			draw_arc(Vector2.ZERO, PULL_RADIUS * fposmod(1.0 - _hover_left * 1.5 + ring / 3.0, 1.0), _spin * 0.5 + ring, _spin * 0.5 + ring + 4.0, 24, Color(Vfx.ASH_LIGHT, 0.35), 1.5)
	for ghost: int in 3:
		draw_arc(Vector2.ZERO, RADIUS, _spin - ghost * 0.9 - 1.0, _spin - ghost * 0.9, 8, Color(WeaponBranchLook.tint(special.weapon.branch, Vfx.ASH_WHITE) if is_instance_valid(special) else Vfx.ASH_WHITE, 0.55 - ghost * 0.17), 3.0)
	draw_set_transform(Vector2.ZERO, _spin)
	draw_line(Vector2(-11, 0), Vector2(8, 0), Color(0.1, 0.07, 0.08), 4.0)
	draw_line(Vector2(-10, 0), Vector2(7, 0), Color(0.45, 0.3, 0.2), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(3, 1), Vector2(10, 0), Vector2(12, 9), Vector2(1, 8)]), Color(0.7, 0.72, 0.76))
	draw_set_transform(Vector2.ZERO)
