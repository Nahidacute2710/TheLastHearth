class_name AshAlpha
extends AshWolf
## Mini-boss of the Burnt Edge, room R1-10 (D2, COMBAT_V2.md §8.6): the Ash-Eyed Alpha. A beast that
## hunts, not one that stands in front of her.
## Moves: pounce · three pounces in a row, re-aimed · jaws twice · circles, then pounces · high leap
## onto her shadow · kicks ash in her eyes · ring howl (`child_count` wolves round her, an orange line
## joins them: break the ring and it loses heart, worth less each time, HabitMemory "ring") · throat
## bite (violet) · fake pounce. Phase 2, the hunt: gone into the trees, crosses the clearing three
## times, each run drawn on the ground first. Phase 3: four pounces on end, then it stands
## panting: the best opening of the fight.

signal ring_ended(broken: bool)

const WOLF_SCENE: PackedScene = preload("res://scenes/enemies/ash_wolf.tscn")
const RING_RADIUS: float = 84.0
const RING_CRACK: float = 85.0
const RING_STUN: float = 1.5
const FRENZY_TIME: float = 5.0
const FAST: float = 0.86
const FRENZIED: float = 0.72
const HOWL_COLOR: Color = Color(1.0, 0.85, 0.35)
const PROMPT_COLOR: Color = Color(1.0, 0.6, 0.2)
const HINT_FLAG: StringName = &"hint_alpha_ring"
const LEAP_TIME: float = 0.85
const LEAP_FIX: float = 0.45
const LEAP_RADIUS: float = 27.0
const LEAP_HEIGHT: float = 74.0
const HUNT_RUNS: int = 3
## D5: the runs were what killed (bot logs): each one is announced longer and is over before the next is drawn.
const HUNT_EVERY: float = 1.35
const HUNT_WARN: float = 0.95
const HUNT_RUN: float = 0.24
const HUNT_WIDTH: float = 11.0
## Follow-up leaps of a chain: long enough to see the line turn (a guard needs about 0.3 s).
const CHAIN_WINDUP: float = 0.52
const STORM_BLOWS: int = 4
## It stands panting after the storm: the opening of the last phase.
const STORM_REST: float = 2.1
const COURT: Vector2 = Vector2(168, 74)
const ASH_SLOW: float = 0.6
const ASH_TIME: float = 1.6

var rage: MiniBossRage = null
var ring: PackRing = null

var _md: MiniBossData = null
var _frenzy_left: float = 0.0
var _ash_left: float = 0.0
var _leap_from: Vector2 = Vector2.ZERO
var _leap_to: Vector2 = Vector2.ZERO
var _zone: LandingZone = null
var _away: bool = false
var _runs_left: int = 0
var _run_wait: float = 0.0
var _run_time: float = -1.0
var _run_a: Vector2 = Vector2.ZERO
var _run_b: Vector2 = Vector2.ZERO


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("AshAlpha needs MiniBossData.")
		return
	glint.position = Vector2(0.0, -20.0)
	moves.stand_at = 62.0
	moves.breath = 1.05
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func _on_phase() -> void:
	WarmSpot.renew_all(get_tree())
	moves.tempo = FAST
	# D4: the last phase opens with what she already knows, then the new thing on top of it.
	if rage.phase == 2:
		moves.queue(&"hunt")
	else:
		moves.queue(&"hunt", &"storm_1")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	var length: float = data.dash_speed * data.dash_time
	var list: Array[EnemyMove] = [
		_leap_at(&"pounce", data.windup_time, 0.75).near(36.0, 120.0).weighs(2.6, 1.0),
		_leap_at(&"triple_1", data.windup_time, 0.08).near(44.0, 130.0).weighs(2.2, 5.0, 1).then(&"triple_2"),
		_leap_at(&"triple_2", CHAIN_WINDUP, 0.12).then(&"triple_3"),
		_leap_at(&"triple_3", 0.6, 1.3),
		EnemyMove.make(&"jaws", 0.6, 0.12, 0.16).near(0.0, 38.0).arc(38.0, 46.0).hurts(1, 100.0).weighs(3.0, 1.0).then(&"jaws_again"),
		EnemyMove.make(&"jaws_again", 0.42, 0.12, 0.9).near(INF, INF).arc(41.0, 46.0).hurts(1, 180.0),
		EnemyMove.make(&"side_run", 0.24, 0.55, 0.05).near(20.0, 110.0).weighs(1.5, 3.5, 1).begins(_pick_side).runs(_side_run) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.guarding > 0.4 or read.side < 60.0 else 1.0).then(&"pounce"),
		EnemyMove.make(&"leap", 0.5, LEAP_TIME, 0.95).near(50.0, 240.0).hurts(1, 230.0).weighs(1.8, 5.0, 1).blind() \
				.when(func(read: MarenRead) -> float: return 2.5 if read.eating or read.distance > 120.0 else 1.0) \
				.strikes(_leap_up).runs(_in_the_air).finishes(_end_leap),
		EnemyMove.make(&"ash_kick", 0.5, 0.14, 0.45).near(0.0, 74.0).arc(76.0, 34.0).weighs(1.3, 5.0, 1).answering(&"backstab").strikes(_kick_ash),
		EnemyMove.make(&"throat_bite", 0.8, 0.3, 0.95).near(20.0, 74.0).lane(78.0, 9.0).hurts(1, 60.0).weighs(0.8, 5.0, 1).unblockable().aims(0.6).runs(_pounce) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.8),
		EnemyMove.make(&"ring_howl", 0.9, 0.12, 0.9).near(0.0, 260.0).weighs(2.2, 13.0, 1).blind().sounds(&"alpha_howl") \
				.when(func(_read: MarenRead) -> float: return 0.0 if is_ring_up() else 1.0).strikes(_call_ring),
		EnemyMove.make(&"fake_pounce", 0.45, 0.0, 0.22).near(36.0, 120.0).lane(length, 8.0).weighs(0.7, 6.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.7),
		EnemyMove.make(&"hunt", 0.6, HUNT_RUNS * HUNT_EVERY + 0.35, 2.0).near(0.0, 300.0).hurts(1, 200.0).weighs(1.7, 16.0, 1).blind().sounds(&"alpha_howl") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0) \
				.strikes(_into_the_trees).runs(_hunt).finishes(_come_back),
	]
	var count: int = STORM_BLOWS
	for i: int in count:
		var blow: EnemyMove = _leap_at(StringName("storm_%d" % (i + 1)), 0.7 if i == 0 else CHAIN_WINDUP, 0.12 if i < count - 1 else STORM_REST)
		if i == 0:
			blow.near(0.0, 260.0).weighs(1.6, 18.0, 1).when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0)
		if i < count - 1:
			blow.then(StringName("storm_%d" % (i + 2)))
		list.append(blow)
	return list


