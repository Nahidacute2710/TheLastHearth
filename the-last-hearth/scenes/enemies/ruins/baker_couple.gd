class_name BakerCouple
extends RuinsMiniBoss
## Mini-boss of Ash Street, room V2-12 (D3): Dorrin and Maeve, who kept the last oven burning. This
## body is Dorrin; Maeve (BakerMaeve) is a body of her own, but they share one health and one crack.
## He is slow and carries the fire on a long peel; she is quick and throws flour. His fire lights her
## flour, and it does not spare him: stand so that his coals have to pass through it.
## Hurt one of them too long and the other comes: he covers her with the baking tray.
## peel round · peel down · shovel of coals · oven breath (violet) · tray · tray run · fake.
## Phase 2: oven night (her flour everywhere, then his coals). Phase 3: hand in hand, one whirl.

const FLOUR_DAMAGE: int = 12
const FLOUR_CRACK: float = 60.0
const COVER_DISTANCE: float = 44.0
const COVER_AFTER: int = 4
const COVER_TIME: float = 2.0
const WHIRL_REACH: float = 58.0
const WHIRL_TIME: float = 2.6
const WHIRL_SPEED: float = 74.0
const RUN_SPEED: float = 205.0
const NIGHT_CLOUDS: int = 5

@export var wife_scene: PackedScene

var wife: BakerMaeve = null

var _her_hits: int = 0
var _her_hits_left: float = 0.0
var _covering: float = 0.0
var _whirl_wait: float = 0.0
var _night: Array[FlourCloud] = []


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _tray
	moves.stand_at = 62.0
	moves.breath = 1.15
	_bring_wife.call_deferred()


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"peel_round", 0.7, 0.16, 0.7).near(0.0, 60.0).arc(62.0, 78.0).hurts(1, 210.0).weighs(3.0, 0.6).sounds(&"boss_sweep_windup").strikes(_peel_round),
		EnemyMove.make(&"peel_down", 0.78, 0.14, 0.85).near(24.0, 84.0).lane(84.0, 10.0).hurts(2, 180.0).weighs(2.2, 1.8, 1).aims(0.65).strikes(_peel_down),
		EnemyMove.make(&"coals", 0.75, 0.1, 0.65).near(46.0, 300.0).weighs(2.4, 3.4, 1).blind().sounds(&"thrower_aim").strikes(_coals) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating or read.distance > 110.0 else 1.0),
		EnemyMove.make(&"oven_breath", 0.95, 0.2, 0.9).near(0.0, 120.0).lane(124.0, 13.0).hurts(1, 160.0).weighs(1.0, 6.0, 1).unblockable().aims(0.6).sounds(&"fuse_burn") \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.8).strikes(_breath),
		EnemyMove.make(&"tray_run", 0.7, 0.6, 0.8).near(50.0, 170.0).lane(RUN_SPEED * 0.6, 13.0).hurts(1, 280.0).weighs(1.3, 5.0, 1).aims(0.6).sounds(&"boss_bash_windup").runs(_run),
		EnemyMove.make(&"cover", 0.15, COVER_TIME, 0.4).near(INF, INF).quiet().strikes(func() -> void: _covering = COVER_TIME).runs(_cover).finishes(func() -> void: _covering = 0.0),
		EnemyMove.make(&"fake_down", 0.45, 0.0, 0.1).near(20.0, 84.0).lane(84.0, 10.0).weighs(0.7, 7.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6).then(&"peel_round"),
		EnemyMove.make(&"oven_night", 1.1, 2.6, 1.2).near(0.0, 400.0).weighs(1.6, 19.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 2 else 0.0).begins(_fill_the_room).strikes(_light_the_room),
		EnemyMove.make(&"hand_in_hand", 1.0, WHIRL_TIME, 1.4).near(0.0, 400.0).circle(WHIRL_REACH).hurts(1, 240.0).weighs(1.8, 15.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 3 and _wife_here() else 0.0).begins(_take_her_hand).runs(_whirl).finishes(_let_go),
	]


func art_action() -> StringName:
	return &"tray" if get_move() in [&"cover", &"tray_run"] and state in [State.WINDUP, State.ATTACK] else &""


