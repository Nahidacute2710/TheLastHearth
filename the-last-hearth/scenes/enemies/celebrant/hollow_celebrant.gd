class_name HollowCelebrant
extends BossEnemy
## Final boss of the Vael Ruins, room T3-11 (C6.4, redesign/RUINS_DESIGN.md §5): the head of the Order
## on the night of the rite. Three phases, each one loop that teaches itself:
## 1 Four furnaces (100–70 %): he walks to each furnace and reads for `rite_time` to light it; each
##   lit one gives him more (fire trail, speed, a 4th blow, then the Devouring Flame). Hit him while
##   he reads and he loses his place; twice in one round → he kneels. Lit ones can be put out.
## 2 Ash eats names (70–35 %): waves of ash leave Ash Marks (AshMarks: three = one skill forgotten);
##   firelight wipes them. He relights one furnace and warms himself: hit him there → his own fire
##   burns him. Missed: he heals a little (never above the phase mark).
## 3 The unquenched flame (35–0 %): he is the flame, slow, pulling Maren in. He reads the rite on the
##   four name pillars (RiteChant); call it back in the same order → long stun, no armour. Wrong or
##   late → the Wave of Oblivion.
## Moves are queued by name: sweep, smash, whirl, step, ash, blow. Real ones glint, feints do not.

const SWEEP: StringName = &"sweep"
const SMASH: StringName = &"smash"
const WHIRL: StringName = &"whirl"
const STEP: StringName = &"step"
const ASH: StringName = &"ash"
const BLOW: StringName = &"blow"
const RITE: StringName = &"rite"
const WARM: StringName = &"warm"
const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.35)
const HEAD: Vector2 = Vector2(0.0, -86.0)
## Height at the top of the hall that the boss bar covers.
const BAR_CLEARANCE: float = 44.0
const STRIKE_TIME: float = 0.18
const DASH_SPEED: float = 300.0
const HINTS: Array[Array] = [
	[&"hint_celebrant_rite", &"MAREN_HINT_RITE"], [&"hint_celebrant_ash", &"MAREN_HINT_ASH"], [&"hint_celebrant_names", &"MAREN_HINT_NAMES"]]

var move: StringName = &""
var rite: RiteArena = null
var marks: AshMarks = null
var chant: RiteChant = null
var target_furnace: RiteFurnace = null
## Interrupted readings in this round (phase 1).
var interrupts: int = 0

var _cd: CelebrantData = null
var _queue: Array[Dictionary] = []
var _windup_now: float = 0.7
var _recover_now: float = 1.0
var _lane: DangerLane = null
var _over: Node2D = null
var _side: float = 1.0
var _aim_at: Vector2 = Vector2.RIGHT
var _dash_left: float = 0.0
var _dash_hit: bool = false
var _round: Array[RiteFurnace] = []
var _in_round: bool = false
var _hits_now: int = 0
var _wave_left: float = 4.0
var _trail_left: float = 0.0
var _ready_room: bool = false


func _ready() -> void:
	super._ready()
	_cd = data as CelebrantData
	if _cd == null:
		push_error("HollowCelebrant needs CelebrantData.")
		return
	glint.position = Vector2(14.0, -56.0)
	_hurtbox.guard = _count_hit
	_lane = DangerLane.new()
	add_child(_lane)
	_over = Node2D.new()
	_over.z_index = 7  # above his own body and the effects
	Vfx.make_unshaded(_over)
	_over.draw.connect(_draw_over)
	add_child(_over)


func is_feinting() -> bool:
	return _feint


func is_reading() -> bool:
	return state == State.RECOVER and move == RITE


func is_warming() -> bool:
	return state == State.RECOVER and move == WARM


func is_answer_time() -> bool:
	return chant != null and chant.is_answering()


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if state == State.STUNNED or state == State.DEAD:
		return &""
	if is_reading() or is_warming() or (chant != null and chant.is_showing()):
		return &"rite"
	return &"blow" if move == BLOW and state in [State.WINDUP, State.ATTACK] else &""


