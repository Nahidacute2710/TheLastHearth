class_name Torchbearer
extends RuinsMiniBoss
## Mini-boss of the Vael Ruins floor 3, room T3-06 (RUINS_DESIGN.md §6): the Torchbearer. Sweeps the
## great processional torch in an arc that leaves a burning lane for `burn_time`. Loop: he plants the
## torch for `window_time` and leans on it, out of breath, a ring of fire round the pole. Knock the
## POLE over (Ground Slam or Axe Spin at once; other blows need `hits_needed`, heavy weapons count
## double) → it falls on him: stunned, no armor. Missed: he pulls it out and sweeps the whole circle.
## Phase 2: the torch burns at both ends: two sweeps in a row, and planting it sends three lanes of
## fire out like a fan. Feint: the torch goes up on one side, no glint, he freezes, and the sweep
## comes from the other side.

const SWEEP: StringName = &"sweep"
const PLANT: StringName = &"plant"
const CIRCLE: StringName = &"circle"
const SWEEP_ANGLE: float = deg_to_rad(150.0)
const FIRE_RADIUS: float = 10.0
const POLE_FIRE: float = 7.0
const FAN_ANGLES: Array[float] = [-0.5, 0.0, 0.5]
const FAN_LENGTH: float = 128.0
const FAN_WIDTH: float = 18.0
const FAN_WARNING: float = 0.9

var pole: TorchPole = null

var _marker: GroundMarker = null
var _sweeps_left: int = 0
## Which side the sweep is shown and swung on (+1 / -1).
var _side: float = 1.0
var _sweep_direction: Vector2 = Vector2.RIGHT
var _fan_lanes: Array[DangerLane] = []
var _fan_left: float = 0.0


func _ready() -> void:
	super._ready()
	_marker = GroundMarker.new()
	add_child(_marker)
	_marker.clear()
	for i: int in FAN_ANGLES.size():
		var lane: DangerLane = DangerLane.new()
		add_child(lane)
		_fan_lanes.append(lane)


func is_planted() -> bool:
	return _window_left > 0.0


func art_action() -> StringName:
	if is_planted():
		return &"plant"
	return &"spin" if _move == CIRCLE and state == State.ATTACK else &""


func _process_chase(_delta: float) -> void:
	if _loop_left <= 0.0 and _distance() < 110.0 and can_see_target(data.lose_interest_radius):
		_plant()
	elif _distance() <= data.attack_range:
		_sweeps_left = 2 if is_raging() else 1
		_side = 1.0 if randf() < 0.5 else -1.0
		_begin_sweep(data.windup_time, _wants_feint())
	else:
		_walk_to(last_seen_position, data.move_speed)


func _begin_sweep(windup: float, feint: bool = false) -> void:
	_sweep_direction = _aim()
	# A feint shows the arc turned well to one side; the real one always covers Maren.
	var middle: float = _sweep_direction.angle() + (_side * 0.9 if feint else _side * 0.25)
	_marker.show_sector(Vector2.ZERO, _md.special_range, middle - SWEEP_ANGLE * 0.5, middle + SWEEP_ANGLE * 0.5)
	_wind_up(SWEEP, windup, feint)


func _begin_circle() -> void:
	_marker.show_circles([Vector3(0, 0, _md.spin_radius)] as Array[Vector3])
	_wind_up(CIRCLE, _md.spin_windup)


func _process_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		State.WINDUP:
			_marker.progress = _state_time / _windup_now
			if _state_time < _windup_now:
				return
			if _feint:
				_feint = false
				_side = -_side
				_marker.clear()
				_move = &"feint"
				_change_state(State.RECOVER)
				return
			if _move == CIRCLE:
				_strike_if(_distance() <= _md.spin_radius + 4.0, _md.special_damage)
				_burn_arc(0.0, TAU, _md.spin_radius * 0.8, 8)
			else:
				_strike_sweep()
			_marker.clear()
			EventBus.sfx_requested.emit(&"boss_sweep")
			_change_state(State.ATTACK)
		State.ATTACK:
			if _state_time >= data.attack_active_time:
				_sweeps_left -= 1
				if _sweeps_left > 0 and _move == SWEEP:
					_side = -_side
					_begin_sweep(_md.follow_windup + 0.1)
				else:
					_change_state(State.RECOVER)
		State.RECOVER:
			if is_planted():
				_tick_plant(delta)
			elif _move == &"feint":
				if _state_time >= _md.feint_pause:
					_begin_sweep(_md.follow_windup)
			elif _state_time >= data.attack_recover_time:
				_move = &""
				_change_state(State.CHASE)
		_:
			super._process_attack(delta)