func _on_phase() -> void:
	moves.tempo = 0.92 if rage.phase == 2 else 0.86
	moves.queue(&"oven_night" if rage.phase == 2 else &"hand_in_hand")
	if _wife_here():
		wife.moves.tempo = moves.tempo


# --- two people, one health ---------------------------------------------------------------------------

func _bring_wife() -> void:
	if wife != null or not is_inside_tree():
		return
	if wife_scene == null:
		push_error("BakerCouple needs wife_scene.")
		return
	wife = wife_scene.instantiate() as BakerMaeve
	wife.husband = self
	var at: Vector2 = global_position + Vector2(52, 10)
	var level: Level = _level()
	if level != null:
		level.add_enemy(wife, at)
	else:
		get_parent().add_child(wife)
		wife.global_position = at
		wife.set_target(target)
	wife.court = court


func _wife_here() -> bool:
	return _alive(wife) and not wife.is_dead()


## A blow on her is a blow on both.
func share_hurt(damage: int, crack_amount: float, trick: StringName) -> void:
	if is_dead() or kneeling:
		return
	_her_hits += 1
	_her_hits_left = 2.4
	_health.take_damage(damage)
	if not kneeling and not is_dead():
		add_crack(crack_amount, trick)
	if state == State.IDLE:
		wake(target)
	if _her_hits >= COVER_AFTER and state in [State.CHASE, State.RECOVER, State.WINDUP] and get_move() != &"cover" and rage.phase < 3:
		_her_hits = 0
		_cancel_attack()
		_change_state(State.CHASE)
		moves.queue(&"cover")


func is_covering(who: Node2D) -> bool:
	return _covering > 0.0 and who.global_position.distance_to(global_position) <= COVER_DISTANCE + 10.0


## Between her and Maren, the tray held up.
func _cover(delta: float) -> void:
	_covering -= delta
	if not _wife_here() or not _has_target():
		return
	var post: Vector2 = wife.global_position + wife.global_position.direction_to(target.global_position) * 18.0
	var gap: Vector2 = post - global_position
	velocity = gap.limit_length(1.0) * 230.0 if gap.length() > 6.0 else Vector2.ZERO
	face(global_position.direction_to(target.global_position))


## The tray stops what comes from the front.
func _tray(_damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> bool:
	if _covering <= 0.0:
		return false
	var from: Vector2 = source.global_position - global_position if source != null and is_instance_valid(source) else -knockback
	if absf(_facing.angle_to(from)) > deg_to_rad(80.0) or (effects != null and effects.armor_break > 0.0):
		return false
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET + _facing * 12.0, -from, 0.4, true)
	return true


## Their own flour went up with them in it.
func on_powder_blast(at: Vector2) -> void:
	if is_dead() or kneeling:
		return
	var worth: float = crack.habits.factor(&"flour") if crack != null else 1.0
	_flash_time_left = HURT_FLASH_TIME
	_health.take_damage(maxi(roundi(FLOUR_DAMAGE * maxf(worth, 0.4)), 1))
	if kneeling or is_dead():
		return
	WorldText.over(self, tr(&"BAKERS_FLOUR"), PROMPT_COLOR, 1.3)
	interrupt_attack(0.7)
	velocity = at.direction_to(global_position) * 120.0
	add_crack(FLOUR_CRACK, &"flour")


func _physics_process(delta: float) -> void:
	_her_hits_left -= delta
	if _her_hits_left <= 0.0:
		_her_hits = 0
	super._physics_process(delta)


func _notice_target() -> void:
	super._notice_target()
	MarenHint.once(target, &"hint_bakers_flour", &"MAREN_HINT_BAKERS")


# --- moves --------------------------------------------------------------------------------------------

func _peel_round() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	for i: int in 3:
		var at: Vector2 = global_position + moves.aim.rotated(-0.8 + 0.8 * i) * 48.0
		Reactions.touch_with_fire(get_tree(), at, 14.0)
		if phase() >= 2:
			RiteFire.light(get_parent(), at, 9.0, 1.4, 1, target)


