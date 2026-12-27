class_name ElderRoot
extends HollowRoot
## Mini-boss of the Sap Marsh, room R3-10 (D2, COMBAT_V2.md §8.6): the Elder Root, rooted, with
## somebody inside. Linnet the forest warden sat down here; the roots took the hollow place she left.
## Three heart roots stand round the room and feed it. One glows at a time: strike it and every root
## lets go for a breath, worth less each time (HabitMemory "heart"); miss it and two lines come.
## Moves: three bursts under her feet · two crossing root lines · the chasing line · whip · cage ·
## wall of roots with one gap · sap · grab (violet) · fake creak. Phase 2: the floor is a chessboard,
## then the other squares. Phase 3: the walls close in, one door left open.
## It falls: the roots open, Linnet is free and her name goes on the wall.

signal heart_struck
## Every lit heart ends struck (true) or missed (false).
signal heart_ended(struck: bool)

const HEART_OFFSETS: Array[Vector2] = [Vector2(-132, -30), Vector2(132, -30), Vector2(0, 84)]
const HEART_CRACK: float = 85.0
const HEART_STUN: float = 1.5
const PHASE2_WINDOW: float = 0.85
const PROMPT_COLOR: Color = Color(1.0, 0.8, 0.35)
const HINT_FLAG: StringName = &"hint_elder_heart"
const PRISONER: StringName = &"linnet"
const PRISONER_ART: String = "res://assets/characters/workers/chr_worker_linnet_v2_frames.tres"
const PRISONER_AT: Vector2 = Vector2(0, -50)
const FAR: float = 280.0
const COURT: Vector2 = Vector2(176, 82)
const FAST: float = 0.86
const SQUARE: float = 44.0
const WALL_STEP: float = 38.0
## D6: a breath after a blow that landed: the whip threw her, and the next burst came up under her
## feet while she still staggered. Two hurts for one mistake.
const EASE: float = 0.8

var rage: MiniBossRage = null
var hearts: Array = []

var _md: MiniBossData = null
var _lines: Array = []
var _heart_left: float = 0.0
var _heart_index: int = -1
var _window_left: float = 0.0
var _room_ready: bool = false
var _prompt: WorldText = null
var _beat: float = 0.0
var _beats: int = 0
var _freed_now: bool = false


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("ElderRoot needs MiniBossData.")
		return
	glint.position = Vector2(0.0, -40.0)
	moves.breath = 0.85
	_heart_left = _md.special_interval * 0.5
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func _on_phase() -> void:
	moves.tempo = FAST
	moves.queue(&"chessboard" if rage.phase == 2 else &"squeeze")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"burst", 0.45, 1.9, 0.7).near(0.0, FAR).weighs(2.2, 3.0, 1).strikes(_first_beat).runs(_bursts.bind(0.58, 3)),
		EnemyMove.make(&"root_line", 0.7, 0.1, 1.2).near(40.0, FAR).weighs(2.2, 2.5, 1).aims(0.0).begins(_cross_lines),
		EnemyMove.make(&"chase_line", 0.7, 0.1, 1.2).near(60.0, FAR).weighs(1.8, 4.0, 1).blind().strikes(func() -> void: _send_lines(2 if rage.is_raging() else 1)),
		EnemyMove.make(&"whip", 0.68, 0.16, 0.85).near(0.0, 70.0).arc(72.0, 80.0).hurts(1, 260.0).weighs(4.0, 1.4).sounds(&"whip_windup").strikes(_whip),
		EnemyMove.make(&"cage", 0.5, 0.1, 1.2).near(34.0, FAR).weighs(1.5, 6.0, 1) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.eating or read.just_dodged else 1.0).strikes(_cage),
		EnemyMove.make(&"wall", 0.6, 1.0, 1.0).near(40.0, FAR).weighs(1.8, 7.0, 1).blind().strikes(_wall),
		EnemyMove.make(&"spit_sap", 0.55, 0.05, 0.7).near(50.0, FAR).weighs(1.3, 6.0, 1).blind().sounds(&"wisp_spit").strikes(_spit_two),
		EnemyMove.make(&"grab", 0.95, 0.16, 1.1).near(0.0, 62.0).circle(56.0).hurts(1, 300.0).weighs(1.0, 6.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 1.0).strikes(_grab),
		EnemyMove.make(&"fake_creak", 0.5, 0.0, 0.3).near(0.0, 80.0).arc(72.0, 80.0).weighs(0.7, 7.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.7),
		EnemyMove.make(&"chessboard", 0.7, 3.2, 1.5).near(0.0, FAR).weighs(1.8, 14.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0).strikes(_first_beat).runs(_chessboard),
		EnemyMove.make(&"squeeze", 0.8, 4.2, 1.6).near(0.0, FAR).weighs(1.8, 18.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0).strikes(_first_beat).runs(_squeeze),
	]


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func is_feinting() -> bool:
	return _feint


