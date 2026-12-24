class_name NameScribe
extends RuinsMiniBoss
## Mini-boss of the Vael Ruins floor 2, room T2-12 (RUINS_DESIGN.md §6): the Name-Scribe. Floats at
## range and writes letters of ash around Maren (AshGlyph: `special_damage`, erases WARMTH_LOSS).
## Loop: he stops and reads aloud for `window_time`, the book in his hands glowing; hit the BOOK
## (`hits_needed` blows, or a single one from afar) → it falls, every letter goes out, he gropes
## about `success_stun`. Missed: the great letter bursts over the whole room except four marked rounds.
## Phase 2: two copies of him without a shadow (Fire Eye outlines them; they pop when hit and only
## write false letters), faster letters, and grey false letters among the real ones.

const WRITE: StringName = &"write"
const READ: StringName = &"read"
const WARMTH_LOSS: int = 10
const KEEP_AWAY: float = 70.0
const LETTER_SPREAD: float = 46.0
const LETTER_RADIUS: float = 24.0
const LETTER_DELAY: float = 1.0
const LETTER_DELAY_PHASE2: float = 0.8
## Maren this close for BLINK_AFTER seconds: he crumbles and stands somewhere else.
const BLINK_NEAR: float = 46.0
const BLINK_AFTER: float = 2.2
const COPIES: int = 2
const COPY_DISTANCE: float = 92.0

var book: ScribeBook = null
var blast: RoomBlast = null

var _copies_left: float = 0.0
var _crowded: float = 0.0


func is_reading() -> bool:
	return _window_left > 0.0


func art_action() -> StringName:
	return &"read" if is_reading() else &""


## Copies still standing (a tree group, so freed ones drop out by themselves, BUG-002).
func get_copies() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"scribe_copies") if is_inside_tree() else []


func _physics_process(delta: float) -> void:
	if state in [State.CHASE, State.WINDUP, State.RECOVER] and not is_reading():
		_crowded = _crowded + delta if _distance() < BLINK_NEAR else maxf(_crowded - delta, 0.0)
	super._physics_process(delta)


func _process_chase(_delta: float) -> void:
	if _crowded >= BLINK_AFTER:
		_crowded = 0.0
		_blink()
	if is_raging():
		_copies_left -= _delta
		if _copies_left <= 0.0 and get_copies().is_empty():
			_split()
			return
	if _loop_left <= 0.0 and can_see_target(data.lose_interest_radius):
		_begin_reading()
		return
	var distance: float = _distance()
	if distance > data.attack_range or not can_see_target(data.lose_interest_radius):
		_walk_to(last_seen_position, data.move_speed)
	elif _state_time >= data.attack_recover_time * 0.5:
		_wind_up(WRITE, data.windup_time)
	elif distance < KEEP_AWAY:
		_walk_to(global_position - _aim() * 32.0, data.move_speed)
	else:
		velocity = _aim().orthogonal() * data.move_speed * 0.5


func _process_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			if _state_time >= _windup_now:
				_write_letters()
				_change_state(State.RECOVER)
		State.RECOVER:
			if is_reading():
				_window_left -= delta
				if _window_left <= 0.0:
					_window_left = 0.01
					_finish_reading(false)
				return
			if _state_time >= data.attack_recover_time:
				_move = &""
				_change_state(State.CHASE)
		_:
			super._process_attack(delta)


## One letter where Maren stands and one on either side of the way she is going; in phase 2 one of
## the side letters is false (grey, silent) and shows which way is open.
func _write_letters() -> void:
	if target == null or not is_instance_valid(target):
		return
	var going: Vector2 = Vector2.ZERO
	if target is CharacterBody2D:
		going = (target as CharacterBody2D).velocity.limit_length(1.0)
	if going == Vector2.ZERO:
		going = _aim().orthogonal()
	var spots: Array[Vector2] = [target.global_position, target.global_position + going * LETTER_SPREAD, target.global_position - going * LETTER_SPREAD]
	var false_one: int = randi_range(1, 2) if is_raging() else -1
	for i: int in spots.size():
		if i == 2 and not is_raging():
			break
		_put_letter(spots[i], i != false_one)
	EventBus.sfx_requested.emit(&"name_whisper")


