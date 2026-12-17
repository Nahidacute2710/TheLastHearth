class_name ElderRoot
extends HollowRoot
## Mini-boss of Ash Forest floor 2, room R2-10 (C5.2, redesign/BOSSES.md §4.2): the Elder Root, a
## rooted giant. Like a Hollow Root it marks a circle under Maren and bursts there; its own move is
## the chasing root line (RootLine: bursts that run along the ground after her, every spot marked
## first; the Elder glints before it). Loop: `child_count` heart roots stand around the room; every
## `special_interval` one of them lights up for `window_time`, joined to the Elder by a beam of light
## ("STRIKE THE HEART!"). A hit on the lit heart pulls every root back: stunned `success_stun`,
## no armor, roots gone. Missed → the heart flares and two root lines come at once.
## Phase 2 at MiniBossData.phase2_ratio: roars, its lines come in pairs (fanned), hearts glow for a
## shorter time, and some lines are feints (it creaks and rears, no glint, no line; then a real one).

signal heart_struck
## Every lit heart ends struck (true) or missed (false).
signal heart_ended(struck: bool)

const LINE_FAN: float = 0.35
const HEART_OFFSETS: Array[Vector2] = [Vector2(-112, -44), Vector2(112, -44), Vector2(0, 76)]
const PHASE2_WINDOW: float = 0.8
const PROMPT_COLOR: Color = Color(1.0, 0.8, 0.35)
const HINT_FLAG: StringName = &"hint_elder_heart"
enum Move { ERUPT, LINE }

var rage: MiniBossRage = null
var hearts: Array = []
var move: Move = Move.ERUPT

var _md: MiniBossData = null
var _lines: Array = []
var _heart_left: float = 0.0
var _heart_index: int = -1
var _window_left: float = 0.0
var _line_left: float = 0.0
var _feint_follow: bool = false
var _room_ready: bool = false
var _windup_now: float = 1.0
var _prompt: WorldText = null


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("ElderRoot needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -26.0)
	add_child(glint)
	_heart_left = _md.special_interval * 0.5
	_line_left = 1.5
	rage = MiniBossRage.new(self, _md.phase2_ratio)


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
	if _room_ready and state != State.DEAD and state != State.IDLE:
		_tick_hearts(delta)
		_line_left = maxf(_line_left - delta, 0.0)
	super._physics_process(delta)


func _process_chase(_delta: float) -> void:
	velocity = Vector2.ZERO
	if target == null or not is_instance_valid(target):
		return
	var distance: float = global_position.distance_to(target.global_position)
	if _line_left <= 0.0 and can_see_target(data.detection_radius):
		_start_line()
	elif distance <= data.attack_range and can_see_target(data.attack_range):
		move = Move.ERUPT
		_feint = false
		_windup_now = data.windup_time
		_start_attack_from_chase()


func _start_line() -> void:
	move = Move.LINE
	_line_left = _md.special_interval * 0.55
	_feint = not _feint_follow and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if _feint_follow else _md.special_windup
	_feint_follow = false
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


func _current_windup() -> float:
	return _windup_now


func _process_attack(delta: float) -> void:
	if move == Move.LINE and state == State.WINDUP:
		velocity = Vector2.ZERO
		if _state_time < _windup_now:
			return
		if _feint:
			_feint = false
			_feint_follow = true
			_line_left = _md.feint_pause
			_change_state(State.RECOVER)
			return
		_send_lines(2 if rage.is_raging() else 1)
		_change_state(State.RECOVER)
		return
	if move == Move.LINE and state == State.RECOVER:
		velocity = Vector2.ZERO
		if _state_time >= data.attack_recover_time * 0.6:
			move = Move.ERUPT
			_change_state(State.CHASE)
		return
	super._process_attack(delta)


func _send_lines(count: int) -> void:
	if target == null or not is_instance_valid(target):
		return
	var toward: Vector2 = global_position.direction_to(target.global_position)
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	for i: int in count:
		var line: RootLine = RootLine.new()
		line.target = target
		line.attacker = self
		line.damage = _md.special_damage
		line.direction = toward.rotated((float(i) - float(count - 1) * 0.5) * LINE_FAN * 2.0)
		get_parent().add_child(line)
		line.global_position = global_position + line.direction * 16.0
		_lines.append(line)


func _cancel_attack() -> void:
	super._cancel_attack()
	if move == Move.LINE:
		move = Move.ERUPT


# --- heart loop ------------------------------------------------------------------------------------

func _setup_hearts() -> void:
	_room_ready = true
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
	_prompt = WorldText.show_at(get_parent(), list[_heart_index].global_position + Vector2(0.0, -24.0), tr(&"ELDER_HEART_PROMPT"), PROMPT_COLOR, _window_left, true)
	_hint_once()


func _on_heart_struck() -> void:
	_window_left = 0.0
	_clear_prompt()
	heart_struck.emit()
	heart_ended.emit(true)
	EventBus.sfx_requested.emit(&"root_retreat")
	for line: RootLine in get_lines():
		line.stop()
	_cancel_attack()
	stun(_md.success_stun, true)
	_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)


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


func _hint_once() -> void:
	if GameState.has_flag(HINT_FLAG) or target == null or not is_instance_valid(target):
		return
	GameState.set_flag(HINT_FLAG)
	WorldText.show_at(target, target.global_position + Vector2(0.0, -26.0), tr(&"MAREN_HINT_HEART"), Color(1.0, 0.95, 0.8), 4.0)


func _on_died() -> void:
	_clear_prompt()
	for line: RootLine in get_lines():
		line.stop()
	for heart: HeartRoot in get_hearts():
		heart.queue_free()
	hearts.clear()
	super._on_died()