# --- every frame ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _cd == null:
		return
	if not _ready_room and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	super._physics_process(delta)
	if is_engaged() and not is_transitioning() and not is_dead():
		_tick_phase(delta)
	_over.queue_redraw()


func _tick_phase(delta: float) -> void:
	match phase:
		1:
			# One furnace lit: his steps leave fire.
			_trail_left -= delta
			if rite != null and not rite.lit().is_empty() and velocity.length() > 20.0 and _trail_left <= 0.0:
				_trail_left = 0.4
				RiteFire.light(get_parent(), global_position, 8.0, _cd.trail_time, 1, target)
		2:
			_wave_left -= delta
		3:
			if target != null and is_instance_valid(target) and not is_stunned() and not target.call(&"is_dead"):
				var toward: Vector2 = target.global_position.direction_to(global_position)
				if target.global_position.distance_to(global_position) > 30.0:
					(target as CharacterBody2D).move_and_collide(toward * _cd.pull_speed * delta)


## The furnaces and pillars are not in the walk map: he goes round the one in his way.
func _walk_to(point: Vector2, speed: float) -> bool:
	var arrived: bool = super._walk_to(point, speed)
	if arrived or rite == null or velocity == Vector2.ZERO:
		return arrived
	for block: Node2D in (rite.furnaces as Array) + (rite.pillars as Array):
		var to_block: Vector2 = block.global_position - global_position
		if block == target_furnace or to_block.length() > 30.0 or velocity.normalized().dot(to_block.normalized()) < 0.5:
			continue
		var side: Vector2 = to_block.orthogonal().normalized()
		velocity = (side if side.dot(velocity) >= 0.0 else -side) * speed
		break
	return false


func _speed_factor() -> float:
	var factor: float = _cd.phase3_speed_factor if phase == 3 else 1.0
	if phase == 1 and rite != null and rite.lit().size() >= 2:
		factor *= _cd.lit_speed_factor
	return factor


func _time_factor() -> float:
	return 1.0 if phase == 1 else _cd.phase2_time_factor


func _update_facing() -> void:
	if target_furnace != null and (is_reading() or is_warming()):
		_facing = global_position.direction_to(target_furnace.global_position)
	else:
		super._update_facing()


# --- choosing moves -------------------------------------------------------------------------------

func _process_chase(_delta: float) -> void:
	if target_furnace != null:
		_walk_to_furnace()
		return
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	if not _queue.is_empty():
		_next_move()
		return
	if _in_round:
		_next_furnace()
		return
	var distance: float = global_position.distance_to(target.global_position)
	if phase == 2 and _summon_cooldown_left <= 0.0 and get_alive_minions() < _boss.max_minions:
		_start_summon()
	elif phase == 2 and _wave_left <= 0.0:
		_wave_left = _cd.wave_interval
		if _rng.randf() < _cd.feint_chance:
			_add(BLOW, _cd.wave_windup * 0.8, true)
			_add_combo()
		else:
			_add(BLOW, _cd.wave_windup)
	elif phase == 3 and chant != null and (chant.is_showing() or chant.is_answering()):
		# While the names are read and called back he only throws ash and steps: she has to look and run.
		if _state_time < 0.8:
			_walk_to(last_seen_position, _speed())
		elif _rng.randf() < 0.6:
			_add(ASH, 0.6)
		else:
			_add(STEP, _cd.step_windup)
	elif distance <= _cd.sweep_radius * 0.85:
		if _rng.randf() < _cd.feint_chance:
			_add(SWEEP, _cd.combo_windups[0] * 0.8, true)
			if _rng.randf() < 0.5:
				_add_steps()
			else:
				_add_combo()
		else:
			_add_combo()
	elif distance >= 96.0 and _state_time > 0.5:
		if _rng.randf() < 0.5:
			_add_steps()
		else:
			_add(ASH, 0.5)
	else:
		_walk_to(last_seen_position, _speed())


func _add(what: StringName, windup: float, feint: bool = false) -> void:
	_queue.append({"move": what, "windup": windup, "feint": feint})


