class_name LesserScribe
extends Enemy
## Lesser Scribe (C6): stands far off and writes letters of ash under Maren's feet (AshGlyph); each
## one brightens, then bursts a second later. Backs away when she comes close, but slowly.

@export var glyph_radius: float = 24.0
@export var glyph_delay: float = 1.0

var glyphs_written: int = 0


func _process_chase(_delta: float) -> void:
	var distance: float = global_position.distance_to(target.global_position)
	if distance > data.keep_distance:
		_walk_to(last_seen_position, data.move_speed)
	elif distance < data.retreat_distance and not is_on_wall():
		var away: Vector2 = target.global_position.direction_to(global_position)
		_walk_to(global_position + away * 32.0, data.move_speed)
		if _state_time >= data.attack_recover_time:
			_start_attack_from_chase()
	else:
		velocity = Vector2.ZERO
		if can_see_target(data.lose_interest_radius):
			_start_attack_from_chase()


func _start_attack_from_chase() -> void:
	_begin_windup()


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			if _state_time >= data.windup_time:
				_write()
				_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


## The letter appears under Maren where she is NOW (it aims at her, not where she was).
func _write() -> void:
	if target == null or not is_instance_valid(target):
		return
	glyphs_written += 1
	var glyph: AshGlyph = AshGlyph.new()
	glyph.radius = glyph_radius
	glyph.delay = glyph_delay
	glyph.damage = data.attack_damage
	glyph.player = target
	var spot: Vector2 = _free_letter_spot()
	get_parent().add_child(glyph)
	glyph.global_position = spot
	EventBus.sfx_requested.emit(&"name_whisper")


## Several scribes do not write on top of each other: a taken spot moves the letter one step round.
func _free_letter_spot() -> Vector2:
	var spot: Vector2 = target.global_position
	for i: int in 6:
		var taken: bool = false
		for node: Node in get_tree().get_nodes_in_group(&"ash_glyphs"):
			var other: AshGlyph = node as AshGlyph
			if other != null and not other.has_burst \
					and other.global_position.distance_to(spot) < glyph_radius:
				taken = true
		if not taken:
			return spot
		spot = target.global_position + Vector2.from_angle(TAU * float(i) / 6.0) * glyph_radius * 1.3
	return spot
