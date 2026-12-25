class_name LampSnuffer
extends Enemy
## Mini-boss of the Ash Road, room R2-10 (D2, COMBAT_V2.md §8.6): the last lamplighter. The people
## who followed his lamps never came home, so he puts them out.
## Four lamp posts stand round the court. A corner whose lamp is out is his: he walks into the dark
## there and steps out of another. Maren lights a post by hand (E, free). All four burning at once:
## he covers his face, open for a moment, worth less each time (HabitMemory "lamps").
## Moves: pole sweep · thrust · crook that drags her in, then the sweep · snuffs a lamp (or the floor
## before him) · throws a dead lantern full of oil · steps through the dark · bell over her (violet) ·
## fake thrust. Phase 2: blackout, three strikes out of three corners. Phase 3: the long night, dead
## lanterns rain and the brands that follow them.

signal exposed

const THRUST: float = 88.0
const CROOK: float = 118.0
const POSTS: Array[Vector2] = [Vector2(-168, -40), Vector2(168, -40), Vector2(-168, 72), Vector2(168, 72)]
const EXPOSE_CRACK: float = 95.0
const EXPOSE_TIME: float = 1.7
const DARK_GUARD: float = 0.07
const DARK_REACH: float = 62.0
const HAND_OFFSET: Vector2 = Vector2(8, -44)
const RAIN_COUNT: int = 6
const RAIN_EVERY: float = 0.42
const HINT_FLAG: StringName = &"hint_snuffer_lamps"
const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.45)
const FAST: float = 0.86

var rage: MiniBossRage = null
var posts: Array[LampPost] = []

var _md: MiniBossData = null
var _to_snuff: LampPost = null
var _strikes_left: int = 0
var _strike_wait: float = 0.0
var _rain_left: int = 0
var _rain_wait: float = 0.0


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("LampSnuffer needs MiniBossData.")
		return
	glint.position = HAND_OFFSET
	moves.stand_at = 66.0
	moves.breath = 0.7
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func art_action() -> StringName:
	if state == State.WINDUP and moves.current != null:
		if moves.current.id in [&"oil_lantern", &"long_night"]:
			return &"lob"
		if moves.current.id in [&"snuff", &"smother", &"blackout"]:
			return &"snuff"
	return &""


func _on_phase() -> void:
	moves.tempo = FAST
	moves.queue(&"blackout" if rage.phase == 2 else &"long_night")


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"sweep", 0.62, 0.16, 0.75).near(0.0, 52.0).arc(54.0, 78.0).hurts(1, 190.0).weighs(3.0, 0.8).sounds(&"boss_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"thrust", 0.55, 0.12, 0.6).near(40.0, THRUST).lane(THRUST, 7.0).hurts(1, 160.0).weighs(2.6, 0.8).aims(0.7).sounds(&"enemy_windup"),
		EnemyMove.make(&"crook", 0.7, 0.16, 0.12).near(66.0, CROOK).lane(CROOK, 6.0).hurts(1, -210.0).weighs(1.8, 4.0, 1).sounds(&"whip_windup") \
				.when(func(read: MarenRead) -> float: return 2.5 if read.eating or read.distance > 90.0 else 1.0).then(&"sweep_in"),
		EnemyMove.make(&"sweep_in", 0.45, 0.16, 0.8).near(INF, INF).arc(50.0, 78.0).hurts(1, 200.0).sounds(&"boss_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"snuff", 0.95, 0.2, 0.7).near(0.0, 400.0).circle(24.0, 26.0).hurts(1, 120.0).weighs(3.4, 4.5, 1).blind().aims(0.0).sounds(&"lantern_snuff") \
				.when(_snuff_worth).begins(_walk_to_lamp).strikes(_snuff),
		EnemyMove.make(&"oil_lantern", 0.6, 0.05, 0.6).near(50.0, 240.0).weighs(1.6, 3.5, 1).blind().sounds(&"thrower_aim") \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_tree().get_nodes_in_group(RoomTrap.GROUP).size() < 5 else 0.0).strikes(_throw_lantern),
		EnemyMove.make(&"dark_step", 0.4, 0.1, 0.06).near(0.0, 400.0).weighs(1.7, 5.5, 1).blind().sounds(&"wisp_puff") \
				.when(func(read: MarenRead) -> float: return 0.0 if _dark_posts().is_empty() else (2.5 if read.distance > 110.0 or read.guarding > 0.6 else 1.0)) \
				.winds(_fade).strikes(_step_out).finishes(_unfade).then(&"thrust"),
		EnemyMove.make(&"smother", 0.95, 0.14, 0.95).near(0.0, 60.0).circle(26.0, 34.0).hurts(1, 60.0).weighs(0.9, 6.0, 1).unblockable().aims(0.6) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.8).strikes(_smother),
		EnemyMove.make(&"fake_thrust", 0.42, 0.0, 0.3).near(40.0, THRUST).lane(THRUST, 7.0).weighs(0.6, 6.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6),
		EnemyMove.make(&"blackout", 1.1, 4.2, 1.3).near(0.0, 400.0).weighs(1.6, 17.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0) \
				.strikes(_blackout).runs(_strike_from_corners).finishes(_unfade),
		EnemyMove.make(&"long_night", 1.0, RAIN_COUNT * RAIN_EVERY + 0.4, 1.5).near(0.0, 400.0).weighs(1.6, 19.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0) \
				.strikes(func() -> void:
					_rain_left = RAIN_COUNT
					_rain_wait = 0.0).runs(_rain),
	]


