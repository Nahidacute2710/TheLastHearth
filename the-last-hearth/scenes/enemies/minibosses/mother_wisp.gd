class_name MotherWisp
extends AshWisp
## Mini-boss of the Heart of the Forest, room R4-06 (D2, COMBAT_V2.md §8.6): the Mother Wisp. Every
## light that went out in the forest came to her. Three lamp posts stand round the nest (free here).
## Two ways through: bring her down, or lead her children home. Each child that falls asleep in a
## burning lamp takes some of her anger with it; HOME_GOAL of them and she stops by herself (same
## reward). A child killed makes her faster for a while.
## Moves: volley · spiral · dart · flames round her · calls children · draws the light out of a lamp ·
## swells and bursts (violet) · blinks away · fake swell. Phase 2: comes apart into sparks that rush
## her one after another. Phase 3: storm, the spiral both ways.

signal child_home(count: int)

const CHILD_SCENE: PackedScene = preload("res://scenes/enemies/ash_wisp.tscn")
const FLAME_TINT: Color = Color(1.5, 0.75, 0.3)
const HOME_GOAL: int = 6
const HOME_SHARE: float = 0.09
const MAX_CHILDREN: int = 2
const GRIEF_TIME: float = 4.0
const GRIEF: float = 0.85
const FAST: float = 0.86
const HEART: Vector2 = Vector2(0, -14)
const SWELL: float = 54.0
const ORBIT_COUNT: int = 5
const ORBIT_IN: float = 24.0
const ORBIT_OUT: float = 66.0
const LAMP_REACH: float = 260.0
const HINT_FLAG: StringName = &"hint_mother_children"
const HOME_COLOR: Color = Color(1.0, 0.9, 0.6)
## D5: her sparks were what killed (bot logs): announced longer, and one at a time.
const APART_SPARKS: int = 4
const APART_EVERY: float = 1.05
const APART_WARN: float = 1.05
## D5: a hit on Maren is answered by a pause, hers and longer her children's: what killed was never one
## blow but three of them from three sides within two seconds.
const EASE: float = 0.9
const EASE_CHILDREN: float = 2.2
const COURT: Vector2 = Vector2(170, 76)

var rage: MiniBossRage = null
## Children asleep in a lamp so far.
var home_count: int = 0
## She stopped by herself: nobody struck the last blow.
var calm: bool = false

