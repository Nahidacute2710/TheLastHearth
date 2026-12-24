class_name HollowForeman
extends BossEnemy
## Boss of the Abandoned Mine, room 3-12 (C3.2, redesign/BOSSES.md §2). Three phases, each with its
## own loop; a loop result only lasts until the next cycle:
## 1. Furnace (100–70 %): Coal Carriers walk to the furnace; the boss walks back and loads it (the
##    window). Put it out (3 hits, an armor-breaking hit, or a parry on the boss) → stunned, no
##    armor, +50 % damage taken. Loaded → Red-Hot: faster, slams leave burning floor.
## 2. Night Shift (70–35 %): three anvil taps call miners from the side hatches, then the boss
##    stands on its podium facing the room. Kill them all or hit its back 3 times in the window →
##    dazed, next call brings 2. Miners left → they join it: more combos, double charges.
## 3. Cave-in (35–0 %): a wall bash shows 3 rock shadows; the boss then charges at Maren. A rock on
##    the boss → long stun, no armor, a coal lump (+Warmth). A miss → rubble and thrown rocks.
## Moveset: shovel slam, charge, chain sweep (all phases); phase 2 adds the "Night Shift" combo and
## the "Call" feint (slam pose, no glint, no scrape, then a charge); phase 3 adds the 5-hit "Dig
## Deeper" combo and a charge feint. Real attacks glint (BossEnemy/AttackGlint), feints never do.
## The furnace, hatches, podium and beams are placed from `arena` the first time it is known.

const CARRIER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const ROCK_DATA: EnemyData = preload("res://data/enemies/hollow_thrower.tres")
const SWEEP_POINTS: int = 12
const RED_HOT_TINT: Color = Color(1.5, 0.7, 0.45)
## Over the v2 art: hot, but the coat and the moustache keep their colours.
const RED_HOT_TINT_ART: Color = Color(1.35, 0.95, 0.78)
const SMASH_PROMPT_COLOR: Color = Color(1.0, 0.6, 0.15)
## Story flag: Maren already thought aloud about the furnace (once per save).
const HINT_FLAG: StringName = &"hint_foreman_furnace"
const ARRIVE: float = 8.0
## Facing on the podium: toward the room (its back is to the furnace wall).
const PODIUM_FACING: Vector2 = Vector2.UP
const BACK_DOT: float = -0.3
const TAP_TIMES: Array[float] = [0.0, 0.4, 0.8]

var furnace: ForemanFurnace = null
var hatches: Array[Vector2] = []
var beams: Array[Vector2] = []
var podium: Vector2 = Vector2.ZERO
## Phase 2: miners called by the anvil this cycle, and the next call's size.
var shift_count: int = 4
var back_hits: int = 0

var _fd: ForemanData = null
var _room_ready: bool = false
## Moves still to come (combo hits, a feint's real follow-up): {"attack", "windup", "feint"}.
var _queue: Array[Dictionary] = []
var _windup_override: float = -1.0
var _recover_override: float = -1.0
var _carriers: Array = []
var _shift: Array = []
var _hazards: Array = []
var _carrier_timer: float = 0.0
var _carriers_sent: int = 0
var _smash_prompt: WorldText = null
var _hint_checked: bool = false
var _returning: bool = false
var _pending_call: bool = false
var _on_podium: bool = false
var _taps: int = 0
var _pending_bash: bool = false
var _rocks_left: int = 0
var _rock_hit: bool = false
var _bash_charge_in: float = -1.0
var _throw_cooldown: float = 0.0
var _sweep_angle: float = 0.0
var _sweep_hitbox: HitboxComponent = null
var _bash_hitbox: HitboxComponent = null


func _ready() -> void:
	super._ready()
	_fd = data as ForemanData
	if _fd == null:
		push_error("HollowForeman needs ForemanData.")
		return
	_sweep_hitbox = _make_hitbox("SweepHitbox", _sector_shape(_fd.sweep_range, _fd.sweep_arc_degrees), _fd.sweep_damage)
	var ring: CircleShape2D = CircleShape2D.new()
	ring.radius = _fd.bash_radius
	_bash_hitbox = _make_hitbox("BashHitbox", ring, _fd.bash_damage)
	shift_count = _fd.shift_miners


## Live Coal Carriers, shift miners and floor hazards (freed ones dropped first, BUG-002).
func get_carriers() -> Array[Node2D]:
	_carriers = _alive(_carriers)
	return _typed(_carriers)