func _leap_at(id: StringName, windup: float, recover: float) -> EnemyMove:
	return EnemyMove.make(id, windup, data.dash_time, recover).near(INF, INF).lane(data.dash_speed * data.dash_time, 9.0) \
			.hurts(data.attack_damage, data.attack_knockback).aims(0.7).runs(_pounce)


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	return &"howl" if is_howling() else &""


func is_feinting() -> bool:
	return _feint


func is_howling() -> bool:
	return get_move() in [&"ring_howl", &"hunt"] and state == State.WINDUP


func is_frenzied() -> bool:
	return _frenzy_left > 0.0


func is_ring_up() -> bool:
	return ring != null and is_instance_valid(ring) and not ring.is_queued_for_deletion()


## Out of sight among the trees (phase 2).
func is_away() -> bool:
	return _away


func _physics_process(delta: float) -> void:
	if _frenzy_left > 0.0:
		_frenzy_left -= delta
		if _frenzy_left <= 0.0:
			moves.tempo = FAST if rage.is_raging() else 1.0
	if _ash_left > 0.0:
		_ash_left -= delta
		if target is Player and is_instance_valid(target):
			(target as Player).wade(ASH_SLOW)
	super._physics_process(delta)
	queue_redraw()


func _process_chase(delta: float) -> void:
	moves.chase(delta)


# --- high leap -------------------------------------------------------------------------------------

func _leap_up() -> void:
	_leap_from = global_position
	_leap_to = target.global_position if target != null and is_instance_valid(target) else global_position
	_zone = LandingZone.make(self, LEAP_RADIUS)
	_body_shape.set_deferred(&"disabled", true)
	EventBus.sfx_requested.emit(&"wolf_growl")
	SkillFx.smoke(get_parent(), global_position, 12.0)


func _in_the_air(delta: float) -> void:
	var t: float = clampf(_state_time / LEAP_TIME, 0.0, 1.0)
	if _state_time < LEAP_FIX and target != null and is_instance_valid(target):
		_leap_to = _leap_to.lerp(target.global_position, minf(delta * 9.0, 1.0))
	velocity = Vector2.ZERO
	global_position = _leap_from.lerp(_leap_to, smoothstep(0.0, 1.0, t))
	_sprite.position.y = -sin(t * PI) * LEAP_HEIGHT
	if _zone != null and is_instance_valid(_zone):
		_zone.track(_leap_to, (_state_time - LEAP_FIX) / (LEAP_TIME - LEAP_FIX), _state_time >= LEAP_FIX)