var _md: MiniBossData = null
var _children: Array = []
var _lamps: Array[Lantern] = []
var _grief_left: float = 0.0
var _shots: int = 0
var _beat: float = 0.0
var _turn: float = 0.0
var _orbit: float = 0.0
var _orbit_hit: float = 0.0
var _apart: bool = false
var _draining: Lantern = null


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("MotherWisp needs MiniBossData.")
		return
	glint.position = Vector2(0.0, -26.0)
	moves.stand_at = 92.0
	moves.breath = 0.95
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func _on_phase() -> void:
	WarmSpot.renew_all(get_tree())
	moves.tempo = FAST
	# D4: the last phase opens with what she already knows, then the new thing on top of it.
	if rage.phase == 2:
		moves.queue(&"come_apart")
	else:
		moves.queue(&"come_apart", &"storm")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"volley", data.windup_time, 0.1, 0.8).near(50.0, 230.0).weighs(2.4, 1.2).sounds(&"wisp_hiss").strikes(_volley),
		EnemyMove.make(&"spiral", 0.7, 1.7, 0.8).near(30.0, 230.0).weighs(1.7, 4.5, 1).blind().sounds(&"wisp_hiss").strikes(_first_shot).runs(_spiral.bind(0.11, 1)),
		EnemyMove.make(&"dart", 0.55, 0.42, 0.75).near(40.0, 150.0).lane(118.0, 11.0).hurts(1, 170.0).weighs(2.0, 2.5, 1).aims(0.7).runs(_rush),
		EnemyMove.make(&"orbit", 0.6, 2.6, 0.6).near(0.0, 110.0).ring(ORBIT_OUT, ORBIT_IN - 12.0).weighs(1.9, 6.0, 1).blind() \
				.strikes(_light_orbit).runs(_run_orbit).finishes(func() -> void: _orbit = 0.0),
		EnemyMove.make(&"call", 0.7, 0.1, 0.6).near(0.0, 260.0).weighs(2.0, 11.0, 1).blind().sounds(&"wisp_recall") \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_children_near().size() < MAX_CHILDREN - 1 else 0.0).strikes(_call_children),
		EnemyMove.make(&"drain", 1.0, 0.1, 0.8).near(0.0, 260.0).weighs(1.6, 9.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return float(_lit_lamps().size()) * 0.6).begins(_choose_lamp).strikes(_drain),
		EnemyMove.make(&"swell", 1.0, 0.18, 1.1).near(0.0, 60.0).circle(SWELL).hurts(1, 260.0).weighs(1.6, 5.0, 1).unblockable().aims(0.0) \
				.when(func(read: MarenRead) -> float: return 3.0 if read.guarding > 0.6 else 1.2).winds(_grow).strikes(_burst_open).finishes(func() -> void: _grow(0.0)),
		EnemyMove.make(&"blink", 0.35, 0.06, 0.2).near(0.0, 64.0).weighs(1.4, 5.0, 1).blind().sounds(&"wisp_puff") \
				.winds(func(ratio: float) -> void: _sprite.self_modulate.a = 1.0 - ratio * 0.9).strikes(_blink_away) \
				.finishes(func() -> void: _sprite.self_modulate.a = 1.0),
		EnemyMove.make(&"fake_swell", 0.5, 0.0, 0.25).near(0.0, 60.0).circle(SWELL).weighs(0.7, 7.0, 1).fake().winds(_grow).finishes(func() -> void: _grow(0.0)),
		EnemyMove.make(&"come_apart", 0.7, APART_EVERY * APART_SPARKS + 0.5, 1.8).near(0.0, 260.0).hurts(1, 150.0).weighs(1.7, 15.0, 1).blind().sounds(&"wisp_split") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0) \
				.strikes(_come_apart).runs(_rush_apart).finishes(_together),
		EnemyMove.make(&"storm", 0.8, 3.4, 1.7).near(0.0, 260.0).weighs(1.7, 17.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0).strikes(_first_shot).runs(_spiral.bind(0.26, 2)),
	]


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func is_feinting() -> bool:
	return _feint


## Lamps call her children, not her.
func _follow_light(_delta: float) -> bool:
	return false


func _flinches() -> bool:
	return false


func _physics_process(delta: float) -> void:
	if _lamps.is_empty() and state != State.IDLE and state != State.DEAD and is_inside_tree():
		_find_lamps()
	if _grief_left > 0.0:
		_grief_left -= delta
		if _grief_left <= 0.0:
			moves.tempo = FAST if rage.is_raging() else 1.0
	super._physics_process(delta)
	queue_redraw()


# --- fire ------------------------------------------------------------------------------------------

func _flame(way: Vector2) -> void:
	var ember: ThrownRock = EMBER_SCENE.instantiate() as ThrownRock
	ember.modulate = FLAME_TINT
	get_parent().add_child(ember)
	ember.launch(global_position + HEART, way, data, self)


func _volley() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"wisp_spit")
	var aim: Vector2 = ThrownRock.aim_at(global_position + HEART, target, data.projectile_speed, 0.3)
	var count: int = _md.fan_count + (2 if rage.is_raging() else 0)
	for i: int in count:
		_flame(aim.rotated((float(i) - float(count - 1) * 0.5) * deg_to_rad(_md.fan_degrees)))


func _first_shot() -> void:
	_beat = 0.0
	_shots = 0
	_turn = moves.aim.angle() + 0.9


