class_name CrackLine
extends Node2D
## D2: the crack the Smith's Hammer sends through the floor: runs `length` px at SPEED, hits each
## creature it passes once, throws coal up as it goes, stops at a wall. `fires`: keeps burning.

const SPEED: float = 360.0
const FADE: float = 1.4
const STEP: float = 10.0
const FIRE_LIFE: float = 2.6

var special: WeaponSpecial = null
var direction: Vector2 = Vector2.RIGHT
var length: float = 110.0
var half_width: float = 12.0
var damage: int = 4
var burn: float = 0.0
var fires: bool = false
var delay: float = 0.0
var hit: Array[HurtboxComponent] = []

var _gone: float = 0.0
var _age: float = 0.0
var _points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
var _next_burst: float = STEP


func _ready() -> void:
	z_as_relative = false
	z_index = Vfx.Z_GROUND


func get_reach() -> float:
	return _gone


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	queue_redraw()
	if _gone >= length:
		_age += delta
		if _age >= FADE:
			queue_free()
		return
	var step: float = minf(SPEED * delta, length - _gone)
	var from: Vector2 = global_position + direction * _gone
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + direction * (step + 2.0), 1))
	if not wall.is_empty():
		length = _gone
		SkillFx.rocks(get_parent(), from, 6)
		return
	_gone += step
	_points.append(direction * _gone + direction.orthogonal() * sin(_gone * 0.31) * 3.0)
	_strike()
	if _gone >= _next_burst:
		_next_burst += STEP * 1.6
		var at: Vector2 = global_position + direction * _gone
		SkillFx.rocks(get_parent(), at, 3)
		SkillFx.sparks(get_parent(), at, Vector2.UP, 5 if burn > 0.0 else 2, 110.0)
		if fires:
			BlessingZone.spawn(at, half_width, FIRE_LIFE, 1, 0.0, special.attack.owner as Node2D if is_instance_valid(special) else null)


func _strike() -> void:
	if not is_instance_valid(special):
		return
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or hit.has(enemy.get_hurtbox()):
			continue
		var offset: Vector2 = enemy.global_position - global_position
		var along: float = offset.dot(direction)
		var body: float = enemy.get_body_radius()
		if along < -body or along > _gone + body or absf(offset.dot(direction.orthogonal())) > half_width + body:
			continue
		hit.append(enemy.get_hurtbox())
		var effects: HitEffects = HitEffects.new()
		effects.burn = burn
		effects.crack = 10.0
		effects.weapon_id = &"smith_hammer"
		special.hit_creature(enemy.get_hurtbox(), damage, enemy.global_position - direction * 10.0, 190.0, effects)


func _draw() -> void:
	if _points.size() < 2:
		return
	var fade: float = 1.0 - clampf(_age / FADE, 0.0, 1.0)
	draw_polyline(_points, Color(0.06, 0.04, 0.05, fade), 7.0)
	draw_polyline(_points, Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.4), fade * (0.9 if burn > 0.0 else 0.45)), 3.0)
	draw_polyline(_points, Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.5), fade * (0.9 if burn > 0.0 else 0.25)), 1.0)
	for i: int in range(2, _points.size(), 3):
		var side: Vector2 = direction.orthogonal() * (half_width * (0.7 if i % 2 == 0 else -0.7))
		draw_line(_points[i], _points[i] + side + direction * 5.0, Color(0.06, 0.04, 0.05, fade), 2.0)
