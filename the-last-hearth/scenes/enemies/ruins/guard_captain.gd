class_name GuardCaptain
extends RuinsMiniBoss
## Mini-boss of the Vael Ruins floor 1, room T1-12 (RUINS_DESIGN.md §6): the Hollow Guard-Captain.
## A tower shield covers his front; three spear thrusts, each along its own red lane. Loop: Shield
## Charge down a long lane. At its end (a wall, a column, or the paving it ploughs up when a doorway
## lies ahead) the shield sticks in the stone for `window_time`
## (a gold "!" on it): hit him from behind, or crack the shield with an armor break → stunned, no
## shield until his next charge. Missed: he tears it free and thrusts three times at once.
## Phase 2: two charges in a row, a Shield Wall of two guards every `summon_interval`, and a feint
## (shield raised, no glint, he freezes, then the spear).

const GUARD_SCENE: PackedScene = preload("res://scenes/enemies/ruins/shield_guard.tscn")
const GUARDS: StringName = &"captain_guards"
const THRUST: StringName = &"thrust"
const CHARGE: StringName = &"charge"
const BLOCK_ANGLE: float = deg_to_rad(80.0)
const THRUST_LENGTH: float = 52.0
const THRUST_WIDTH: float = 16.0
const CHARGE_WIDTH: float = 24.0
const CHARGE_HIT: float = 17.0
const THRUSTS: int = 3
const SHORT_CHARGE: float = 110.0

@export var turn_speed: float = 3.0

var shield_broken: bool = false

var _lane: DangerLane = null
var _thrusts_left: int = 0
var _charges_left: int = 0
var _charge_hit: bool = false
var _travelled: float = 0.0
var _wall_left: float = 8.0
var _lane_direction: Vector2 = Vector2.RIGHT
var _hits_behind: int = 0


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _block
	_lane = DangerLane.new()
	add_child(_lane)


func is_stuck() -> bool:
	return _window_left > 0.0


func is_shield_up() -> bool:
	return not shield_broken and state != State.STUNNED and state != State.DEAD


func art_action() -> StringName:
	if is_stuck():
		return &"stuck"
	if _move == CHARGE and state in [State.WINDUP, State.ATTACK]:
		return &"brace" if state == State.WINDUP else &"charge"
	return &""


## Front hits ring off the shield. While it is stuck he cannot turn: two hits on his back, or one
## armor break anywhere, end it.
func _block(_damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> bool:
	if not is_shield_up():
		return false
	var cracks: bool = effects != null and effects.armor_break > 0.0
	var from: Vector2 = -knockback
	if source != null and is_instance_valid(source):
		from = source.global_position - global_position
	var front: bool = from != Vector2.ZERO and absf(_facing.angle_to(from)) <= BLOCK_ANGLE
	if is_stuck():
		if not front:
			_hits_behind += 1
		if cracks or _hits_behind >= _md.hits_needed:
			_break_shield.call_deferred()
			return false
	if front and not cracks:
		EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
		ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET + _facing * 12.0, -from, 0.4, true)
		return true
	return false


func _break_shield() -> void:
	if state == State.DEAD or not is_stuck():
		return
	shield_broken = true
	_close_window(true)


func _physics_process(delta: float) -> void:
	if is_raging() and state not in [State.IDLE, State.DEAD, State.STUNNED]:
		_wall_left -= delta
		if _wall_left <= 0.0 and target != null and is_instance_valid(target):
			_wall_left = _md.summon_interval
			_call_shield_wall()
	super._physics_process(delta)


func _process_chase(_delta: float) -> void:
	if _loop_left <= 0.0 and can_see_target(data.lose_interest_radius):
		_charges_left = 2 if is_raging() else 1
		_begin_charge(false)
		return
	if _distance() <= data.attack_range:
		velocity = Vector2.ZERO
		if absf(_facing.angle_to(_aim())) < 0.2:
			_thrusts_left = THRUSTS
			if _wants_feint():
				_begin_charge(true)
			else:
				_begin_thrust(data.windup_time)
	else:
		_walk_to(last_seen_position, data.move_speed)


func _begin_thrust(windup: float) -> void:
	_lane_direction = _aim()
	_facing = _lane_direction
	_lane.show_lane(_lane_direction, THRUST_LENGTH, THRUST_WIDTH)
	_wind_up(THRUST, windup)


func _begin_charge(feint: bool) -> void:
	_lane_direction = _aim()
	_facing = _lane_direction
	shield_broken = false
	_charge_hit = false
	_travelled = 0.0
	_lane.show_lane(_lane_direction, _charge_length(), CHARGE_WIDTH)
	_wind_up(CHARGE, _md.special_windup if _charges_left != 1 or not is_raging() else _md.follow_windup + 0.15, feint)