## The name of the move he is making (bot, reports).
func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func is_feinting() -> bool:
	return _feint


func _physics_process(delta: float) -> void:
	if posts.is_empty() and state != State.IDLE and state != State.DEAD and is_inside_tree():
		_plant_posts()
	super._physics_process(delta)


# --- the four lamps --------------------------------------------------------------------------------

func _plant_posts() -> void:
	for i: int in POSTS.size():
		var post: LampPost = LampPost.plant(self, home_position + POSTS[i], i % 3 == 0)
		post.lit.connect(_on_lamp_lit)
		posts.append(post)
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_LAMPS")


## Posts still standing (freed ones dropped first, BUG-002).
func get_posts() -> Array[LampPost]:
	var found: Array[LampPost] = []
	for post: Variant in posts:
		if is_instance_valid(post) and not (post as Node).is_queued_for_deletion():
			found.append(post as LampPost)
	return found


func _dark_posts() -> Array[LampPost]:
	return get_posts().filter(func(post: LampPost) -> bool: return not post.is_lit)


func _lit_posts() -> Array[LampPost]:
	return get_posts().filter(func(post: LampPost) -> bool: return post.is_lit)


## The dark is a coat: each lamp that is out takes a little off every blow.
func _damage_factor() -> float:
	return super._damage_factor() * (1.0 - DARK_GUARD * _dark_posts().size())


func _on_lamp_lit() -> void:
	if state == State.DEAD or kneeling or not _dark_posts().is_empty():
		return
	expose()


## All four burn: he cannot look.
func expose() -> void:
	var worth: float = crack.habits.factor(&"lamps") if crack != null else 1.0
	exposed.emit()
	EventBus.sfx_requested.emit(&"puzzle_solved")
	WorldText.over(self, tr(&"SNUFFER_EXPOSED"), PROMPT_COLOR, 1.4)
	_cancel_attack()
	if crack != null and crack.add(EXPOSE_CRACK, &"lamps"):
		return
	if worth > 0.0 and not is_shattered():
		stun(EXPOSE_TIME * worth, true)


# --- moves -----------------------------------------------------------------------------------------

func _sweep() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")


func _snuff_worth(read: MarenRead) -> float:
	var burning: int = _lit_posts().size()
	if burning == 0:
		return 1.0 if read.distance < 46.0 else 0.0
	return [0.0, 0.8, 1.2, 2.6, 4.0][mini(burning, 4)]


