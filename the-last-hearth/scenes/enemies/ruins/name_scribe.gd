class_name NameScribe
extends RuinsMiniBoss
## Mini-boss of the Hearthkeepers' Hall, room V3-14 (C6, rebuilt in D3): the Name-Scribe. He writes
## down whatever he sees, and what is written he can use: he looks at Maren, her weapon appears on the
## open page over his head (InkPage), and for PAGE_TIME he strikes with it. A skill she uses goes on
## the page as well. Change weapon and the page is wrong: the ink runs, he is thrown off (each time
## less). So the page is also the warning of how he will fight next.
## His own: six quills · letters of ash · a stroke across her name (violet) · steps away when crowded ·
## reads the great letter aloud (hit the book). Phase 2: copies of himself without a shadow.

const WEAPONS: Array[StringName] = [&"rusty_pickaxe", &"kitchen_cleaver", &"smith_hammer", &"woodcutter_axe"]
const PAGE_TIME: float = 15.0
const SPOILED_CRACK: float = 75.0
const LETTER_SPREAD: float = 46.0
const LETTER_RADIUS: float = 23.0
const LETTER_DELAY: float = 0.95
const WARMTH_LOSS: int = 10
const READ_TIME: float = 3.0
const COPIES: int = 2
const COPY_DISTANCE: float = 92.0
const DASH_SPEED: float = 360.0
const SEEN_SKILL_FOR: float = 9.0

## The weapon on the page (&"" = blank) and the kind of the skill he saw (-1 = none).
var page: StringName = &""
var page_skill: int = -1
var book: ScribeBook = null
var blast: RoomBlast = null

var _page_left: float = 0.0
var _seen_skill: int = -1
var _seen_skill_left: float = 0.0
var _sheet: InkPage = null


func _ready() -> void:
	super._ready()
	glint.position = Vector2(0.0, -40.0)
	moves.stand_at = 92.0
	moves.breath = 0.4
	_sheet = InkPage.new()
	_sheet.position = Vector2(0, -74)
	add_child(_sheet)
	EventBus.weapon_equipped.connect(_on_weapon_changed)
	EventBus.skill_used.connect(_on_skill_seen)