func get_hearts() -> Array[HeartRoot]:
	var out: Array[HeartRoot] = []
	for heart: Variant in hearts:
		if is_instance_valid(heart) and not (heart as Node).is_queued_for_deletion():
			out.append(heart as HeartRoot)
	return out


func get_lit_heart() -> HeartRoot:
	for heart: HeartRoot in get_hearts():
		if heart.lit:
			return heart
	return null


## Root lines still running (freed ones dropped first, BUG-002).
func get_lines() -> Array[RootLine]:
	var out: Array[RootLine] = []
	for line: Variant in _lines:
		if is_instance_valid(line) and not (line as Node).is_queued_for_deletion():
			out.append(line as RootLine)
	_lines = out
	return out


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if not _room_ready and state != State.IDLE and is_inside_tree():
		_setup_hearts()
	if _room_ready and state != State.DEAD and state != State.IDLE and not is_shattered():
		_tick_hearts(delta)
	super._physics_process(delta)
	queue_redraw()


# --- moves -----------------------------------------------------------------------------------------

func _first_beat() -> void:
	_beat = 0.0
	_beats = 0


func _her() -> Vector2:
	return target.global_position if target != null and is_instance_valid(target) else global_position


## `count` bursts, each where she stands then: keep walking.
func _bursts(delta: float, every: float, count: int) -> void:
	_beat -= delta
	if _beat > 0.0 or _beats >= count:
		return
	_beat = every
	_beats += 1
	RootBurst.at(self, _her(), 23.0, 0.8, 1)


func _cross_lines() -> void:
	var her: Vector2 = _her()
	for turn: float in ([-0.55, 0.55] if not rage.is_raging() else [-0.8, 0.0, 0.8]):
		var lane: LaneStrike = LaneStrike.across(self, her, moves.aim.rotated(turn), 300.0, moves.windup_time() + 0.12 * absf(turn), &"root")
		lane.tied_to = moves.current
		lane.sound = &"root_burst"


func _whip() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"whip_snap")


func _spit_two() -> void:
	for i: int in 2:
		SapGlob.spit(self, global_position + Vector2(0, -40), _her() + Vector2.from_angle(randf() * TAU) * 34.0 * i, SAP_RADIUS)


## A fence of roots across the clearing, one gap in it, then the same fence one step further.
func _wall() -> void:
	var upright: bool = randf() < 0.5
	var along: Vector2 = Vector2.DOWN if upright else Vector2.RIGHT
	var step: Vector2 = Vector2.RIGHT if upright else Vector2.DOWN
	var her: Vector2 = _her()
	var side: float = 1.0 if randf() < 0.5 else -1.0
	for i: int in 3:
		var middle: Vector2 = her + step * side * WALL_STEP * (i - 1)
		var lane: LaneStrike = LaneStrike.across(self, middle, along, 190.0 if upright else 340.0, 0.8 + 0.4 * i, &"root")
		lane.half_width = 10.0
		lane.sound = &"root_burst"