## The staff combo: sweep, sweep back, smash; one blow more with three furnaces lit or in phase 2.
func _add_combo() -> void:
	_add(SWEEP, _cd.combo_windups[0] * _time_factor())
	_add(SWEEP, _cd.combo_windups[1])
	_add(SMASH, _cd.combo_windups[2] * _time_factor())
	if phase == 2 or (phase == 1 and rite != null and rite.lit().size() >= 3):
		_add(WHIRL, _cd.combo_windups[3])


func _add_steps() -> void:
	_add(STEP, _cd.step_windup)
	if phase >= 2:
		_add(STEP, _cd.step_windup * 0.8)


func _next_move() -> void:
	var next: Dictionary = _queue.pop_front()
	move = next["move"]
	_windup_now = float(next["windup"])
	_feint = bool(next["feint"])
	velocity = Vector2.ZERO
	_aim_at = global_position.direction_to(target.global_position)
	if _aim_at == Vector2.ZERO:
		_aim_at = Vector2.DOWN
	_facing = _aim_at
	match move:
		SWEEP:
			_side = -_side
			var half: float = deg_to_rad(_cd.sweep_arc_degrees) * 0.5
			var middle: float = _aim_at.angle() + _side * 0.2
			_marker.show_sector(Vector2.ZERO, _cd.sweep_radius, middle - half, middle + half)
		SMASH:
			_lane.show_lane(_aim_at, _cd.smash_length, _cd.smash_width)
		WHIRL:
			_marker.show_circles([Vector3(0, 0, _cd.whirl_radius)] as Array[Vector3])
		STEP:
			_lane.show_lane(_aim_at, _cd.step_length, 20.0)
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(_boss.roar_sfx if move == BLOW else data.windup_sfx)


# --- moves ----------------------------------------------------------------------------------------

func _windup_time() -> float:
	return _windup_now if current_attack == Attack.NONE else super._windup_time()


## Glints only before real blows (the call and the scattered ash show on the floor instead).
func _current_windup() -> float:
	return INF if current_attack == Attack.SUMMON or move == ASH else _windup_time()


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			if current_attack == Attack.SUMMON:
				super._process_attack(delta)
				return
			# Rite Step: a small step back first.
			velocity = -_aim_at * 30.0 if move == STEP and _state_time < 0.25 else Vector2.ZERO
			_lane.progress = _state_time / _windup_now
			if _state_time >= _windup_now:
				if _feint:
					_stop_move(_cd.feint_hold)
				else:
					_strike()
		State.ATTACK:
			if move == STEP and _dash_left > 0.0:
				velocity = _aim_at * DASH_SPEED
				_dash_left -= DASH_SPEED * delta
				if not _dash_hit:
					_dash_hit = _hurt_if(global_position.distance_to(target.global_position) <= 18.0, _cd.step_damage)
				return
			velocity = Vector2.ZERO
			if _state_time >= STRIKE_TIME:
				_marker.clear()
				_stop_move(0.12 if not _queue.is_empty() else _boss.attack_recover_time * _time_factor())
		State.RECOVER:
			velocity = Vector2.ZERO
			if move == RITE:
				_tick_reading(delta)
			elif move == WARM:
				_tick_warming()
			elif _state_time >= _recover_now:
				current_attack = Attack.NONE
				_change_state(State.CHASE)
		_:
			super._process_attack(delta)


func _stop_move(recover: float) -> void:
	_marker.clear()
	_lane.clear()
	_feint = false
	move = &""
	_recover_now = recover
	_change_state(State.RECOVER)


