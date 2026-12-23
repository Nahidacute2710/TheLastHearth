class_name HollowDemolisher
extends HollowThrower
## Mini-boss of Mine floor 2, room 2-11 (C3.3, redesign/BOSSES.md §4.1): the Hollow Demolisher.
## Keeps its distance and throws rocks like a Hollow Thrower. Every `special_interval` it sets a
## fuse: `child_count` powder barrels in a line toward Maren, joined by a fuse that burns for
## `window_time` (the loop window). Cut the fuse (any hit on it, a thrown cleaver, a Coal Blast) or
## stamp on it for `stamp_time` → the barrels stay quiet and it panics: stunned, no armor. Missed →
## the barrels blow up (`blast_radius`, `blast_damage`) and leave burning holes.
## Phase 2 (C3 playtest, at MiniBossData.phase2_ratio): roars, then lays a FuseChain instead: 5
## barrels on side fuses around a hub and one MAIN fuse (pale blue) to the hub; cutting the main
## fuse puts out the whole chain and stuns it, a side fuse only its barrel. Throws a fan of
## `fan_count` rocks, backs off faster when Maren comes close (a quick hop back, `hop_cooldown`), and some throws are feints (aim line
## but no glint, no sound, no rock; a real throw follows).
## Both phases: Maren right next to it → a kick (glints) that pushes her away, so it is not helpless
## up close (bot measure, C3 playtest).

signal fuse_set
signal fuse_ended(cut: bool)

## VFX batch: screen shake (0..1) when the barrels blow up.
const SHAKE_BLAST: float = 1.0

var fuse: FuseLine = null
var chain: FuseChain = null
var rage: MiniBossRage = null

var _md: MiniBossData = null
var _fuse_left_to_set: float = 0.0
var _setting: bool = false
var _windup_now: float = 0.8
var _throw_follow: bool = false
var _hop_left: float = 0.0
var _hop_cooldown: float = 0.0
var _hop_velocity: Vector2 = Vector2.ZERO
var _kicking: bool = false
var _kick_cooldown: float = 0.0


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("HollowDemolisher needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = HAND_OFFSET
	add_child(glint)
	_fuse_left_to_set = _md.special_interval * 0.6
	_windup_now = data.windup_time
	rage = MiniBossRage.new(self, _md.phase2_ratio)
	rage.started.connect(func() -> void: _throw_follow = false)


func has_fuse() -> bool:
	return (fuse != null and is_instance_valid(fuse)) or has_chain()


func has_chain() -> bool:
	return chain != null and is_instance_valid(chain) and not chain.is_done()


func is_feinting() -> bool:
	return _feint


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if state != State.IDLE and state != State.DEAD and not has_fuse():
		_fuse_left_to_set = maxf(_fuse_left_to_set - delta, 0.0)
	_hop_cooldown = maxf(_hop_cooldown - delta, 0.0)
	_kick_cooldown = maxf(_kick_cooldown - delta, 0.0)
	_hop_left = maxf(_hop_left - delta, 0.0)
	super._physics_process(delta)


func _process_chase(delta: float) -> void:
	if _fuse_left_to_set <= 0.0 and not has_fuse() and can_see_target(_md.special_range * 2.0):
		_setting = true
		_change_state(State.WINDUP)
		EventBus.sfx_requested.emit(&"fuse_burn")
		return
	if _kick_cooldown <= 0.0 and global_position.distance_to(target.global_position) <= _md.kick_range:
		_kicking = true
		_feint = false
		_windup_now = _md.kick_windup
		_change_state(State.WINDUP)
		EventBus.sfx_requested.emit(&"enemy_windup")
		return
	if rage.is_raging() and global_position.distance_to(target.global_position) < data.retreat_distance + 16.0:
		var away: Vector2 = target.global_position.direction_to(global_position)
		if _hop_left > 0.0:
			velocity = _hop_velocity
			return
		if _hop_cooldown <= 0.0 and global_position.distance_to(target.global_position) < data.retreat_distance * 0.6:
			_hop_cooldown = _md.hop_cooldown
			_hop_left = _md.hop_time
			_hop_velocity = away * _md.hop_distance / maxf(_md.hop_time, 0.05)
			velocity = _hop_velocity
			EventBus.sfx_requested.emit(&"dodge")
			return
		_walk_to(global_position + away * 32.0, data.move_speed * _md.retreat_speed_factor)
		return
	super._process_chase(delta)


func _start_attack_from_chase() -> void:
	_begin_throw(false)


func _begin_throw(follow_up: bool) -> void:
	_aim_direction = (global_position + HAND_OFFSET).direction_to(target.global_position + EYE_OFFSET)
	if _aim_direction == Vector2.ZERO:
		_aim_direction = Vector2.RIGHT
	_feint = not follow_up and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if follow_up else data.windup_time
	_show_aim_line()
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


## Laying barrels is not a hit: no glint before it.
func _current_windup() -> float:
	return INF if _setting else _windup_now


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	if _setting:
		if state == State.WINDUP and _state_time >= _md.special_windup:
			_setting = false
			_lay_fuse()
			_change_state(State.RECOVER)
		return
	if _kicking:
		if state == State.WINDUP and _state_time >= _windup_now:
			_kick()
			_change_state(State.RECOVER)
		elif state != State.WINDUP and _state_time >= data.attack_recover_time * 0.6:
			_kicking = false
			_change_state(State.CHASE)
		return
	match state:
		State.WINDUP:
			_aim_line.modulate.a = 1.0 if int(_state_time / AIM_BLINK_INTERVAL) % 2 == 0 else 0.45
			if _state_time >= _windup_now:
				_aim_line.visible = false
				if _feint:
					_feint = false
					_throw_follow = true
				else:
					_throw()
				_change_state(State.RECOVER)
		_:
			if _throw_follow:
				if _state_time >= _md.feint_pause:
					_throw_follow = false
					_begin_throw(true)
			elif _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


func _kick() -> void:
	_kick_cooldown = _md.kick_cooldown
	EventBus.sfx_requested.emit(&"hit")
	if target == null or not is_instance_valid(target) or global_position.distance_to(target.global_position) > _md.kick_range + 8.0:
		return
	var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
	if hurtbox != null:
		hurtbox.receive_hit(_md.kick_damage, global_position.direction_to(target.global_position) * _md.kick_push, self)


## Phase 2: a fan of rocks around the aim.
func _throw() -> void:
	var count: int = _md.fan_count if rage.is_raging() else 1
	for i: int in count:
		var offset: float = 0.0 if count <= 1 else deg_to_rad(_md.fan_degrees) * (float(i) - float(count - 1) * 0.5)
		var rock: ThrownRock = ROCK_SCENE.instantiate() as ThrownRock
		get_parent().add_child(rock)
		rock.launch(global_position + HAND_OFFSET, _aim_direction.rotated(offset), data, self)
	EventBus.sfx_requested.emit(&"rock_throw")


func _lay_fuse() -> void:
	if rage.is_raging():
		_lay_chain()
		return
	_fuse_left_to_set = _md.special_interval
	var toward: Vector2 = global_position.direction_to(target.global_position)
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	fuse = FuseLine.new()
	fuse.length = _md.special_range
	fuse.direction = toward
	fuse.barrels = _md.child_count
	fuse.burn_time = _md.window_time
	fuse.stamp_time = _md.stamp_time
	fuse.player = target
	get_parent().add_child(fuse)
	fuse.global_position = global_position + toward * 16.0
	fuse.cut.connect(_on_fuse_cut)
	fuse.burnt.connect(_on_fuse_burnt)
	fuse_set.emit()


func _lay_chain() -> void:
	_fuse_left_to_set = _md.special_interval
	var toward: Vector2 = global_position.direction_to(target.global_position)
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	chain = FuseChain.new()
	chain.barrels = _md.chain_barrels
	chain.burn_time = _md.window_time
	chain.spread = _md.chain_spread
	chain.stamp_time = _md.stamp_time
	chain.player = target
	chain.lay(get_parent(), global_position + toward * 12.0, global_position + toward * _md.chain_reach, toward)
	chain.cut.connect(_on_chain_cut)
	chain.finished.connect(_on_chain_finished)
	fuse_set.emit()


func _on_chain_cut() -> void:
	chain = null
	_on_cut_success()


func _on_chain_finished(spots: Array[Vector2]) -> void:
	chain = null
	fuse_ended.emit(false)
	if not spots.is_empty():
		EventBus.sfx_requested.emit(&"barrel_blast")
		EventBus.screen_shake_requested.emit(SHAKE_BLAST)
		Vfx.heavy_hit_sound()
	for spot: Vector2 in spots:
		_blast(spot)


func _on_fuse_cut() -> void:
	if fuse == null or not is_instance_valid(fuse):
		return
	fuse.queue_free()
	fuse = null
	_on_cut_success()


func _on_cut_success() -> void:
	fuse_ended.emit(true)
	EventBus.sfx_requested.emit(&"rope_snap")
	stun(_md.success_stun, true)
	_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)


