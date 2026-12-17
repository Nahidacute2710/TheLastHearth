class_name AshAlpha
extends AshWolf
## Mini-boss of Ash Forest floor 1, room R1-10 (C5.2, redesign/BOSSES.md §4.2): the Ash-Eyed Alpha.
## Pounces like an Ash Wolf, but alone, and strings pounces into a "triple pounce" (re-aimed at
## Maren between each, every pounce glints). Loop: every `special_interval` it howls (head up, a
## widening yellow ring, its own sound); `child_count` Ash Wolves rise in a ring around Maren and an
## orange line joins them (PackRing). Kill one of them within `window_time` ("BREAK THE RING!"
## and a shrinking clock over the alpha) → the alpha loses heart: stunned `success_stun`, no armor.
## The ring holds → it goes into a frenzy for FRENZY_TIME (faster, shorter rests).
## Phase 2 at MiniBossData.phase2_ratio: roars, always triple pounces, howls more often, and some
## pounces are feints (crouch and pounce line, no glint, no growl; it freezes, then pounces for real
## from a new angle).

signal ring_ended(broken: bool)

const WOLF_SCENE: PackedScene = preload("res://scenes/enemies/ash_wolf.tscn")
const RING_RADIUS: float = 84.0
const FRENZY_TIME: float = 5.0
const FRENZY_SPEED: float = 1.3
const HOWL_TIME: float = 0.9
const HOWL_COLOR: Color = Color(1.0, 0.85, 0.35)
const PROMPT_COLOR: Color = Color(1.0, 0.6, 0.2)
const PHASE2_HOWL_FACTOR: float = 0.75
const HINT_FLAG: StringName = &"hint_alpha_ring"

var rage: MiniBossRage = null
var ring: PackRing = null

var _md: MiniBossData = null
var _howl_left: float = 0.0
var _howling: bool = false
var _pounces_left: int = 0
var _windup_now: float = 0.6
var _frenzy_left: float = 0.0
var _feint_follow: bool = false
var _pounce_count: int = 0


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("AshAlpha needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -16.0)
	add_child(glint)
	_howl_left = _md.special_interval * 0.4
	_windup_now = data.windup_time
	rage = MiniBossRage.new(self, _md.phase2_ratio)
	rage.started.connect(func() -> void:
		_pounces_left = 0
		_feint_follow = false)


func is_feinting() -> bool:
	return _feint


func is_howling() -> bool:
	return _howling


func is_frenzied() -> bool:
	return _frenzy_left > 0.0


func is_ring_up() -> bool:
	return ring != null and is_instance_valid(ring) and not ring.is_queued_for_deletion()


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	_frenzy_left = maxf(_frenzy_left - delta, 0.0)
	if state != State.IDLE and state != State.DEAD and not is_ring_up():
		_howl_left = maxf(_howl_left - delta, 0.0)
	super._physics_process(delta)
	queue_redraw()


# --- moves -----------------------------------------------------------------------------------------

func _process_chase(_delta: float) -> void:
	if _howl_left <= 0.0 and not is_ring_up() and target != null and is_instance_valid(target):
		_start_howl()
		return
	var distance: float = global_position.distance_to(target.global_position)
	if distance <= data.attack_range and can_see_target(data.attack_range):
		_pounce_count += 1
		_pounces_left = 3 if rage.is_raging() or _pounce_count % 2 == 0 else 1
		_begin_pounce(false)
	else:
		_walk_to(target.global_position, data.move_speed * _speed_factor())


func _begin_pounce(follow_up: bool) -> void:
	_feint = not follow_up and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if follow_up else data.windup_time
	_pounce_direction = global_position.direction_to(target.global_position)
	if _pounce_direction == Vector2.ZERO:
		_pounce_direction = Vector2.RIGHT
	_pounce_line.points = PackedVector2Array([Vector2(0, -6), Vector2(0, -6) + _pounce_direction * POUNCE_LINE_LENGTH * 1.4])
	_pounce_line.visible = true
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


func _start_howl() -> void:
	_howling = true
	_howl_left = _md.special_interval * (PHASE2_HOWL_FACTOR if rage.is_raging() else 1.0)
	_windup_now = HOWL_TIME
	_feint = false
	velocity = Vector2.ZERO
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"alpha_howl")