func _strike() -> void:
	var at: Vector2 = target.global_position if target != null and is_instance_valid(target) else global_position
	var distance: float = global_position.distance_to(at)
	match move:
		SWEEP:
			var middle: float = _aim_at.angle() + _side * 0.2
			var off: float = absf(angle_difference(middle, global_position.angle_to_point(at)))
			_hurt_if(distance <= _cd.sweep_radius + 3.0 and off <= deg_to_rad(_cd.sweep_arc_degrees) * 0.5, _cd.sweep_damage)
			EventBus.sfx_requested.emit(&"boss_sweep")
		SMASH:
			_hurt_if(_lane.covers(at, 3.0), _cd.smash_damage)
			EventBus.sfx_requested.emit(_boss.slam_sfx)
			EventBus.screen_shake_requested.emit(SHAKE_SLAM * 0.7)
			Vfx.heavy_hit_sound()
			GroundMark.spawn(get_parent(), global_position + _aim_at * _cd.smash_length * 0.75, GroundMark.Kind.CRACK, 16.0, MARK_TIME)
		WHIRL:
			_hurt_if(distance <= _cd.whirl_radius + 3.0, _cd.whirl_damage)
			EventBus.sfx_requested.emit(&"boss_sweep")
			if phase == 1:
				for i: int in 7:
					RiteFire.light(get_parent(), global_position + Vector2.from_angle(TAU * i / 7.0) * _cd.whirl_radius * 0.85, 9.0, _cd.trail_time, 1, target)
		STEP:
			_dash_left = _cd.step_length
			_dash_hit = false
			EventBus.sfx_requested.emit(&"boss_sweep")
		ASH:
			for i: int in 3:
				var letter: AshGlyph = AshGlyph.new()
				letter.radius = _cd.ash_radius
				letter.delay = _cd.ash_delay
				letter.player = target
				get_parent().add_child(letter)
				letter.global_position = at + _aim_at.orthogonal() * float(i - 1) * _cd.ash_radius * 2.1
		BLOW:
			_send_wave(0, _cd.wave_speed)
	_lane.clear()
	_change_state(State.ATTACK)


func _hurt_if(inside: bool, damage: int) -> bool:
	if not inside or target == null or not is_instance_valid(target):
		return false
	var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
	return hurtbox != null and hurtbox.receive_hit(damage, global_position.direction_to(target.global_position) * data.attack_knockback, self)


func _send_wave(damage: int, speed: float) -> AshWave:
	var wave: AshWave = AshWave.new()
	wave.player = target
	wave.attacker = self
	wave.damage = damage
	wave.speed = speed
	if damage == 0:
		wave.is_safe = rite.in_firelight if rite != null else Callable()
		wave.touched.connect(func() -> void:
			if marks != null and is_instance_valid(marks):
				marks.add_mark())
	get_parent().add_child(wave)
	wave.global_position = global_position
	return wave


func _cancel_attack() -> void:
	super._cancel_attack()
	if _lane != null:
		_lane.clear()
	_queue.clear()
	move = &""
	current_attack = Attack.NONE
	_feint = false
	_leave_furnace()


# --- furnaces (phases 1 and 2) ----------------------------------------------------------------------

func _on_loop_window_due() -> void:
	match phase:
		1:
			_round = rite.furnaces.duplicate() if rite != null else ([] as Array[RiteFurnace])
			_in_round = true
			interrupts = 0
			loop.window_length = 60.0  # the round ends itself
			loop.open_window()
		2:
			var dark: Array[RiteFurnace] = rite.furnaces.filter(func(f: RiteFurnace) -> bool: return not f.is_lit)
			_set_furnace(dark[_rng.randi_range(0, dark.size() - 1)] if not dark.is_empty() else rite.furnaces[0])
		3:
			if _rng.randf() < _cd.feint_chance:
				chant.feint(_rng)
				_queue.clear()
				_add_steps()
			chant.start(_rng)
			_hint(2)


func _next_furnace() -> void:
	if not _round.is_empty():
		_set_furnace(_round.pop_front())
		return
	_in_round = false
	var all_lit: bool = rite.lit().size() == rite.furnaces.size()
	if all_lit:
		_say(&"CELEBRANT_DEVOUR_PROMPT", 1.6)
		_send_wave(_cd.devour_damage, _cd.devour_speed)
	rite.put_out_all()
	loop.fail_now()


func _set_furnace(furnace: RiteFurnace) -> void:
	target_furnace = furnace
	rite.guide(self, furnace)
	_hint(phase - 1)


func _leave_furnace() -> void:
	if target_furnace != null and is_instance_valid(target_furnace):
		target_furnace.reading = 0.0
	target_furnace = null
	if rite != null:
		rite.guide(null, null)