## Arms of embers turning: walk with the gap.
func _spiral(delta: float, every: float, arms: int) -> void:
	velocity = Vector2.ZERO
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = every
	_shots += 1
	_turn += 0.46
	if _shots % 3 == 1:
		EventBus.sfx_requested.emit(&"wisp_spit")
	_flame(Vector2.from_angle(_turn))
	if arms > 1:
		_flame(Vector2.from_angle(PI - _turn * 1.0))
		_flame(Vector2.from_angle(_turn + PI))


func _rush(_delta: float) -> void:
	velocity = moves.aim * 280.0
	moves.hit_touching(13.0)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + HEART, -moves.aim, 1, 40.0)


func _light_orbit() -> void:
	_orbit = 0.01
	_orbit_hit = 0.0
	EventBus.sfx_requested.emit(&"wisp_spit")


## Flames circle her, wider and back: close to her or well outside is safe.
func _run_orbit(delta: float) -> void:
	_orbit += delta
	_orbit_hit = maxf(_orbit_hit - delta, 0.0)
	if target != null and is_instance_valid(target):
		velocity = global_position.direction_to(target.global_position) * data.move_speed * 0.8
	for at: Vector2 in get_orbit():
		for victim: Node2D in moves.victims():
			if _orbit_hit <= 0.0 and victim.global_position.distance_to(at) <= 11.0:
				_orbit_hit = 0.6
				moves.strike(victim, 1, 130.0)


## The flames round her now (global px).
func get_orbit() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _orbit > 0.0:
		var wide: float = lerpf(ORBIT_IN, ORBIT_OUT, 0.5 - 0.5 * cos(_orbit * TAU / 2.6))
		for i: int in ORBIT_COUNT:
			out.append(global_position + Vector2.from_angle(_orbit * 2.4 + TAU * i / ORBIT_COUNT) * wide * Vector2(1.0, 0.8))
	return out


func _grow(ratio: float) -> void:
	_sprite.scale = _sprite_base_scale * (1.0 + 0.55 * ratio)


func _burst_open() -> void:
	_grow(0.0)
	EventBus.sfx_requested.emit(&"wisp_burst")
	SkillFx.flame_burst(get_parent(), global_position, SWELL)
	moves.land_shape()


func _blink_away() -> void:
	if target == null or not is_instance_valid(target):
		return
	var way: Vector2 = target.global_position.direction_to(home_position).rotated(randf_range(-0.9, 0.9))
	var spot: Vector2 = _inside(target.global_position + way * 104.0)
	SkillFx.sparks(get_parent(), global_position + HEART, Vector2.UP, 8, 70.0)
	global_position = spot
	reset_physics_interpolation()
	SkillFx.sparks(get_parent(), spot + HEART, Vector2.UP, 8, 70.0)


func _inside(at: Vector2) -> Vector2:
	return Vector2(clampf(at.x, home_position.x - COURT.x, home_position.x + COURT.x), clampf(at.y, home_position.y - COURT.y, home_position.y + COURT.y))


# --- phase 2: apart --------------------------------------------------------------------------------

func _come_apart() -> void:
	_apart = true
	_beat = 0.1
	_shots = 0
	_sprite.visible = false
	for child: AshWisp in get_children_near():
		if child.moves != null:
			child.moves.rest(APART_EVERY * APART_SPARKS)
	_hurtbox.start_invulnerability(APART_EVERY * APART_SPARKS + 0.4)
	SkillFx.sparks(get_parent(), global_position + HEART, Vector2.UP, 18, 180.0)


## Sparks from every side, one after another; each one's way is drawn first.
func _rush_apart(delta: float) -> void:
	velocity = Vector2.ZERO
	_beat -= delta
	if _beat > 0.0 or _shots >= APART_SPARKS or target == null or not is_instance_valid(target):
		return
	_beat = APART_EVERY
	var way: Vector2 = Vector2.from_angle(TAU * 0.4 * _shots + _turn)
	_shots += 1
	var lane: LaneStrike = LaneStrike.across(self, target.global_position, way, 190.0, APART_WARN, &"fire")
	lane.half_width = 8.0
	lane.sound = &"wisp_spit"


