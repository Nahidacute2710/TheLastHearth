class_name BlindLibrarian
extends RuinsMiniBoss
## Mini-boss of the Name Vault, room V4-12 (D3): the Blind Librarian. She does not see Maren, she
## hears her. Running, striking, dodging and skills are loud; standing still, or stepping slowly
## behind the guard, is not. All her blows go to where she last heard something (`_echo`).
## Five bells hang round the room. Struck, a bell is the loudest thing there is: she rushes it and
## stands with her back open. The third time she knows better.
## stave round · stave thrust · fan of cards · falling shelves · rush · taps the floor to listen ·
## hush (violet) · fake thrust. Phase 2: names come off the shelves (Living Pages), the shelves fall in
## pairs. Phase 3: three rushes, one after another, at every sound.

const PAGES: PackedScene = preload("res://scenes/enemies/ruins/living_pages.tscn")
const PAGE_GROUP: StringName = &"librarian_pages"
const BELLS: Array[Vector2] = [Vector2(-176, -58), Vector2(176, -58), Vector2(-176, 66), Vector2(176, 66), Vector2(0, -78)]
const LOUD_RANGE: float = 420.0
const STEP_RANGE: float = 170.0
## Slower than this she makes no sound (guard walk is half her speed).
const QUIET_SPEED: float = 52.0
const FORGETS_AFTER: float = 1.5
const TAP_RANGE: float = 132.0
const RUSH_SPEED: float = 300.0
const OPEN_BACK: float = 1.7
const BELL_CRACK: float = 80.0
const HUSH_WARMTH: int = 20

var bells: Array[LibraryBell] = []
## Seconds since she last heard Maren.
var silence: float = INF

var _echo: Node2D = null
var _maren: Node2D = null
var _to_bell: LibraryBell = null
var _open_left: float = 0.0


func _ready() -> void:
	super._ready()
	moves.stand_at = 60.0
	moves.breath = 0.85


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"stave_round", 0.62, 0.16, 0.7).near(0.0, 56.0).arc(58.0, 82.0).hurts(1, 210.0).weighs(3.0, 0.6).aims(0.3).sounds(&"boss_sweep_windup").strikes(_round).when(_hears),
		EnemyMove.make(&"stave_thrust", 0.55, 0.12, 0.6).near(34.0, 96.0).lane(96.0, 8.0).hurts(1, 180.0).weighs(2.5, 0.8).aims(0.5).when(_hears),
		EnemyMove.make(&"cards", 0.7, 0.1, 0.7).near(50.0, 260.0).weighs(2.0, 3.6, 1).aims(0.6).sounds(&"thrower_aim").strikes(_cards).when(_hears),
		EnemyMove.make(&"shelves", 0.9, 0.1, 0.8).near(0.0, 400.0).weighs(1.5, 7.0, 1).quiet().sounds(&"beam_crack").strikes(_shelves).when(_hears),
		EnemyMove.make(&"rush", 0.72, 0.8, 0.9).near(70.0, 300.0).lane(RUSH_SPEED * 0.8, 13.0).hurts(1, 260.0).weighs(1.7, 5.0, 1).aims(0.5).sounds(&"boss_charge_windup").runs(_rush).when(_hears).then(&""),
		EnemyMove.make(&"rush_again", 0.45, 0.7, 0.05).near(INF, INF).lane(RUSH_SPEED * 0.7, 13.0).hurts(1, 240.0).aims(0.6).sounds(&"boss_charge_windup").runs(_rush).then(&"rush_last"),
		EnemyMove.make(&"rush_last", 0.45, 0.8, 1.3).near(INF, INF).lane(RUSH_SPEED * 0.8, 13.0).hurts(1, 260.0).aims(0.6).sounds(&"boss_charge_windup").runs(_rush),
		EnemyMove.make(&"rush_storm", 0.8, 0.7, 0.05).near(0.0, 400.0).lane(RUSH_SPEED * 0.7, 13.0).hurts(1, 240.0).weighs(1.7, 15.0, 1).aims(0.6).sounds(&"boss_warning").runs(_rush) \
				.when(func(read: MarenRead) -> float: return _hears(read) if phase() >= 3 else 0.0).then(&"rush_again"),
		EnemyMove.make(&"to_bell", 0.55, 1.1, OPEN_BACK).near(INF, INF).aims(0.0).quiet().sounds(&"boss_charge_windup").runs(_rush_bell),
		EnemyMove.make(&"tap", 0.55, 0.5, 0.35).near(0.0, 400.0).weighs(2.4, 2.6, 2).quiet().sounds(&"lantern_snuff").strikes(_tap) \
				.when(func(_read: MarenRead) -> float: return 4.0 if silence > FORGETS_AFTER else 0.25),
		EnemyMove.make(&"blind_round", 0.75, 0.16, 0.8).near(0.0, 400.0).circle(64.0).hurts(1, 210.0).weighs(1.4, 5.0, 1).sounds(&"boss_sweep_windup").strikes(_round) \
				.when(func(_read: MarenRead) -> float: return 1.0 if silence > FORGETS_AFTER else 0.0),
		EnemyMove.make(&"hush", 1.0, 0.16, 0.95).near(0.0, 74.0).circle(72.0).hurts(1, 120.0).weighs(1.1, 8.0, 1).unblockable().sounds(&"name_whisper").strikes(_hush) \
				.when(func(read: MarenRead) -> float: return _hears(read) * (3.0 if _maren_guards() else 0.9)),
		EnemyMove.make(&"fake_thrust", 0.42, 0.0, 0.1).near(30.0, 96.0).lane(96.0, 8.0).weighs(0.6, 7.0, 1).fake().when(_hears).then(&"stave_round"),
		EnemyMove.make(&"call_names", 1.0, 0.1, 0.8).near(0.0, 400.0).weighs(1.6, _md.summon_interval, 1).quiet().sounds(&"boss_summon").strikes(_call_names) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 2 else 0.0),
	]


