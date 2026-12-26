class_name AshAntler
extends BossEnemy
## Boss of the Ash Forest, room R4-12 (D2, COMBAT_V2.md §8.6): the Ash Antler, the forest's old
## guardian whose antlers caught fire. He is not evil and nobody explains him.
## The four lamps of the clearing matter: one that has burned for LAMP_TIME while he comes close
## makes him falter, head low (a crack and a short opening, worth less each time, HabitMemory
## "lamps"). He knows it: he roars them out, and that makes him angry for a while. Walls and trees do
## not stun him; a dry tree he runs into falls the way he was going.
## Moves: antler sweep, single or back again · charge, and in phase 2 three in a row · stomp · toss ·
## embers shaken from the antlers · back kick (violet) · roar · calls wolves · fake charge.
## Phase 2: dry trees come down across the clearing. Phase 3: the forest burns, a ring of fire runs
## out (roll through it, or stand by a lit lamp), embers rain.
## He does not die of a blow: the fire goes low and he stands there. Maren holds up the lantern. He
## lowers his head to it for a long time, and goes back among the trees.

signal faltered(worth: float)

const LIGHT_ID: StringName = &"ash_antler"
## Where the antler fire sits, from the feet (px).
const LIGHT_OFFSET: Vector2 = Vector2(0.0, -40.0)
const EMBER_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const EMBER_DATA: EnemyData = preload("res://data/enemies/hollow_thrower.tres")
const EMBER_TINT: Color = Color(1.5, 0.75, 0.3)
const PROMPT_COLOR: Color = Color(1.0, 0.7, 0.25)
const BLAZE_TINT: Color = Color(1.6, 0.8, 0.4)
## Over the v2 art, whose antlers already burn: enough to notice, not enough to turn white.
const BLAZE_TINT_ART: Color = Color(1.25, 1.0, 0.82)
const HINT_FLAG: StringName = &"hint_antler_lanterns"
const LAMP_TIME: float = 8.0
const LAMP_REACH: float = 104.0
const FALTER_CRACK: float = 95.0
const FALTER_TIME: float = 1.8
const PHASE_TEMPO: Array[float] = [1.06, 0.98, 0.9]
const ANGRY_TEMPO: float = 0.9
const ROAR_EVERY: float = 15.0
const WOLF_EVERY: float = 34.0
const TRUNKS: int = 4
const TRUNK_EVERY: float = 0.75
const RAIN: int = 7
const RAIN_EVERY: float = 0.3
const HUD_EVERY: float = 0.1
const BOW_TIME: float = 2.6
## Between her and him when he bows (px).
const BOW_SPACE: float = 60.0
const RISE_TIME: float = 0.9
const LEAVE_STEPS: int = 9

## Radius of the antler light (px); smaller while the fire is low.
@export var light_radius: float = 84.0
@export var low_light_radius: float = 40.0

var arena_props: AntlerArena = null
var ring: FireRing = null
## D2.1: how far his head is down (0..1) and whether the fire has left him (the art follows both).
var bow: float = 0.0
var healed: bool = false
## He is going back into the forest (SpriteAnimator keeps him walking).
var leaving: bool = false

var _ad: AntlerData = null
var _room_ready: bool = false
var _beat: float = 0.0
var _beats: int = 0
var _swept_left: bool = false
var _hud_left: float = 0.0
var _hinted: bool = false


