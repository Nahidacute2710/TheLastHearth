class_name HollowCelebrant
extends BossEnemy
## Boss of the Vael Ruins, room V5-13 (D3, docs/redesign/RUINS_ROOMS.md): the head of the Order, still
## in the middle of the rite that was to keep one fire burning for ever.
## Six keepers hold the ring round the altar (RiteCircle). Each thread of their fire covers him: every
## blow is worth a little less. Two of them wake in each phase. Call one back with the lantern and he
## lets go: the cover thins, the Celebrant slows and falters, an arc of the ring goes out and a small
## flame stays there. Nobody has to be called back to win: it is only longer and harder.
## 1 The reading: staff, steps, ash letters. He reads a name into the fire: hit him while he does.
## 2 Ash eats names: waves of ash leave marks (AshMarks: three = one skill forgotten for a moment); the
##   small flames of the freed keep them off. He drinks from those who still hold: hit him then.
## 3 The unquenched flame: he is the fire and draws her in; rows of names burn across the floor. He
##   calls four names on the pillars (RiteChant): called back in order, he breaks.
## He does not die of a blow: he kneels, and asks whether it kept them warm.

signal broken(worth: float)

const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.35)
const HEAD: Vector2 = Vector2(0.0, -86.0)
## Kept free over the mitre for the threads and the bar.
const OVER_CLEARANCE: float = 12.0
const PHASE_TEMPO: Array[float] = [1.02, 0.95, 0.9]
const HINTS: Array[Array] = [
	[&"hint_celebrant_rite", &"MAREN_HINT_RITE"], [&"hint_celebrant_ash", &"MAREN_HINT_ASH"], [&"hint_celebrant_names", &"MAREN_HINT_NAMES"]]
const STEP_SPEED: float = 300.0
const LETTER_RADIUS: float = 20.0
const ROWS: int = 3
const ROW_EVERY: float = 0.7
const ROW_GAP: float = 54.0
const HUD_EVERY: float = 0.1
## The painted circle lies a tile below the middle of the room.
const CIRCLE_SHIFT: Vector2 = Vector2(0, 16)
## How far from the middle he walks (share of the ring).
const STAY: float = 0.6
## Seconds each of his last words stays.
const LINE_TIME: float = 2.8
## What is left of the first one once the lantern is down.
const FIRST_LINE: float = 1.6
## D6: a breath after a blow that landed. The weak bot was not beaten by one move but by the second
## and third one arriving while she still staggered: him, then a keeper's fire, then the ring.
const EASE: float = 0.9
const EASE_KEEPERS: float = 2.4
## While his own blow is on its way the keepers beside him hold theirs.
const KEEPERS_WAIT: float = 0.5

var rite: RiteCircle = null
var marks: AshMarks = null
var chant: RiteChant = null

var _cd: CelebrantData = null
var _over: Node2D = null
var _ready_room: bool = false
var _hits_now: int = 0
var _drinking: bool = false
var _chant_wait: float = 6.0
var _late: float = 0.0
var _hud_left: float = 0.0
var _rows_left: int = 0
var _row_wait: float = 0.0
var _row_way: Vector2 = Vector2.RIGHT


func _ready() -> void:
	super._ready()
	_cd = data as CelebrantData
	if _cd == null:
		push_error("HollowCelebrant needs CelebrantData.")
		return
	glint.position = Vector2(14.0, -56.0)
	moves.stand_at = 62.0
	moves.breath = 1.1
	_hurtbox.guard = _count_hit
	_over = Node2D.new()
	_over.z_index = 7  # above his own body and the effects
	Vfx.make_unshaded(_over)
	_over.draw.connect(_draw_over)
	add_child(_over)


