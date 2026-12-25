class_name BossEnemy
extends Enemy
## Shared boss frame (split from hollow_foreman.gd in C3.1; the Ash Antler and the Hollow Foreman
## extend it). Waits in the boss room and only notices the player inside `arena` (set by the
## dungeon). Super armor: hits never interrupt it.
## C3.1 additions (redesign/BOSSES.md §1):
## - Phases from BossData.phases (each a BossPhase): crossing a phase's health share starts a short
##   transition (invulnerable, pushes the player away, a line), then the phase's BossLoop runs.
##   Without phases (Ash Antler until C5) the old single phase 2 below phase2_health_ratio is used.
## - `effects` (TimedEffects): temporary results of a loop, never for the whole fight.
## - An AttackGlint flashes before every real attack (feints set `_feint` and never glint).
## - HUD: phase marks (boss_phases_set) and the loop clock (boss_loop_changed).
## Default attacks, each with a wind-up that is seen and heard:
## - Slam (player close): red circle on the floor, then damage in the circle.
## - Charge (player far, clear line): a line shows the path, then it charges; a wall stops it,
##   stunned (double damage).
## - Summon (on a cooldown, while minions are few): circles show where 2 Hollow Miners rise.
## Phase 2 below phase2_health_ratio: roars, summons at once, moves faster, shorter wind-ups, and a
## charge that does not hit a wall is followed at once by a slam (combo).
## Death: rewards via _record_kill() (first kill: extra loot + a letter part).
## HUD: boss_fight_started / boss_health_changed / boss_fight_ended on EventBus.

## C3: SWEEP, LOAD, CALL, BASH and THROW are used by the Hollow Foreman.
enum Attack { NONE, SLAM, CHARGE, SUMMON, SWEEP, LOAD, CALL, BASH, THROW }

const STUNNED_COLOR: Color = Color(0.55, 0.75, 1.0)
const PHASE2_COLOR: Color = Color(1.3, 0.8, 0.7)
const CHARGE_LINE_RANGE: float = 260.0
const SLAM_ACTIVE_TIME: float = 0.12
const SLAM_HOLD_TIME: float = 0.2
const SUMMON_SPREAD: float = 30.0
const SUMMON_FORWARD: float = 22.0
const SUMMON_SPOT_RADIUS: float = 8.0
const REWARD_SCATTER: float = 14.0
## VFX batch: screen shake strengths (0..1) of the boss's heavy moments.
const SHAKE_SLAM: float = 0.7
const SHAKE_CHARGE: float = 0.8
const SHAKE_PHASE: float = 1.0
## VFX batch V5: how long slam cracks / charge rubble stay on the floor.
const MARK_TIME: float = 4.0
## Where the weapon glint shows, from the feet (px). Sub-classes may move it.
const GLINT_OFFSET: Vector2 = Vector2(12.0, -30.0)
## Seconds between loop clock updates to the HUD.
const LOOP_HUD_INTERVAL: float = 0.1

## Arena (global px): the boss notices and chases the player only inside it. Empty = normal sight.
var arena: Rect2 = Rect2()
var phase: int = 1
var current_attack: Attack = Attack.NONE

