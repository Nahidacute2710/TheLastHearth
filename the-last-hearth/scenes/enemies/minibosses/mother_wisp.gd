class_name MotherWisp
extends AshWisp
## Mini-boss of Ash Forest floor 3, room R3-06 (C5.2, redesign/BOSSES.md §4.2): the Mother Wisp.
## Floats at range and spits slow embers at Maren (a volley of `fan_count`, glint first). Loop:
## every `special_interval` it splits into `child_count` sparks (WispSpark) and is gone; one spark
## carries its core (white ring, "THE BRIGHT CORE!"). After `window_time` the sparks fly back along
## dotted lines and merge. Core spark killed before the merge → it comes back dimmed: no heal,
## stunned `success_stun`, no armor. Core alive → it heals `success_damage_ratio` of its max health.
## Phase 2 at MiniBossData.phase2_ratio: roars, wider volleys (`chain_barrels` embers), splits more
## often, and some volleys are feints (it swells, no glint, puffs out; then a real volley).

signal merged(core_lost: bool)

const EMBER_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const SPARK_SCENE: PackedScene = preload("res://scenes/enemies/minibosses/wisp_spark.tscn")
const EMBER_TINT: Color = Color(1.5, 0.75, 0.3)
const SPLIT_TIME: float = 0.6
const RECALL_TIME: float = 1.2
const SPREAD: float = 44.0
const KEEP_DISTANCE: float = 96.0
const PHASE2_SPLIT_FACTOR: float = 0.75
const PROMPT_COLOR: Color = Color(1.0, 0.95, 0.75)
const TRAIL_COLOR: Color = Color(1.0, 0.9, 0.6, 0.7)
const HINT_FLAG: StringName = &"hint_mother_core"
enum Move { VOLLEY, SPLIT }

var rage: MiniBossRage = null
var move: Move = Move.VOLLEY
var split: bool = false

var _md: MiniBossData = null
var _sparks: Array = []
var _split_left: float = 0.0
var _apart_left: float = 0.0
var _recalling: bool = false
var _merge_at: Vector2 = Vector2.ZERO
var _windup_now: float = 0.7
var _feint_follow: bool = false
var _volley_left: float = 0.0


func _ready() -> void:
	super._ready()
	_md = data as MiniBossData
	if _md == null:
		push_error("MotherWisp needs MiniBossData.")
		return
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -18.0)
	add_child(glint)
	_split_left = _md.special_interval * 0.6
	rage = MiniBossRage.new(self, _md.phase2_ratio)


func is_feinting() -> bool:
	return _feint


## Sparks still flying (freed ones dropped first, BUG-002).
func get_sparks() -> Array[WispSpark]:
	var out: Array[WispSpark] = []
	for spark: Variant in _sparks:
		if is_instance_valid(spark) and not (spark as Node).is_queued_for_deletion() and not (spark as Enemy).is_dead():
			out.append(spark as WispSpark)
	_sparks = out
	return out


func get_core() -> WispSpark:
	for spark: WispSpark in get_sparks():
		if spark.core:
			return spark
	return null


func _physics_process(delta: float) -> void:
	if _md == null:
		return
	if split:
		_tick_apart(delta)
		queue_redraw()
		return
	if state != State.IDLE and state != State.DEAD:
		_split_left = maxf(_split_left - delta, 0.0)
		_volley_left = maxf(_volley_left - delta, 0.0)
	super._physics_process(delta)


func _process_chase(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if _split_left <= 0.0 and state == State.CHASE:
		_start_split()
		return
	var distance: float = global_position.distance_to(target.global_position)
	if (_volley_left <= 0.0 or _feint_follow) and distance <= data.attack_range and can_see_target(data.attack_range):
		_start_volley()
		return
	var away: Vector2 = target.global_position.direction_to(global_position)
	var want: Vector2 = target.global_position + away * KEEP_DISTANCE
	_walk_to(want, data.move_speed)


func _start_volley() -> void:
	move = Move.VOLLEY
	_volley_left = _md.special_interval * 0.35
	_feint = not _feint_follow and rage.is_raging() and randf() < _md.feint_chance
	_windup_now = _md.follow_windup if _feint_follow else data.windup_time
	_feint_follow = false
	_marker.clear()
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(data.windup_sfx)


func _start_split() -> void:
	move = Move.SPLIT
	_feint = false
	_windup_now = SPLIT_TIME
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"wisp_split")


## The split is not a hit: no glint before it.
func _current_windup() -> float:
	return INF if move == Move.SPLIT else _windup_now


