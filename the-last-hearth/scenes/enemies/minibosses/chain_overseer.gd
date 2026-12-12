class_name ChainOverseer
extends HollowMiner
## Mini-boss of Mine floor 1, room 1-10 (C3.3, redesign/BOSSES.md §4.1): the Chain Overseer.
## Close: the miner's shovel swing. Every `special_interval` it cracks its chain whip in a straight
## red line (`special_range`); a hit pulls Maren in and the next swing comes at once (the kick).
## Loop: after every second whip the chain snags on a post for `window_time` (a hittable knot at the
## whip's end). `hits_needed` hits on it, or one armor-breaking hit, cut it → stunned
## `success_stun`, no armor. Missed → it tears the chain free and spins it all around.
## Phase 2 (C3 playtest, at MiniBossData.phase2_ratio): roars, then whips twice in a row (the second
## re-aimed; the snag comes after the pair), adds Chain Spin (red ring on the floor, dodge by rolling
## or walking out) when Maren is close, calls `summon_count` Hollow Miners every `summon_interval`,
## and some whips are feints (no glint, no sound, stops short, then a real whip or spin).
## Real attacks glint (AttackGlint); placeholder lines and shapes drawn in code.

signal snagged
signal snag_ended(cut: bool)

enum Move { SWING, WHIP, SPIN }

const LINE_WIDTH: float = 10.0
const WHIP_COLOR: Color = Color(1.0, 0.35, 0.2, 0.75)
const CHAIN_COLOR: Color = Color(0.7, 0.7, 0.72)
const SPIN_POINTS: int = 20
const RING_COLOR: Color = Color(1.0, 0.25, 0.15, 0.55)
const MINER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const NO_FOLLOW: int = -1

var move: Move = Move.SWING
var whips: int = 0
var snag: WhipSnag = null