func _make_moves() -> Array[EnemyMove]:
	var pick: Callable = _copying.bind(&"rusty_pickaxe")
	var knife: Callable = _copying.bind(&"kitchen_cleaver")
	var hammer: Callable = _copying.bind(&"smith_hammer")
	var axe: Callable = _copying.bind(&"woodcutter_axe")
	return [
		EnemyMove.make(&"write", 0.85, 0.2, 0.3).near(0.0, 400.0).weighs(9.0, 4.0, 1).quiet().sounds(&"name_whisper").strikes(_write_page) \
				.when(func(_read: MarenRead) -> float: return 1.0 if page == &"" else 0.0),
		EnemyMove.make(&"quills", 0.55, 0.14, 0.7).near(0.0, 46.0).arc(48.0, 70.0).hurts(1, 210.0).weighs(1.6, 2.0, 1),
		EnemyMove.make(&"letters", 0.7, 0.1, 0.6).near(40.0, 300.0).weighs(1.7, 3.6, 1).blind().sounds(&"thrower_aim").strikes(_write_letters),
		EnemyMove.make(&"strike_name", 0.95, 0.16, 0.9).near(20.0, 170.0).lane(180.0, 12.0).hurts(1, 120.0).weighs(0.9, 6.0, 1).unblockable().aims(0.6).sounds(&"name_whisper").strikes(_strike_name) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.8),
		EnemyMove.make(&"step_away", 0.4, 0.1, 0.15).near(0.0, 44.0).weighs(1.6, 6.0, 1).quiet().sounds(&"wisp_puff").strikes(_step_away) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.swinging else 0.7),
		# --- her pickaxe: a lunge, then the head comes down
		EnemyMove.make(&"ink_pick", 0.58, 0.28, 0.06).near(30.0, 130.0).lane(DASH_SPEED * 0.28, 9.0).hurts(1, 120.0).weighs(3.4, 2.4, 2).aims(0.65).when(pick).runs(_ink_dash).then(&"ink_pick_down"),
		EnemyMove.make(&"ink_pick_down", 0.5, 0.14, 0.85).near(INF, INF).circle(27.0, 28.0).hurts(2, 180.0).aims(0.5).strikes(_ink_blow),
		# --- her cleaver: three knives, or three cuts
		EnemyMove.make(&"ink_knives", 0.55, 0.1, 0.6).near(50.0, 260.0).weighs(3.2, 2.6, 2).aims(0.7).sounds(&"thrower_aim").when(knife).strikes(_ink_knives),
		EnemyMove.make(&"ink_cut", 0.42, 0.1, 0.05).near(0.0, 48.0).arc(42.0, 50.0).hurts(1, 80.0).weighs(3.4, 1.6, 2).when(knife).strikes(_ink_blow).then(&"ink_cut_again"),
		EnemyMove.make(&"ink_cut_again", 0.32, 0.1, 0.75).near(INF, INF).arc(46.0, 50.0).hurts(1, 190.0).strikes(_ink_blow),
		# --- her hammer: slow, and the floor breaks in front of it
		EnemyMove.make(&"ink_slam", 0.9, 0.16, 1.05).near(0.0, 90.0).circle(36.0, 26.0).hurts(2, 260.0).weighs(3.4, 2.0, 2).aims(0.6).sounds(&"boss_slam_windup").when(hammer).strikes(_ink_slam),
		# --- her axe: round, and round again
		EnemyMove.make(&"ink_spin", 0.62, 0.18, 0.06).near(0.0, 62.0).circle(54.0).hurts(1, 150.0).weighs(3.4, 2.0, 2).sounds(&"boss_sweep_windup").when(axe).strikes(_ink_blow).then(&"ink_spin_again"),
		EnemyMove.make(&"ink_spin_again", 0.42, 0.18, 0.9).near(INF, INF).circle(66.0).hurts(1, 230.0).strikes(_ink_blow),
		# --- her skills, by what they are for
		EnemyMove.make(&"ink_step", 0.5, 0.4, 0.5).near(40.0, 200.0).lane(DASH_SPEED * 0.4, 10.0).hurts(1, 160.0).weighs(4.0, 4.0, 1).aims(0.6).when(_knows.bind(SkillData.Kind.MOVE)).runs(_ink_dash),
		EnemyMove.make(&"ink_burst", 0.85, 0.16, 0.8).near(0.0, 74.0).circle(68.0).hurts(1, 240.0).weighs(4.0, 4.0, 1).when(_knows.bind(SkillData.Kind.COMBAT)).strikes(_ink_burst),
		EnemyMove.make(&"ink_embers", 0.75, 0.1, 0.7).near(40.0, 300.0).weighs(4.0, 4.0, 1).blind().sounds(&"wisp_spit").when(_knows.bind(SkillData.Kind.SPELL)).strikes(_ink_embers),
		# --- phases
		EnemyMove.make(&"split", 0.7, 0.1, 0.4).near(0.0, 400.0).weighs(1.5, 14.0, 1).quiet().sounds(&"wisp_split").strikes(_split) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 2 and get_copies().is_empty() else 0.0),
		EnemyMove.make(&"read_aloud", 0.6, READ_TIME, 1.2).near(0.0, 400.0).weighs(1.5, 20.0, 1).quiet().sounds(&"name_whisper").strikes(_begin_reading).finishes(_drop_book) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 2 else 0.0),
	]


func art_action() -> StringName:
	return &"read" if get_move() in [&"read_aloud", &"write"] and state in [State.WINDUP, State.ATTACK] else &""


func is_reading() -> bool:
	return book != null and is_instance_valid(book)


func _on_phase() -> void:
	moves.tempo = 0.92 if rage.phase == 2 else 0.85
	moves.queue(&"split" if rage.phase == 2 else &"read_aloud")


# --- the page -----------------------------------------------------------------------------------------

func _copying(_read: MarenRead, weapon: StringName) -> float:
	return 1.0 if page == weapon else 0.0


func _knows(_read: MarenRead, kind: SkillData.Kind) -> float:
	return 1.0 if page_skill == kind else 0.0