func _end_leap() -> void:
	var landed: bool = _state_time >= LEAP_TIME - 0.05 and state == State.ATTACK
	_sprite.position.y = 0.0
	_body_shape.set_deferred(&"disabled", state == State.DEAD)
	if _zone != null and is_instance_valid(_zone):
		_zone.done()
	_zone = null
	if not landed:
		return
	EventBus.sfx_requested.emit(&"ground_slam")
	SkillFx.rocks(get_parent(), global_position, 6)
	SkillFx.smoke(get_parent(), global_position, LEAP_RADIUS)
	for victim: Node2D in moves.victims():
		if victim.global_position.distance_to(global_position) <= LEAP_RADIUS + 4.0:
			moves.strike(victim, 1, 230.0)


# --- ash in her eyes -------------------------------------------------------------------------------

func _kick_ash() -> void:
	EventBus.sfx_requested.emit(&"wisp_puff")
	for i: int in 4:
		SkillFx.smoke(get_parent(), global_position + moves.aim.rotated((i - 1.5) * 0.3) * (26.0 + 14.0 * i), 14.0)
	for victim: Node2D in moves.victims():
		var to: Vector2 = victim.global_position - global_position
		if to.length() > 80.0 or absf(moves.aim.angle_to(to)) > deg_to_rad(38.0):
			continue
		if victim is Player and not (victim as Player).get_hurtbox().is_invulnerable():
			_ash_left = ASH_TIME


# --- the hunt --------------------------------------------------------------------------------------

func _into_the_trees() -> void:
	_away = true
	_runs_left = HUNT_RUNS
	_run_wait = 0.25
	_run_time = -1.0
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.start_invulnerability(HUNT_RUNS * HUNT_EVERY + 1.5)
	SkillFx.smoke(get_parent(), global_position + Vector2(0, -10), 26.0)
	_sprite.visible = false
	# The pack waits while it runs: one danger to read at a time.
	if is_ring_up():
		for wolf: Node2D in ring.get_wolves():
			(wolf as Enemy).moves.rest(HUNT_RUNS * HUNT_EVERY + 0.6)


## Eyes at the edge, a line across the clearing, then the whole wolf along it.
func _hunt(delta: float) -> void:
	velocity = Vector2.ZERO
	if _run_time >= 0.0:
		_run_time += delta
		var t: float = (_run_time - HUNT_WARN) / HUNT_RUN
		global_position = _run_a.lerp(_run_b, clampf(t, 0.0, 1.0))
		_sprite.visible = t > 0.0 and t < 1.0
		if t >= 1.0:
			_run_time = -1.0
			SkillFx.smoke(get_parent(), global_position + Vector2(0, -8), 14.0)
		elif t > 0.0 and Vfx.enabled():
			SkillFx.ash_puff(get_parent(), global_position, 10.0, 3)
	_run_wait -= delta
	if _run_wait > 0.0 or _runs_left <= 0 or target == null or not is_instance_valid(target):
		return
	_runs_left -= 1
	_run_wait = HUNT_EVERY
	var way: Vector2 = Vector2.from_angle([0.0, 0.5, PI - 0.5, PI][(_runs_left + randi() % 2 * 2) % 4])
	var middle: Vector2 = target.global_position
	_run_a = middle - way * 150.0
	_run_b = middle + way * 150.0
	_run_time = 0.0
	global_position = _run_a
	reset_physics_interpolation()
	face(way)
	var lane: LaneStrike = LaneStrike.across(self, middle, way, 300.0, HUNT_WARN + HUNT_RUN * 0.4, &"none")
	lane.half_width = HUNT_WIDTH
	lane.damage = 1
	lane.sound = &"alpha_snarl"
	EventBus.sfx_requested.emit(&"wolf_growl")


func _come_back() -> void:
	if not _away:
		return
	_away = false
	_run_time = -1.0
	_sprite.visible = true
	_body_shape.set_deferred(&"disabled", state == State.DEAD)
	# Back on open ground: from where its last run ended, towards the middle until nothing is in the way.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 12.0
	var spot: Vector2 = _inside(global_position)
	for i: int in 12:
		if SummonSpot.is_free(get_world_2d().direct_space_state, spot, circle):
			break
		spot = spot.move_toward(home_position, 16.0)
	global_position = spot
	reset_physics_interpolation()
	SkillFx.smoke(get_parent(), global_position + Vector2(0, -10), 20.0)


func _inside(at: Vector2) -> Vector2:
	return Vector2(clampf(at.x, home_position.x - COURT.x, home_position.x + COURT.x), clampf(at.y, home_position.y - COURT.y, home_position.y + COURT.y))


# --- the ring --------------------------------------------------------------------------------------