func _together() -> void:
	if not _apart:
		return
	_apart = false
	_sprite.visible = true
	EventBus.sfx_requested.emit(&"wisp_merge")
	SkillFx.sparks(get_parent(), global_position + HEART, Vector2.UP, 12, 90.0)


# --- lamps and children ----------------------------------------------------------------------------

## The lamps of her clearing: old ones, their oil is still there. They cost nothing.
func _find_lamps() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"lanterns"):
		var post: Lantern = node as Lantern
		if post != null and post.global_position.distance_to(home_position) <= LAMP_REACH:
			post.coal_cost = 0
			_lamps.append(post)
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_CHILDREN")
	if target is Player and not (target as Player).get_hurtbox().hurt.is_connected(_ease_off):
		(target as Player).get_hurtbox().hurt.connect(_ease_off)


func _ease_off(damage: int, _knockback: Vector2, _source: Node2D) -> void:
	if damage <= 0 or state == State.DEAD:
		return
	moves.rest(EASE)
	for child: AshWisp in get_children_near():
		if child.moves != null:
			child.moves.rest(EASE_CHILDREN)


func _lit_lamps() -> Array[Lantern]:
	return _lamps.filter(func(post: Lantern) -> bool: return is_instance_valid(post) and post.is_lit)


func _choose_lamp() -> void:
	var burning: Array[Lantern] = _lit_lamps()
	_draining = burning.pick_random() if not burning.is_empty() else null


func _drain() -> void:
	if _draining != null and is_instance_valid(_draining):
		_draining.snuff()
	_draining = null


## Children still flying (freed ones dropped first, BUG-002).
func get_children_near() -> Array[AshWisp]:
	var out: Array[AshWisp] = []
	for child: Variant in _children:
		if is_instance_valid(child) and not (child as Node).is_queued_for_deletion() and not (child as Enemy).is_dead():
			out.append(child as AshWisp)
	_children = out
	return out


func _call_children() -> void:
	if target == null or not is_instance_valid(target):
		return
	# D3: one at a time until she is hurt; a child's burst stings, it does not maul (6 of 6 bot deaths here).
	for i: int in 2 if get_children_near().size() <= 1 and rage.is_raging() else 1:
		var child: AshWisp = CHILD_SCENE.instantiate() as AshWisp
		var bare: EnemyData = child.data.duplicate()
		bare.loot = []
		bare.warmth_on_kill = 0
		bare.attack_damage = 1
		child.data = bare
		child.lulled.connect(_on_child_home)
		child.tree_exiting.connect(_on_child_gone.bind(child))
		SummonSpot.place(self, child, _inside(global_position + Vector2.from_angle(randf() * TAU) * 40.0), target)
		_children.append(child)


func _on_child_home() -> void:
	if state == State.DEAD:
		return
	home_count += 1
	child_home.emit(home_count)
	EventBus.toast_requested.emit(tr(&"TOAST_WISP_HOME") % [home_count, HOME_GOAL])
	var share: int = maxi(roundi(_health.max_health * HOME_SHARE), 1)
	if home_count >= HOME_GOAL:
		calm = true
		_health.take_damage(_health.max_health)
	elif _health.current_health > share:
		_health.take_damage(share)


## Killed, not lulled: she felt that.
func _on_child_gone(child: AshWisp) -> void:
	if state == State.DEAD or child.is_lulled() or child.exploded or child.get_health().current_health > 0 or not is_inside_tree():
		return
	_grief_left = GRIEF_TIME
	moves.tempo = GRIEF
	EventBus.sfx_requested.emit(&"wisp_split")


func _cancel_attack() -> void:
	super._cancel_attack()
	_orbit = 0.0
	_draining = null
	if _sprite != null:
		_sprite.self_modulate.a = 1.0
		_sprite.visible = true
		_apart = false
		if _sprite_base_scale != Vector2.ZERO:
			_grow(0.0)