func _walk_to_furnace() -> void:
	var toward_middle: Vector2 = target_furnace.global_position.direction_to(arena.get_center())
	var spot: Vector2 = target_furnace.global_position + toward_middle * 26.0
	if global_position.distance_to(spot) > 9.0 and _state_time < 6.0:
		_walk_to(spot, _speed() * _cd.walk_factor)
		return
	velocity = Vector2.ZERO
	_hits_now = 0
	move = RITE if phase == 1 else WARM
	if phase == 2:
		target_furnace.light(true)
		loop.window_length = _cd.warm_time
		loop.open_window()
		_say(&"CELEBRANT_WARM_PROMPT", _cd.warm_time)
	else:
		EventBus.sfx_requested.emit(&"name_whisper")
		_say(&"CELEBRANT_RITE_PROMPT", _cd.rite_time)
	_change_state(State.RECOVER)


func _tick_reading(_delta: float) -> void:
	target_furnace.reading = clampf(_state_time / _cd.rite_time, 0.0, 1.0)
	if _state_time >= _cd.rite_time:
		target_furnace.light(true)
		_leave_furnace()
		if global_position.distance_to(target.global_position) < _cd.sweep_radius:
			_add(SWEEP, _cd.combo_windups[0])
		_stop_move(0.2)


func _tick_warming() -> void:
	if _state_time >= _cd.warm_time:
		loop.fail_now()
		# He heals, never back over the phase mark.
		var cap: int = int(_health.max_health * _boss.phases[1].from_ratio)
		_health.heal(maxi(mini(int(_health.max_health * _cd.heal_share), cap - _health.current_health), 0))
		_leave_furnace()
		_stop_move(0.5)


## Never stops a hit; counts the ones that land while he reads or warms himself.
func _count_hit(_damage: int, _knockback: Vector2, _source: Node2D, effects: HitEffects) -> bool:
	if is_reading() or is_warming():
		var strong: bool = effects != null and (effects.armor_break > 0.0 or effects.stun > 0.0 or effects.armored_flinch > 0.0)
		_hits_now += 99 if strong else 1
		if _hits_now >= (_cd.rite_hits if is_reading() else _cd.warm_hits):
			_break_reading.call_deferred()
	return false


func _break_reading() -> void:
	if is_reading():
		interrupts += 1
		EventBus.sfx_requested.emit(&"armor_break")
		_leave_furnace()
		if interrupts >= _cd.interrupts_needed:
			_in_round = false
			_round.clear()
			rite.put_out_all()
			loop.succeed()
			drop_armor(_cd.kneel_time)
			boss_stun(_cd.kneel_time)
		else:
			_stop_move(_cd.interrupt_stagger)
	elif is_warming():
		var furnace: RiteFurnace = target_furnace
		_leave_furnace()
		loop.succeed()
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), global_position + Vector2(0, -20), Vector2.UP, 20, 90.0)
		drop_armor(_cd.burn_stun)
		boss_stun(_cd.burn_stun)
		# Always one fire left to stand by.
		if rite.lit().size() > 1:
			furnace.light(false)


# --- the name pillars (phase 3) ----------------------------------------------------------------------

func _on_answer_time() -> void:
	loop.window_length = _cd.answer_time + 0.2
	loop.open_window()
	_say(&"CELEBRANT_NAMES_PROMPT", _cd.answer_time)


func _on_answered(right: bool) -> void:
	if is_dead() or phase != 3:
		return
	if right:
		loop.succeed()
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), global_position + Vector2(0, -20), Vector2.UP, 26, 110.0)
			Vfx.flash_light(get_parent(), global_position, WhiteFlame.CORE, 140.0, 1.5, 0.6)
		drop_armor(_cd.broken_stun)
		boss_stun(_cd.broken_stun)
	else:
		loop.fail_now()
		_say(&"CELEBRANT_OBLIVION_PROMPT", 1.5)
		_send_wave(_cd.oblivion_damage, _cd.devour_speed)


# --- phases, room, end --------------------------------------------------------------------------------