func art_action() -> StringName:
	match get_move():
		&"rush", &"rush_again", &"rush_last", &"rush_storm", &"to_bell":
			return &"rush" if state == State.ATTACK else &""
		&"cards", &"call_names":
			return &"cards" if state in [State.WINDUP, State.ATTACK] else &""
	return &""


func _on_phase() -> void:
	moves.tempo = 0.92 if rage.phase == 2 else 0.86
	moves.queue(&"call_names" if rage.phase == 2 else &"rush_storm")


# --- hearing ------------------------------------------------------------------------------------------

## Maren herself is never her target: the place of the last sound is.
func set_target(new_target: Node2D) -> void:
	if not new_target is Player:
		super.set_target(new_target)
		return
	_maren = new_target
	if _echo == null:
		_echo = Node2D.new()
		_echo.name = "Echo"
		_echo.top_level = true
		add_child(_echo)
		_echo.global_position = new_target.global_position
	super.set_target(_echo)


func can_see_target(_radius: float) -> bool:
	if _maren == null or not is_instance_valid(_maren) or not _maren.is_inside_tree() or (_maren.has_method(&"is_dead") and _maren.call(&"is_dead")):
		return false
	return not court.has_area() or court.has_point(_maren.global_position)


func hear(at: Vector2) -> void:
	silence = 0.0
	if _echo != null:
		_echo.global_position = at
	last_seen_position = at


func _hears(_read: MarenRead) -> float:
	return 1.0 if silence <= FORGETS_AFTER else 0.0


func _maren_guards() -> bool:
	var player: Player = _maren as Player
	return player != null and is_instance_valid(player) and player.get_guard().held_time > 0.6


## How far the sound she is making now carries (px); 0 = none.
static func loudness_of(maren: Player) -> float:
	if maren == null or maren.is_dead():
		return 0.0
	if maren.get_attack().is_swinging() or maren.time_since_dodge < 0.3:
		return LOUD_RANGE
	return STEP_RANGE if maren.velocity.length() > QUIET_SPEED else 0.0


func _physics_process(delta: float) -> void:
	if bells.is_empty() and state != State.IDLE and state != State.DEAD and is_inside_tree():
		_hang_bells()
	silence += delta
	_open_left = maxf(_open_left - delta, 0.0)
	if state != State.IDLE and _maren is Player and is_instance_valid(_maren) and not kneeling:
		if loudness_of(_maren as Player) >= _maren.global_position.distance_to(global_position):
			hear(_maren.global_position)
	super._physics_process(delta)
	queue_redraw()


func _notice_target() -> void:
	super._notice_target()
	hear(_maren.global_position if _maren != null else global_position)
	MarenHint.once(_maren, &"hint_librarian_ears", &"MAREN_HINT_LIBRARIAN")


## Being hit is a sound too.
func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	super._on_hurt(damage, knockback, source)
	if source != null and is_instance_valid(source) and not kneeling:
		hear(source.global_position)


# --- the bells ----------------------------------------------------------------------------------------

func _hang_bells() -> void:
	for spot: Vector2 in BELLS:
		var bell: LibraryBell = LibraryBell.new()
		get_parent().add_child(bell)
		bell.global_position = home_position + spot
		bell.rang.connect(_on_bell)
		bells.append(bell)


func get_bells() -> Array[LibraryBell]:
	var found: Array[LibraryBell] = []
	for bell: Variant in bells:
		if _alive(bell):
			found.append(bell as LibraryBell)
	return found


func _on_bell(bell: LibraryBell) -> void:
	if is_dead() or kneeling or is_shattered() or get_move() == &"to_bell":
		return
	if crack != null and crack.habits.is_wary(&"bell"):
		WorldText.over(self, tr(&"LIBRARIAN_WARY"), PROMPT_COLOR, 1.2)
		crack.habits.record(&"bell")
		return
	_to_bell = bell
	hear(bell.global_position)
	_cancel_attack()
	_change_state(State.CHASE)
	moves.queue(&"to_bell")