func _strike_sweep() -> void:
	var sector: PackedFloat32Array = _marker.get_sector()
	if sector.size() != 5:
		return
	if target != null and is_instance_valid(target):
		var middle: float = (sector[3] + sector[4]) * 0.5
		var off: float = absf(angle_difference(middle, global_position.angle_to_point(target.global_position)))
		_strike_if(off <= SWEEP_ANGLE * 0.5 and _distance() <= _md.special_range + 4.0, data.attack_damage)
	_burn_arc(sector[3], sector[4], _md.special_range * 0.8, 4)


## The lane the torch leaves burning.
func _burn_arc(from: float, to: float, distance: float, pieces: int) -> void:
	var full: bool = to - from >= TAU - 0.01
	for i: int in pieces:
		var share: float = float(i) / float(pieces) if full else float(i) / float(pieces - 1)
		RiteFire.light(get_parent(), global_position + Vector2.from_angle(lerpf(from, to, share)) * distance, FIRE_RADIUS, _md.burn_time, 1, target)


# --- planting the torch --------------------------------------------------------------------------------

func _plant() -> void:
	_move = PLANT
	_change_state(State.RECOVER)
	var side: Vector2 = _aim()
	pole = TorchPole.new()
	pole.hits_needed = _md.hits_needed
	pole.maren = target
	get_parent().add_child(pole)
	pole.global_position = global_position + side * 16.0
	pole.broken.connect(func() -> void: _pole_down.call_deferred())
	EventBus.sfx_requested.emit(&"boss_slam")
	RiteFire.light(get_parent(), pole.global_position, POLE_FIRE, _md.window_time, 1, target).add_to_group(&"torch_pole_fire")
	_open_window(_md.window_time, &"TORCH_POLE_PROMPT", &"hint_torch_pole", &"MAREN_HINT_TORCH")
	if is_raging():
		_fan_left = FAN_WARNING
		for i: int in _fan_lanes.size():
			_fan_lanes[i].show_lane(side.rotated(FAN_ANGLES[i]), FAN_LENGTH, FAN_WIDTH)


func _tick_plant(delta: float) -> void:
	if _fan_left > 0.0:
		_fan_left -= delta
		for lane: DangerLane in _fan_lanes:
			lane.progress = 1.0 - _fan_left / FAN_WARNING
		if _fan_left <= 0.0:
			_fire_fan()
	_window_left -= delta
	if _window_left <= 0.0:
		_window_left = 0.01
		_remove_pole()
		_close_window(false)
		_begin_circle()


func _fire_fan() -> void:
	for lane: DangerLane in _fan_lanes:
		for k: int in range(2, 7):
			RiteFire.light(get_parent(), global_position + lane.direction * (FAN_LENGTH * float(k) / 6.0), FIRE_RADIUS, _md.burn_time, 1, target)
		lane.clear()
	EventBus.sfx_requested.emit(&"wisp_burst")


func _pole_down() -> void:
	if not is_planted():
		return
	EventBus.sfx_requested.emit(&"tree_fall")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -10), Vector2.UP, 18, 80.0)
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, 80.0, 1.2, 0.5)
	_remove_pole()
	_close_window(true)


func _remove_pole() -> void:
	if pole != null and is_instance_valid(pole):
		pole.queue_free()
	pole = null
	for node: Node in get_tree().get_nodes_in_group(&"torch_pole_fire"):
		node.queue_free()
	_fan_left = 0.0
	for lane: DangerLane in _fan_lanes:
		lane.clear()


func _cancel_attack() -> void:
	if _marker != null:
		_marker.clear()
	if is_inside_tree():
		_remove_pole()
	_window_left = 0.0
	_feint = false
	_sweeps_left = 0
	_move = &""


func _draw() -> void:
	if is_planted():
		_draw_clock(Vector2(0, -60), _md.window_time)