func _grab() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"root_burst")
	for i: int in 8:
		SkillFx.rocks(get_parent(), global_position + Vector2.from_angle(TAU * i / 8.0) * 44.0, 1)


## Black squares, then white ones, then black again.
func _chessboard(delta: float) -> void:
	_beat -= delta
	if _beat > 0.0 or _beats >= 3:
		return
	_beat = 1.05
	var odd: int = _beats % 2
	_beats += 1
	for x: int in range(-4, 5):
		for y: int in range(-2, 3):
			if absi(x + y) % 2 == odd and not (x == 0 and y == 0):
				RootBurst.at(self, home_position + Vector2(x, y) * SQUARE, 21.0, 0.85, 1)


## Rings of roots, outside in; the open door moves on by one each time.
func _squeeze(delta: float) -> void:
	_beat -= delta
	if _beat > 0.0 or _beats >= 4:
		return
	_beat = 0.95
	var door: float = _her().angle_to_point(global_position) + PI
	var reach: Vector2 = COURT * (1.0 - 0.2 * _beats)
	_beats += 1
	var count: int = 18 - 3 * _beats
	for i: int in count:
		var angle: float = TAU * i / count
		if absf(angle_difference(angle, door + 0.8)) > 0.42:
			RootBurst.at(self, home_position + Vector2.from_angle(angle) * reach, 22.0, 0.95, 1)


func _send_lines(count: int) -> void:
	var toward: Vector2 = global_position.direction_to(_her())
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	for i: int in count:
		var line: RootLine = RootLine.new()
		line.target = target
		line.attacker = self
		line.damage = _md.special_damage
		line.direction = toward.rotated((float(i) - float(count - 1) * 0.5) * 0.7)
		get_parent().add_child(line)
		line.global_position = global_position + line.direction * 16.0
		_lines.append(line)


# --- the hearts ------------------------------------------------------------------------------------

func _ease_off(damage: int, _knockback: Vector2, _source: Node2D) -> void:
	if damage > 0 and state != State.DEAD:
		moves.let_up(EASE)


func _setup_hearts() -> void:
	_room_ready = true
	if target is Player and not (target as Player).get_hurtbox().hurt.is_connected(_ease_off):
		(target as Player).get_hurtbox().hurt.connect(_ease_off)
	for offset: Vector2 in HEART_OFFSETS.slice(0, _md.child_count):
		var heart: HeartRoot = HeartRoot.new()
		heart.elder = self
		get_parent().add_child(heart)
		heart.global_position = global_position + offset
		heart.broken.connect(_on_heart_struck)
		hearts.append(heart)


func _tick_hearts(delta: float) -> void:
	if _window_left > 0.0:
		_window_left -= delta
		if _window_left <= 0.0:
			_heart_missed()
		return
	_heart_left -= delta
	if _heart_left <= 0.0:
		_light_next_heart()


func _light_next_heart() -> void:
	var list: Array[HeartRoot] = get_hearts()
	if list.is_empty():
		return
	_heart_left = _md.special_interval
	_heart_index = (_heart_index + 1) % list.size()
	list[_heart_index].light()
	_window_left = _md.window_time * (PHASE2_WINDOW if rage.is_raging() else 1.0)
	EventBus.sfx_requested.emit(&"heart_glow")
	_prompt = WorldText.over(list[_heart_index], tr(&"ELDER_HEART_PROMPT"), PROMPT_COLOR, _window_left, true)
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_HEART")


func _on_heart_struck() -> void:
	_window_left = 0.0
	_clear_prompt()
	heart_struck.emit()
	heart_ended.emit(true)
	EventBus.sfx_requested.emit(&"root_retreat")
	for line: RootLine in get_lines():
		line.stop()
	if state == State.DEAD or is_shattered():
		return
	_cancel_attack()
	var worth: float = crack.habits.factor(&"heart") if crack != null else 1.0
	if crack != null and crack.add(HEART_CRACK, &"heart"):
		return
	if worth > 0.0 and not is_shattered():
		stun(HEART_STUN * worth, true)