func _write_page() -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	page = weapon.id if weapon != null and weapon.id in WEAPONS else &"rusty_pickaxe"
	page_skill = _seen_skill if _seen_skill_left > 0.0 else -1
	_page_left = PAGE_TIME
	_sheet.write(weapon.icon if weapon != null else null, page_skill)
	EventBus.sfx_requested.emit(&"name_whisper")
	MarenHint.once(target, &"hint_scribe_page", &"MAREN_HINT_SCRIBE_PAGE")


func _on_skill_seen(slot: int, _cooldown: float) -> void:
	var skill: SkillData = GameState.skills.get_equipped(slot)
	if skill != null:
		_seen_skill = skill.kind
		_seen_skill_left = SEEN_SKILL_FOR


## What he wrote is no longer true: the ink runs down his sleeves.
func _on_weapon_changed(weapon: WeaponData) -> void:
	if page == &"" or weapon == null or weapon.id == page or is_dead() or kneeling or state == State.IDLE:
		return
	_blot()
	if is_shattered():
		return
	WorldText.over(self, tr(&"SCRIBE_BLOTTED"), PROMPT_COLOR, 1.3)
	var worth: float = crack.habits.factor(&"swap") if crack != null else 1.0
	if worth > 0.0:
		interrupt_attack(0.9 * worth)
	add_crack(SPOILED_CRACK, &"swap")


func _blot() -> void:
	page = &""
	page_skill = -1
	_page_left = 0.0
	_sheet.blot()


func _physics_process(delta: float) -> void:
	_seen_skill_left -= delta
	if page != &"":
		_page_left -= delta
		if _page_left <= 0.0 and state == State.CHASE:
			_blot()
	super._physics_process(delta)


# --- with her own weapons --------------------------------------------------------------------------------

func _ink_dash(_delta: float) -> void:
	velocity = moves.aim * DASH_SPEED
	moves.hit_touching(14.0)
	if is_on_wall():
		moves.finish()


func _ink_blow() -> void:
	moves.land_shape()
	_sheet.swing(self, moves.aim)
	EventBus.sfx_requested.emit(&"boss_sweep")


func _ink_knives() -> void:
	_sheet.swing(self, moves.aim)
	for i: int in 3:
		var way: Vector2 = moves.aim.rotated((i - 1) * 0.3)
		var lane: LaneStrike = LaneStrike.across(self, global_position + way * 125.0, way, 230.0, 0.45, &"shade")
		lane.half_width = 6.0
		lane.sound = &"boss_sweep"


func _ink_slam() -> void:
	moves.land_shape()
	_sheet.swing(self, moves.aim)
	EventBus.sfx_requested.emit(&"boss_slam")
	EventBus.screen_shake_requested.emit(0.45)
	var lane: LaneStrike = LaneStrike.across(self, global_position + moves.aim * 135.0, moves.aim, 170.0, 0.4, &"shade")
	lane.half_width = 9.0
	lane.sound = &"ground_slam"


func _ink_burst() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"wisp_burst")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 70.0)


func _ink_embers() -> void:
	if not _has_target():
		return
	for i: int in 4:
		var at: Vector2 = target.global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 3.0) * 42.0)
		LobbedEmber.throw_at(self, global_position + Vector2(0, -44), at, 14.0, 0.7 + 0.15 * i, 0.8)


# --- his own ------------------------------------------------------------------------------------------------

## One letter where she stands and one on either side of the way she is going; from phase 2 one of the
## side letters is false (grey, silent) and shows which way is open.
func _write_letters() -> void:
	if not _has_target():
		return
	var going: Vector2 = (target as CharacterBody2D).velocity.limit_length(1.0) if target is CharacterBody2D else Vector2.ZERO
	if going == Vector2.ZERO:
		going = moves.aim.orthogonal()
	var false_one: int = randi_range(1, 2) if is_raging() else 2
	for i: int in 3:
		if i == 2 and not is_raging():
			break
		var letter: AshGlyph = AshGlyph.new()
		letter.radius = LETTER_RADIUS
		letter.delay = LETTER_DELAY * moves.tempo
		letter.damage = data.attack_damage
		letter.warmth_loss = WARMTH_LOSS
		letter.is_real = i != false_one
		letter.player = target
		get_parent().add_child(letter)
		letter.global_position = target.global_position + going * LETTER_SPREAD * ([0.0, 1.0, -1.0] as Array[float])[i]
	EventBus.sfx_requested.emit(&"name_whisper")