func _make_moves() -> Array[EnemyMove]:
	var from_two: Callable = func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0
	return [
		EnemyMove.make(&"sweep", 0.7, 0.16, 0.1).near(0.0, 62.0).arc(64.0, 66.0).hurts(1, 130.0).weighs(2.6, 0.6, 2).sounds(&"boss_sweep_windup").strikes(_sweep).then(&"sweep_back"),
		EnemyMove.make(&"sweep_back", 0.5, 0.16, 0.7).near(INF, INF).arc(66.0, 70.0).hurts(1, 200.0).sounds(&"boss_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"litany", 0.66, 0.16, 0.05).near(0.0, 62.0).arc(64.0, 66.0).hurts(1, 90.0).weighs(2.2, 5.0, 1).when(from_two).sounds(&"boss_sweep_windup").strikes(_sweep).then(&"litany_two"),
		EnemyMove.make(&"litany_two", 0.46, 0.16, 0.05).near(INF, INF).arc(66.0, 70.0).hurts(1, 90.0).strikes(_sweep).then(&"smash"),
		EnemyMove.make(&"smash", 0.85, 0.16, 1.0).near(24.0, 84.0).lane(82.0, 12.0).hurts(2, 260.0).weighs(1.7, 2.6, 1).aims(0.66).sounds(&"boss_slam_windup").strikes(_smash),
		EnemyMove.make(&"whirl", 0.7, 0.16, 0.95).near(0.0, 50.0).circle(58.0).hurts(1, 230.0).weighs(1.6, 3.5, 1).answering(&"backstab").sounds(&"boss_sweep_windup").strikes(_whirl),
		EnemyMove.make(&"step", 0.7, 0.34, 0.1).near(76.0, 260.0).lane(108.0, 12.0).hurts(1, 170.0).weighs(2.3, 2.4, 1).aims(0.7).sounds(&"boss_charge_windup").runs(_step) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating else 1.0).then(&"sweep_back"),
		EnemyMove.make(&"letters", 0.6, 0.12, 0.6).near(44.0, 300.0).weighs(2.0, 3.4, 1).blind().sounds(&"name_whisper").strikes(_letters),
		EnemyMove.make(&"blessing", 0.95, 0.14, 1.0).near(0.0, 44.0).circle(24.0, 28.0).hurts(1, 60.0).weighs(0.9, 6.0, 1).unblockable().aims(0.6).strikes(_bless) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.8),
		EnemyMove.make(&"fake_smash", 0.6, 0.0, 0.1).near(0.0, 84.0).lane(82.0, 12.0).weighs(0.7, 7.0, 1).fake().then(&"whirl") \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6),
		EnemyMove.make(&"read", 0.5, 2.6, 0.5).near(40.0, 500.0).weighs(3.4, 15.0, 1).blind().quiet().strikes(_begin_reading).finishes(_end_reading) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase == 1 else 0.0),
		EnemyMove.make(&"drink", 0.5, 2.6, 0.5).near(40.0, 500.0).weighs(3.0, 17.0, 1).blind().quiet().strikes(_begin_drinking).finishes(_end_reading) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 and rite != null and not rite.holding().is_empty() else 0.0),
		EnemyMove.make(&"wave", 0.95, 0.2, 0.7).near(0.0, 500.0).weighs(2.4, 8.0, 1).blind().quiet().sounds(&"boss_roar").strikes(_ash_wave) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase == 2 else 0.0),
		EnemyMove.make(&"rows", 0.9, ROWS * ROW_EVERY + 0.4, 1.0).near(0.0, 500.0).weighs(2.2, 11.0, 1).blind().quiet().sounds(&"boss_warning").strikes(_begin_rows).runs(_send_rows) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 3 else 0.0),
		EnemyMove.make(&"ring_of_names", 0.8, 0.5, 0.9).near(0.0, 120.0).weighs(1.6, 9.0, 1).when(from_two).sounds(&"boss_slam_windup").strikes(_flame_ring),
	]


## The name of the move being made (bot, reports).
func get_move() -> StringName:
	return moves.current.id if moves != null and moves.current != null else &""


func is_feinting() -> bool:
	return _feint


## Open to being broken off: reading a name into the fire, or drinking from a keeper.
func is_reading() -> bool:
	return state == State.ATTACK and get_move() in [&"read", &"drink"]


func is_answer_time() -> bool:
	return chant != null and chant.is_answering()


func art_phase() -> int:
	return 1


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if state == State.STUNNED or state == State.DEAD or kneeling:
		return &""
	if get_move() in [&"read", &"drink", &"rows"] or (chant != null and chant.is_showing()):
		return &"rite"
	return &"blow" if get_move() in [&"wave", &"ring_of_names", &"letters"] and state in [State.WINDUP, State.ATTACK] else &""


# --- every frame ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _cd == null:
		return
	if not _ready_room and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	super._physics_process(delta)
	if rite != null and rite.player == null and target != null and is_instance_valid(target):
		rite.player = target
	if is_engaged() and not is_transitioning() and not is_dead() and not kneeling:
		moves.tempo = PHASE_TEMPO[clampi(phase - 1, 0, 2)] * (1.0 + _cd.freed_slow * _freed())
		_tick_phase(delta)
		if state in [State.WINDUP, State.ATTACK] and moves.current != null and moves.current.shape != EnemyMove.Shape.NONE:
			_rest_keepers(KEEPERS_WAIT)
	_over.queue_redraw()