func _enter_phase(number: int) -> void:
	_in_round = false
	_round.clear()
	if rite == null:
		return
	rite.put_out_all()
	for furnace: RiteFurnace in rite.furnaces:
		furnace.can_douse = false
		furnace.shows_light = number == 2
	match number:
		2:
			_wave_left = 3.0
			_summon_cooldown_left = _boss.first_summon_delay
			# One fire stays: there is always light to remember by.
			rite.furnaces[_rng.randi_range(0, 3)].light(true)
			marks = AshMarks.new()
			marks.warning = _cd.forget_warning
			marks.forget_time = _cd.forget_time
			marks.in_light = rite.in_firelight
			target.add_child(marks)
		3:
			var flame: WhiteFlame = WhiteFlame.new()
			flame.burning = func() -> bool: return not is_stunned() and not is_dead()
			add_child(flame)
			move_child(flame, 0)
			_drop_marks()
			for wave: Node in get_tree().get_nodes_in_group(&"ash_waves"):
				wave.queue_free()


func _drop_marks() -> void:
	if marks != null and is_instance_valid(marks):
		marks.wipe()
		marks.queue_free()
	marks = null


func _setup_room() -> void:
	_ready_room = true
	rite = RiteArena.new()
	get_parent().add_child(rite)
	rite.build(arena)
	for furnace: RiteFurnace in rite.furnaces:
		furnace.doused.connect(func() -> void:
			EventBus.sfx_requested.emit(&"ore_hit")
			GameState.set_warmth(GameState.skills.warmth + _cd.douse_warmth))
	chant = RiteChant.new()
	chant.glow_time = _cd.glow_time
	chant.gap = _cd.glow_gap
	chant.answer_time = _cd.answer_time
	add_child(chant)
	chant.setup(rite.pillars)
	chant.answering.connect(_on_answer_time)
	chant.finished.connect(_on_answered)


## Where words and bars go: over the mitre, but never up under the boss bar.
func _head_y() -> float:
	return maxf(HEAD.y, arena.position.y + BAR_CLEARANCE - global_position.y)


func _say(key: StringName, seconds: float) -> void:
	var words: WorldText = WorldText.show_at(get_parent(), global_position + Vector2(0.0, _head_y()), tr(key), PROMPT_COLOR, seconds, true)
	words.rise_speed = 0.0


func _hint(index: int) -> void:
	MarenHint.once(target, HINTS[index][0], HINTS[index][1])


func _record_kill() -> bool:
	var first: bool = GameState.record_celebrant_kill()
	if first:
		WorldProp.give_grants(_cd.first_kill_grants)
	return first


func _on_died() -> void:
	_drop_marks()
	_leave_furnace()
	if chant != null:
		chant.stop()
	for wave: Node in get_tree().get_nodes_in_group(&"ash_waves"):
		wave.queue_free()
	super._on_died()
	if _cd.death_line_key != &"":
		EventBus.toast_requested.emit(tr(_cd.death_line_key))


func _exit_tree() -> void:
	_drop_marks()


func _update_tint() -> void:
	super._update_tint()
	if _sprite.modulate == PHASE2_COLOR:
		_sprite.modulate = Color.WHITE


## The bar and the four furnace lights over his head.
func _draw_over() -> void:
	if state == State.DEAD:
		return
	var head: float = _head_y()
	if phase == 1 and rite != null and is_engaged():
		for i: int in 4:
			var at: Vector2 = Vector2(-12.0 + i * 8.0, head + 6.0)
			_over.draw_circle(at, 3.0, Color(0.1, 0.08, 0.12, 0.9))
			_over.draw_circle(at, 2.0, Vfx.FIRE_ORANGE if rite.furnaces[i].is_lit else Color(0.3, 0.3, 0.36))
	var share: float = 0.0
	if is_reading():
		share = _state_time / _cd.rite_time
	elif is_warming():
		share = 1.0 - _state_time / _cd.warm_time
	elif is_answer_time():
		share = chant.answer_left() / _cd.answer_time
	if share > 0.0:
		_over.draw_rect(Rect2(-17, head + 12, 34, 5), Color(0.1, 0.08, 0.12, 0.9))
		_over.draw_rect(Rect2(-16, head + 13, 32.0 * clampf(share, 0.0, 1.0), 3), PROMPT_COLOR)