var _boss: BossData = null
var _summon_cooldown_left: float = 0.0
var _slam_cooldown_left: float = 0.0
var _engaged: bool = false
var _charge_direction: Vector2 = Vector2.RIGHT
var _summon_spots: Array[Vector2] = []
## The current slam follows a charge (phase 2 combo): shorter wind-up.
var _combo_slam: bool = false
var _minions: Array[Node2D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## C3.1: temporary effects (loop results).
var effects: TimedEffects = TimedEffects.new()
## C3.1: the loop of the current phase (null without BossData.phases or before the fight starts).
var loop: BossLoop = null
var _transition_left: float = 0.0
## Seconds the current STUNNED lasts (a wall hit or a loop result).
var _stun_time: float = 0.0
var _loop_hud_left: float = 0.0

@onready var _slam_hitbox: HitboxComponent = %SlamHitbox
@onready var _body_hitbox: HitboxComponent = %BodyHitbox
@onready var _charge_line: Line2D = %ChargeLine
@onready var _marker: GroundMarker = %GroundMarker


func _ready() -> void:
	super._ready()
	_boss = data as BossData
	if _boss == null:
		push_error("%s needs BossData." % name)
		return
	_rng.randomize()
	_slam_hitbox.attacker = self
	_slam_hitbox.damage = _boss.slam_damage
	_slam_hitbox.knockback_force = _boss.slam_knockback
	_setup_slam_shape()
	_body_hitbox.attacker = self
	_body_hitbox.hit_landed.connect(func(_hurtbox: HurtboxComponent) -> void:
		EventBus.screen_shake_requested.emit(SHAKE_CHARGE)
		Vfx.heavy_hit_sound())
	_body_hitbox.damage = _boss.attack_damage
	_body_hitbox.knockback_force = _boss.attack_knockback
	_charge_line.visible = false
	_marker.clear()
	_summon_cooldown_left = _boss.first_summon_delay
	_health.health_changed.connect(_on_health_changed)
	glint = AttackGlint.new()
	glint.name = "Glint"
	glint.position = GLINT_OFFSET
	add_child(glint)


## The slam hit area: a circle of slam_radius around the boss (sub-classes change it).
func _setup_slam_shape() -> void:
	var slam_shape: CollisionShape2D = _slam_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	slam_shape.shape = slam_shape.shape.duplicate()
	slam_shape.shape.set(&"radius", _boss.slam_radius)


func can_see_target(radius: float) -> bool:
	if arena.size == Vector2.ZERO:
		return super.can_see_target(radius)
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return false
	if target.has_method(&"is_dead") and target.call(&"is_dead"):
		return false
	# Also within slam reach: a player in the doorway who hits the boss gets hit back (BUG-008).
	return arena.has_point(target.global_position) or global_position.distance_to(target.global_position) <= _boss.slam_trigger_range


func is_engaged() -> bool:
	return _engaged


func is_stunned() -> bool:
	return state == State.STUNNED


## C3.1: stunned by a loop result for `seconds` (bosses ignore normal stuns: EnemyData.stun_immune).
## While stunned it takes stunned_damage_factor times the damage.
func boss_stun(seconds: float) -> void:
	if seconds <= 0.0 or state == State.DEAD:
		return
	_cancel_attack()
	current_attack = Attack.NONE
	_feint = false
	velocity = Vector2.ZERO
	_stun_time = seconds
	_change_state(State.STUNNED)
	EventBus.sfx_requested.emit(_boss.stun_sfx)


## C3.1: no armor for `seconds`, above the EnemyData.max_armor_break cap of normal armor breaks.
func drop_armor(seconds: float) -> void:
	if seconds <= 0.0 or state == State.DEAD:
		return
	_armor_broken_left = maxf(_armor_broken_left, seconds)


## Summoned miners still alive. Freed miners leave `_minions` through `tree_exiting`; the loop
## below also drops dead or already freed ones (untyped, `is_instance_valid` first: a typed lambda
## or loop variable cannot take a freed object, BUG-002).
func get_alive_minions() -> int:
	var alive: Array[Node2D] = []
	for minion: Variant in _minions:
		if is_instance_valid(minion) and not (minion as Node2D).call(&"is_dead"):
			alive.append(minion as Node2D)
	_minions = alive
	return _minions.size()


## True while the body is dashing in a charge (C3.4: a charge under a cracked beam shakes the rock down).
func is_charging() -> bool:
	return state == State.ATTACK and current_attack == Attack.CHARGE


func is_transitioning() -> bool:
	return _transition_left > 0.0


func _physics_process(delta: float) -> void:
	if _boss == null:
		return
	if kneeling:
		super._physics_process(delta)
		return
	if _transition_left > 0.0 and state != State.DEAD:
		_transition_left = maxf(_transition_left - delta, 0.0)
		velocity = Vector2.ZERO
		_update_tint()
		if _transition_left <= 0.0:
			_change_state(State.CHASE)
		return
	if _engaged:
		_summon_cooldown_left = maxf(_summon_cooldown_left - delta, 0.0)
		_slam_cooldown_left = maxf(_slam_cooldown_left - delta, 0.0)
		effects.tick(delta)
		if loop != null:
			loop.tick(delta)
			_send_loop_hud(delta)
	super._physics_process(delta)
	if state == State.WINDUP and _marker.visible:
		_marker.progress = clampf(_state_time / maxf(_windup_time(), 0.01), 0.0, 1.0)
	_update_engaged()


func _process_chase(_delta: float) -> void:
	# The player just left the room: no new attack, wait to lose them.
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	var distance: float = global_position.distance_to(target.global_position)
	if _summon_cooldown_left <= 0.0 and get_alive_minions() < _boss.max_minions:
		_start_summon()
	elif distance <= _boss.slam_trigger_range and _slam_cooldown_left <= 0.0:
		_start_slam(false)
	elif distance >= _boss.charge_min_distance and _clear_line_to(target.global_position):
		_start_charge()
	else:
		_walk_to(last_seen_position, _speed())


func _process_attack(_delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= _windup_time():
				_release_attack()
		State.ATTACK:
			if current_attack == Attack.CHARGE:
				velocity = _charge_direction * _boss.dash_speed * _speed_factor()
				if _state_time >= _boss.dash_time:
					_end_charge(false)
			else:
				velocity = Vector2.ZERO
				if _state_time >= SLAM_HOLD_TIME:
					_marker.clear()
					_change_state(State.RECOVER)
		State.STUNNED:
			velocity = Vector2.ZERO
			if _state_time >= _stun_time:
				_change_state(State.CHASE)
		_:
			velocity = Vector2.ZERO
			if _state_time >= _boss.attack_recover_time * _time_factor():
				current_attack = Attack.NONE
				_change_state(State.CHASE)


func _after_move(_delta: float) -> void:
	if state != State.ATTACK or current_attack != Attack.CHARGE:
		return
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = collision.get_collider()
		# Only a wall in front stops the charge: a wall it was already touching (behind or beside)
		# also reports a collision while the body slides off it (BUG-004).
		if (collider is TileMapLayer or collider is StaticBody2D) and collision.get_normal().dot(_charge_direction) < -0.5:
			_end_charge(true)
			return


## Super armor, even when stunned (a stunned boss takes stunned_damage_factor times the damage).
func _flinches() -> bool:
	return false


func _is_telegraphing() -> bool:
	return state == State.WINDUP


func _cancel_attack() -> void:
	_body_hitbox.deactivate()
	_slam_hitbox.deactivate()
	clear_warnings()


func clear_warnings() -> void:
	super.clear_warnings()
	if _charge_line != null:
		_charge_line.visible = false
		_marker.clear()


func _kneel() -> void:
	_transition_left = 0.0
	current_attack = Attack.NONE
	effects.clear()
	if loop != null:
		loop.running = false
	super._kneel()


func _quiet_field() -> void:
	super._quiet_field()
	for minion: Variant in _minions.duplicate():
		if is_instance_valid(minion) and not (minion as Enemy).is_dead():
			(minion as Enemy).crumble()


func _start_slam(combo: bool) -> void:
	current_attack = Attack.SLAM
	_combo_slam = combo
	_slam_cooldown_left = _boss.slam_cooldown * _time_factor()
	_show_slam_telegraph()
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(_boss.slam_windup_sfx)


## The slam's floor telegraph: the circle it will hit (sub-classes aim it).
func _show_slam_telegraph() -> void:
	var circles: Array[Vector3] = [Vector3(0.0, -4.0, _boss.slam_radius)]
	_marker.show_circles(circles)


func _start_charge() -> void:
	current_attack = Attack.CHARGE
	_charge_direction = global_position.direction_to(target.global_position)
	if _charge_direction == Vector2.ZERO:
		_charge_direction = Vector2.RIGHT
	var from: Vector2 = global_position + Vector2(0, -6)
	var to: Vector2 = from + _charge_direction * CHARGE_LINE_RANGE
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()]))
	if not hit.is_empty():
		to = hit["position"]
	_charge_line.points = PackedVector2Array([Vector2(0, -6), to - global_position])
	_charge_line.visible = true
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(_boss.charge_windup_sfx)