func _ease_off(damage: int, _knockback: Vector2, _source: Node2D) -> void:
	if damage <= 0 or is_dead() or kneeling:
		return
	moves.let_up(EASE)
	_rest_keepers(EASE_KEEPERS)
	if rite != null:
		rite.spare()


func _rest_keepers(seconds: float) -> void:
	if rite == null:
		return
	for node: Node2D in rite.awake():
		var keeper: RiteKeeper = node as RiteKeeper
		if keeper.moves != null:
			keeper.moves.rest(seconds)


func _tick_phase(delta: float) -> void:
	_hud_left -= delta
	if _hud_left <= 0.0 and rite != null:
		_hud_left = HUD_EVERY
		EventBus.boss_loop_changed.emit(&"BOSS_LOOP_KEEPERS", float(rite.threads()) / RiteCircle.COUNT, is_reading() or is_answer_time())
	if phase < 3 or rite == null:
		return
	if rite.awake().is_empty() and not rite.holding().is_empty():
		_late += delta
		if _late >= _cd.late_wake:
			_late = 0.0
			rite.wake(1)
	if state != State.STUNNED and not chant.is_showing() and not chant.is_answering():
		_chant_wait -= delta
		if _chant_wait <= 0.0 and state == State.CHASE:
			_chant_wait = _cd.chant_every
			_hint(2)
			chant.start(_rng)
	if target != null and is_instance_valid(target) and not is_stunned() and not target.call(&"is_dead") \
			and target.global_position.distance_to(global_position) > 36.0:
		(target as CharacterBody2D).move_and_collide(target.global_position.direction_to(global_position) * _cd.pull_speed * delta)


func _freed() -> int:
	return rite.freed_count() if rite != null else 0


func _process_chase(delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	# While four names shine and are called back he only keeps his distance and writes: she has to look.
	if chant != null and (chant.is_showing() or chant.is_answering()) and moves.forced == &"":
		moves.queue(&"letters" if _rng.randf() < 0.55 else &"step")
		moves.rest(1.0)
		moves.circle(MarenRead.of(self))
		if _state_time < 1.1:
			moves.forced = &""
			return
	moves.chase(delta)


func _process_attack(delta: float) -> void:
	if state == State.STUNNED:
		super._process_attack(delta)
		return
	moves.tick(delta, _state_time)


func _after_move(_delta: float) -> void:
	pass


func _windup_time() -> float:
	return moves.windup_time() if moves != null else 0.7


## He never leaves the altar floor: nobody is pinned between him and the ring.
func walk_to(point: Vector2, speed: float) -> bool:
	if rite != null:
		var floor_radii: Vector2 = RiteCircle.RADII * STAY
		var share: Vector2 = (point - rite.global_position) / floor_radii
		if share.length() > 1.0:
			point = rite.global_position + share.normalized() * floor_radii
	return _walk_to(point, speed * _speed_factor())


## The pillars are not in the walk map: he goes round the one in his way.
func _walk_to(point: Vector2, speed: float) -> bool:
	var arrived: bool = super._walk_to(point, speed)
	if arrived or rite == null or velocity == Vector2.ZERO:
		return arrived
	for block: NamePillar in rite.pillars:
		var to_block: Vector2 = block.global_position - global_position
		if to_block.length() > 30.0 or velocity.normalized().dot(to_block.normalized()) < 0.5:
			continue
		var side: Vector2 = to_block.orthogonal().normalized()
		velocity = (side if side.dot(velocity) >= 0.0 else -side) * speed
		break
	return false


func _speed_factor() -> float:
	return super._speed_factor() * maxf(1.0 - _cd.freed_slow * _freed(), 0.6)


## Every thread of the ring takes a little out of a blow.
func _damage_factor() -> float:
	return 1.0 - _cd.thread_cover * (rite.threads() if rite != null and not rite.over else 0)


## No phase clock: the threads over him are the clock (shown on the boss bar).
func _make_loop(_phase_data: BossPhase) -> void:
	pass


func _cancel_attack() -> void:
	super._cancel_attack()
	if moves != null:
		moves.cancel()


# --- staff -------------------------------------------------------------------------------------------

func _sweep() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	if phase >= 3:
		for i: int in 4:
			RiteFire.light(get_parent(), global_position + moves.aim.rotated(-0.9 + i * 0.6) * 54.0, 9.0, 1.4, 1, target)


func _smash() -> void:
	var tip: Vector2 = global_position + moves.aim * 62.0
	moves.land_shape()
	EventBus.sfx_requested.emit(_boss.slam_sfx)
	EventBus.screen_shake_requested.emit(SHAKE_SLAM * 0.7)
	Vfx.heavy_hit_sound()
	GroundMark.spawn(get_parent(), tip, GroundMark.Kind.CRACK, 16.0, MARK_TIME)


func _whirl() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 58.0)