## At the bell: both hands on it, listening for the last of the sound, her back to the room.
func _rush_bell(_delta: float) -> void:
	if not _alive(_to_bell):
		moves.finish()
		return
	var gap: Vector2 = _to_bell.global_position + Vector2(0, 16) - global_position
	moves.aim = gap.normalized()
	face(moves.aim)
	velocity = moves.aim * RUSH_SPEED * 1.1
	if gap.length() <= 16.0 or _state_time >= moves.current.active - 0.02:
		velocity = Vector2.ZERO
		_to_bell.hold()
		_open_left = OPEN_BACK * (crack.habits.factor(&"bell") if crack != null else 1.0)
		moves.current.recover = maxf(_open_left, 0.4)
		WorldText.over(self, tr(&"LIBRARIAN_LISTENS"), PROMPT_COLOR, _open_left)
		moves.finish()
		add_crack(BELL_CRACK, &"bell")


func is_open() -> bool:
	return _open_left > 0.0


func _damage_factor() -> float:
	return super._damage_factor() * (1.35 if is_open() else 1.0)


# --- moves --------------------------------------------------------------------------------------------

func _round() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")


func _rush(_delta: float) -> void:
	velocity = moves.aim * RUSH_SPEED
	moves.hit_touching(15.0)
	if is_on_wall():
		EventBus.sfx_requested.emit(&"beetle_crash")
		moves.finish()


## Library cards, thin as knives, along five lines: the gaps are wide enough to stand in.
func _cards() -> void:
	var fan: int = 3 if phase() == 1 else 5
	for i: int in fan:
		var way: Vector2 = moves.aim.rotated((i - (fan - 1) * 0.5) * 0.36)
		var lane: LaneStrike = LaneStrike.across(self, global_position + way * 125.0, way, 230.0, 0.5, &"paper")
		lane.half_width = 6.0
		lane.sound = &"boss_sweep"


## Two shelves of names come down across the room (four from phase 2).
func _shelves() -> void:
	var at: Vector2 = _echo.global_position if _echo != null else global_position
	var pairs: int = 1 if phase() == 1 else 2
	for i: int in pairs:
		for upright: bool in [true, false]:
			var lane: LaneStrike = LaneStrike.across(self, at + Vector2(randf_range(-40.0, 40.0), randf_range(-24.0, 24.0)) * i, Vector2.DOWN if upright else Vector2.RIGHT, 190.0 if upright else 280.0, 0.95 + 0.35 * i, &"paper")
			lane.half_width = 11.0
			lane.sound = &"rock_fall"


## The stave on the floor: whatever stands within the ring as it goes by, she knows.
func _tap() -> void:
	ListeningRing.go(self, TAP_RANGE)
	if _maren != null and is_instance_valid(_maren) and _maren.global_position.distance_to(global_position) <= TAP_RANGE:
		get_tree().create_timer(0.4, false).timeout.connect(_after_tap)


func _after_tap() -> void:
	if not is_dead() and not kneeling and _maren != null and is_instance_valid(_maren) and _maren.global_position.distance_to(global_position) <= TAP_RANGE:
		hear(_maren.global_position)


## "Hush." The fire she carries goes quiet too.
func _hush() -> void:
	if moves.land_shape():
		GameState.spend_warmth(mini(GameState.get_warmth(), HUSH_WARMTH))
		SlowedSteps.on(_maren, 0.6, 1.6)
	EventBus.sfx_requested.emit(&"name_whisper")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 74.0)


func _call_names() -> void:
	var player_target: Node2D = target
	target = _maren
	_summon(PAGES, _md.summon_count, _md.summon_max, PAGE_GROUP)
	target = player_target


## The ear she turns to the room: a thin arc that points at what she heard last.
func _draw() -> void:
	if state in [State.DEAD, State.IDLE] or kneeling:
		return
	var known: bool = silence <= FORGETS_AFTER
	var way: Vector2 = global_position.direction_to(_echo.global_position) if _echo != null else _facing
	for i: int in 3:
		var beat: float = fposmod(_state_time * 1.4 + i / 3.0, 1.0)
		draw_arc(Vector2(0, -44) + way * (6.0 + beat * 10.0), 4.0 + beat * 5.0, way.angle() - 0.8, way.angle() + 0.8, 8, Color(PROMPT_COLOR if known else Vfx.SLATE, 0.8 * (1.0 - beat)), 1.0)


# --- the end --------------------------------------------------------------------------------------------

func _quiet_field() -> void:
	super._quiet_field()
	for lane: Node in get_tree().get_nodes_in_group(&"danger_spots"):
		if lane is LaneStrike:
			lane.queue_free()


## The bells ring by themselves, one after another, softly: every name on the shelves has been read.
func _farewell() -> void:
	var wait: float = 0.1
	for bell: LibraryBell in get_bells():
		bell.ring_softly(wait)
		wait += 0.35
	super._farewell()