func _start_summon() -> void:
	current_attack = Attack.SUMMON
	_summon_cooldown_left = _boss.summon_cooldown
	_summon_spots.clear()
	var circles: Array[Vector3] = []
	var forward: Vector2 = global_position.direction_to(target.global_position)
	if forward == Vector2.ZERO:
		forward = Vector2.DOWN
	var side: Vector2 = forward.orthogonal()
	for i: int in _boss.summon_count:
		var sign_value: float = 1.0 if i % 2 == 0 else -1.0
		# In front of the boss (toward the player), to both sides: never hidden behind its body.
		var spot: Vector2 = global_position + forward * SUMMON_FORWARD + side * SUMMON_SPREAD * sign_value * (1 + i / 2)
		if not _clear_line_to(spot) or _spot_taken(spot):
			spot = _free_summon_spot(forward)
		if spot == Vector2.INF:
			continue  # no free floor around the boss: fewer miners rather than one inside a wall (BUG-005)
		_summon_spots.append(spot)
		var local: Vector2 = spot - global_position
		circles.append(Vector3(local.x, local.y, SUMMON_SPOT_RADIUS))
	_marker.show_circles(circles)
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(_boss.summon_sfx)


## A summon spot the boss has a clear line to and no other spot uses, closest to the player side
## first, or Vector2.INF when every candidate is blocked.
func _free_summon_spot(forward: Vector2) -> Vector2:
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		for reach: float in [SUMMON_FORWARD, SUMMON_FORWARD * 0.7]:
			var spot: Vector2 = global_position + forward.rotated(turn) * reach
			if _clear_line_to(spot) and not _spot_taken(spot):
				return spot
	return Vector2.INF