func _heart_missed() -> void:
	_clear_prompt()
	var heart: HeartRoot = get_lit_heart()
	if heart != null:
		heart.darken()
	heart_ended.emit(false)
	EventBus.sfx_requested.emit(&"root_creak")
	if state != State.DEAD and state != State.STUNNED:
		_send_lines(2)


func _clear_prompt() -> void:
	if _prompt != null and is_instance_valid(_prompt):
		_prompt.queue_free()
	_prompt = null


# --- the one inside --------------------------------------------------------------------------------

func _is_prisoner_saved() -> bool:
	return WorkerDb.is_saved(PRISONER)


func _prisoner_picture() -> Texture2D:
	var frames: SpriteFrames = load(PRISONER_ART) as SpriteFrames
	var pose: StringName = &"idle_down" if frames.has_animation(&"idle_down") else frames.get_animation_names()[0]
	return frames.get_frame_texture(pose, 0)


## Held up in the roots, breathing when they let go. Only until she is free.
func _draw() -> void:
	if state == State.DEAD or not ArtStyle.is_v2() or _is_prisoner_saved():
		return
	var picture: Texture2D = _prisoner_picture()
	var easy: float = 1.0 if state == State.STUNNED or is_shattered() else 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.0016)
	var tone: Color = Color(0.45, 0.55, 0.72).lerp(Color(1.1, 0.95, 0.75), easy)
	draw_texture(picture, PRISONER_AT - Vector2(picture.get_width() * 0.5, picture.get_height() * 0.5 - 6.0), Color(tone, 0.92))


## Its end: the roots let go one after another and sink; she is left standing where they were.
func _fall() -> void:
	var parent: Node = get_parent()
	var at: Vector2 = global_position
	_sprite.modulate = Color.WHITE
	ending_pose = &"stunned"
	EventBus.sfx_requested.emit(&"root_retreat")
	var tween: Tween = create_tween()
	for i: int in 5:
		tween.tween_callback(func() -> void:
			EventBus.sfx_requested.emit(&"root_creak")
			SkillFx.rocks(parent, at + Vector2(-32 + i * 16, 2), 4)
			SkillFx.smoke(parent, at + Vector2(-32 + i * 16, 0), 9.0))
		tween.tween_property(_sprite, "scale:y", _sprite.scale.y * (0.84 - i * 0.16), 0.34)
	tween.tween_callback(func() -> void:
		if _freed_now:
			_let_her_go(parent, at)
		_death_fx())
	tween.tween_property(_sprite, "modulate", Color(DEATH_ASH_TINT, 0.0), 0.6)
	if _freed_now:
		tween.tween_interval(FreedSoul.LIFE * 1.7 - 0.5)  # her moment first, his wood after
	tween.tween_callback(queue_free)


func _let_her_go(parent: Node, at: Vector2) -> void:
	var soul: FreedSoul = FreedSoul.stand(parent, _prisoner_picture(), at + Vector2(0, 4))
	soul.z_index = Vfx.Z_WARNING
	var who: WorkerData = WorkerDb.get_worker(PRISONER)
	EventBus.toast_requested.emit(tr(&"TOAST_WORKER_SAVED") % tr(who.name_key))
	WorldText.over(soul, tr(who.memory_key), Color(1.0, 0.93, 0.78), 2.6)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.autosave_requested.emit()


func _on_died() -> void:
	_clear_prompt()
	for line: RootLine in get_lines():
		line.stop()
	for heart: HeartRoot in get_hearts():
		heart.queue_free()
	hearts.clear()
	# Saved at once, whatever Maren does while the roots are still sinking.
	_freed_now = not _is_prisoner_saved()
	if _freed_now:
		GameState.world.set_flag(WorkerDb.get_worker(PRISONER).saved_flag())
	super._on_died()
