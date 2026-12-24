class_name BroodMother
extends CoalBeetle
## Mini-boss of Mine floor 3, room 3-06 (C3.3, redesign/BOSSES.md §4.1): the Coal Brood Mother.
## Charges like a Coal Beetle. Every `special_interval` it lays `child_count` coal eggs that hatch
## into small Coal Beetles (`child_health`) after `child_delay`. Loop: a charge into a wall flips it
## on its back for `window_time` (instead of the normal stun). A hammer charge 2+ or an Armor Break
## on its belly then takes `success_damage_ratio` of its current health and breaks every egg.
## Missed → the eggs hatch at once. Eggs can also be broken one by one (2 hits).
## Phase 2 (C3 playtest, at MiniBossData.phase2_ratio): roars, then charges twice in a row (re-aimed
## at Maren between the two), eggs hatch after `child_delay_phase2` into CoalHatchlings that run at
## Maren and burst on touch (glint first), and some charges are feints (charge line, no glint, no
## sound, stops; a real re-aimed charge follows).

signal flipped
signal flip_ended(hit: bool)

const BEETLE_SCENE: PackedScene = preload("res://scenes/enemies/coal_beetle.tscn")
const FLIP_TINT: Color = Color(1.0, 0.8, 0.5)
const EGG_SPREAD: float = 22.0
## Free floor an egg needs, so what hatches does not stand in a pillar (TECH-013).
const EGG_ROOM: float = 10.0
## Pause between the two charges of a pair.
const FOLLOW_GAP: float = 0.15

var flipped_over: bool = false
var rage: MiniBossRage = null

var _md: MiniBossData = null
var _lay_left: float = 0.0
var _eggs: Array = []
var _flip_hit: bool = false
var _windup_now: float = 0.9
var _charge_follow: bool = false
var _follow_delay: float = 0.0
## The current charge is the second of a pair (or follows a feint).
var _second: bool = false


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("BroodMother needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -20.0)
	add_child(glint)
	_lay_left = _md.special_interval * 0.5
	_windup_now = data.windup_time
	rage = MiniBossRage.new(self, _md.phase2_ratio)
	rage.started.connect(func() -> void: _charge_follow = false)


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	return &"flipped" if flipped_over else &""


func is_feinting() -> bool:
	return _feint


func _start_attack_from_chase() -> void:
	_begin_charge(false)


func _begin_charge(follow_up: bool) -> void:
	_second = follow_up
	_feint = not follow_up and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if follow_up else data.windup_time
	_charge_direction = global_position.direction_to(target.global_position)
	if _charge_direction == Vector2.ZERO:
		_charge_direction = Vector2.RIGHT
	var from: Vector2 = global_position + Vector2(0, -6)
	var to: Vector2 = from + _charge_direction * CHARGE_LINE_RANGE
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()]))
	if not hit.is_empty():
		to = hit["position"]
	_charge_line.points = PackedVector2Array([Vector2(0, -6), to - global_position])
	_charge_line.visible = true
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


func _current_windup() -> float:
	return _windup_now


## Eggs still waiting to hatch (freed ones dropped first, BUG-002).
func get_eggs() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for egg: Variant in _eggs:
		if is_instance_valid(egg) and not (egg as Node).is_queued_for_deletion():
			alive.append(egg as Node2D)
	_eggs = alive
	return alive


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if state != State.IDLE and state != State.DEAD and not flipped_over:
		_lay_left = maxf(_lay_left - delta, 0.0)
		if _lay_left <= 0.0 and state == State.CHASE:
			_lay_eggs()
	super._physics_process(delta)


func _process_attack(delta: float) -> void:
	if state == State.STUNNED and flipped_over:
		velocity = Vector2.ZERO
		if _state_time >= _md.window_time:
			_end_flip(false)
		return
	if state == State.WINDUP:
		velocity = Vector2.ZERO
		if _state_time >= _windup_now:
			_charge_line.visible = false
			if _feint:
				_feint = false
				_charge_follow = true
				_follow_delay = _md.feint_pause
				_change_state(State.RECOVER)
				return
			_body_hitbox.activate(data.dash_time)
			_change_state(State.ATTACK)
		return
	if state == State.RECOVER and _charge_follow:
		velocity = Vector2.ZERO
		if _state_time >= _follow_delay:
			_charge_follow = false
			_begin_charge(true)
		return
	var was_charging: bool = state == State.ATTACK
	super._process_attack(delta)
	if was_charging and state == State.RECOVER and rage.is_raging() and not _second:
		_charge_follow = true
		_follow_delay = FOLLOW_GAP


func _after_move(delta: float) -> void:
	var was_attacking: bool = state == State.ATTACK
	super._after_move(delta)
	if was_attacking and state == State.STUNNED:
		_flip()


func _flip() -> void:
	flipped_over = true
	_flip_hit = false
	_sprite.flip_v = true
	EventBus.sfx_requested.emit(&"beetle_flip")
	flipped.emit()


func _end_flip(hit: bool) -> void:
	if not flipped_over:
		return
	flipped_over = false
	_sprite.flip_v = false
	flip_ended.emit(hit)
	if hit:
		for egg: Node2D in get_eggs():
			egg.queue_free()
		_eggs.clear()
	else:
		for egg: Node2D in get_eggs():
			(egg as CoalEgg).hatch()
	if state != State.DEAD:
		_change_state(State.CHASE)


func _on_effects_received(effects: HitEffects, source: Node2D) -> void:
	if flipped_over and effects != null and effects.armor_break > 0.0 and not _flip_hit:
		_flip_hit = true
		var cut: int = maxi(int(round(_health.current_health * _md.success_damage_ratio)), 1)
		_health.take_damage(cut)
		if state != State.DEAD:
			_end_flip(true)
		return
	super._on_effects_received(effects, source)


func _lay_eggs() -> void:
	_lay_left = _md.special_interval
	EventBus.sfx_requested.emit(&"egg_lay")
	for i: int in _md.child_count:
		var egg: CoalEgg = CoalEgg.new()
		egg.hatch_time = _md.child_delay_phase2 if rage.is_raging() else _md.child_delay
		egg.bursts = rage.is_raging()
		egg.beetle_health = _md.child_health
		egg.beetle_scene = BEETLE_SCENE
		get_parent().add_child(egg)
		egg.global_position = _egg_spot(TAU * float(i) / float(_md.child_count))
		_eggs.append(egg)


## Beside her in direction `angle`; next to a wall it turns or comes closer until the beetle fits.
func _egg_spot(angle: float) -> Vector2:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = EGG_ROOM
	for reach: float in [EGG_SPREAD, EGG_SPREAD * 0.6]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
			var spot: Vector2 = global_position + Vector2.from_angle(angle + turn) * reach
			if SummonSpot.is_free(space, spot, circle):
				return spot
	return global_position


func _update_tint() -> void:
	if flipped_over and _flash_time_left <= 0.0:
		_sprite.modulate = FLIP_TINT
		return
	super._update_tint()


func _on_died() -> void:
	flipped_over = false
	for egg: Node2D in get_eggs():
		egg.queue_free()
	super._on_died()