## The howl is not a hit: no glint before it.
func _current_windup() -> float:
	return INF if _howling else _windup_now


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time < _windup_now:
				return
			if _howling:
				_howling = false
				_call_ring()
				_change_state(State.RECOVER)
				return
			_pounce_line.visible = false
			if _feint:
				_feint = false
				_feint_follow = true
				_change_state(State.RECOVER)
				return
			_body_hitbox.activate(data.dash_time)
			_change_state(State.ATTACK)
		State.ATTACK:
			velocity = _pounce_direction * data.dash_speed * _speed_factor()
			if _state_time >= data.dash_time:
				_end_pounce()
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, data.knockback_friction * delta)
			if _feint_follow and _state_time >= _md.feint_pause:
				_feint_follow = false
				_pounces_left = maxi(_pounces_left, 1)
				_begin_pounce(true)
				return
			if _pounces_left > 0 and _state_time >= 0.12 and target != null and is_instance_valid(target):
				_begin_pounce(true)
				return
			if _state_time >= data.attack_recover_time * (0.5 if is_frenzied() else 1.0):
				_change_state(State.CHASE)
		_:
			super._process_attack(delta)


func _end_pounce() -> void:
	_pounces_left = maxi(_pounces_left - 1, 0)
	super._end_pounce()


func _speed_factor() -> float:
	return FRENZY_SPEED if is_frenzied() else 1.0


func _cancel_attack() -> void:
	super._cancel_attack()
	_howling = false
	_pounces_left = 0
	_feint_follow = false


# --- the ring loop ---------------------------------------------------------------------------------

func _call_ring() -> void:
	if target == null or not is_instance_valid(target):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	ring = PackRing.new()
	ring.time = _md.window_time
	get_parent().add_child(ring)
	ring.global_position = global_position
	ring.ended.connect(_on_ring_ended)
	var start: float = rng.randf() * TAU
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SummonSpot.BODY_RADIUS
	for i: int in _md.child_count:
		var wolf: AshWolf = WOLF_SCENE.instantiate() as AshWolf
		var wolf_data: EnemyData = wolf.data.duplicate()
		wolf_data.loot = []
		wolf.data = wolf_data
		wolf.pack_slot = i
		var at: Vector2 = target.global_position + Vector2.from_angle(start + TAU * float(i) / float(_md.child_count)) * RING_RADIUS
		if not SummonSpot.is_free(space, at, circle):
			at = SummonSpot.find(self, target.global_position, rng, Rect2(), at)
		SummonSpot.place(self, wolf, at, target)
		ring.add_wolf(wolf)
	WorldText.show_at(get_parent(), global_position + Vector2(0.0, -34.0), tr(&"ALPHA_RING_PROMPT"), PROMPT_COLOR, _md.window_time, true)
	_hint_once()


func _on_ring_ended(broken: bool) -> void:
	ring = null
	ring_ended.emit(broken)
	if state == State.DEAD:
		return
	if broken:
		EventBus.sfx_requested.emit(&"alpha_whimper")
		stun(_md.success_stun, true)
		_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)
	else:
		EventBus.sfx_requested.emit(&"alpha_snarl")
		_frenzy_left = FRENZY_TIME


func _hint_once() -> void:
	if GameState.has_flag(HINT_FLAG) or target == null or not is_instance_valid(target):
		return
	GameState.set_flag(HINT_FLAG)
	WorldText.show_at(target, target.global_position + Vector2(0.0, -26.0), tr(&"MAREN_HINT_RING"), Color(1.0, 0.95, 0.8), 4.0)


func _draw() -> void:
	if state == State.WINDUP and _howling:
		var grown: float = clampf(_state_time / HOWL_TIME, 0.0, 1.0)
		draw_arc(Vector2(0, -10), 10.0 + 30.0 * grown, 0.0, TAU, 24, Color(HOWL_COLOR, 1.0 - grown * 0.6), 2.0)
	if is_ring_up():
		var left: float = ring.time_left() / maxf(ring.time, 0.01)
		draw_arc(Vector2(0, -28), 6.0, -PI * 0.5, -PI * 0.5 + TAU * left, 16, PROMPT_COLOR, 2.0)
	if is_frenzied():
		draw_circle(Vector2(-3, -12), 1.5, Color(1.0, 0.3, 0.2))
		draw_circle(Vector2(3, -12), 1.5, Color(1.0, 0.3, 0.2))


func _on_died() -> void:
	if is_ring_up():
		ring.dissolve()
	super._on_died()