func _spot_taken(spot: Vector2) -> bool:
	for other: Vector2 in _summon_spots:
		if other.distance_to(spot) < SUMMON_SPOT_RADIUS * 2.0:
			return true
	return false


## Wind-up time of the current attack.
func _current_windup() -> float:
	return _windup_time()


func _windup_time() -> float:
	match current_attack:
		Attack.SLAM:
			return _boss.slam_windup * _time_factor() * (_boss.combo_slam_windup_factor if _combo_slam else 1.0)
		Attack.SUMMON:
			return _boss.summon_windup * _time_factor()
	return _boss.windup_time * _time_factor()


func _release_attack() -> void:
	match current_attack:
		Attack.SLAM:
			_slam_hitbox.activate(SLAM_ACTIVE_TIME)
			EventBus.sfx_requested.emit(_boss.slam_sfx)
			EventBus.screen_shake_requested.emit(SHAKE_SLAM)
			Vfx.heavy_hit_sound()
			_leave_slam_marks()
			_change_state(State.ATTACK)
		Attack.CHARGE:
			_charge_line.visible = false
			_body_hitbox.activate(_boss.dash_time)
			_change_state(State.ATTACK)
		Attack.SUMMON:
			_marker.clear()
			for spot: Vector2 in _summon_spots:
				_summon_minion(spot)
			_change_state(State.RECOVER)


func _end_charge(hit_wall: bool) -> void:
	_body_hitbox.deactivate()
	velocity = Vector2.ZERO
	if hit_wall:
		current_attack = Attack.NONE
		_stun_time = _boss.wall_stun_time
		_change_state(State.STUNNED)
		EventBus.screen_shake_requested.emit(SHAKE_CHARGE)
		Vfx.heavy_hit_sound()
		GroundMark.spawn(get_parent(), global_position + _charge_direction * 10.0, GroundMark.Kind.RUBBLE, 12.0, MARK_TIME)
		EventBus.sfx_requested.emit(_boss.stun_sfx)
	elif phase >= 2:
		_start_slam(true)
	else:
		_change_state(State.RECOVER)


func _summon_minion(at: Vector2) -> void:
	if _boss.minion_scene == null:
		return
	var minion: Enemy = _boss.minion_scene.instantiate() as Enemy
	# Summoned miners drop nothing (no farming the boss).
	var minion_data: EnemyData = minion.data.duplicate()
	minion_data.loot = []
	minion.data = minion_data
	_prepare_minion(minion)
	# C3 playtest: called enemies come up near Maren (not at a far hatch) and hunt her at once.
	var spot: Vector2 = at
	if target != null and is_instance_valid(target):
		spot = SummonSpot.find(self, target.global_position, _rng, arena, at)
	SummonSpot.place(self, minion, spot, target)
	_minions.append(minion)
	minion.tree_exiting.connect(_on_minion_exiting.bind(minion), CONNECT_ONE_SHOT)