func get_shift_miners() -> Array[Node2D]:
	_shift = _alive(_shift)
	return _typed(_shift)


func get_hazards() -> Array[Node2D]:
	_hazards = _alive(_hazards)
	return _typed(_hazards)


func is_on_podium() -> bool:
	return _on_podium


func is_returning_to_furnace() -> bool:
	return _returning


func queued_moves() -> int:
	return _queue.size()


func is_feinting() -> bool:
	return _feint


func art_phase() -> int:
	return phase


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if state != State.ATTACK:
		return &""
	match current_attack:
		Attack.CHARGE:
			return &"charge"
		Attack.SWEEP:
			return &"sweep"
	return &""


func _physics_process(delta: float) -> void:
	if _fd == null:
		return
	if not _room_ready and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	super._physics_process(delta)
	if is_engaged() and not is_transitioning() and not is_dead():
		_tick_phase(delta)


func _tick_phase(delta: float) -> void:
	_throw_cooldown = maxf(_throw_cooldown - delta, 0.0)
	match phase:
		1:
			if loop == null:
				return
			_hint_furnace_once()
			# Coal comes until the fuel bar is full; full = the boss goes to load it.
			if furnace != null and not loop.is_window_open() and furnace.fuel + get_carriers().size() < furnace.fuel_max:
				_carrier_timer += delta
				if _carrier_timer >= _fd.carrier_interval:
					_carrier_timer = 0.0
					_send_carrier()
			if furnace != null and furnace.is_full() and not loop.is_window_open():
				_returning = true
		2:
			# Every miner of the call down inside the window also counts.
			if loop != null and loop.is_window_open() and get_shift_miners().is_empty():
				loop.succeed()
		3:
			if _bash_charge_in > 0.0:
				_bash_charge_in -= delta
				if _bash_charge_in <= 0.0:
					_bash_charge_in = -1.0
					_queue.push_front({"attack": Attack.CHARGE, "windup": -1.0, "feint": false})


# --- choosing moves -------------------------------------------------------------------------

func _process_chase(_delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	if not _queue.is_empty():
		_start_next_queued()
		return
	match phase:
		1:
			if _returning and furnace != null:
				if _walk_to(furnace.front(), _speed() * _fd.return_speed_factor) or global_position.distance_to(furnace.front()) <= ARRIVE:
					velocity = Vector2.ZERO
					if loop != null and furnace.is_full():
						if loop.is_resolved():
							loop.restart()
						loop.open_window()
				return
		2:
			if _pending_call:
				_start_call()
				return
			if _on_podium:
				if global_position.distance_to(podium) > ARRIVE:
					_walk_to(podium, _speed() * _fd.return_speed_factor)
				else:
					velocity = Vector2.ZERO
				return
		3:
			if _pending_bash:
				_start_bash()
				return
	var distance: float = global_position.distance_to(target.global_position)
	if distance <= _boss.slam_trigger_range and _slam_cooldown_left <= 0.0:
		_pick_close_move()
	elif distance >= _boss.charge_min_distance and _clear_line_to(target.global_position):
		_pick_far_move()
	else:
		_walk_to(last_seen_position, _speed())


func _pick_close_move() -> void:
	var roll: float = _rng.randf()
	var combo: float = _fd.night_shift_combo_chance if effects.has(&"night_shift") else _fd.combo_chance
	if phase >= 3 and roll < _fd.deep_combo_chance:
		_queue_combo([Attack.SWEEP, Attack.SWEEP, Attack.SLAM, Attack.CHARGE, Attack.SLAM], _fd.dig_deeper_windups)
	elif phase >= 2 and roll < combo:
		_queue_combo([Attack.SWEEP, Attack.SWEEP, Attack.SLAM], _fd.night_shift_windups)
	elif phase >= 2 and roll < combo + _fd.feint_chance:
		# "Call" feint: the slam pose without the scrape and glint, a freeze, then a real charge.
		_queue.append({"attack": Attack.SLAM, "windup": -1.0, "feint": true})
		_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": false})
	else:
		_queue.append({"attack": Attack.SLAM if _rng.randf() < 0.5 else Attack.SWEEP, "windup": -1.0, "feint": false})
	_slam_cooldown_left = _boss.slam_cooldown * _time_factor()
	_start_next_queued()


func _pick_far_move() -> void:
	if effects.has(&"rock_throw") and _throw_cooldown <= 0.0:
		_queue.append({"attack": Attack.THROW, "windup": -1.0, "feint": false})
	elif phase >= 3 and _rng.randf() < _fd.feint_charge_chance:
		# Charge feint: the charge line and pose, a freeze, then a slam where it stands.
		_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": true})
		_queue.append({"attack": Attack.SLAM, "windup": _fd.combo_gap + 0.3, "feint": false})
	else:
		_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": false})
		if effects.has(&"night_shift"):
			_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": false})
	_start_next_queued()


func _queue_combo(moves: Array[Attack], windups: PackedFloat32Array) -> void:
	for i: int in moves.size():
		_queue.append({"attack": moves[i], "windup": windups[i] if i < windups.size() else -1.0, "feint": false})


func _start_next_queued() -> void:
	var move: Dictionary = _queue.pop_front()
	_feint = bool(move["feint"])
	_windup_override = float(move["windup"])
	match int(move["attack"]):
		Attack.SLAM:
			_start_slam(false)
		Attack.CHARGE:
			_start_charge()
		Attack.SWEEP:
			_start_sweep()
		Attack.THROW:
			_start_throw()


# --- moves ---------------------------------------------------------------------------------------

func _start_slam(_combo: bool) -> void:
	current_attack = Attack.SLAM
	_show_slam_telegraph()
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(_boss.slam_windup_sfx)


func _start_charge() -> void:
	if target == null or not is_instance_valid(target):
		return
	super._start_charge()


func _start_sweep() -> void:
	current_attack = Attack.SWEEP
	var toward: Vector2 = global_position.direction_to(target.global_position)
	# The second hit of a combo sweeps back: aim a little to the other side.
	_sweep_angle = (toward if toward != Vector2.ZERO else Vector2.DOWN).angle()
	_sweep_hitbox.rotation = _sweep_angle
	var half: float = deg_to_rad(_fd.sweep_arc_degrees) * 0.5
	_marker.show_sector(_sweep_hitbox.position, _fd.sweep_range, _sweep_angle - half, _sweep_angle + half)
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"boss_sweep_windup")


