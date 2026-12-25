class_name ThrownKnife
extends Node2D
## One of the small knives of the Kitchen Cleaver's special "Ba Lưỡi" (D2). Flies straight and stays in
## the first creature, wall or bit of floor it reaches; called home it cuts everything on the way.
## Knocks thrown rocks out of the air.

signal caught

enum Leg { OUT, STUCK, BACK }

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
## Seconds it waits where it is before coming home by itself.
var life: float = 9.0
## Five blades: what it is stuck in loses ash, a little every second.
var bleeds: bool = false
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
var _body: Enemy = null
var _offset: Vector2 = Vector2.ZERO
var _bleed_left: float = 1.0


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


## The creature it is stuck in, or null (freed ones included, BUG-002).
func get_body() -> Enemy:
	return _body if is_instance_valid(_body) and not _body.is_dead() else null


func is_stuck() -> bool:
	return leg == Leg.STUCK


func _physics_process(delta: float) -> void:
	if leg != Leg.STUCK:
		_spin += delta * 24.0
	queue_redraw()
	match leg:
		Leg.OUT:
			special.shoot_down_projectiles(global_position, HIT_RADIUS + 3.0)
			_hit_overlaps(direction)
			if not hit_this_leg.is_empty():
				var body: Enemy = hit_this_leg[0].owner as Enemy
				# A shell turns the point: the knife drops in front of it.
				_stick(null if body != null and body.has_active_armor() else body)
				return
			var step: Vector2 = direction * minf(speed * delta, distance_left)
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, global_position + step, WORLD_MASK)
			if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
				_stick(null)
				return
			global_position += step
			distance_left -= step.length()
			if distance_left <= 0.0:
				_stick(null)
		Leg.STUCK:
			_wait_stuck(delta)
		Leg.BACK:
			special.shoot_down_projectiles(global_position, HIT_RADIUS + 3.0)
			_left += delta
			if holder == null or not is_instance_valid(holder) or _left >= MAX_RETURN_TIME:
				_catch()
				return
			var to_holder: Vector2 = holder.global_position + Vector2(0, -8) - global_position
			_hit_overlaps(to_holder.normalized())
			if to_holder.length() <= CATCH_DISTANCE + speed * delta:
				_catch()
				return
			direction = to_holder.normalized()
			global_position += direction * speed * delta


func _stick(body: Enemy) -> void:
	leg = Leg.STUCK
	_left = 0.0
	_body = body
	if body != null:
		_offset = global_position - body.global_position
	else:
		SkillFx.sparks(get_parent(), global_position, -direction, 4, 60.0)


func _wait_stuck(delta: float) -> void:
	_left += delta
	var body: Enemy = get_body()
	if body != null:
		global_position = body.global_position + _offset
		if bleeds:
			_bleed_left -= delta
			if _bleed_left <= 0.0:
				_bleed_left += 1.0
				special.hit_creature(body.get_hurtbox(), 1, global_position, 0.0)
				SkillFx.ash_puff(get_parent(), global_position, 5.0, 5)
	if _left >= life:
		recall()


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
		if hurtbox.owner is Enemy and (hurtbox.owner as Enemy).has_active_armor():
			EventBus.sfx_requested.emit(&"hit_cleaver_armored")
			SkillFx.sparks(get_parent(), global_position, -travel, 5, 90.0)
			continue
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
	draw_set_transform(Vector2.ZERO, _spin if leg != Leg.STUCK else direction.angle())
	var blade: PackedVector2Array = [Vector2(7, 0), Vector2(1, -2.5), Vector2(-3, -2), Vector2(-3, 2), Vector2(1, 2)]
	draw_colored_polygon(blade, WeaponBranchLook.tint(special.weapon.branch, BLADE_COLOR) if is_instance_valid(special) else BLADE_COLOR)
	draw_line(Vector2(-3, 0), Vector2(-7, 0), Color(0.45, 0.3, 0.2), 2.0)
	draw_set_transform(Vector2.ZERO)
	if leg == Leg.BACK:
		draw_line(Vector2.ZERO, -direction * 14.0, Color(BLADE_COLOR, 0.35), 2.0)
