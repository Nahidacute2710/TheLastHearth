class_name TheBreath
extends BossEnemy
## The Breath (D4, H2-08, docs/redesign/CELLAR_DESIGN.md §4): what is left of the Unfading Flame in Vael,
## come down the Root Coal Road after the ember it lost. No person and no beast: a crack in it is only an
## opening, and nobody relights it.
## 1 It remembers every fight: the old bosses show in the dark at its heart, one after the other, and it
##   strikes with their blows, announced exactly as they were.
## 2 It eats names: the slots of Maren's skills and weapon go grey on the screen (the buttons still
##   work). People upstairs call names down the chimney (NameCall); every one she stands in gives a slot
##   back, hurts it, and keeps its ash away.
## 3 It is only hungry: no more blows, and nothing hurts it. It walks slowly to the woman in the chair.
##   Maren shares it out (E): each piece flies to a cold hearth she has passed. After the last one it is
##   as big as one hearth needs.

signal shared_out

const MEMORIES: Array[StringName] = [&"hollow_foreman", &"ash_antler", &"hollow_celebrant"]
const LATE_MEMORIES: Array[StringName] = [&"chain_overseer", &"hollow_celebrant", &"guard_captain", &"ash_antler", &"hollow_foreman"]
const HINTS: Dictionary[StringName, StringName] = {
	&"hollow_foreman": &"MAREN_BREATH_FOREMAN", &"ash_antler": &"MAREN_BREATH_ANTLER", &"hollow_celebrant": &"MAREN_BREATH_CELEBRANT"}
const CALL_COLOR: Color = Color(1.0, 0.88, 0.62)
const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.35)
## Ash grey in the light of the room, not white.
const BODY_DIM: Color = Color(0.56, 0.6, 0.68)
const RUN_SPEED: float = 300.0
const RUN_TIME: float = 0.62
const INHALE_REACH: float = 175.0
const INHALE_MOUTH: float = 34.0
const ROWS: int = 3
const ROW_EVERY: float = 0.75
const ROW_GAP: float = 54.0
const CALLS_LEAST: int = 4
## Regulars who call when too few people were brought home.
const REGULARS: Array[StringName] = [&"traveler", &"miner", &"courier", &"hunter"]
const LETTER_RADIUS: float = 20.0
const SHARE_REACH: float = 46.0
const HUD_EVERY: float = 0.1
## It stops this far from her chair, in front of the ring of stones.
const SEAT_GAP: Vector2 = Vector2(0, 58)
const FAREWELL_TIME: float = 1.8

## Where the keeper of the fire sits (global); set by the level.
var seat: Vector2 = Vector2.INF
var memory: StringName = &""
var hungry: bool = false
var shared: int = 0
## Slots still grey, in the order they come back.
var taken: Array[StringName] = []

var _bd: BreathData = null
var _figure: BreathFigure = null
var _memory_left: float = 0.0
var _memory_index: int = -1
var _call_left: float = 3.0
var _callers: Array[StringName] = []
var _hud_left: float = 0.0
var _rows_left: int = 0
var _row_wait: float = 0.0
var _row_way: Vector2 = Vector2.RIGHT
var _drank: bool = false
var _offer: Interactable = null
var _sharing: float = -1.0
var _giver: Player = null
var _breathing: float = 0.0


func _ready() -> void:
	super._ready()
	_bd = data as BreathData
	if _bd == null:
		push_error("TheBreath needs BreathData.")
		return
	glint.position = Vector2(0, -78)
	moves.stand_at = 66.0
	moves.breath = 1.35
	_figure = BreathFigure.new()
	_figure.name = "Figure"
	add_child(_figure)
	_figure.learn(MEMORIES + LATE_MEMORIES)
	LightPool.attach(self, Vector2(0, -20), 150.0, Color("9fb4c8"), 0.32)