func _step(_delta: float) -> void:
	velocity = moves.aim * STEP_SPEED
	moves.hit_touching(17.0)
	if is_on_wall():
		moves.finish()


## Letters where she stands and to both sides of the way she runs.
func _letters() -> void:
	if target == null or not is_instance_valid(target):
		return
	var at: Vector2 = target.global_position
	var run: Vector2 = (target as CharacterBody2D).velocity.normalized() if target is CharacterBody2D else Vector2.ZERO
	var spots: Array[Vector2] = [at, at + moves.aim.orthogonal() * 42.0, at - moves.aim.orthogonal() * 42.0]
	if phase >= 2:
		spots.append(at + (run if run != Vector2.ZERO else moves.aim) * 46.0)
	for i: int in spots.size():
		var letter: AshGlyph = AshGlyph.new()
		letter.radius = LETTER_RADIUS
		letter.delay = 0.9 + 0.1 * i
		letter.player = target
		get_parent().add_child(letter)
		letter.global_position = spots[i]


## He lays his hand on her brow. It is meant kindly; it takes a name with it.
func _bless() -> void:
	if moves.land_shape():
		GameState.spend_warmth(mini(GameState.get_warmth(), 20))
		if marks != null and is_instance_valid(marks):
			marks.add_mark()
	EventBus.sfx_requested.emit(&"name_whisper")


func _flame_ring() -> void:
	EventBus.sfx_requested.emit(_boss.slam_sfx)
	EventBus.screen_shake_requested.emit(SHAKE_SLAM * 0.7)
	FlameRing.go(self, 170.0, _cd.ring_damage)
	if phase >= 3:
		get_tree().create_timer(0.6, false).timeout.connect(func() -> void:
			if is_inside_tree() and not kneeling and not is_dead() and not is_stunned():
				FlameRing.go(self, 170.0, _cd.ring_damage))


# --- reading and drinking ----------------------------------------------------------------------------

func _begin_reading() -> void:
	_hits_now = 0
	_drinking = false
	EventBus.sfx_requested.emit(&"name_whisper")
	_say(&"CELEBRANT_RITE_PROMPT", moves.current.active)
	_hint(0)


func _begin_drinking() -> void:
	_hits_now = 0
	_drinking = true
	var held: Array[int] = rite.holding() if rite != null else [] as Array[int]
	if held.is_empty():
		moves.finish()
		return
	rite.drawn_post = held[_rng.randi_range(0, held.size() - 1)]
	EventBus.sfx_requested.emit(&"furnace_load")
	_say(&"CELEBRANT_DRINK_PROMPT", moves.current.active)


## The reading ran its course: the fire answers. Broken off (shattered, a phase): nothing.
func _end_reading() -> void:
	if rite != null:
		rite.drawn_post = -1
	if state != State.ATTACK or _state_time < moves.current.active - 0.05:
		return
	if _drinking:
		# Never back over the mark of his phase.
		var cap: int = int(_health.max_health * _boss.phases[phase - 1].from_ratio)
		_health.heal(maxi(mini(int(_health.max_health * _cd.drink_share), cap - _health.current_health), 0))
		EventBus.sfx_requested.emit(&"furnace_fed")
	else:
		_say(&"CELEBRANT_DEVOUR_PROMPT", 1.4)
	_flame_ring()


## Never stops a hit; counts the ones that land while he reads or drinks.
func _count_hit(_damage: int, _knockback: Vector2, _source: Node2D, hit: HitEffects) -> bool:
	if is_reading():
		var strong: bool = hit != null and (hit.armor_break > 0.0 or hit.stun > 0.0 or hit.armored_flinch > 0.0)
		_hits_now += 2 if strong else 1
		if _hits_now >= _cd.read_hits:
			_break_off.call_deferred()
	return false


func _break_off() -> void:
	if not is_reading():
		return
	if rite != null:
		rite.drawn_post = -1
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -30), Vector2.UP, 20, 90.0)
	_falter(&"reading", _cd.broken_crack, _cd.broken_pause)