## Hits do not interrupt the volley either (like a swelling wisp).
func _process_attack(_delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time < _windup_now:
				return
			if move == Move.SPLIT:
				_split_apart()
			elif _feint:
				_feint = false
				_feint_follow = true
				EventBus.sfx_requested.emit(&"wisp_puff")
				_change_state(State.RECOVER)
			else:
				_fire_volley()
				_change_state(State.RECOVER)
		_:
			velocity = Vector2.ZERO
			if _state_time >= (_md.feint_pause if _feint_follow else data.attack_recover_time):
				_change_state(State.CHASE)


func _fire_volley() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"wisp_spit")
	var from: Vector2 = global_position + Vector2(0.0, -10.0)
	var aim: Vector2 = ThrownRock.aim_at(from, target, data.projectile_speed, 0.3)
	var count: int = _md.chain_barrels if rage.is_raging() else _md.fan_count
	for i: int in count:
		var offset: float = (float(i) - float(count - 1) * 0.5) * deg_to_rad(_md.fan_degrees)
		var ember: ThrownRock = EMBER_SCENE.instantiate() as ThrownRock
		ember.modulate = EMBER_TINT
		get_parent().add_child(ember)
		ember.launch(from, aim.rotated(offset), data, self)


# --- split loop ------------------------------------------------------------------------------------

func _split_apart() -> void:
	split = true
	_recalling = false
	_apart_left = _md.window_time
	_merge_at = global_position
	_sprite.visible = false
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	velocity = Vector2.ZERO
	var core_index: int = randi() % _md.child_count
	for i: int in _md.child_count:
		var spark: WispSpark = SPARK_SCENE.instantiate() as WispSpark
		spark.core = i == core_index
		var spark_data: EnemyData = spark.data.duplicate()
		spark_data.loot = []
		spark_data.max_health = _md.child_health * (2 if spark.core else 1)
		spark_data.attack_damage = 1
		spark.data = spark_data
		var at: Vector2 = global_position + Vector2.from_angle(TAU * float(i) / float(_md.child_count)) * SPREAD
		if target != null and is_instance_valid(target):
			SummonSpot.place(self, spark, at, target)
		else:
			get_parent().add_child(spark)
			spark.global_position = at
		_sparks.append(spark)
		if spark.core:
			WorldText.show_at(spark, spark.global_position + Vector2(0.0, -20.0), tr(&"MOTHER_CORE_PROMPT"), PROMPT_COLOR, _md.window_time - RECALL_TIME, true)
	_hint_once()


func _tick_apart(delta: float) -> void:
	_apart_left -= delta
	if not _recalling and _apart_left <= RECALL_TIME:
		_recalling = true
		EventBus.sfx_requested.emit(&"wisp_recall")
		for spark: WispSpark in get_sparks():
			spark.recall(_merge_at)
	if _apart_left <= 0.0:
		_merge()


func _merge() -> void:
	var core_lost: bool = get_core() == null
	for spark: WispSpark in get_sparks():
		spark.queue_free()
	_sparks.clear()
	split = false
	_recalling = false
	_sprite.visible = true
	global_position = _merge_at
	_body_shape.set_deferred(&"disabled", false)
	_hurtbox.set_deferred(&"monitorable", true)
	_split_left = _md.special_interval * (PHASE2_SPLIT_FACTOR if rage.is_raging() else 1.0)
	move = Move.VOLLEY
	_change_state(State.CHASE)
	merged.emit(core_lost)
	if core_lost:
		EventBus.sfx_requested.emit(&"wisp_dim")
		stun(_md.success_stun, true)
		_armor_broken_left = maxf(_armor_broken_left, _md.success_stun)
	else:
		EventBus.sfx_requested.emit(&"wisp_merge")
		_health.heal(maxi(roundi(_health.max_health * _md.success_damage_ratio), 1))


func _hint_once() -> void:
	if GameState.has_flag(HINT_FLAG) or target == null or not is_instance_valid(target):
		return
	GameState.set_flag(HINT_FLAG)
	WorldText.show_at(target, target.global_position + Vector2(0.0, -26.0), tr(&"MAREN_HINT_CORE"), Color(1.0, 0.95, 0.8), 4.0)


func _draw() -> void:
	if not split or not _recalling:
		return
	for spark: WispSpark in get_sparks():
		var a: Vector2 = to_local(spark.global_position)
		var b: Vector2 = to_local(_merge_at)
		var length: float = a.distance_to(b)
		var d: float = 0.0
		while d < length:
			draw_circle(a.lerp(b, d / length), 1.0, TRAIL_COLOR)
			d += 8.0


func _on_died() -> void:
	for spark: WispSpark in get_sparks():
		spark.queue_free()
	_sparks.clear()
	super._on_died()