func _ready() -> void:
	super._ready()
	_ad = data as AntlerData
	if _ad == null:
		push_error("AshAntler needs AntlerData.")
		return
	moves.stand_at = 58.0
	moves.breath = 1.6


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"sweep", 0.72, 0.16, 0.85).near(0.0, 66.0).arc(66.0, 74.0).hurts(1, 260.0).weighs(2.6, 0.6, 2).sounds(&"antler_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"two_sweeps", 0.68, 0.16, 0.12).near(0.0, 66.0).arc(66.0, 74.0).hurts(1, 110.0).weighs(2.0, 4.0, 1).sounds(&"antler_sweep_windup").strikes(_sweep).then(&"sweep_back"),
		EnemyMove.make(&"sweep_back", 0.48, 0.16, 0.95).near(INF, INF).arc(68.0, 74.0).hurts(1, 280.0).strikes(_sweep),
		EnemyMove.make(&"charge", 0.88, 0.62, 0.95).near(74.0, 330.0).lane(190.0, 14.0).hurts(1, 300.0).weighs(2.4, 2.2, 1).aims(0.72) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating else 1.0).sounds(&"antler_charge_windup").runs(_charge),
		EnemyMove.make(&"charge_on", 0.82, 0.62, 0.12).near(70.0, 330.0).lane(190.0, 14.0).hurts(1, 220.0).weighs(1.8, 8.0, 1).aims(0.72) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0).sounds(&"antler_charge_windup").runs(_charge).then(&"charge_two"),
		EnemyMove.make(&"charge_two", 0.5, 0.62, 0.12).near(INF, INF).lane(190.0, 14.0).hurts(1, 220.0).aims(0.72).runs(_charge).then(&"charge_three"),
		EnemyMove.make(&"charge_three", 0.55, 0.62, 1.4).near(INF, INF).lane(190.0, 14.0).hurts(1, 320.0).aims(0.72).runs(_charge),
		EnemyMove.make(&"stomp", 0.62, 0.16, 0.8).near(0.0, 46.0).circle(44.0).hurts(1, 240.0).weighs(1.9, 2.5, 1).answering(&"backstab").sounds(&"boss_bash_windup").strikes(_stomp),
		EnemyMove.make(&"toss", 0.85, 0.16, 0.95).near(0.0, 56.0).circle(24.0, 38.0).hurts(1, 380.0).weighs(1.4, 5.0, 1).aims(0.8) \
				.answering(&"parry").sounds(&"antler_sweep_windup").strikes(_sweep),
		EnemyMove.make(&"back_kick", 0.85, 0.14, 1.0).near(0.0, 52.0).circle(26.0, 30.0).hurts(1, 340.0).weighs(1.0, 6.0, 1).unblockable().aims(0.6) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 1.0).strikes(_stomp),
		EnemyMove.make(&"embers", 0.7, 0.12, 0.85).near(60.0, 300.0).arc(120.0, 34.0).weighs(1.7, 4.0, 1) \
				.when(func(read: MarenRead) -> float: return 1.8 if read.just_dodged else 1.0).sounds(&"thrower_aim").strikes(_shoot_embers),
		EnemyMove.make(&"roar", 1.0, 0.15, 0.6).near(0.0, 500.0).weighs(3.2, ROAR_EVERY, 1).blind().sounds(&"antler_roar") \
				.when(func(_read: MarenRead) -> float: return 0.0 if _lit().is_empty() else 1.0).strikes(_snuff),
		EnemyMove.make(&"call", 0.8, 0.15, 0.6).near(0.0, 500.0).weighs(1.7, WOLF_EVERY, 1).blind().sounds(&"antler_call") \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_alive_minions() == 0 else 0.0).strikes(_call_wolves),
		EnemyMove.make(&"fake_charge", 0.65, 0.0, 0.2).near(50.0, 240.0).lane(190.0, 14.0).weighs(0.8, 7.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6).then(&"sweep"),
		EnemyMove.make(&"falling_trees", 1.0, TRUNKS * TRUNK_EVERY + 0.4, 1.3).near(0.0, 500.0).weighs(1.7, 16.0, 1).blind().sounds(&"antler_roar") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0).strikes(_first_beat).runs(_fell_trees),
		EnemyMove.make(&"burning_ring", 0.95, 0.3, 1.0).near(0.0, 500.0).weighs(2.4, 14.0, 1).blind().sounds(&"boss_bash_windup") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 3 and get_ring() == null else 0.0).strikes(_spawn_fire_ring),
		EnemyMove.make(&"ember_rain", 0.8, RAIN * RAIN_EVERY + 0.5, 1.4).near(0.0, 500.0).weighs(1.8, 13.0, 1).blind().sounds(&"antler_blaze") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 3 else 0.0).strikes(_first_beat).runs(_rain),
	]


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func art_phase() -> int:
	return 1 if healed else phase


## The last scene, seen from the side, his head going down to the light: [animation, frame, flipped].
func ending_frame() -> Array:
	return [&"bow" if healed or phase < 3 else &"bow_p3", clampi(floori(bow * 5.0), 0, 4), _facing.x < 0.0]


func _kneel() -> void:
	super._kneel()
	if target != null and is_instance_valid(target):
		face(global_position.direction_to(target.global_position))