## Something of the rite went wrong: a crack and a short opening, worth less each time.
func _falter(trick: StringName, amount: float, pause: float) -> void:
	if is_dead() or kneeling or is_transitioning():
		return
	var worth: float = crack.habits.factor(trick) if crack != null else 1.0
	broken.emit(worth)
	if crack != null and crack.add(amount, trick):
		return
	if worth <= 0.0:
		crack.show_wary()
		return
	if not is_shattered():
		boss_stun(pause * worth)


# --- the keepers ---------------------------------------------------------------------------------------

func _on_let_go(_post: int) -> void:
	var maren: Player = target as Player
	if maren != null and is_instance_valid(maren) and not maren.is_dead():
		maren.get_health().heal(_cd.freed_heal)
	_late = 0.0
	WorldText.over(self, tr(&"CELEBRANT_LET_GO_%d" % clampi(_freed(), 1, 6)), PROMPT_COLOR, 2.4, false, OVER_CLEARANCE)
	_falter(&"let_go", _cd.let_go_crack, _cd.let_go_pause)


# --- ash and names -----------------------------------------------------------------------------------

func _ash_wave() -> void:
	_hint(1)
	_send_wave(0, _cd.wave_speed)


func _send_wave(damage: int, speed: float) -> AshWave:
	var wave: AshWave = AshWave.new()
	wave.player = target
	wave.attacker = self
	wave.damage = damage
	wave.speed = speed
	wave.max_radius = 330.0
	if rite != null:
		wave.is_safe = rite.is_safe
	if damage == 0:
		wave.touched.connect(func() -> void:
			if marks != null and is_instance_valid(marks):
				marks.add_mark())
	get_parent().add_child(wave)
	wave.global_position = global_position
	return wave


## The names go by in rows, burning, the way the procession walked.
func _begin_rows() -> void:
	_rows_left = ROWS
	_row_wait = 0.0
	_row_way = [Vector2.RIGHT, Vector2.DOWN].pick_random()


func _send_rows(delta: float) -> void:
	_row_wait -= delta
	if _row_wait > 0.0 or _rows_left <= 0 or target == null or not is_instance_valid(target):
		return
	_rows_left -= 1
	_row_wait = ROW_EVERY
	var side: Vector2 = _row_way.orthogonal()
	for i: int in 3:
		var middle: Vector2 = target.global_position + side * ((i - 1) * ROW_GAP + (0.0 if _rows_left % 2 == 1 else ROW_GAP * 0.5))
		var lane: LaneStrike = LaneStrike.across(self, middle, _row_way, 250.0, 0.9, &"fire")
		lane.half_width = 9.0
		lane.sound = &"wisp_burst"


func _on_answer_time() -> void:
	_say(&"CELEBRANT_NAMES_PROMPT", _cd.answer_time)


func _on_answered(right: bool) -> void:
	if is_dead() or kneeling or phase != 3:
		return
	if right:
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), global_position + Vector2(0, -20), Vector2.UP, 26, 110.0)
			Vfx.flash_light(get_parent(), global_position, WhiteFlame.CORE, 140.0, 1.5, 0.6)
		_falter(&"names", _cd.names_crack, _cd.names_pause)
	else:
		_say(&"CELEBRANT_OBLIVION_PROMPT", 1.5)
		_send_wave(_cd.oblivion_damage, _cd.oblivion_speed)


# --- phases, room, end --------------------------------------------------------------------------------

func _enter_phase(number: int) -> void:
	if rite == null:
		return
	rite.drawn_post = -1
	rite.call_back()
	WarmSpot.renew_all(get_tree())
	rite.wake(_cd.keepers_per_phase)
	match number:
		2:
			marks = AshMarks.new()
			marks.warning = _cd.forget_warning
			marks.forget_time = _cd.forget_time
			marks.in_light = rite.is_safe
			target.add_child(marks)
			moves.queue(&"wave")
		3:
			var flame: WhiteFlame = WhiteFlame.new()
			flame.burning = func() -> bool: return not is_stunned() and not is_dead() and not kneeling
			add_child(flame)
			move_child(flame, 0)
			_drop_marks()
			_drop_waves()
			moves.queue(&"rows")


func _drop_marks() -> void:
	if marks != null and is_instance_valid(marks):
		marks.wipe()
		marks.queue_free()
	marks = null


func _drop_waves() -> void:
	for wave: Node in get_tree().get_nodes_in_group(&"ash_waves"):
		wave.queue_free()


