class_name BroodMother
extends CoalBeetle
## Mini-boss of Mine floor 3, room 3-06 (C3.3, redesign/BOSSES.md §4.1): the Coal Brood Mother.
## Charges like a Coal Beetle. Every `special_interval` it lays `child_count` coal eggs that hatch
## into small Coal Beetles (`child_health`) after `child_delay`. Loop: a charge into a wall flips it
## on its back for `window_time` (instead of the normal stun). A hammer charge 2+ or an Armor Break
## on its belly then takes `success_damage_ratio` of its current health and breaks every egg.
## Missed → the eggs hatch at once. Eggs can also be broken one by one (2 hits).

signal flipped
signal flip_ended(hit: bool)

const BEETLE_SCENE: PackedScene = preload("res://scenes/enemies/coal_beetle.tscn")
const FLIP_TINT: Color = Color(1.0, 0.8, 0.5)
const EGG_SPREAD: float = 22.0

var flipped_over: bool = false

var _md: MiniBossData = null
var _lay_left: float = 0.0
var _eggs: Array = []
var _flip_hit: bool = false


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
	super._process_attack(delta)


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
		egg.hatch_time = _md.child_delay
		egg.beetle_health = _md.child_health
		egg.beetle_scene = BEETLE_SCENE
		get_parent().add_child(egg)
		egg.global_position = global_position + Vector2.from_angle(TAU * float(i) / float(_md.child_count)) * EGG_SPREAD
		_eggs.append(egg)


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