## The burning lamp nearest to him is what he wants; none: the floor before him.
func _walk_to_lamp() -> void:
	_to_snuff = null
	var burning: Array[LampPost] = _lit_posts()
	if burning.is_empty():
		return
	burning.sort_custom(func(a: LampPost, b: LampPost) -> bool: return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
	_to_snuff = burning[0]
	var away: Vector2 = _to_snuff.global_position.direction_to(home_position)
	if _to_snuff.global_position.distance_to(global_position) > 40.0:
		_blink_to(_to_snuff.global_position + away * 26.0)
	moves.aim = global_position.direction_to(_to_snuff.global_position)
	face(moves.aim)


func _snuff() -> void:
	moves.land_shape()
	if _to_snuff != null and is_instance_valid(_to_snuff):
		_to_snuff.put_out()
	elif Vfx.enabled():
		SkillFx.smoke(get_parent(), global_position + moves.aim * 26.0, 24.0)
	EventBus.sfx_requested.emit(&"boss_slam")
	_to_snuff = null


func _throw_lantern() -> void:
	if target == null or not is_instance_valid(target):
		return
	var at: Vector2 = target.global_position
	OilFlask.throw_at(self, global_position + HAND_OFFSET, at, 24.0, 0.8)
	# In phase 2 the brand follows the oil.
	if rage.is_raging():
		get_tree().create_timer(0.75, false).timeout.connect(_follow_with_fire.bind(at))


func _follow_with_fire(at: Vector2) -> void:
	if state != State.DEAD and not kneeling and is_inside_tree():
		FireBrand.throw_at(self, global_position + HAND_OFFSET, at, 0.7)


func _fade(ratio: float) -> void:
	_sprite.self_modulate.a = 1.0 - ratio * 0.9


func _unfade() -> void:
	_sprite.self_modulate.a = 1.0


## Out of the dark lamp nearest to her, or behind her when that is far.
func _step_out() -> void:
	var dark: Array[LampPost] = _dark_posts()
	if dark.is_empty() or target == null or not is_instance_valid(target):
		return
	var from: LampPost = dark[0]
	for post: LampPost in dark:
		if post.global_position.distance_to(target.global_position) < from.global_position.distance_to(target.global_position):
			from = post
	var way: Vector2 = target.global_position.direction_to(from.global_position)
	var far: float = minf(from.global_position.distance_to(target.global_position), DARK_REACH)
	_blink_to(target.global_position + way * maxf(far, 34.0))
	face(global_position.direction_to(target.global_position))


func _blink_to(spot: Vector2) -> void:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 7.0
	if Vfx.enabled():
		SkillFx.smoke(get_parent(), global_position + Vector2(0, -16), 18.0)
	if not SummonSpot.is_free(get_world_2d().direct_space_state, spot, circle):
		spot = spot.lerp(home_position, 0.35)
	global_position = spot
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	if Vfx.enabled():
		SkillFx.smoke(get_parent(), global_position + Vector2(0, -16), 18.0)


## The bell comes down over her: what light she has with her goes too.
func _smother() -> void:
	if moves.land_shape():
		EventBus.sfx_requested.emit(&"lantern_snuff")
		GameState.spend_warmth(mini(GameState.get_warmth(), 20))
	if Vfx.enabled():
		SkillFx.smoke(get_parent(), global_position + moves.aim * 34.0, 26.0)


## Phase 2: every lamp goes out at once; then he comes out of the corners, one strike each, and every
## strike is drawn on the floor before it lands.
func _blackout() -> void:
	for post: LampPost in _lit_posts():
		post.put_out(3.4)
	EventBus.sfx_requested.emit(&"lantern_snuff")
	_strikes_left = 3 if rage.phase < 3 else 4
	_strike_wait = 0.3
	_hurtbox.start_invulnerability(0.6)


func _strike_from_corners(delta: float) -> void:
	_strike_wait -= delta
	_sprite.self_modulate.a = move_toward(_sprite.self_modulate.a, 0.35, delta * 3.0)
	if _strike_wait > 0.0 or _strikes_left <= 0 or target == null or not is_instance_valid(target):
		return
	var corners: Array[LampPost] = get_posts()
	if corners.is_empty():
		return
	var from: LampPost = corners[_strikes_left % corners.size()]
	_strikes_left -= 1
	_strike_wait = 0.95
	var way: Vector2 = from.global_position.direction_to(target.global_position)
	_blink_to(target.global_position - way * 96.0)
	face(way)
	_sprite.self_modulate.a = 1.0
	var lane: LaneStrike = LaneStrike.across(self, target.global_position, way, 230.0, 0.8, &"shade")
	lane.half_width = 9.0
	lane.sound = &"boss_sweep"
	glint.flash(false)


## Phase 3: dead lanterns come down round her, and the last one brings the fire.
func _rain(delta: float) -> void:
	_rain_wait -= delta
	if _rain_wait > 0.0 or _rain_left <= 0 or target == null or not is_instance_valid(target):
		return
	_rain_left -= 1
	_rain_wait = RAIN_EVERY
	var at: Vector2 = target.global_position + (Vector2.ZERO if _rain_left % 2 == 0 else Vector2.from_angle(randf() * TAU) * 44.0)
	OilFlask.throw_at(self, global_position + HAND_OFFSET, at, 21.0, 0.8)
	if _rain_left == 0:
		get_tree().create_timer(1.0, false).timeout.connect(_follow_with_fire.bind(at))


func _cancel_attack() -> void:
	super._cancel_attack()
	if _sprite != null:
		_unfade()


## On his knees: every lamp he put out takes its flame back by itself.
func _quiet_field() -> void:
	super._quiet_field()
	for node: Node in get_tree().get_nodes_in_group(RoomTrap.GROUP):
		if node is OilPuddle:
			node.queue_free()
	var turn: float = 0.3
	for post: LampPost in _dark_posts():
		get_tree().create_timer(turn, false).timeout.connect(func() -> void:
			if is_instance_valid(post):
				post.light(true))
		turn += 0.45
