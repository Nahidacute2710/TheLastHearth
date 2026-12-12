class_name HollowDemolisher
extends HollowThrower
## Mini-boss of Mine floor 2, room 2-11 (C3.3, redesign/BOSSES.md §4.1): the Hollow Demolisher.
## Keeps its distance and throws rocks like a Hollow Thrower. Every `special_interval` it sets a
## fuse: `child_count` powder barrels in a line toward Maren, joined by a fuse that burns for
## `window_time` (the loop window). Cut the fuse (any hit on it, a thrown cleaver, a Coal Blast) or
## stamp on it for `stamp_time` → the barrels stay quiet and it panics: stunned, no armor. Missed →
## the barrels blow up (`blast_radius`, `blast_damage`) and leave burning holes.

signal fuse_set
signal fuse_ended(cut: bool)

var fuse: FuseLine = null

var _md: MiniBossData = null
var _fuse_left_to_set: float = 0.0
var _setting: bool = false


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("HollowDemolisher needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = HAND_OFFSET
	add_child(glint)
	_fuse_left_to_set = _md.special_interval * 0.6


func has_fuse() -> bool:
	return fuse != null and is_instance_valid(fuse)


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if state != State.IDLE and state != State.DEAD and not has_fuse():
		_fuse_left_to_set = maxf(_fuse_left_to_set - delta, 0.0)
	super._physics_process(delta)


func _process_chase(delta: float) -> void:
	if _fuse_left_to_set <= 0.0 and not has_fuse() and can_see_target(_md.special_range * 2.0):
		_setting = true
		_change_state(State.WINDUP)
		EventBus.sfx_requested.emit(&"fuse_burn")
		return
	super._process_chase(delta)


## Laying barrels is not a hit: no glint before it.
func _current_windup() -> float:
	return INF if _setting else data.windup_time


func _process_attack(delta: float) -> void:
	if _setting:
		velocity = Vector2.ZERO
		if state == State.WINDUP and _state_time >= _md.special_windup:
			_setting = false
			_lay_fuse()
			_change_state(State.RECOVER)
		return
	super._process_attack(delta)


func _lay_fuse() -> void:
	_fuse_left_to_set = _md.special_interval
	var toward: Vector2 = global_position.direction_to(target.global_position)
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	fuse = FuseLine.new()
	fuse.length = _md.special_range
	fuse.direction = toward
	fuse.barrels = _md.child_count
	fuse.burn_time = _md.window_time
	fuse.stamp_time = _md.stamp_time
	fuse.player = target
	get_parent().add_child(fuse)
	fuse.global_position = global_position + toward * 16.0
	fuse.cut.connect(_on_fuse_cut)
	fuse.burnt.connect(_on_fuse_burnt)
	fuse_set.emit()


func _on_fuse_cut() -> void:
	if not has_fuse():
		return
	fuse.queue_free()
	fuse = null
	fuse_ended.emit(true)
	EventBus.sfx_requested.emit(&"rope_snap")
	stun(_md.success_stun, true)
	_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)


func _on_fuse_burnt() -> void:
	if not has_fuse():
		return
	var spots: Array[Vector2] = fuse.barrel_positions()
	fuse.queue_free()
	fuse = null
	fuse_ended.emit(false)
	EventBus.sfx_requested.emit(&"barrel_blast")
	for spot: Vector2 in spots:
		_blast(spot)


func _blast(at: Vector2) -> void:
	if target != null and is_instance_valid(target) and target.global_position.distance_to(at) <= _md.blast_radius:
		var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(_md.blast_damage, at.direction_to(target.global_position) * 180.0, self)
	var hole: BurnZone = BurnZone.new()
	hole.radius = _md.blast_radius * 0.6
	hole.life = _md.burn_time
	hole.player = target
	get_parent().add_child(hole)
	hole.global_position = at


func _cancel_attack() -> void:
	super._cancel_attack()
	_setting = false


func _on_died() -> void:
	if has_fuse():
		fuse.queue_free()
		fuse = null
	super._on_died()