## Called on each summoned minion before it enters the level (sub-classes).
func _prepare_minion(_minion: Enemy) -> void:
	pass


## A summoned miner leaves the tree (freed after its death fade, or removed): drop it at once.
func _on_minion_exiting(minion: Node2D) -> void:
	_minions.erase(minion)


func _clear_line_to(point: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + EYE_OFFSET, point + EYE_OFFSET, WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _speed() -> float:
	return data.move_speed * _speed_factor()


func _speed_factor() -> float:
	return _boss.phase2_speed_factor if phase >= 2 else 1.0


func _time_factor() -> float:
	return _boss.phase2_time_factor if phase >= 2 else 1.0


func _update_engaged() -> void:
	var engaged: bool = state in [State.CHASE, State.WINDUP, State.ATTACK, State.RECOVER, State.HURT, State.STUNNED]
	if engaged == _engaged:
		return
	_engaged = engaged
	if engaged:
		add_to_group(FightCamera.BOSS_GROUP)
		EventBus.boss_fight_started.emit(data.name_key, _health.current_health, _health.max_health)
		EventBus.boss_phases_set.emit(_phase_marks())
		if loop == null and not _boss.phases.is_empty():
			_make_loop(_boss.phases[mini(phase, _boss.phases.size()) - 1])
	else:
		remove_from_group(FightCamera.BOSS_GROUP)
		EventBus.boss_fight_ended.emit(false)


## Health shares where later phases start (the boss bar's marks).
func _phase_marks() -> PackedFloat32Array:
	var marks: PackedFloat32Array = PackedFloat32Array()
	for i: int in range(1, _boss.phases.size()):
		marks.append(_boss.phases[i].from_ratio)
	if _boss.phases.is_empty():
		marks.append(_boss.phase2_health_ratio)
	return marks


func _make_loop(phase_data: BossPhase) -> void:
	loop = BossLoop.new(phase_data.loop_cycle, phase_data.loop_window_at, phase_data.loop_window)
	loop.hold_at_window = phase_data.loop_holds
	loop.window_due.connect(_on_loop_window_due)
	loop.cycle_started.connect(_on_loop_cycle_started)
	loop.window_opened.connect(_on_loop_window_opened)
	loop.window_closed.connect(_on_loop_window_closed)
	_loop_hud_left = 0.0


func _send_loop_hud(delta: float) -> void:
	_loop_hud_left -= delta
	if _loop_hud_left > 0.0:
		return
	_loop_hud_left = LOOP_HUD_INTERVAL
	var label: StringName = _boss.phases[phase - 1].loop_label_key if phase <= _boss.phases.size() else &""
	EventBus.boss_loop_changed.emit(label, loop.progress(), loop.is_window_open())


## Loop events of the current phase (sub-classes).
func _on_loop_cycle_started() -> void:
	pass


func _on_loop_window_due() -> void:
	pass


func _on_loop_window_opened() -> void:
	pass


func _on_loop_window_closed(_succeeded: bool) -> void:
	pass


## Starts phase `number` (2, 3...): cancel the attack, short invulnerable transition that pushes the
## player away, the phase line, a fresh loop and no carried-over effects.
func _start_phase(number: int) -> void:
	phase = number
	_cancel_attack()
	current_attack = Attack.NONE
	_feint = false
	effects.clear()
	_transition_left = _boss.transition_time
	_hurtbox.start_invulnerability(_boss.transition_time)
	velocity = Vector2.ZERO
	_change_state(State.RECOVER)
	if target != null and is_instance_valid(target) and target.has_method(&"shove"):
		var away: Vector2 = global_position.direction_to(target.global_position)
		target.call(&"shove", (away if away != Vector2.ZERO else Vector2.DOWN) * _boss.transition_push)
	EventBus.sfx_requested.emit(_boss.roar_sfx)
	EventBus.screen_shake_requested.emit(SHAKE_PHASE)
	PhaseFx.play(self, number)
	var phase_data: BossPhase = _boss.phases[number - 1]
	if phase_data.line_key != &"":
		EventBus.toast_requested.emit(tr(phase_data.line_key))
	_make_loop(phase_data)
	_enter_phase(number)


## VFX batch V5: the slam leaves cracks and rubble where it landed (fade in MARK_TIME).
func _leave_slam_marks() -> void:
	var at: Vector2 = _slam_hitbox.global_position
	GroundMark.spawn(get_parent(), at, GroundMark.Kind.CRACK, _boss.slam_radius * 0.8, MARK_TIME)
	GroundMark.spawn(get_parent(), at, GroundMark.Kind.RUBBLE, _boss.slam_radius * 0.6, MARK_TIME)
	var dust: CPUParticles2D = Vfx.burst(get_parent(), at, 16, 0.6)
	if dust != null:
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = _boss.slam_radius * 0.6
		dust.direction = Vector2.UP
		dust.spread = 180.0
		dust.initial_velocity_min = 10.0
		dust.initial_velocity_max = 40.0
		dust.damping_min = 40.0
		dust.damping_max = 60.0
		dust.scale_amount_max = 3.0
		dust.color_ramp = Vfx.fade_ramp(Color(Vfx.ASH_LIGHT, 0.8))
		Vfx.fire(dust)


## Extra changes when phase `number` starts (sub-classes: room changes, moveset).
func _enter_phase(_number: int) -> void:
	pass


## A9: the phase the v2 art should show. Bosses with their own art per phase return `phase`.
func art_phase() -> int:
	return 1


## True while the art itself shows the phase (v2), so the placeholder's phase tint stays off.
func _art_shows_phase() -> bool:
	return art_phase() > 1 and ArtStyle.use_new and ArtStyle.version >= 2


func _update_tint() -> void:
	if state == State.STUNNED and _flash_time_left <= 0.0 and not kneeling:
		_sprite.modulate = STUNNED_COLOR
		return
	super._update_tint()
	if phase >= 2 and _sprite.modulate == Color.WHITE and not _art_shows_phase():
		_sprite.modulate = PHASE2_COLOR


func _on_health_changed(current: int, maximum: int) -> void:
	if _engaged:
		EventBus.boss_health_changed.emit(0 if kneeling else current, maximum)
	if kneeling:
		return
	if not _boss.phases.is_empty():
		while phase < _boss.phases.size() and current > 0 and current <= int(maximum * _boss.phases[phase].from_ratio):
			_start_phase(phase + 1)
		return
	if phase == 1 and current > 0 and current <= int(maximum * _boss.phase2_health_ratio):
		phase = 2
		_summon_cooldown_left = 0.0
		EventBus.sfx_requested.emit(_boss.roar_sfx)
		EventBus.screen_shake_requested.emit(SHAKE_PHASE)
		PhaseFx.play(self, 2)
		_enter_phase2()


## Extra changes when phase 2 starts (sub-classes).
func _enter_phase2() -> void:
	pass


func _on_died() -> void:
	super._on_died()
	current_attack = Attack.NONE
	_transition_left = 0.0
	effects.clear()
	if loop != null:
		loop.running = false
	if _engaged:
		_engaged = false
		remove_from_group(FightCamera.BOSS_GROUP)
	EventBus.boss_fight_ended.emit(true)
	_quiet_field()
	var first: bool = _record_kill()
	var level: Level = SceneRouter.get_current_level()
	if first and level != null and _boss.loot.size() > 0:
		var coal: ItemData = _boss.loot[0].item
		for i: int in _boss.first_kill_coal:
			var offset: Vector2 = Vector2(_rng.randf_range(-REWARD_SCATTER, REWARD_SCATTER), _rng.randf_range(-REWARD_SCATTER, REWARD_SCATTER))
			var spot: Vector2 = Pickup.clear_spot(get_world_2d().direct_space_state, global_position, global_position + offset)
			level.spawn_pickup(coal, 1, level.get_node("%Entities").to_local(spot))
	EventBus.toast_requested.emit(tr(_boss.first_kill_toast_key) if first else tr(_boss.kill_toast_key))


## Saves the kill; true on the first kill (extra loot, letter part). Sub-classes record their own.
func _record_kill() -> bool:
	return GameState.record_foreman_kill(_boss.first_kill_letter_key)