var _md: MiniBossData = null
var _whip_left: float = 0.0
var _whip_direction: Vector2 = Vector2.RIGHT
var _whip_hitbox: HitboxComponent = null
var _spin_hitbox: HitboxComponent = null
var _kick_next: bool = false
var _snag_left: float = 0.0
var _windup_now: float = 0.6
var _whip_line: Line2D = null
var rage: MiniBossRage = null
## Move that comes right after this one (second whip, the real move after a feint).
var _follow: int = NO_FOLLOW
var _follow_delay: float = 0.0
## The current whip is the second of a pair (phase 2): the snag comes after it.
var _paired: bool = false
var _spin_left: float = 0.0
var _summon_left: float = 0.0
var _minions: Array = []


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("ChainOverseer needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = Vector2(10.0, -24.0)
	add_child(glint)
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(_md.special_range, LINE_WIDTH)
	_whip_hitbox = _make_hitbox("WhipHitbox", rect, Vector2(_md.special_range * 0.5, 0.0))
	_whip_hitbox.hit_landed.connect(_on_whip_landed)
	var ring: CircleShape2D = CircleShape2D.new()
	ring.radius = _md.spin_radius
	_spin_hitbox = _make_hitbox("SpinHitbox", ring, Vector2.ZERO)
	_whip_line = Line2D.new()
	_whip_line.width = 3.0
	_whip_line.default_color = WHIP_COLOR
	_whip_line.z_index = 5
	_whip_line.visible = false
	add_child(_whip_line)
	_whip_left = _md.special_interval * 0.5
	rage = MiniBossRage.new(self, _md.phase2_ratio)
	rage.started.connect(_on_rage)


func is_snagged() -> bool:
	return snag != null and is_instance_valid(snag)


func is_feinting() -> bool:
	return _feint


## Hollow Miners it called that are still up (freed ones dropped first, BUG-002).
func get_minions() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for miner: Variant in _minions:
		if is_instance_valid(miner) and not (miner as Node).is_queued_for_deletion() and not (miner as Enemy).is_dead():
			alive.append(miner as Node2D)
	_minions = alive
	return alive


func _on_rage() -> void:
	_follow = NO_FOLLOW
	_summon_left = 0.5
	_spin_left = 0.0


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if state != State.IDLE and state != State.DEAD:
		_whip_left = maxf(_whip_left - delta, 0.0)
		_spin_left = maxf(_spin_left - delta, 0.0)
		if rage.is_raging():
			_summon_left -= delta
			if _summon_left <= 0.0 and state == State.CHASE:
				_summon_left = _md.summon_interval
				_summon_miners()
	if state == State.WINDUP and move == Move.SPIN:
		queue_redraw()
	if _snag_left > 0.0:
		_snag_left -= delta
		if _snag_left <= 0.0:
			_end_snag(false)
	super._physics_process(delta)


func _process_chase(delta: float) -> void:
	if is_snagged():
		velocity = Vector2.ZERO
		return
	var distance: float = global_position.distance_to(target.global_position)
	if _kick_next and distance <= data.attack_range * 2.0:
		_kick_next = false
		move = Move.SWING
		_start_attack_from_chase()
	elif rage.is_raging() and _spin_left <= 0.0 and distance <= _md.spin_radius + 6.0:
		_start_spin()
	elif _whip_left <= 0.0 and distance <= _md.special_range and can_see_target(_md.special_range):
		_start_whip()
	else:
		move = Move.SWING
		super._process_chase(delta)


func _start_whip(follow_up: bool = false) -> void:
	move = Move.WHIP
	_whip_left = _md.special_interval
	_paired = follow_up and _follow_delay <= 0.0
	_feint = not follow_up and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if follow_up else _md.special_windup
	_whip_direction = global_position.direction_to(target.global_position)
	if _whip_direction == Vector2.ZERO:
		_whip_direction = Vector2.RIGHT
	_whip_hitbox.rotation = _whip_direction.angle()
	_whip_line.points = PackedVector2Array([Vector2(0, -6), _whip_direction * _md.special_range + Vector2(0, -6)])
	_whip_line.default_color = WHIP_COLOR
	_whip_line.visible = true
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(&"whip_windup")


func _start_spin(follow_up: bool = false) -> void:
	move = Move.SPIN
	_feint = false
	_spin_left = _md.spin_interval
	_windup_now = _md.follow_windup if follow_up else _md.spin_windup
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"whip_windup")
	queue_redraw()


func _current_windup() -> float:
	return _windup_now if move != Move.SWING else data.windup_time


func _process_attack(delta: float) -> void:
	if move == Move.SWING:
		super._process_attack(delta)
		return
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			if _state_time >= _windup_now:
				if _feint:
					_end_feint()
				else:
					_release_special()
		State.ATTACK:
			if _state_time >= data.attack_active_time:
				_whip_line.visible = false
				_change_state(State.RECOVER)
				queue_redraw()
				if move == Move.WHIP:
					if rage.is_raging() and not _paired:
						_follow = Move.WHIP
						_follow_delay = 0.0
					elif (rage.is_raging() and _paired) or (not rage.is_raging() and whips % 2 == 0):
						_begin_snag()
		_:
			if _follow != NO_FOLLOW and _state_time >= _follow_delay:
				var next: int = _follow
				_follow = NO_FOLLOW
				if next == Move.SPIN:
					_start_spin(true)
				else:
					_start_whip(true)
				_follow_delay = 0.0
			elif _follow == NO_FOLLOW and _state_time >= data.attack_recover_time:
				move = Move.SWING
				_change_state(State.CHASE)


## A feint stops short with no crack, holds `feint_pause`, then comes the real move.
func _end_feint() -> void:
	_feint = false
	_whip_line.visible = false
	_change_state(State.RECOVER)
	var close: bool = target != null and global_position.distance_to(target.global_position) <= _md.spin_radius + 10.0
	_follow = Move.SPIN if close else Move.WHIP
	_follow_delay = _md.feint_pause