func _start_throw() -> void:
	current_attack = Attack.THROW
	_throw_cooldown = _fd.throw_cooldown
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"thrower_aim")


func _start_call() -> void:
	_pending_call = false
	current_attack = Attack.CALL
	_taps = 0
	_feint = false
	_windup_override = -1.0
	_change_state(State.WINDUP)


func _start_bash() -> void:
	_pending_bash = false
	current_attack = Attack.BASH
	_feint = false
	_windup_override = -1.0
	var ring: Array[Vector3] = [Vector3(0.0, -4.0, _fd.bash_radius)]
	_marker.show_circles(ring)
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"boss_bash_windup")


func _windup_time() -> float:
	if _windup_override >= 0.0:
		return _windup_override * _time_factor()
	match current_attack:
		Attack.SWEEP:
			return _fd.sweep_windup * _time_factor()
		Attack.BASH:
			return _fd.bash_windup
		Attack.CALL:
			return _fd.call_time
		Attack.THROW:
			return ROCK_DATA.windup_time
	return super._windup_time()


## The call and the wall bash are not hits: no glint before them.
func _current_windup() -> float:
	if current_attack == Attack.CALL:
		return INF
	return _windup_time()


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if current_attack == Attack.CALL:
				while _taps < TAP_TIMES.size() and _state_time >= TAP_TIMES[_taps]:
					_taps += 1
					EventBus.sfx_requested.emit(&"boss_anvil")
			if _state_time >= _windup_time():
				if _feint:
					_end_feint()
				else:
					_release_attack()
			return
		State.ATTACK:
			if current_attack == Attack.LOAD:
				velocity = Vector2.ZERO
				return
		State.RECOVER:
			velocity = Vector2.ZERO
			var wait: float = _recover_override if _recover_override >= 0.0 else _boss.attack_recover_time * _time_factor()
			if not _queue.is_empty():
				wait = minf(wait, _fd.combo_gap) if _recover_override < 0.0 else _recover_override
			if _state_time >= wait:
				_recover_override = -1.0
				current_attack = Attack.NONE
				_change_state(State.CHASE)
			return
	super._process_attack(delta)


func _end_feint() -> void:
	_cancel_attack()
	current_attack = Attack.NONE
	_feint = false
	_recover_override = _fd.feint_hold
	_change_state(State.RECOVER)