func _call_ring() -> void:
	if target == null or not is_instance_valid(target) or is_ring_up():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	ring = PackRing.new()
	ring.time = _md.window_time
	get_parent().add_child(ring)
	ring.global_position = global_position
	ring.ended.connect(_on_ring_ended)
	var start: float = rng.randf() * TAU
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SummonSpot.BODY_RADIUS
	for i: int in _md.child_count:
		var wolf: AshWolf = WOLF_SCENE.instantiate() as AshWolf
		var wolf_data: EnemyData = wolf.data.duplicate()
		wolf_data.loot = []
		wolf_data.max_health = _md.child_health
		wolf.data = wolf_data
		wolf.pack_slot = i
		var at: Vector2 = target.global_position + Vector2.from_angle(start + TAU * float(i) / float(_md.child_count)) * RING_RADIUS
		if not SummonSpot.is_free(space, at, circle):
			at = SummonSpot.find(self, target.global_position, rng, Rect2(), at)
		SummonSpot.place(self, wolf, at, target)
		ring.add_wolf(wolf)
	WorldText.over(self, tr(&"ALPHA_RING_PROMPT"), PROMPT_COLOR, _md.window_time, true)
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_RING")


func _on_ring_ended(broken: bool) -> void:
	ring = null
	ring_ended.emit(broken)
	if state == State.DEAD:
		return
	if not broken:
		EventBus.sfx_requested.emit(&"alpha_snarl")
		_frenzy_left = FRENZY_TIME
		moves.tempo = FRENZIED
		return
	EventBus.sfx_requested.emit(&"alpha_whimper")
	var worth: float = crack.habits.factor(&"ring") if crack != null else 1.0
	if _away or (crack != null and crack.add(RING_CRACK, &"ring")) or is_shattered():
		return
	if worth > 0.0:
		stun(RING_STUN * worth, true)


func _draw() -> void:
	if is_howling():
		var grown: float = clampf(_state_time / 0.9, 0.0, 1.0)
		draw_arc(Vector2(0, -10), 10.0 + 30.0 * grown, 0.0, TAU, 24, Color(HOWL_COLOR, 1.0 - grown * 0.6), 2.0)
	if _sprite.position.y < -2.0:
		var high: float = -_sprite.position.y / LEAP_HEIGHT
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, lerpf(14.0, 7.0, high), Color(0.0, 0.0, 0.05, 0.45))
		draw_set_transform(Vector2.ZERO)
	if is_ring_up():
		var left: float = ring.time_left() / maxf(ring.time, 0.01)
		draw_arc(Vector2(0, -36), 6.0, -PI * 0.5, -PI * 0.5 + TAU * left, 16, PROMPT_COLOR, 2.0)
	if is_frenzied() and _sprite.visible:
		draw_circle(Vector2(-3, -16), 1.5, Color(1.0, 0.3, 0.2))
		draw_circle(Vector2(3, -16), 1.5, Color(1.0, 0.3, 0.2))


## Its end: it walks three steps towards the howling rock, calls once, lies down and stops; then there is only ash with the shape of a wolf.
func _fall() -> void:
	_sprite.visible = true
	_sprite.position.y = 0.0
	_sprite.modulate = Color.WHITE
	var parent: Node = get_parent()
	var rock: Vector2 = Vector2(home_position.x, home_position.y - 50.0)
	var way: Vector2 = global_position.direction_to(rock)
	face(way)
	ending_pose = &"walk"
	var tween: Tween = create_tween()
	for i: int in 3:
		tween.tween_property(self, "global_position", global_position + way * 7.0 * (i + 1), 0.28)
		tween.tween_callback(func() -> void: SkillFx.smoke(parent, global_position, 7.0))
		tween.tween_interval(0.16)
	tween.tween_callback(func() -> void:
		ending_pose = &"howl"
		EventBus.sfx_requested.emit(&"alpha_howl"))
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void: ending_pose = &"stunned")
	tween.tween_property(_sprite, "scale:y", _sprite.scale.y * 0.66, 0.5)
	tween.tween_property(_sprite, "modulate", DEATH_ASH_TINT, 0.9)
	tween.tween_callback(func() -> void:
		CombatFx.ash_burst(parent, global_position, _body_radius())
		_death_fx())
	tween.tween_property(_sprite, "modulate", Color(DEATH_ASH_TINT, 0.0), 0.6)
	tween.tween_callback(queue_free)


func _on_died() -> void:
	if is_ring_up():
		ring.dissolve()
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var wolf: AshWolf = node as AshWolf
		if wolf != null and wolf != self and wolf.hunts and not wolf.is_dead():
			wolf.crumble()
	super._on_died()
