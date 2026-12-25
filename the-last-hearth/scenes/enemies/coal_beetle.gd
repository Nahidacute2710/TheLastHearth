class_name CoalBeetle
extends Enemy
## Coal Beetle (L2, D1 moves): armoured, slow, lots of health. Hits do not interrupt or push it.
## charge (a line shows the path; into a wall it is stunned, but only once: afterwards it brakes) ·
## stamp all round when Maren is close · spits burning coal at her feet · curls up behind its shell,
## a living shield for whoever stands behind it, until something heavy cracks it open.
## Stunned: it flinches and takes stunned_damage_factor times the damage. Drops Ember Coal.

const STUNNED_COLOR: Color = Color(0.55, 0.75, 1.0)
const CHARGE_LINE_RANGE: float = 160.0
const CHARGE_HALF_WIDTH: float = 13.0
const BRAKE_DISTANCE: float = 26.0
const SPIT_RADIUS: float = 18.0
const SPIT_TIME: float = 0.7
const CURL_TIME: float = 2.2
const CURL_BREAK_CRACK: float = 30.0
const CURL_TINT: Color = Color(0.6, 0.55, 0.62)

var _charge_direction: Vector2 = Vector2.RIGHT
## It has run into a wall before: now it brakes in time.
var learned_to_brake: bool = false
var _curled: bool = false

@onready var _body_hitbox: HitboxComponent = %BodyHitbox
@onready var _charge_line: Line2D = %ChargeLine


func _ready() -> void:
	super._ready()
	_body_hitbox.attacker = self
	_body_hitbox.damage = data.attack_damage
	_body_hitbox.knockback_force = data.attack_knockback
	_charge_line.visible = false
	if moves != null:
		moves.stand_at = 0.0
		var weigh: Callable = _hurtbox.block
		_hurtbox.block = _shell.bind(weigh)


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	return [
		EnemyMove.make(&"charge", data.windup_time, data.dash_time, data.attack_recover_time).near(28.0, data.attack_range).lane(CHARGE_LINE_RANGE, CHARGE_HALF_WIDTH).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(3.0, 0.0, 3).aims(0.7).winds(_show_path).runs(_charge),
		EnemyMove.make(&"stamp", 0.65, 0.12, 0.8).near(0, 30.0).circle(33.0).hurts(1, 200.0).weighs(3.0, 1.5) \
				.strikes(_stamp),
		EnemyMove.make(&"spit", 0.7, 0.05, 1.0).near(50.0, 140.0).hurts(1, 60.0).weighs(1.0, 5.0, 1) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.8 or read.eating else 1.0).strikes(_spit),
		EnemyMove.make(&"curl", 0.35, CURL_TIME, 0.4).near(0, 130.0).weighs(0.8, 7.0, 1) \
				.when(func(_read: MarenRead) -> float: return 3.0 if _guards_someone() else 0.5).strikes(_curl).finishes(_uncurl),
	]


## False for those that fight with their own attack.
func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"CoalBeetle"


func is_curled() -> bool:
	return _curled


## Curled up, only a blow that breaks armour gets through, and it opens the shell for good.
func _shell(damage: int, knockback: Vector2, source: Node2D, effects: HitEffects, weigh: Callable) -> int:
	if _curled:
		if effects == null or effects.armor_break <= 0.0:
			EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
			SkillFx.sparks(get_parent(), global_position + Vector2(0, -10), -knockback, 6, 50.0)
			return -1
		_uncurl()
		add_crack(CURL_BREAK_CRACK, &"shell")
		interrupt_attack(1.0)
	return int(weigh.call(damage, knockback, source, effects)) if weigh.is_valid() else damage


func _guards_someone() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	for ally: Enemy in AttackDirector.allies_of(self, 80.0):
		if ally.global_position.distance_to(target.global_position) > global_position.distance_to(target.global_position):
			return true
	return false


func _curl() -> void:
	_curled = true
	EventBus.sfx_requested.emit(&"armor_break")


func _uncurl() -> void:
	_curled = false


func _stamp() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"ground_slam")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 33.0)
		SkillFx.rocks(get_parent(), global_position, 6)