func _draw() -> void:
	var beat: float = Time.get_ticks_msec() * 0.001
	for at: Vector2 in get_orbit():
		SkillFx.draw_flames(self, to_local(at), 4.0, 3, beat, 9.0, 1.0)
		draw_circle(to_local(at), 3.0, Color(1.6, 1.3, 0.7))
	if _draining != null and is_instance_valid(_draining):
		# The light leaves the lamp along a thread, faster and faster.
		var from: Vector2 = to_local(_draining.global_position + Vector2(0, -16))
		var pull: float = clampf(_state_time, 0.0, 1.0)
		draw_line(from, HEART, Color(HOME_COLOR, 0.2 + 0.4 * pull), 1.0)
		for i: int in 6:
			draw_circle(from.lerp(HEART, fmod(beat * 1.4 + i / 6.0, 1.0)), 1.5 + pull, Color(HOME_COLOR, 0.9))
	if _grief_left > 0.0:
		draw_arc(HEART, 20.0 + 3.0 * sin(beat * 18.0), 0.0, TAU, 24, Color(1.4, 0.45, 0.3, 0.7), 1.5)


# --- the end ---------------------------------------------------------------------------------------

func _on_died() -> void:
	for child: AshWisp in get_children_near():
		if not child.is_lulled():
			child.crumble()
	_grow(0.0)
	super._on_died()


## Calm: she dims to a small lamp-coloured light and goes up through the trees. Beaten: she comes
## apart into all the lights she took, and every lamp of the clearing takes one back.
func _fall() -> void:
	var parent: Node = get_parent()
	_sprite.modulate = Color.WHITE
	_sprite.visible = true
	ending_pose = &"idle" if calm else &"stunned"
	var tween: Tween = create_tween()
	if calm:
		WorldText.over(self, tr(&"MOTHER_CALM"), HOME_COLOR, 3.0)
		EventBus.sfx_requested.emit(&"wisp_recall")
		tween.tween_property(_sprite, "modulate", Color(1.3, 1.1, 0.75), 0.9)
		tween.tween_property(_sprite, "scale", _sprite.scale * 0.45, 1.0)
	else:
		EventBus.sfx_requested.emit(&"wisp_split")
		for i: int in 4:
			tween.tween_callback(func() -> void:
				SkillFx.sparks(parent, global_position + HEART, Vector2.from_angle(TAU * i / 4.0), 7, 60.0)
				EventBus.sfx_requested.emit(&"wisp_puff"))
			tween.tween_property(_sprite, "scale", _sprite.scale * (0.85 - 0.15 * i), 0.3)
	tween.tween_callback(func() -> void:
		for post: Lantern in _lamps:
			if is_instance_valid(post):
				post.light(true)
				_send_light(parent, post)
		_death_fx())
	tween.tween_property(_sprite, "position:y", _sprite.position.y - 46.0, 1.2)
	tween.parallel().tween_property(_sprite, "modulate:a", 0.0, 1.2)
	tween.tween_callback(queue_free)


## Two of the lights she took, on their way back to a lamp.
func _send_light(parent: Node, post: Lantern) -> void:
	if not Vfx.enabled():
		return
	for i: int in 2:
		var spark: Sprite2D = Sprite2D.new()
		spark.texture = Vfx.light_texture()
		spark.scale = Vector2.ONE * 0.22
		spark.modulate = Color(1.0, 0.9, 0.7)
		spark.z_index = Vfx.Z_FX
		Vfx.make_unshaded(spark)
		parent.add_child(spark)
		var from: Vector2 = global_position + HEART
		var to: Vector2 = post.global_position + Vector2(0, -18)
		var bend: Vector2 = (to - from).orthogonal() * (0.35 if i == 0 else -0.35)
		spark.global_position = from
		var tween: Tween = spark.create_tween()
		tween.tween_method(func(t: float) -> void: spark.global_position = from.lerp(to, t) + bend * sin(t * PI), 0.0, 1.0, 1.5 + 0.35 * i).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tween.tween_property(spark, "modulate:a", 0.0, 0.25)
		tween.tween_callback(spark.queue_free)