func _make_moves() -> Array[EnemyMove]:
	return [
		# The Foreman's, with his own warnings.
		EnemyMove.make(&"staff", 0.75, 0.16, 0.85).near(0.0, 58.0).circle(32.0, 24.0).hurts(1, 260.0).weighs(2.0, 0.0, 2).when(_as(&"hollow_foreman")).sounds(&"boss_slam_windup").strikes(_slam_down),
		EnemyMove.make(&"shovel", 0.65, 0.16, 0.75).near(0.0, 60.0).arc(58.0, 70.0).hurts(1, 230.0).weighs(2.6, 0.0, 2).when(_as(&"hollow_foreman")).sounds(&"boss_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"coal_fan", 0.75, 0.1, 0.8).near(50.0, 190.0).arc(110.0, 38.0).weighs(1.8, 4.0, 1).when(_as(&"hollow_foreman")).sounds(&"furnace_load").strikes(_coal_fan),
		# The Ash Antler's.
		EnemyMove.make(&"antlers", 0.72, 0.16, 0.85).near(0.0, 68.0).arc(66.0, 74.0).hurts(1, 260.0).weighs(2.4, 0.6, 2).when(_as(&"ash_antler")).sounds(&"antler_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"stomp", 0.62, 0.16, 0.8).near(0.0, 48.0).circle(44.0).hurts(1, 240.0).weighs(1.7, 2.5, 1).when(_as(&"ash_antler")).sounds(&"boss_bash_windup").strikes(_slam_down),
		EnemyMove.make(&"charge", 0.88, RUN_TIME, 0.95).near(74.0, 330.0).lane(RUN_SPEED * RUN_TIME, 14.0).hurts(1, 300.0).weighs(2.4, 2.4, 1).aims(0.72).when(_as(&"ash_antler")).sounds(&"antler_charge_windup").runs(_run),
		# The Celebrant's.
		EnemyMove.make(&"names_ring", 0.8, 0.5, 0.9).near(0.0, 140.0).weighs(1.9, 6.0, 1).when(_as(&"hollow_celebrant")).sounds(&"boss_slam_windup").strikes(_flame_ring),
		EnemyMove.make(&"letters", 0.6, 0.12, 0.6).near(30.0, 300.0).weighs(2.2, 3.0, 1).blind().when(_as(&"hollow_celebrant")).sounds(&"name_whisper").strikes(_letters),
		EnemyMove.make(&"rows", 0.9, ROWS * ROW_EVERY + 0.4, 1.0).near(0.0, 500.0).weighs(1.6, 10.0, 1).blind().quiet().when(_as(&"hollow_celebrant")).sounds(&"boss_warning").strikes(_begin_rows).runs(_send_rows),
		EnemyMove.make(&"smash", 0.85, 0.16, 1.0).near(20.0, 84.0).lane(82.0, 12.0).hurts(1, 260.0).weighs(1.8, 2.2, 1).aims(0.66).when(_as(&"hollow_celebrant")).sounds(&"boss_slam_windup").strikes(_slam_down),
		# From its second phase on: the Overseer's chain and the Captain's spear.
		EnemyMove.make(&"chain_ring", 0.85, 0.3, 0.9).near(0.0, 80.0).ring(80.0, 27.0).hurts(1, 200.0).weighs(1.8, 3.0, 1).when(_as(&"chain_overseer")).sounds(&"whip_windup").strikes(_sweep),
		EnemyMove.make(&"lash", 0.62, 0.16, 0.75).near(30.0, 110.0).lane(104.0, 7.0).hurts(1, 150.0).weighs(2.4, 0.0, 2).when(_as(&"chain_overseer")).sounds(&"whip_windup").strikes(_lash),
		EnemyMove.make(&"thrust", 0.72, 0.12, 0.08).near(0.0, 72.0).lane(66.0, 8.0).hurts(1, 170.0).weighs(2.4, 0.4).aims(0.4).when(_as(&"guard_captain")).then(&"thrust_again"),
		EnemyMove.make(&"thrust_again", 0.52, 0.12, 0.85).near(INF, INF).lane(74.0, 8.0).hurts(1, 190.0).aims(0.5),
		EnemyMove.make(&"whirl", 0.62, 0.2, 0.75).near(0.0, 60.0).circle(60.0).hurts(1, 230.0).weighs(1.8, 2.6, 1).when(_as(&"guard_captain")).sounds(&"boss_sweep_windup").strikes(_sweep),
		# Its own.
		EnemyMove.make(&"inhale", 0.9, 1.9, 0.8).near(0.0, 500.0).weighs(2.0, 13.0, 1).blind().quiet().when(_in_phase_two).sounds(&"boss_warning").strikes(func() -> void: _drank = false).runs(_inhale),
		EnemyMove.make(&"exhale", 0.95, 0.2, 0.9).near(0.0, 500.0).weighs(2.0, 9.0, 1).blind().quiet().when(_in_phase_two).sounds(&"boss_roar").strikes(_exhale),
	]


func _as(who: StringName) -> Callable:
	return func(_read: MarenRead) -> float: return 1.0 if memory == who else 0.0


func _in_phase_two(_read: MarenRead) -> float:
	return 1.0 if phase == 2 else 0.0


## The name of the move being made (bot, reports).
func get_move() -> StringName:
	return moves.current.id if moves != null and moves.current != null else &""


func art_action() -> StringName:
	if hungry:
		return &"small"
	return &"windup" if get_move() == &"inhale" else &""


# --- every frame ------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _bd == null:
		return
	_breathing += delta
	if hungry and not is_transitioning():
		_state_time += delta
		_go_hungry(delta)
		return
	super._physics_process(delta)
	_show_borrowed_blow()
	if is_engaged() and not is_transitioning() and not hungry:
		_tick_fight(delta)


## D7: the shape in the flame makes the blow that is coming.
func _show_borrowed_blow() -> void:
	var length: float = 0.0
	if moves.current != null:
		length = get_windup_time() if state == State.WINDUP else (moves.current.active if state == State.ATTACK else 0.0)
	_figure.act(get_move() if length > 0.0 else &"", state == State.ATTACK, _state_time / maxf(length, 0.01), moves.aim.x < 0.0)


func _tick_fight(delta: float) -> void:
	_memory_left -= delta
	if _memory_left <= 0.0 and moves.current == null:
		_next_memory()
	if phase == 2:
		_call_left -= delta
		if _call_left <= 0.0 and get_tree().get_nodes_in_group(&"name_calls").is_empty():
			_call_left = _bd.call_every
			_call_name()
	_hud_left -= delta
	if _hud_left <= 0.0:
		_hud_left = HUD_EVERY
		if phase == 1:
			EventBus.boss_loop_changed.emit(&"BOSS_LOOP_MEMORY", clampf(1.0 - _memory_left / _bd.memory_time, 0.0, 1.0), false)
		else:
			var waiting: bool = not get_tree().get_nodes_in_group(&"name_calls").is_empty()
			EventBus.boss_loop_changed.emit(&"BOSS_LOOP_CALL", clampf(1.0 - _call_left / _bd.call_every, 0.0, 1.0), waiting)


func _next_memory() -> void:
	var list: Array[StringName] = MEMORIES if phase == 1 else LATE_MEMORIES
	_memory_index = (_memory_index + 1) % list.size()
	memory = list[_memory_index]
	if _memory_index == 0:  # it has gone through all it remembers: the small fire had time to catch
		WarmSpot.renew_all(get_tree())
	_memory_left = _bd.memory_time
	_figure.show_figure(memory)
	EventBus.sfx_requested.emit(&"name_whisper")
	if HINTS.has(memory):
		MarenHint.once(target, StringName("hint_breath_%s" % memory), HINTS[memory])


func _process_chase(delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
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
	return moves.windup_time() if moves != null else 0.8


## It never backs into the walls: nobody is pinned behind it.
func walk_to(point: Vector2, speed: float) -> bool:
	if arena.has_area():
		var free: Rect2 = arena.grow(-44.0)
		point = point.clamp(free.position, free.end)
	return _walk_to(point, speed)


## No clock of its own: memories in phase 1, calls in phase 2.
func _make_loop(_phase_data: BossPhase) -> void:
	pass


func _cancel_attack() -> void:
	super._cancel_attack()
	if moves != null:
		moves.cancel()


## Nothing puts it out.
func _outlives_blow() -> bool:
	return true


func crumble() -> void:
	pass


# --- borrowed blows ---------------------------------------------------------------------------------

func _sweep() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")


func _lash() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"whip_snap")


func _slam_down() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(_boss.slam_sfx)
	EventBus.screen_shake_requested.emit(SHAKE_SLAM * 0.7)
	Vfx.heavy_hit_sound()


func _run(_delta: float) -> void:
	velocity = moves.aim * RUN_SPEED
	moves.hit_touching(22.0)
	if is_on_wall():
		moves.finish()


func _coal_fan() -> void:
	EventBus.sfx_requested.emit(&"rock_throw")
	for i: int in 5:
		var coal: SpitCoal = SpitCoal.new()
		coal.radius = 16.0
		coal.flight = 0.42 + 0.07 * absi(i - 2)
		coal.thrower = self
		coal.add_to_group(&"breath_things")
		get_parent().add_child(coal)
		var way: Vector2 = moves.aim.rotated(deg_to_rad(lerpf(-32.0, 32.0, i / 4.0)))
		coal.launch(global_position + Vector2(0, -30), global_position + way * (96.0 if i % 2 == 0 else 62.0))


func _flame_ring() -> void:
	EventBus.sfx_requested.emit(_boss.slam_sfx)
	FlameRing.go(self, 170.0, _bd.ring_damage)


func _letters() -> void:
	if target == null or not is_instance_valid(target):
		return
	var at: Vector2 = target.global_position
	var side: Vector2 = moves.aim.orthogonal() * 42.0
	var spots: Array[Vector2] = [at, at + side, at - side]
	for i: int in spots.size():
		var letter: AshGlyph = AshGlyph.new()
		letter.radius = LETTER_RADIUS
		letter.delay = 0.9 + 0.1 * i
		letter.player = target
		get_parent().add_child(letter)
		letter.global_position = spots[i]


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


# --- breathing in, breathing out ----------------------------------------------------------------------

## Everything goes to its mouth: walk or roll away from it, or hold on in the light of a call.
func _inhale(delta: float) -> void:
	velocity = Vector2.ZERO
	SceneLight.drain(1.4 * delta)
	var maren: Player = target as Player
	if maren == null or maren.is_dead():
		return
	var gap: Vector2 = global_position - maren.global_position
	if gap.length() > INHALE_REACH or _in_call(maren.global_position):
		return
	if gap.length() > INHALE_MOUTH:
		maren.move_and_collide(gap.normalized() * _bd.pull_speed * delta)
	elif not _drank:
		_drank = moves.strike(maren, 1, 260.0)
		if _drank:
			GameState.spend_warmth(mini(GameState.get_warmth(), _bd.drink_warmth))
			moves.finish()


func _exhale() -> void:
	var wave: AshWave = AshWave.new()
	wave.player = target
	wave.attacker = self
	wave.damage = _bd.wave_damage
	wave.speed = _bd.wave_speed
	wave.max_radius = 330.0
	wave.is_safe = _in_call
	get_parent().add_child(wave)
	wave.global_position = global_position


func _in_call(at: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"name_calls"):
		if (node as NameCall).holds(at):
			return true
	return false


# --- names --------------------------------------------------------------------------------------------

## What Maren carries that can go grey: the slots she sees now, the weapon in her hand last.
static func slots_to_take() -> Array[StringName]:
	var slots: Array[StringName] = []
	if not GameState.lunchbox.is_empty():
		slots.append(&"lunch")
	if GameState.second_weapon != null:
		slots.append(&"second")
	for i: int in range(2, -1, -1):
		if GameState.skills.get_equipped(i) != null:
			slots.append(StringName("skill_%d" % i))
	return slots


## Who calls, best known first: those brought home, then the regulars at their tables.
static func callers_tonight() -> Array[StringName]:
	var callers: Array[StringName] = []
	for worker: WorkerData in WorkerDb.saved():
		callers.append(worker.id)
	callers.append_array(REGULARS)
	return callers


static func caller_line(id: StringName) -> String:
	return TranslationServer.translate(StringName("CALL_" + String(id).to_upper()))


func _eat_names() -> void:
	taken = slots_to_take()
	var gone: Array[StringName] = taken.duplicate()
	gone.append(&"special")
	while taken.size() < CALLS_LEAST:
		taken.push_front(&"")
	EventBus.names_eaten.emit(gone)
	_callers = callers_tonight()


func _call_name() -> void:
	if taken.is_empty() or target == null or not is_instance_valid(target):
		return
	var light: NameCall = NameCall.new()
	light.slot = taken[0]
	light.life = _bd.call_time
	light.heard.connect(_on_name_heard)
	get_parent().add_child(light)
	light.global_position = _call_spot()
	WorldText.over(light, caller_line(_callers[0]), CALL_COLOR, minf(_bd.call_time, 5.0))
	EventBus.sfx_requested.emit(&"name_whisper")
	MarenHint.once(target, &"hint_breath_calls", &"MAREN_BREATH_CALLS")


## Free floor on the far side of Maren from the Breath, a few steps away.
func _call_spot() -> Vector2:
	var free: Rect2 = arena.grow(-40.0) if arena.has_area() else Rect2(global_position - Vector2(200, 100), Vector2(400, 200))
	var best: Vector2 = free.get_center()
	var most: float = -INF
	for i: int in 14:
		var at: Vector2 = Vector2(_rng.randf_range(free.position.x, free.end.x), _rng.randf_range(free.position.y, free.end.y))
		var worth: float = minf(at.distance_to(global_position), 150.0) - absf(at.distance_to(target.global_position) - 90.0)
		if worth > most:
			most = worth
			best = at
	return best


func _on_name_heard(slot: StringName) -> void:
	if taken.is_empty() or phase != 2:
		return
	taken.pop_front()
	_callers.append(_callers.pop_front())
	_give_back(slot)
	var maren: Player = target as Player
	if maren != null:
		maren.get_health().heal(_bd.call_heal)
	GameState.add_warmth(_bd.call_warmth)
	_call_left = maxf(_call_left, _bd.call_every * 0.5)
	if crack != null:
		crack.add(_bd.call_crack)
	_health.take_damage(int(_health.max_health * _bd.call_health_share))


func _give_back(slot: StringName) -> void:
	if slot != &"":
		EventBus.name_returned.emit(slot)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	if Vfx.enabled():
		Vfx.flash_light(get_parent(), global_position + Vector2(0, -40), Vfx.FIRE_YELLOW, 150.0, 1.3, 0.6)


# --- phases ---------------------------------------------------------------------------------------------

func _enter_phase(number: int) -> void:
	_memory_index = -1
	_memory_left = 0.0
	WarmSpot.renew_all(get_tree())
	EventBus.music_requested.emit(StringName("breath_%d" % number))
	match number:
		2:
			_eat_names()
			_call_left = 2.5
		3:
			_quiet_field()
			_figure.show_figure(&"")
			hungry = true
			memory = &""
			remove_from_group(FightCamera.BOSS_GROUP)
			_hurtbox.start_invulnerability(INF)
			EventBus.fire_share_changed.emit(-1, _bd.pieces)
			_call_the_rest()


## The whole room upstairs at once, one after the other; the last name is Maren's own, and it is not
## called from upstairs.
func _call_the_rest() -> void:
	var wait: float = 0.3
	for slot: StringName in taken:
		var who: StringName = _callers.pop_front()
		_callers.append(who)
		get_tree().create_timer(wait, false).timeout.connect(func() -> void:
			if is_inside_tree():
				_give_back(slot)
				EventBus.maren_spoke.emit(caller_line(who), 1.5))
		wait += 0.75
	taken.clear()
	get_tree().create_timer(wait + 0.6, false).timeout.connect(func() -> void:
		if is_inside_tree():
			_last_name())


func _last_name() -> void:
	_give_back(&"special")
	var at: Node2D = Node2D.new()
	get_parent().add_child(at)
	at.global_position = seat if seat != Vector2.INF else global_position
	WorldText.over(at, tr(&"CALL_YSOLDE"), CALL_COLOR, 4.0, false, 18.0)
	at.create_tween().tween_callback(at.queue_free).set_delay(4.2)
	_offer = WorldProp.make_interactable(self, SHARE_REACH, &"PROMPT_SHARE_FIRE")
	_offer.interacted.connect(_begin_share)
	EventBus.fire_share_changed.emit(0, _bd.pieces)
	add_child(ShareRing.around(self, SHARE_REACH))


# --- only hungry ------------------------------------------------------------------------------------------

func _go_hungry(delta: float) -> void:
	_flash_time_left = 0.0
	_sprite.modulate = Color.WHITE
	var share: float = float(shared) / _bd.pieces
	_sprite.scale = Vector2.ONE * lerpf(1.0, 0.34, share)
	if _sharing >= 0.0:
		velocity = Vector2.ZERO
		_sharing += delta
		if _giver == null or not is_instance_valid(_giver) or _giver.is_dead():
			_sharing = -1.0
		elif _sharing >= _bd.share_time:
			_sharing = -1.0
			_share_one()
		return
	var goal: Vector2 = seat + SEAT_GAP if seat != Vector2.INF else global_position
	var gap: Vector2 = goal - global_position
	velocity = gap.normalized() * _bd.hungry_speed if gap.length() > 3.0 and _offer != null else Vector2.ZERO
	move_and_slide()


## Maren has the flame to herself for a moment: it bends down to her hands.
func _begin_share(actor: Node2D) -> void:
	if _sharing >= 0.0 or shared >= _bd.pieces:
		return
	_giver = actor as Player
	_sharing = 0.0
	_giver.hold_for_skill(_bd.share_time)
	EventBus.sfx_requested.emit(&"warm_spread")


func _share_one() -> void:
	shared += 1
	_giver.release_skill_hold()
	var piece: FirePiece = FirePiece.new()
	var number: int = shared
	piece.gone.connect(func() -> void: EventBus.fire_shared.emit(number))
	get_parent().add_child(piece)
	piece.global_position = _giver.global_position
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.fire_share_changed.emit(shared, _bd.pieces)
	if shared < _bd.pieces:
		return
	_offer.enabled = false
	EventBus.interactable_unavailable.emit(_offer)
	remove_from_group(&"enemies")
	EventBus.boss_fight_ended.emit(true)
	get_tree().create_timer(FirePiece.TIME + FAREWELL_TIME, false).timeout.connect(func() -> void:
		if is_inside_tree():
			shared_out.emit())


func get_piece_count() -> int:
	return _bd.pieces


func is_hungry() -> bool:
	return hungry


## Where Maren can share it now (bot): false while names are still being called.
func can_be_shared() -> bool:
	return _offer != null and _sharing < 0.0 and shared < _bd.pieces


func _quiet_field() -> void:
	super._quiet_field()
	for group: StringName in [&"flame_rings", &"ash_glyphs", &"ash_waves", &"danger_spots", &"name_calls", &"breath_things"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			node.queue_free()


func _update_tint() -> void:
	super._update_tint()
	if _sprite.modulate == PHASE2_COLOR:
		_sprite.modulate = Color.WHITE
	EnemyRim.body_of(self).self_modulate = BODY_DIM