func _peel_down() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_slam")
	var end: Vector2 = global_position + moves.aim * 76.0
	Reactions.touch_with_fire(get_tree(), end, 20.0)
	SkillFx.sparks(get_parent(), end, Vector2.UP, 10, 70.0)
	GroundMark.spawn(get_parent(), end, GroundMark.Kind.SCORCH, 14.0, 3.0)


## Three shovelfuls: at her, and on both sides of where she is going.
func _coals() -> void:
	if not _has_target():
		return
	var side: Vector2 = moves.aim.orthogonal() * 34.0
	for i: int in 3:
		LobbedEmber.throw_at(self, global_position + Vector2(0, -30), target.global_position + side * (i - 1), 14.0, 0.7 + 0.16 * i, 1.3)


func _breath() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"wisp_burst")
	for i: int in range(1, 6):
		var at: Vector2 = global_position + moves.aim * (22.0 * i)
		Reactions.touch_with_fire(get_tree(), at, 14.0)
		if Vfx.enabled():
			SkillFx.flame_burst(get_parent(), at, 12.0)


func _run(_delta: float) -> void:
	velocity = moves.aim * RUN_SPEED
	moves.hit_touching(15.0)
	if is_on_wall():
		moves.finish()


## Phase 2: she fills the air, he waits, then the coals come down one after another. The gaps between
## the clouds are the way out.
func _fill_the_room() -> void:
	_night.clear()
	if not _has_target():
		return
	var turn: float = randf() * TAU
	for i: int in NIGHT_CLOUDS:
		var at: Vector2 = target.global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(turn + TAU * i / (NIGHT_CLOUDS - 1)) * 78.0)
		_night.append(FlourCloud.at(self, FreeSpot.near(self, target.global_position, at)))
	EventBus.sfx_requested.emit(&"wisp_puff")


func _light_the_room() -> void:
	var wait: float = 0.0
	for cloud: Variant in _night:
		if _alive(cloud):
			LobbedEmber.throw_at(self, global_position + Vector2(0, -30), (cloud as FlourCloud).global_position, 14.0, 0.7 + wait, 0.6)
			wait += 0.38
	_night.clear()


## Phase 3: she takes his hand and they turn, the way they danced at every harvest.
func _take_her_hand() -> void:
	_whirl_wait = 0.0
	if _wife_here():
		wife.join(self)


func _whirl(delta: float) -> void:
	_whirl_wait -= delta
	if _has_target():
		velocity = global_position.direction_to(target.global_position) * WHIRL_SPEED
	if _whirl_wait <= 0.0:
		_whirl_wait = 0.7
		moves.hit_shape(moves.current)
		EventBus.sfx_requested.emit(&"boss_sweep")
	queue_redraw()


func whirl_angle() -> float:
	return _state_time * TAU / 0.62


func _let_go() -> void:
	if _wife_here():
		wife.leave_dance()
	queue_redraw()


func _cancel_attack() -> void:
	if get_move() == &"hand_in_hand":
		_let_go()
	super._cancel_attack()
	_covering = 0.0


func _draw() -> void:
	if get_move() == &"hand_in_hand" and state == State.ATTACK:
		for i: int in 3:
			draw_arc(Vector2.ZERO, WHIRL_REACH - i * 5.0, whirl_angle() - 1.6, whirl_angle(), 18, Color(Vfx.FIRE_YELLOW if i == 0 else Vfx.ASH_WHITE, 0.7 - 0.2 * i), 2.0)
		draw_arc(Vector2.ZERO, WHIRL_REACH, 0.0, TAU, 40, Color(MoveTelegraph.RED, 0.7), 1.0)


# --- the end --------------------------------------------------------------------------------------------

func _quiet_field() -> void:
	super._quiet_field()
	for node: Node in get_tree().get_nodes_in_group(RoomTrap.GROUP):
		if node is FlourCloud:
			node.queue_free()
	if _wife_here():
		wife.kneel_beside(self)


## The lantern reaches her first. She takes his hand, and he looks up.
func _farewell() -> void:
	if _wife_here():
		wife.take_his_hand(self)
	super._farewell()
