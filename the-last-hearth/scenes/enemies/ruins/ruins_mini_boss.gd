class_name RuinsMiniBoss
extends Enemy
## C6.3: what the three Ruins mini-bosses share (RUINS_DESIGN.md §6): a loop every
## `special_interval` seconds with one window, phase 2 at MiniBossData.phase2_ratio (MiniBossRage),
## a glint before every real hit, feints without one, and the lines that teach the loop. Sub-classes
## add their moves through the Enemy hooks. `_move` names the running move; art_action() lets the
## drawn art show it (SpriteAnimator).

signal window_ended(broken: bool)

const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.35)
const PROMPT_OFFSET: Vector2 = Vector2(0.0, -58.0)
## Share of the interval before the first loop, so the first fight starts with plain attacks.
const FIRST_LOOP: float = 0.45

var rage: MiniBossRage = null
## The move being wound up, struck or recovered from (sub-class ids), &"" = none.
var _move: StringName = &""
var _md: MiniBossData = null
var _loop_left: float = 0.0
var _windup_now: float = 0.6
## Seconds left of the open window (the loop's weak moment), 0 = shut.
var _window_left: float = 0.0


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("%s needs MiniBossData." % name)
		return
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -30.0)
	add_child(glint)
	_loop_left = _md.special_interval * FIRST_LOOP
	_windup_now = data.windup_time
	rage = MiniBossRage.new(self, _md.phase2_ratio)
	rage.started.connect(_on_rage)


func is_feinting() -> bool:
	return _feint


func get_move() -> StringName:
	return _move


func is_window_open() -> bool:
	return _window_left > 0.0


func is_raging() -> bool:
	return rage != null and rage.is_raging()


## Animation the art should play for a move the states cannot tell apart (&"" = by state).
func art_action() -> StringName:
	return &""


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if state != State.IDLE and state != State.DEAD and state != State.STUNNED and _window_left <= 0.0:
		_loop_left = maxf(_loop_left - delta, 0.0)
	super._physics_process(delta)
	queue_redraw()


## Winds up `move`: `seconds` long; a feint stays silent and never glints.
func _wind_up(move: StringName, seconds: float, feint: bool = false) -> void:
	_move = move
	_windup_now = seconds
	_feint = feint
	velocity = Vector2.ZERO
	_change_state(State.WINDUP)
	if not feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


func _current_windup() -> float:
	return _windup_now


func _wants_feint() -> bool:
	return is_raging() and randf() < _md.feint_chance


func _aim() -> Vector2:
	if target == null or not is_instance_valid(target):
		return _facing
	var aim: Vector2 = global_position.direction_to(target.global_position)
	return aim if aim != Vector2.ZERO else Vector2.RIGHT


func _distance() -> float:
	return global_position.distance_to(target.global_position) if target != null and is_instance_valid(target) else INF


## Hurts Maren once if `inside` is true for where she stands; pushes her away from the boss.
func _strike_if(inside: bool, damage: int) -> bool:
	if not inside or target == null or not is_instance_valid(target) or not target.has_method(&"get_hurtbox"):
		return false
	var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
	return hurtbox != null and hurtbox.receive_hit(damage, _aim() * data.attack_knockback, self)


## Opens the loop's window: a blinking prompt over the boss and Maren's one-time line.
func _open_window(seconds: float, prompt: StringName, hint_flag: StringName, hint: StringName) -> void:
	_window_left = seconds
	WorldText.show_at(get_parent(), global_position + PROMPT_OFFSET, tr(prompt), PROMPT_COLOR, seconds, true)
	MarenHint.once(target, hint_flag, hint)


## Ends the window. Broken: stunned, no armour. Sub-classes add the miss.
func _close_window(broken: bool) -> void:
	if _window_left <= 0.0:
		return
	_window_left = 0.0
	_loop_left = _md.special_interval
	if broken and state != State.DEAD:
		stun(_md.success_stun, true)
		_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)
		EventBus.sfx_requested.emit(&"armor_break")
		_spawn_armor_shards()
	window_ended.emit(broken)


## Phase 2 began: everything under way is dropped (sub-classes add their new moves).
func _on_rage() -> void:
	_window_left = 0.0
	_loop_left = minf(_loop_left, 3.0)


## Clock of the open window over the boss.
func _draw_clock(at: Vector2, full: float) -> void:
	if _window_left <= 0.0:
		return
	draw_arc(at, 6.0, 0.0, TAU, 20, Color(0.1, 0.08, 0.12, 0.8), 4.0)
	draw_arc(at, 6.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_window_left / maxf(full, 0.01), 0.0, 1.0), 20, PROMPT_COLOR, 2.0)


## Calls `scene` enemies near Maren, never more than `cap` alive; no loot (nothing to farm).
func _summon(scene: PackedScene, count: int, cap: int, group: StringName) -> Array[Enemy]:
	var called: Array[Enemy] = []
	var alive: int = 0
	for node: Node in get_tree().get_nodes_in_group(group):
		if not (node as Enemy).is_dead():
			alive += 1
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for i: int in mini(count, cap - alive):
		var minion: Enemy = scene.instantiate() as Enemy
		var own: EnemyData = minion.data.duplicate() as EnemyData
		own.loot = []
		minion.data = own
		minion.add_to_group(group)
		var at: Vector2 = SummonSpot.find(self, target.global_position, rng)
		SummonSpot.place(self, minion, at, target)
		called.append(minion)
	return called