func _on_fuse_burnt() -> void:
	if fuse == null or not is_instance_valid(fuse):
		return
	var spots: Array[Vector2] = fuse.barrel_positions()
	fuse.queue_free()
	fuse = null
	fuse_ended.emit(false)
	EventBus.sfx_requested.emit(&"barrel_blast")
	EventBus.screen_shake_requested.emit(SHAKE_BLAST)
	Vfx.heavy_hit_sound()
	for spot: Vector2 in spots:
		_blast(spot)


func _blast(at: Vector2) -> void:
	if target != null and is_instance_valid(target) and target.global_position.distance_to(at) <= _md.blast_radius:
		var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(_md.blast_damage, at.direction_to(target.global_position) * 180.0, self)
	GroundMark.spawn(get_parent(), at, GroundMark.Kind.SCORCH, _md.blast_radius * 0.8, _md.burn_time + 3.0)
	CombatFx.ash_burst(get_parent(), at, _md.blast_radius * 0.5)
	Vfx.flash_light(get_parent(), at, Vfx.FIRE_ORANGE, _md.blast_radius * 2.0, 1.4, 0.4)
	var hole: BurnZone = BurnZone.new()
	hole.radius = _md.blast_radius * 0.6
	hole.life = _md.burn_time
	hole.player = target
	get_parent().add_child(hole)
	hole.global_position = at


func _cancel_attack() -> void:
	super._cancel_attack()
	_setting = false
	_throw_follow = false
	_kicking = false


func _on_died() -> void:
	if fuse != null and is_instance_valid(fuse):
		fuse.queue_free()
		fuse = null
	if chain != null and is_instance_valid(chain):
		chain.queue_free()
		chain = null
	super._on_died()