func _spit() -> void:
	var at: Vector2 = target.global_position if target != null and is_instance_valid(target) else global_position + moves.aim * 60.0
	var coal: SpitCoal = SpitCoal.new()
	coal.radius = SPIT_RADIUS
	coal.flight = SPIT_TIME
	coal.thrower = self
	get_parent().add_child(coal)
	coal.launch(global_position + Vector2(0, -10), at)
	EventBus.sfx_requested.emit(&"rock_throw")


## The warning strip ends where the wall does.
func _show_path(_ratio: float) -> void:
	_charge_direction = moves.aim
	var from: Vector2 = global_position + Vector2(0, -6)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + moves.aim * CHARGE_LINE_RANGE, WORLD_MASK, [get_rid()]))
	moves.current.size = CHARGE_LINE_RANGE if hit.is_empty() else maxf(from.distance_to(hit["position"]), 16.0)


func _charge(_delta: float) -> void:
	_charge_line.visible = false
	velocity = _charge_direction * data.dash_speed
	moves.hit_touching(13.0)
	for node: Node in get_tree().get_nodes_in_group(RoomTrap.GROUP):
		if (node as Node2D).global_position.distance_to(global_position) <= 20.0:
			(node as RoomTrap).ram(_charge_direction)
	if learned_to_brake and state == State.ATTACK and _wall_ahead(BRAKE_DISTANCE):
		velocity = Vector2.ZERO
		SkillFx.sparks(get_parent(), global_position, _charge_direction, 8, 60.0)
		moves.finish()


func _wall_ahead(distance: float) -> bool:
	var from: Vector2 = global_position + Vector2(0, -6)
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + _charge_direction * distance, WORLD_MASK, [get_rid()])).is_empty()


func _process_chase(delta: float) -> void:
	if moves != null:
		moves.chase(delta)
		return
	if global_position.distance_to(target.global_position) <= data.attack_range and can_see_target(data.attack_range):
		_start_attack_from_chase()
	else:
		_walk_to(last_seen_position, data.move_speed)


func _start_attack_from_chase() -> void:
	_charge_direction = global_position.direction_to(target.global_position)
	if _charge_direction == Vector2.ZERO:
		_charge_direction = Vector2.RIGHT
	_draw_path()
	_begin_windup()


func _draw_path() -> void:
	var from: Vector2 = global_position + Vector2(0, -6)
	var to: Vector2 = from + _charge_direction * CHARGE_LINE_RANGE
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()]))
	if not hit.is_empty():
		to = hit["position"]
	_charge_line.points = PackedVector2Array([Vector2(0, -6), to_local(to)])
	_charge_line.visible = true


func _process_attack(delta: float) -> void:
	if moves != null and state != State.STUNNED:
		super._process_attack(delta)
		return
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= data.windup_time:
				_charge_line.visible = false
				_body_hitbox.activate(data.dash_time)
				_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _charge_direction * data.dash_speed
			if _state_time >= data.dash_time:
				_body_hitbox.deactivate()
				_change_state(State.RECOVER)
		State.STUNNED:
			velocity = Vector2.ZERO
			if _state_time >= data.wall_stun_time:
				_change_state(State.CHASE)
		_:
			velocity = Vector2.ZERO
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _after_move(_delta: float) -> void:
	if state != State.ATTACK or (moves != null and (moves.current == null or moves.current.id != &"charge")):
		return
	for i: int in get_slide_collision_count():
		var collider: Object = get_slide_collision(i).get_collider()
		if collider is TileMapLayer or collider is StaticBody2D:
			velocity = Vector2.ZERO
			if learned_to_brake and moves != null:
				moves.finish()
				return
			_body_hitbox.deactivate()
			learned_to_brake = true
			super._cancel_attack()
			_change_state(State.STUNNED)
			EventBus.sfx_requested.emit(&"beetle_crash")
			return


func is_stunned() -> bool:
	return state == State.STUNNED


func _cancel_attack() -> void:
	super._cancel_attack()
	_curled = false
	_body_hitbox.deactivate()


func clear_warnings() -> void:
	super.clear_warnings()
	if _charge_line != null:
		_charge_line.visible = false


func _update_tint() -> void:
	if _curled and _flash_time_left <= 0.0:
		_sprite.modulate = CURL_TINT
	elif state == State.STUNNED and _flash_time_left <= 0.0 and not is_shattered():
		_sprite.modulate = STUNNED_COLOR
	else:
		super._update_tint()