func begin_relight(seconds: float) -> void:
	super.begin_relight(seconds)
	if target != null and is_instance_valid(target):
		face(global_position.direction_to(target.global_position))
		# A step back, so that his head comes down in front of her and not on her.
		var away: float = 1.0 if global_position.x >= target.global_position.x else -1.0
		var spot: Vector2 = global_position
		spot.x = away * maxf(away * spot.x, away * target.global_position.x + BOW_SPACE)
		if arena.has_area():
			spot.x = clampf(spot.x, arena.position.x, arena.end.x)
		# Seen from the middle of his body, which is what must stay out of the trees.
		var lift: Vector2 = _body_shape.position
		spot = FreeSpot.near(self, global_position + lift, spot + lift) - lift
		create_tween().tween_property(self, "global_position", spot, 0.5)
	create_tween().tween_property(self, "bow", 1.0, seconds * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if leaving:
		return &"walk"
	if is_charging():
		return &"charge"
	if get_move() in [&"roar", &"call", &"falling_trees", &"burning_ring", &"ember_rain"] and state in [State.WINDUP, State.ATTACK]:
		return &"roar"
	return &""


func is_feinting() -> bool:
	return _feint


func is_charging() -> bool:
	return state == State.ATTACK and String(get_move()).begins_with("charge")


## Angry: a lamp of his forest went out, and it was him.
func is_blazing() -> bool:
	return effects.has(&"blaze")


func get_light_radius() -> float:
	return low_light_radius if kneeling or state == State.STUNNED else light_radius


func get_ring() -> FireRing:
	return ring if ring != null and is_instance_valid(ring) and not ring.is_queued_for_deletion() else null


# --- fight -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _ad == null:
		return
	if not _room_ready and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	super._physics_process(delta)
	if is_engaged() and not is_transitioning() and not is_dead() and not kneeling:
		moves.tempo = PHASE_TEMPO[clampi(phase - 1, 0, 2)] * (ANGRY_TEMPO if is_blazing() else 1.0)
		_tick_lamps(delta)
	var fog: AshFog = _get_fog()
	if fog != null and not is_dead():
		fog.set_light(LIGHT_ID, global_position + LIGHT_OFFSET, get_light_radius())
		fog.thickness_factor = _ad.blaze_fog_thickness if is_blazing() else 1.0
	queue_redraw()


func _process_chase(delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	moves.chase(delta)


func _process_attack(delta: float) -> void:
	if state == State.STUNNED:
		super._process_attack(delta)
		return
	moves.tick(delta, _state_time)


func walk_to(point: Vector2, speed: float) -> bool:
	return _walk_to(point, speed * _speed_factor())


func _windup_time() -> float:
	return moves.windup_time() if moves != null else 0.7


func _cancel_attack() -> void:
	super._cancel_attack()
	if moves != null:
		moves.cancel()


## No phase clock: the lamps are the clock (shown on the boss bar).
func _make_loop(_phase_data: BossPhase) -> void:
	pass


func _update_tint() -> void:
	super._update_tint()
	if is_blazing() and (_sprite.modulate == PHASE2_COLOR or _sprite.modulate == Color.WHITE):
		_sprite.modulate = BLAZE_TINT_ART if ArtStyle.use_new and ArtStyle.version >= 2 else BLAZE_TINT


# --- the lamps -------------------------------------------------------------------------------------

func _lit() -> Array[Lantern]:
	return arena_props.lit_lanterns() if arena_props != null else [] as Array[Lantern]


## A lamp that has burned long enough stops him when he comes by. Then it starts again.
func _tick_lamps(delta: float) -> void:
	if arena_props == null:
		return
	if not _hinted:
		_hinted = true
		MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_LANTERNS")
	var best: float = arena_props.burn_lamps(delta, LAMP_TIME)
	_hud_left -= delta
	if _hud_left <= 0.0:
		_hud_left = HUD_EVERY
		EventBus.boss_loop_changed.emit(&"BOSS_LOOP_LANTERNS", clampf(best / LAMP_TIME, 0.0, 1.0), state == State.STUNNED)
	if state in [State.STUNNED, State.ATTACK] or is_shattered():
		return
	var lamp: Lantern = arena_props.ripe_lamp(global_position, LAMP_REACH, LAMP_TIME)
	if lamp != null:
		_falter(lamp)


func _falter(lamp: Lantern) -> void:
	arena_props.restart_lamp(lamp)
	var worth: float = crack.habits.factor(&"lamps") if crack != null else 1.0
	faltered.emit(worth)
	EventBus.sfx_requested.emit(&"antler_dim")
	face(global_position.direction_to(lamp.global_position))
	effects.clear()
	if crack != null and crack.add(FALTER_CRACK, &"lamps"):
		return
	if worth > 0.0 and not is_shattered():
		boss_stun(FALTER_TIME * worth)


func _snuff() -> void:
	if arena_props == null:
		return
	var put_out: Array[Lantern] = arena_props.snuff(_ad.lanterns_per_roar, _rng)
	if put_out.is_empty():
		return
	EventBus.sfx_requested.emit(&"antler_blaze")
	effects.add(&"blaze", _ad.blaze_time)
	for lamp: Lantern in put_out:
		WorldText.over(lamp, tr(&"ANTLER_LANTERN_PROMPT"), PROMPT_COLOR, 2.4, true)


# --- moves -----------------------------------------------------------------------------------------

func _sweep() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"antler_sweep")
	EventBus.screen_shake_requested.emit(SHAKE_SLAM)


func _stomp() -> void:
	# A parry or a crack can end the move while it lands: the spot is read first.
	var at: Vector2 = global_position + moves.aim * moves.current.ahead
	moves.land_shape()
	EventBus.sfx_requested.emit(&"antler_stomp")
	EventBus.screen_shake_requested.emit(SHAKE_SLAM)
	SkillFx.rocks(get_parent(), at, 5)


func _charge(_delta: float) -> void:
	velocity = moves.aim * _boss.dash_speed
	moves.hit_touching(15.0)
	if Vfx.enabled():
		SkillFx.ash_puff(get_parent(), global_position, 12.0, 2)


## A dry tree in the way goes over in the direction he was running; he does not even slow down.
func _after_move(_delta: float) -> void:
	if not is_charging():
		return
	for i: int in get_slide_collision_count():
		var hit: KinematicCollision2D = get_slide_collision(i)
		var tree: DeadTree = hit.get_collider() as DeadTree
		if tree != null and tree.standing:
			tree.fall(moves.aim)
			var lane: LaneStrike = LaneStrike.across(self, tree.global_position + moves.aim * 28.0, moves.aim, 48.0, 0.4, &"none")
			lane.half_width = 9.0
			lane.sound = &"tree_fall"
			EventBus.screen_shake_requested.emit(SHAKE_CHARGE)
			return
		if hit.get_normal().dot(moves.aim) < -0.5:
			moves.finish()
			return


func _ember(way: Vector2) -> void:
	var bolt: ThrownRock = EMBER_SCENE.instantiate() as ThrownRock
	bolt.modulate = EMBER_TINT
	get_parent().add_child(bolt)
	bolt.launch(global_position + LIGHT_OFFSET, way, EMBER_DATA, self)


func _shoot_embers() -> void:
	EventBus.sfx_requested.emit(&"wisp_spit")
	var aim: Vector2 = ThrownRock.aim_at(global_position + LIGHT_OFFSET, target, EMBER_DATA.projectile_speed, 0.2) if target != null and is_instance_valid(target) else moves.aim
	var count: int = 3 if phase == 1 else 5
	for i: int in count:
		_ember(aim.rotated(deg_to_rad(_ad.blaze_bolt_spread_degrees) * (i - (count - 1) * 0.5)))


## One wolf in the opening phase, the pair after it: the first minutes are for learning him.
func _call_wolves() -> void:
	var wanted: int = 1 if phase <= 1 else _boss.summon_count
	for i: int in mini(wanted, _boss.max_minions - get_alive_minions()):
		_summon_minion(global_position + Vector2.from_angle(PI * i) * 40.0)


func _prepare_minion(minion: Enemy) -> void:
	var wolf: AshWolf = minion as AshWolf
	if wolf != null:
		wolf.pack_slot = get_alive_minions() % AshWolf.SLOT_ANGLES.size()


func _first_beat() -> void:
	_beat = 0.0
	_beats = 0
	if get_move() == &"falling_trees" and arena_props != null:
		arena_props.raise_trees()


## The old trees come down across the clearing, one after another, each over where she stands.
func _fell_trees(delta: float) -> void:
	velocity = Vector2.ZERO
	_beat -= delta
	if _beat > 0.0 or _beats >= TRUNKS or target == null or not is_instance_valid(target):
		return
	_beat = TRUNK_EVERY
	_beats += 1
	var lane: LaneStrike = LaneStrike.across(self, target.global_position, Vector2.from_angle(_rng.randf_range(-0.7, 0.7) + (PI * 0.5 if _beats % 2 == 0 else 0.0)), 250.0, 0.95, &"trunk")
	lane.half_width = 11.0
	lane.sound = &"tree_fall"


func _rain(delta: float) -> void:
	velocity = Vector2.ZERO
	_beat -= delta
	if _beat > 0.0 or _beats >= RAIN or target == null or not is_instance_valid(target):
		return
	_beat = RAIN_EVERY
	_beats += 1
	var at: Vector2 = target.global_position + Vector2.from_angle(_rng.randf() * TAU) * (0.0 if _beats % 3 == 1 else _rng.randf_range(26.0, 70.0))
	FireBrand.throw_at(self, global_position + LIGHT_OFFSET, at, 0.95)


func _spawn_fire_ring() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"antler_stomp")
	ring = FireRing.new()
	ring.player = target
	ring.attacker = self
	ring.speed = _ad.ring_speed
	ring.band = _ad.ring_band
	ring.damage = _ad.ring_damage
	ring.island_radius = _ad.island_radius
	ring.max_radius = maxf(arena.size.x, arena.size.y) if arena.size != Vector2.ZERO else 240.0
	if arena_props != null:
		ring.island_source = arena_props.lit_spots
	get_parent().add_child(ring)
	ring.global_position = global_position
	WorldText.over(target, tr(&"ANTLER_RING_PROMPT"), PROMPT_COLOR, 2.5, true)
	ring.ended.connect(func(hit: bool) -> void:
		if hit:
			GameState.freeze_warmth(_ad.warmth_freeze_time))