func _put_letter(at: Vector2, real: bool) -> void:
	var letter: AshGlyph = AshGlyph.new()
	letter.radius = LETTER_RADIUS
	letter.delay = LETTER_DELAY_PHASE2 if is_raging() else LETTER_DELAY
	letter.damage = _md.special_damage
	letter.warmth_loss = WARMTH_LOSS
	letter.is_real = real
	letter.player = target
	get_parent().add_child(letter)
	letter.global_position = at


# --- the reading loop --------------------------------------------------------------------------------

func _begin_reading() -> void:
	_move = READ
	velocity = Vector2.ZERO
	_change_state(State.RECOVER)
	EventBus.sfx_requested.emit(&"name_whisper")
	book = ScribeBook.new()
	book.hits_needed = _md.hits_needed
	add_child(book)
	book.position = Vector2(0, -20)
	book.broken.connect(func() -> void: _finish_reading.call_deferred(true))
	blast = RoomBlast.new()
	blast.delay = _md.window_time
	blast.damage = _md.special_damage
	blast.player = target
	get_parent().add_child(blast)
	blast.spread_from(self, target.global_position)
	_open_window(_md.window_time, &"SCRIBE_BOOK_PROMPT", &"hint_scribe_book", &"MAREN_HINT_SCRIBE")


func _finish_reading(broken: bool) -> void:
	if not is_reading():
		return
	_drop_book()
	if broken:
		if blast != null and is_instance_valid(blast):
			blast.fade()
		for node: Node in get_tree().get_nodes_in_group(&"ash_glyphs"):
			node.queue_free()
	blast = null
	_close_window(broken)
	if not broken:
		_change_state(State.RECOVER)


func _drop_book() -> void:
	if book != null and is_instance_valid(book):
		book.queue_free()
	book = null


## Away from Maren, on open floor, in a puff of ash (the ash shows where he went).
func _blink() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SummonSpot.BODY_RADIUS
	var away: float = target.global_position.angle_to_point(global_position) + rng.randf_range(-0.8, 0.8)
	for i: int in 8:
		var at: Vector2 = target.global_position + Vector2.from_angle(away + TAU * float(i) / 8.0) * COPY_DISTANCE
		if SummonSpot.is_free(space, at, circle) and can_stand(at):
			CombatFx.ash_burst(get_parent(), global_position, 8.0)
			SkillFx.sparks(get_parent(), global_position, global_position.direction_to(at), 10, 90.0)
			global_position = at
			reset_physics_interpolation()
			CombatFx.ash_burst(get_parent(), at, 8.0)
			EventBus.sfx_requested.emit(&"wisp_puff")
			return


## No wall between Maren and `at` (he never leaves the room).
func can_stand(at: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(target.global_position, at, WORLD_MASK)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# --- phase 2: the copies ------------------------------------------------------------------------------

## He and his copies come up at even steps round Maren; which one is real changes every time.
func _split() -> void:
	_copies_left = _md.summon_interval
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"wisp_split")
	var start: float = randf() * TAU
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SummonSpot.BODY_RADIUS
	for i: int in COPIES + 1:
		var at: Vector2 = target.global_position + Vector2.from_angle(start + TAU * float(i) / float(COPIES + 1)) * COPY_DISTANCE
		if not SummonSpot.is_free(space, at, circle) or not can_stand(at):
			at = target.global_position.lerp(at, 0.6)
			if not SummonSpot.is_free(space, at, circle) or not can_stand(at):
				continue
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


func _on_rage() -> void:
	super._on_rage()
	_copies_left = 0.0


func _cancel_attack() -> void:
	_drop_book()
	if blast != null and is_instance_valid(blast):
		blast.fade()
	blast = null
	_window_left = 0.0
	_move = &""


func _on_died() -> void:
	for copy: Node in get_copies():
		(copy as ScribeCopy).pop()
	super._on_died()


func _draw() -> void:
	if is_reading():
		_draw_clock(Vector2(0, -54), _md.window_time)
		draw_arc(Vector2(0, -4), 26.0 + 2.0 * sin(_state_time * 6.0), 0.0, TAU, 32, Color(Vfx.FIRE_YELLOW, 0.7), 1.0)