func _setup_room() -> void:
	_ready_room = true
	rite = RiteCircle.new()
	rite.name = "RiteCircle"
	get_parent().add_child(rite)
	rite.build(arena.get_center() + CIRCLE_SHIFT, self)
	rite.let_go.connect(_on_let_go)
	for i: int in RiteCircle.COUNT:
		var keeper: RiteKeeper = rite.keeper_at(i)
		keeper.data.max_health = _cd.keeper_health
		keeper.get_health().reset(_cd.keeper_health)
	chant = RiteChant.new()
	chant.glow_time = _cd.glow_time
	chant.gap = _cd.glow_gap
	chant.answer_time = _cd.answer_time
	add_child(chant)
	chant.setup(rite.pillars)
	chant.answering.connect(_on_answer_time)
	chant.finished.connect(_on_answered)


func _update_engaged() -> void:
	var before: bool = is_engaged()
	super._update_engaged()
	if is_engaged() and not before and rite != null and rite.awake().is_empty() and phase == 1:
		rite.player = target
		if target is Player and not (target as Player).get_hurtbox().hurt.is_connected(_ease_off):
			(target as Player).get_hurtbox().hurt.connect(_ease_off)
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			if is_inside_tree() and is_engaged() and phase == 1 and not kneeling and rite.awake().is_empty():
				rite.wake(_cd.keepers_per_phase))


func _say(key: StringName, seconds: float) -> void:
	WorldText.over(self, tr(key), PROMPT_COLOR, seconds, true, OVER_CLEARANCE)


func _hint(index: int) -> void:
	MarenHint.once(target, HINTS[index][0], HINTS[index][1])


func _quiet_field() -> void:
	super._quiet_field()
	_drop_marks()
	_drop_waves()
	if chant != null:
		chant.stop()
	for group: StringName in [&"rite_fires", &"flame_rings", &"ash_glyphs"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			node.queue_free()


## He asks, the ones who still held may go, and for the first time since that night the fire is out.
func _farewell() -> void:
	if rite != null:
		rite.release_all()
	for i: int in range(1, data.memory_lines.size()):
		get_tree().create_timer(FIRST_LINE + LINE_TIME * (i - 1), false).timeout.connect(func() -> void:
			if is_inside_tree():
				WorldText.farewell(self, tr(data.memory_lines[i]), MEMORY_COLOR, LINE_TIME))
	# He stays on his knees until it is all said, then goes like the others.
	create_tween().tween_callback(_go).set_delay(FIRST_LINE + LINE_TIME * (data.memory_lines.size() - 1))


func _go() -> void:
	super._farewell()


## In order, not one of them at random: this is what happened here.
func _say_memory(seconds: float) -> void:
	WorldText.farewell(self, tr(data.memory_lines[0]), MEMORY_COLOR, seconds)


func _record_kill() -> bool:
	var first: bool = GameState.record_celebrant_kill()
	if first:
		WorldProp.give_grants(_cd.first_kill_grants)
	return first


func _on_died() -> void:
	_drop_marks()
	super._on_died()
	if _cd.death_line_key != &"":
		EventBus.toast_requested.emit(tr(_cd.death_line_key))


func _exit_tree() -> void:
	_drop_marks()


func _update_tint() -> void:
	super._update_tint()
	if _sprite.modulate == PHASE2_COLOR:
		_sprite.modulate = Color.WHITE


## The threads that cover him and what there is of his reading, over his head.
func _draw_over() -> void:
	if state == State.DEAD or kneeling or rite == null or not is_engaged():
		return
	var head: float = HEAD.y
	for i: int in RiteCircle.COUNT:
		var at: Vector2 = Vector2(-20.0 + i * 8.0, head + 6.0)
		_over.draw_circle(at, 3.0, Color(0.1, 0.08, 0.12, 0.9))
		_over.draw_circle(at, 2.0, Vfx.FIRE_ORANGE if rite.posts[i] == RiteCircle.Post.HELD else (Vfx.HOLLOW_GLOW if rite.posts[i] == RiteCircle.Post.TAKEN else Color(0.3, 0.3, 0.36)))
	var share: float = 0.0
	if is_reading():
		share = _state_time / moves.current.active
	elif is_answer_time():
		share = chant.answer_left() / _cd.answer_time
	if share > 0.0:
		_over.draw_rect(Rect2(-17, head + 12, 34, 5), Color(0.1, 0.08, 0.12, 0.9))
		_over.draw_rect(Rect2(-16, head + 13, 32.0 * clampf(share, 0.0, 1.0), 3), PROMPT_COLOR)