func _release_attack() -> void:
	_windup_override = -1.0
	match current_attack:
		Attack.SWEEP:
			_marker.clear()
			_sweep_hitbox.activate(SLAM_ACTIVE_TIME)
			EventBus.sfx_requested.emit(&"boss_sweep")
			_change_state(State.ATTACK)
		Attack.THROW:
			_throw_rock()
			_change_state(State.RECOVER)
		Attack.CALL:
			_call_shift()
			_change_state(State.RECOVER)
			_recover_override = 0.2
		Attack.BASH:
			_marker.clear()
			_bash_hitbox.activate(SLAM_ACTIVE_TIME)
			EventBus.sfx_requested.emit(&"boss_bash")
			_drop_rocks()
			_change_state(State.ATTACK)
		Attack.SLAM:
			super._release_attack()
			if effects.has(&"red_hot"):
				_add_burn_zone(global_position)
		_:
			super._release_attack()


## No automatic slam after a charge any more: combos are explicit (the queue).
func _end_charge(hit_wall: bool) -> void:
	if hit_wall:
		super._end_charge(true)
		return
	_body_hitbox.deactivate()
	velocity = Vector2.ZERO
	_change_state(State.RECOVER)


func _cancel_attack() -> void:
	super._cancel_attack()
	if _sweep_hitbox != null:
		_sweep_hitbox.deactivate()
	if _bash_hitbox != null:
		_bash_hitbox.deactivate()


func _speed_factor() -> float:
	return super._speed_factor() * (_fd.red_hot_speed_factor if effects.has(&"red_hot") else 1.0)


func _damage_factor() -> float:
	return _fd.vulnerable_factor if effects.has(&"vulnerable") else 1.0


func _update_facing() -> void:
	if _on_podium and state != State.STUNNED:
		_facing = PODIUM_FACING
		return
	super._update_facing()


func _update_tint() -> void:
	super._update_tint()
	if effects.has(&"red_hot") and (_sprite.modulate == PHASE2_COLOR or _sprite.modulate == Color.WHITE):
		_sprite.modulate = RED_HOT_TINT_ART if ArtStyle.use_new and ArtStyle.version >= 2 else RED_HOT_TINT


# --- loops ---------------------------------------------------------------------------------------

func _on_loop_cycle_started() -> void:
	match phase:
		1:
			_returning = furnace != null and furnace.is_full()
		2:
			_pending_call = true
			back_hits = 0


func _on_loop_window_due() -> void:
	match phase:
		1:
			_returning = furnace != null and furnace.is_full()
		3:
			_pending_bash = true


func _on_loop_window_opened() -> void:
	match phase:
		1:
			_returning = false
			loop.window_length = _boss.phases[0].loop_window
			_cancel_attack()
			_queue.clear()
			_feint = false
			current_attack = Attack.LOAD
			_change_state(State.ATTACK)
			if furnace != null:
				furnace.start_loading(loop.window_length)
				_smash_prompt = WorldText.over(furnace,
						tr(&"FOREMAN_SMASH_PROMPT"), SMASH_PROMPT_COLOR, loop.window_length, true)
			EventBus.sfx_requested.emit(&"furnace_load")
			EventBus.sfx_requested.emit(&"furnace_alarm")
		2:
			back_hits = 0


func _on_loop_window_closed(succeeded: bool) -> void:
	match phase:
		1:
			if furnace != null:
				furnace.stop_loading(succeeded)
				furnace.clear_fuel()
			if _smash_prompt != null and is_instance_valid(_smash_prompt):
				_smash_prompt.queue_free()
			_smash_prompt = null
			if current_attack == Attack.LOAD:
				current_attack = Attack.NONE
				_change_state(State.CHASE)
			if succeeded:
				EventBus.sfx_requested.emit(&"furnace_smash")
				boss_stun(_fd.smash_stun)
				drop_armor(_fd.smash_stun)
				effects.add(&"vulnerable", _fd.vulnerable_time)
			else:
				EventBus.sfx_requested.emit(&"boss_red_hot")
				effects.add(&"red_hot", _fd.red_hot_time)
		2:
			_on_podium = false
			if succeeded:
				boss_stun(_fd.dazed_time)
				drop_armor(_fd.dazed_time)
				shift_count = _fd.shift_miners_after_win
			else:
				# The miners left over fall in line behind it.
				for miner: Node2D in get_shift_miners():
					miner.queue_free()
				_shift.clear()
				effects.add(&"night_shift", maxf(loop.cycle - loop.time, 0.1))
				shift_count = _fd.shift_miners
		3:
			if succeeded:
				boss_stun(_fd.cave_stun)
				drop_armor(_fd.cave_stun)
				_drop_chunk()
			else:
				for spot: Vector2 in beams:
					_add_rubble(spot)
				effects.add(&"rock_throw", maxf(loop.cycle - loop.time, 0.1))