func _release_special() -> void:
	if move == Move.WHIP:
		whips += 1
		_whip_hitbox.activate(data.attack_active_time)
		_whip_line.default_color = CHAIN_COLOR
		EventBus.sfx_requested.emit(&"whip_snap")
	else:
		_spin_hitbox.activate(data.attack_active_time)
		EventBus.sfx_requested.emit(&"boss_sweep")
	_change_state(State.ATTACK)


func _on_whip_landed(hurtbox: HurtboxComponent) -> void:
	var player: Node = hurtbox.get_parent()
	if player != null and player.has_method(&"shove"):
		player.call(&"shove", player.call(&"get_global_position").direction_to(global_position) * _md.pull_force)
	_kick_next = true


func _begin_snag() -> void:
	snag = WhipSnag.new()
	snag.hits_needed = _md.hits_needed
	get_parent().add_child(snag)
	snag.global_position = global_position + _whip_direction * _md.special_range
	snag.cut.connect(_end_snag.bind(true))
	_snag_left = _md.window_time
	_whip_line.points = PackedVector2Array([Vector2(0, -6), snag.global_position - global_position])
	_whip_line.default_color = CHAIN_COLOR
	_whip_line.visible = true
	_cancel_attack_visuals_only()
	_change_state(State.CHASE)
	snagged.emit()


func _end_snag(was_cut: bool) -> void:
	if not is_snagged():
		return
	_snag_left = 0.0
	snag.queue_free()
	snag = null
	_whip_line.visible = false
	snag_ended.emit(was_cut)
	if was_cut:
		EventBus.sfx_requested.emit(&"rope_snap")
		stun(_md.success_stun, true)
		break_armor_for(_md.success_stun)
	elif state != State.DEAD:
		_start_spin()


## Loop result: no armor for `seconds` (above the normal armor-break cap).
func break_armor_for(seconds: float) -> void:
	_armor_broken_left = maxf(_armor_broken_left, seconds)


func _summon_miners() -> void:
	if target == null or not is_instance_valid(target):
		return
	var room: int = _md.summon_max - get_minions().size()
	if room <= 0:
		return
	EventBus.sfx_requested.emit(&"boss_summon")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for i: int in mini(_md.summon_count, room):
		var miner: Enemy = MINER_SCENE.instantiate() as Enemy
		var miner_data: EnemyData = miner.data.duplicate()
		miner_data.loot = []
		miner.data = miner_data
		var at: Vector2 = SummonSpot.find(self, target.global_position, rng, Rect2(), global_position)
		SummonSpot.place(self, miner, at, target)
		_minions.append(miner)


func _draw() -> void:
	if state == State.WINDUP and move == Move.SPIN:
		var grown: float = clampf(_state_time / maxf(_windup_now, 0.01), 0.2, 1.0)
		draw_circle(Vector2.ZERO, _md.spin_radius * grown, Color(RING_COLOR, 0.25))
		draw_arc(Vector2.ZERO, _md.spin_radius, 0.0, TAU, SPIN_POINTS, RING_COLOR, 2.0)


func _cancel_attack() -> void:
	super._cancel_attack()
	_follow = NO_FOLLOW
	queue_redraw()
	if _whip_hitbox != null:
		_whip_hitbox.deactivate()
		_spin_hitbox.deactivate()
	if not is_snagged() and _whip_line != null:
		_whip_line.visible = false


func _cancel_attack_visuals_only() -> void:
	_whip_hitbox.deactivate()


func _on_died() -> void:
	for miner: Node2D in get_minions():
		(miner as Enemy).get_health().take_damage(999)
	if is_snagged():
		snag.queue_free()
		snag = null
	super._on_died()


func _make_hitbox(hitbox_name: String, shape: Shape2D, offset: Vector2) -> HitboxComponent:
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.name = hitbox_name
	hitbox.position = Vector2(0.0, -6.0)
	hitbox.collision_layer = 0
	hitbox.collision_mask = 8
	hitbox.monitoring = false
	hitbox.monitorable = false
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = offset
	hitbox.add_child(collision)
	add_child(hitbox)
	hitbox.attacker = self
	hitbox.damage = _md.special_damage
	hitbox.knockback_force = 60.0
	return hitbox