## To the first wall on the way (the lane shows it); the first of two charges stops short.
func _charge_length() -> float:
	var reach: float = SHORT_CHARGE if _charges_left > 1 else _md.special_range
	var from: Vector2 = global_position + Vector2(0, -5)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + _lane_direction * reach, WORLD_MASK, [get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return reach if hit.is_empty() else from.distance_to(hit["position"])


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			_lane.progress = _state_time / _windup_now
			if _state_time < _windup_now:
				return
			if _feint:
				_feint = false
				_lane.clear()
				_move = &"feint"
				_change_state(State.RECOVER)
				return
			if _move == THRUST:
				_strike_if(_lane.covers(target.global_position, 4.0) if target != null and is_instance_valid(target) else false, data.attack_damage)
				if Vfx.enabled():
					SkillFx.sparks(get_parent(), global_position + _lane_direction * 40.0, _lane_direction, 5, 25.0)
			_lane.clear()
			_change_state(State.ATTACK)
		State.ATTACK:
			if _move == THRUST:
				velocity = _lane_direction * 40.0
				if _state_time >= data.attack_active_time:
					_thrusts_left -= 1
					if _thrusts_left > 0:
						_begin_thrust(_md.follow_windup)
					else:
						_change_state(State.RECOVER)
				return
			velocity = _lane_direction * data.dash_speed
			_travelled += data.dash_speed * delta
			if not _charge_hit:
				_charge_hit = _strike_if(_distance() <= CHARGE_HIT, _md.special_damage)
			if _travelled >= (SHORT_CHARGE if _charges_left > 1 else _md.special_range):
				_end_charge(false)
		State.RECOVER:
			velocity = Vector2.ZERO
			if is_stuck():
				_window_left -= delta
				if _window_left <= 0.0:
					_window_left = 0.01
					_close_window(false)
					_thrusts_left = THRUSTS
					_begin_thrust(_md.follow_windup)
				return
			if _move == &"feint":
				if _state_time >= _md.feint_pause:
					_begin_thrust(_md.follow_windup)
				return
			if _state_time >= data.attack_recover_time:
				_move = &""
				_change_state(State.CHASE)
		_:
			super._process_attack(delta)


func _after_move(_delta: float) -> void:
	if state != State.ATTACK or _move != CHARGE:
		return
	for i: int in get_slide_collision_count():
		var hit: KinematicCollision2D = get_slide_collision(i)
		if hit.get_normal().dot(_lane_direction) < -0.5 and (hit.get_collider() is TileMapLayer or hit.get_collider() is StaticBody2D):
			_end_charge(true)
			return


func _end_charge(into_wall: bool) -> void:
	velocity = Vector2.ZERO
	_charges_left -= 1
	if into_wall or _charges_left <= 0:
		_charges_left = 0
		_hits_behind = 0
		EventBus.sfx_requested.emit(&"beetle_crash")
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), global_position + _lane_direction * 14.0, -_lane_direction, 14, 60.0)
		_change_state(State.RECOVER)
		_open_window(_md.window_time, &"CAPTAIN_STUCK_PROMPT", &"hint_captain_shield", &"MAREN_HINT_CAPTAIN")
	else:
		_begin_charge(false)


## Two guards abreast between him and Maren.
func _call_shield_wall() -> void:
	var called: Array[Enemy] = _summon(GUARD_SCENE, _md.summon_count, _md.summon_max, GUARDS)
	if called.is_empty():
		return
	EventBus.sfx_requested.emit(&"boss_summon")
	# Called guards are half made of ash: they fall in a combo.
	for guard: Enemy in called:
		guard.get_health().take_damage(int(guard.get_health().max_health * 0.5))


## He turns slowly with the shield, so there is a way round him.
func _update_facing() -> void:
	if state == State.CHASE and target != null and is_instance_valid(target):
		_facing = Vector2.from_angle(rotate_toward(_facing.angle(), _aim().angle(), turn_speed * get_physics_process_delta_time()))
	elif state not in [State.WINDUP, State.ATTACK, State.RECOVER]:
		super._update_facing()


func _on_rage() -> void:
	super._on_rage()
	_wall_left = 1.5


func _cancel_attack() -> void:
	if _lane != null:
		_lane.clear()
	_feint = false
	_thrusts_left = 0
	_charges_left = 0
	_move = &""


func _draw() -> void:
	if state == State.DEAD:
		return
	if is_shield_up() and not is_stuck():
		draw_arc(Vector2(0, -8), 20.0, _facing.angle() - 0.8, _facing.angle() + 0.8, 14, Color(ShieldGuard.SHIELD_COLOR, 0.6), 2.0)
	if is_stuck():
		_draw_clock(Vector2(0, -52), _md.window_time)
		# The gold "!" on the shield, and small arrows at his back: that is the way in.
		var mark: Vector2 = Vector2(0, -8) + _facing * 18.0
		draw_rect(Rect2(mark + Vector2(-1, -9), Vector2(3, 7)), PROMPT_COLOR)
		draw_rect(Rect2(mark + Vector2(-1, 0), Vector2(3, 3)), PROMPT_COLOR)
		var back: Vector2 = -_facing
		for k: int in 2:
			var tip: Vector2 = Vector2(0, -6) + back * (14.0 + k * 8.0 + 3.0 * sin(_state_time * 8.0))
			var side: Vector2 = back.orthogonal() * 4.0
			draw_polyline(PackedVector2Array([tip + back * 4.0 + side, tip, tip + back * 4.0 - side]), PROMPT_COLOR, 1.5)