func _enter_phase(number: int) -> void:
	_queue.clear()
	_returning = false
	_pending_call = false
	_pending_bash = false
	_on_podium = false
	_bash_charge_in = -1.0
	for carrier: Node2D in get_carriers():
		carrier.queue_free()
	_carriers.clear()
	_pending_call = number == 2
	if furnace == null:
		return
	if number == 2:
		furnace.push_to_wall(Vector2(furnace.global_position.x, arena.end.y + 4.0))
	elif number >= 3:
		furnace.break_apart()
		EventBus.sfx_requested.emit(&"rock_fall")


## Phase 1: a Parry on the boss while it loads also puts the furnace out.
func _on_effects_received(hit_effects: HitEffects, source: Node2D) -> void:
	super._on_effects_received(hit_effects, source)
	if phase == 1 and current_attack == Attack.LOAD and hit_effects != null and hit_effects.stun > 0.0 and loop != null:
		loop.succeed()


## Phase 2: hits on its back while it stands on the podium.
func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	super._on_hurt(damage, knockback, source)
	if phase != 2 or loop == null or not loop.is_window_open() or source == null or not is_instance_valid(source):
		return
	var to_source: Vector2 = global_position.direction_to(source.global_position)
	if to_source.dot(get_facing()) < BACK_DOT:
		back_hits += 1
		if back_hits >= _fd.back_hits_needed:
			loop.succeed()


# --- room and spawned things ---------------------------------------------------------------------

func _setup_room() -> void:
	_room_ready = true
	var center: Vector2 = arena.get_center()
	furnace = ForemanFurnace.new()
	furnace.name = "Furnace"
	furnace.hits_needed = _fd.furnace_hits_needed
	furnace.fuel_max = _fd.fuel_needed
	get_parent().add_child(furnace)
	furnace.global_position = Vector2(center.x, arena.end.y - 8.0)
	furnace.smashed.connect(_on_furnace_smashed)
	podium = furnace.front() + Vector2(0.0, -10.0)
	hatches = [Vector2(arena.position.x + 10.0, center.y), Vector2(arena.end.x - 10.0, center.y)]
	beams = [Vector2(arena.position.x + arena.size.x * 0.28, center.y), center, Vector2(arena.position.x + arena.size.x * 0.72, center.y)]


func _on_furnace_smashed() -> void:
	if phase == 1 and loop != null:
		loop.succeed()


func _send_carrier() -> void:
	if furnace == null or hatches.is_empty():
		return
	var carrier: Enemy = CARRIER_SCENE.instantiate() as Enemy
	var carrier_data: EnemyData = carrier.data.duplicate()
	carrier_data.loot = []
	carrier_data.max_health = _fd.carrier_health
	carrier_data.move_speed = _fd.carrier_speed
	carrier_data.warmth_on_kill = 4
	carrier.set_script(CoalCarrier)
	carrier.data = carrier_data
	(carrier as CoalCarrier).furnace = furnace
	var at: Vector2 = hatches[_carriers_sent % hatches.size()]
	_carriers_sent += 1
	_add_to_level(carrier, at)
	carrier.set_target(furnace)
	carrier.rise(SummonSpot.RISE_TIME)
	(carrier as CoalCarrier).delivered.connect(_on_carrier_delivered)
	_carriers.append(carrier)
	EventBus.sfx_requested.emit(&"boss_summon")


## The first phase 1 of a save: Maren notices where the boss draws its strength.
func _hint_furnace_once() -> void:
	if _hint_checked:
		return
	_hint_checked = true
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_FURNACE")


func _on_carrier_delivered() -> void:
	if furnace != null and phase == 1 and (loop == null or not loop.is_window_open()):
		_returning = furnace.add_fuel() or _returning


func _call_shift() -> void:
	EventBus.sfx_requested.emit(_boss.summon_sfx)
	for i: int in shift_count:
		var hatch: Vector2 = hatches[i % hatches.size()] if not hatches.is_empty() else global_position
		var spot: Vector2 = hatch + Vector2(0.0, (float(i / 2) - 0.5) * 18.0)
		var before: int = _minions.size()
		_summon_minion(spot)
		if _minions.size() > before:
			_shift.append(_minions[_minions.size() - 1])
	_on_podium = true
	if loop != null:
		loop.open_window()