func _strike_name() -> void:
	if moves.land_shape():
		GameState.spend_warmth(mini(GameState.get_warmth(), 20))
	InkSplash.line(get_parent(), global_position + moves.aim * 16.0, global_position + moves.aim * 180.0)
	EventBus.sfx_requested.emit(&"boss_sweep")


func _step_away() -> void:
	if not _has_target():
		return
	var away: float = target.global_position.angle_to_point(global_position) + randf_range(-0.9, 0.9)
	CombatFx.ash_burst(get_parent(), global_position, 8.0)
	global_position = FreeSpot.near(self, target.global_position, target.global_position + Vector2.from_angle(away) * COPY_DISTANCE)
	reset_physics_interpolation()
	CombatFx.ash_burst(get_parent(), global_position, 8.0)


## The whole room is one great letter except four rounds. The book in his hands is the way to stop it.
func _begin_reading() -> void:
	book = ScribeBook.new()
	book.hits_needed = _md.hits_needed
	add_child(book)
	book.position = Vector2(0, -20)
	book.broken.connect(func() -> void: _book_down.call_deferred())
	blast = RoomBlast.new()
	blast.delay = READ_TIME - 0.1
	blast.damage = _md.special_damage
	blast.player = target
	get_parent().add_child(blast)
	blast.spread_from(self, target.global_position)
	WorldText.over(self, tr(&"SCRIBE_BOOK_PROMPT"), PROMPT_COLOR, READ_TIME, true)
	MarenHint.once(target, &"hint_scribe_book", &"MAREN_HINT_SCRIBE")


func _book_down() -> void:
	if not is_reading():
		return
	for node: Node in get_tree().get_nodes_in_group(&"ash_glyphs"):
		node.queue_free()
	_cancel_attack()
	_blot()
	interrupt_attack(1.2)
	if not is_shattered():
		_change_state(State.HURT)
		_hold_left = 1.2
	add_crack(SPOILED_CRACK * 1.4, &"book")


func _drop_book() -> void:
	if is_reading():
		book.queue_free()
	book = null
	if _alive(blast) and (state != State.ATTACK or _state_time < READ_TIME - 0.15):
		blast.fade()
	blast = null


func _cancel_attack() -> void:
	super._cancel_attack()
	_drop_book()


# --- copies ---------------------------------------------------------------------------------------------------

## Copies still standing (a tree group, so freed ones drop out by themselves, BUG-002).
func get_copies() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"scribe_copies") if is_inside_tree() else []


## He and his copies come up at even steps round Maren; which one is real changes every time.
func _split() -> void:
	if not _has_target():
		return
	var start: float = randf() * TAU
	for i: int in COPIES + 1:
		var at: Vector2 = FreeSpot.near(self, target.global_position, target.global_position + Vector2.from_angle(start + TAU * float(i) / float(COPIES + 1)) * COPY_DISTANCE)
		CombatFx.ash_burst(get_parent(), at, 8.0)
		if i == 0:
			global_position = at
			reset_physics_interpolation()
			continue
		var copy: ScribeCopy = ScribeCopy.new()
		copy.original = self
		copy.player = target
		get_parent().add_child(copy)
		copy.global_position = at
	MarenHint.once(target, &"hint_scribe_shadow", &"MAREN_HINT_SHADOW")


# --- the end ----------------------------------------------------------------------------------------------------

func _quiet_field() -> void:
	super._quiet_field()
	for copy: Node in get_copies():
		(copy as ScribeCopy).pop()
	for node: Node in get_tree().get_nodes_in_group(&"ash_glyphs"):
		node.queue_free()
	_sheet.blot()


## The names he kept go back where they belong: page after page leaves the book, upward.
func _farewell() -> void:
	FreedPages.rise(get_parent(), global_position + Vector2(0, -24), 26)
	super._farewell()