func _enter_phase(number: int) -> void:
	if arena_props != null:
		arena_props.renew_warmth()
	if get_ring() != null:
		ring.queue_free()
	moves.queue(&"falling_trees" if number == 2 else &"burning_ring")


# --- room ------------------------------------------------------------------------------------------

func _setup_room() -> void:
	_room_ready = true
	arena_props = AntlerArena.new()
	arena_props.name = "AntlerArena"
	arena_props.boss = self
	var level: Level = SceneRouter.get_current_level()
	arena_props.player = target if target != null else (level.get_player() if level != null else null)
	arena_props.fog = _get_fog()
	arena_props.light_radius = _ad.lantern_light_radius
	get_parent().add_child(arena_props)
	arena_props.build(arena, _ad.lanterns, _ad.dead_trees)


# --- the end ---------------------------------------------------------------------------------------

## A beast, but one the lantern can speak to.
func kneels() -> bool:
	return true


func _quiet_field() -> void:
	super._quiet_field()
	if get_ring() != null:
		ring.queue_free()


## He lowers his head to the light and keeps it there. Then he turns and walks in among the trees;
## what falls from his coat is not ash any more. Nobody says why.
func _farewell() -> void:
	EventBus.sfx_requested.emit(&"antler_dim")
	var parent: Node = get_parent()
	_sprite.modulate = Color.WHITE
	healed = true
	bow = 1.0
	var tween: Tween = create_tween()
	for i: int in 5:
		tween.tween_interval(BOW_TIME / 5.0)
		tween.tween_callback(func() -> void: MemoryMote.spawn(parent, global_position + Vector2(-16 + i * 8, -62 - (i % 2) * 8), 0.0))
	tween.tween_property(self, "bow", 0.0, RISE_TIME)
	tween.tween_callback(func() -> void:
		kneeling = false
		leaving = true
		if arena_props != null:
			arena_props.light_all()
		EventBus.sfx_requested.emit(&"hearth_kindle"))
	var way: Vector2 = Vector2(-0.35 if global_position.x > home_position.x else 0.35, -1.0).normalized()
	for i: int in LEAVE_STEPS:
		tween.tween_callback(func() -> void:
			face(way)
			velocity = way * 20.0
			MemoryMote.spawn(parent, global_position + Vector2(-10 + (i * 7) % 21, -20 - (i * 5) % 14), 0.0))
		tween.tween_property(self, "global_position", way * 9.0, 0.42).as_relative()
		if i >= LEAVE_STEPS - 4:
			tween.parallel().tween_property(_sprite, "modulate:a", (LEAVE_STEPS - 1.0 - i) / 4.0, 0.42)
	tween.tween_callback(queue_free)


func _record_kill() -> bool:
	var first: bool = GameState.record_antler_kill(_boss.first_kill_letter_key)
	if first and _ad != null:
		WorldProp.give_grants(_ad.first_kill_grants)
	return first


func _on_died() -> void:
	var fog: AshFog = _get_fog()
	if fog != null:
		fog.set_light(LIGHT_ID, Vector2.ZERO, 0.0)
		fog.thickness_factor = 1.0
	super._on_died()


func _get_fog() -> AshFog:
	# Not typed AshForest: that class loads this very scene, and opening the boss alone (F6) broke.
	var forest: Node = SceneRouter.get_current_level()
	return forest.call(&"get_fog") as AshFog if forest != null and forest.is_ancestor_of(self) and forest.has_method(&"get_fog") else null