func _drop_rocks() -> void:
	_rocks_left = 0
	_rock_hit = false
	for spot: Vector2 in beams:
		var rock: FallingRock = FallingRock.new()
		rock.radius = _fd.rock_radius
		rock.fuse = _fd.rock_fuse
		rock.damage = _fd.rock_damage
		rock.boss = self
		rock.player = target
		rock.landed.connect(_on_rock_landed)
		get_parent().add_child(rock)
		rock.global_position = spot
		_hazards.append(rock)
		_rocks_left += 1
	if loop != null and loop.is_waiting():
		loop.open_window()
	_bash_charge_in = _fd.bash_charge_delay


func _on_rock_landed(hit_boss: bool) -> void:
	_rocks_left -= 1
	_rock_hit = _rock_hit or hit_boss
	if loop == null or not loop.is_window_open():
		return
	if _rock_hit:
		loop.succeed()
	elif _rocks_left <= 0:
		loop.fail_now()


func _drop_chunk() -> void:
	var chunk: WarmthChunk = WarmthChunk.new()
	chunk.warmth = _fd.chunk_warmth
	chunk.player = target
	get_parent().add_child(chunk)
	chunk.global_position = global_position + Vector2(0.0, 10.0)
	_hazards.append(chunk)


func _add_rubble(at: Vector2) -> void:
	var rubble: Rubble = Rubble.new()
	rubble.life = _fd.rubble_time
	get_parent().add_child(rubble)
	rubble.global_position = at
	_hazards.append(rubble)


func _add_burn_zone(at: Vector2) -> void:
	var zone: BurnZone = BurnZone.new()
	zone.radius = _fd.burn_radius
	zone.life = _fd.burn_time
	zone.damage = _fd.burn_damage
	zone.player = target
	get_parent().add_child(zone)
	zone.global_position = at
	_hazards.append(zone)


func _throw_rock() -> void:
	if target == null or not is_instance_valid(target):
		return
	# C3 playtest bug: the target's position was passed as the direction (always the same way).
	var from: Vector2 = global_position + Vector2(0.0, -16.0)
	var aim: Vector2 = ThrownRock.aim_at(from, target, ROCK_DATA.projectile_speed, _fd.throw_lead)
	var count: int = maxi(_fd.throw_fan_count, 1)
	for i: int in count:
		var offset: float = (float(i) - float(count - 1) * 0.5) * deg_to_rad(_fd.throw_fan_degrees)
		var rock: ThrownRock = ROCK_SCENE.instantiate() as ThrownRock
		get_parent().add_child(rock)
		rock.launch(from, aim.rotated(offset), ROCK_DATA, self)
		_hazards.append(rock)


func _add_to_level(enemy: Enemy, at: Vector2) -> void:
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy(enemy, at)
	else:
		get_parent().add_child(enemy)
		enemy.global_position = at


func _make_hitbox(hitbox_name: String, shape: Shape2D, damage: int) -> HitboxComponent:
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.name = hitbox_name
	hitbox.position = Vector2(0.0, -4.0)
	hitbox.collision_layer = 0
	hitbox.collision_mask = 8
	hitbox.monitoring = false
	hitbox.monitorable = false
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	hitbox.add_child(collision)
	add_child(hitbox)
	hitbox.attacker = self
	hitbox.damage = damage
	hitbox.knockback_force = _boss.attack_knockback
	return hitbox


func _sector_shape(radius: float, arc_degrees: float) -> ConvexPolygonShape2D:
	var half: float = deg_to_rad(arc_degrees) * 0.5
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in SWEEP_POINTS + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / SWEEP_POINTS)) * radius)
	var sector: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	sector.points = points
	return sector


static func _alive(list: Array) -> Array:
	var alive: Array = []
	for node: Variant in list:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion() \
				and not (node is Enemy and (node as Enemy).is_dead()):
			alive.append(node)
	return alive


static func _typed(list: Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node: Variant in list:
		out.append(node as Node2D)
	return out


func _on_died() -> void:
	_queue.clear()
	_on_podium = false
	for carrier: Node2D in get_carriers():
		carrier.queue_free()
	for hazard: Node2D in get_hazards():
		hazard.queue_free()
	super._on_died()
	if _fd != null and _fd.death_line_key != &"":
		EventBus.toast_requested.emit(tr(_fd.death_line_key))


func _record_kill() -> bool:
	var first: bool = super._record_kill()
	if first and _fd != null:
		WorldProp.give_grants(_fd.first_kill_grants)
	return first
