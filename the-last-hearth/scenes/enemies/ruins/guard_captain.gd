class_name GuardCaptain
extends RuinsMiniBoss
## Mini-boss of the Procession Way, room V1-12 (C6, rebuilt in D3): the Hollow Guard-Captain, still
## holding the gate against people who only wanted to come in.
## Phase 1, the gate: his tower shield stops everything from the front and he turns slowly. A turned
## blow (parry) throws it open for a while; so does a heavy blow that breaks armour, but only while
## he is striking. Walls and columns do nothing to him.
## Phase 2: he throws the gate away and takes the spear in both hands: no cover, much faster, and two
## of his men come up to be the shield instead.
## thrust and thrust again · shield bash · run behind the shield · stands and answers · stamp (violet) ·
## fake run · gate thrown · long thrust · whirl · three quick thrusts · leap · shaft shove (violet) · call.

const GUARD_SCENE: PackedScene = preload("res://scenes/enemies/ruins/shield_guard.tscn")
const GUARDS: StringName = &"captain_guards"
const BLOCK_ANGLE: float = deg_to_rad(80.0)
const OPENED_TIME: float = 2.4
const RUN_SPEED: float = 250.0
const RUN_TIME: float = 0.85
const STAND_TIME: float = 1.5
const POST_TIME: float = 3.2

@export var turn_speed: float = 2.9

var shield_gone: bool = false

var _open_left: float = 0.0
var _answer: bool = false
var _gate: FlungShield = null


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _block
	moves.stand_at = 58.0
	moves.breath = 1.5


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"thrust", 0.72, 0.12, 0.08).near(0.0, 66.0).lane(66.0, 8.0).hurts(1, 170.0).weighs(3.0, 0.4).aims(0.4).when(_with_gate).then(&"thrust_again"),
		EnemyMove.make(&"thrust_again", 0.52, 0.12, 0.85).near(INF, INF).lane(74.0, 8.0).hurts(1, 190.0).aims(0.5),
		EnemyMove.make(&"bash", 0.64, 0.12, 0.7).near(0.0, 38.0).arc(38.0, 60.0).hurts(1, 300.0).weighs(1.8, 2.5, 1).aims(0.4).sounds(&"boss_bash_windup") \
				.when(func(read: MarenRead) -> float: return _with_gate(read) * (2.2 if read.swinging else 1.0)),
		EnemyMove.make(&"run", 0.95, RUN_TIME, 1.05).near(76.0, 300.0).lane(RUN_SPEED * RUN_TIME, 13.0).hurts(2, 280.0).weighs(2.0, 5.5, 1).aims(0.6).sounds(&"boss_charge_windup") \
				.when(func(read: MarenRead) -> float: return _with_gate(read) * (2.0 if read.eating else 1.0)).runs(_run),
		EnemyMove.make(&"stand", 0.4, STAND_TIME, 0.35).near(0.0, 70.0).weighs(1.3, 6.0, 1).quiet() \
				.when(func(read: MarenRead) -> float: return _with_gate(read) * (3.0 if read.swinging else 0.8)).strikes(func() -> void: _answer = false).runs(_stand),
		EnemyMove.make(&"answer", 0.46, 0.12, 0.8).near(INF, INF).lane(82.0, 9.0).hurts(1, 240.0).aims(0.7),
		EnemyMove.make(&"stamp", 0.95, 0.14, 0.9).near(0.0, 48.0).circle(46.0).hurts(1, 210.0).weighs(0.9, 5.0, 1).unblockable().answering(&"backstab").sounds(&"antler_stomp") \
				.when(func(read: MarenRead) -> float: return _with_gate(read) * (4.0 if read.guarding > 0.6 or read.side > 90.0 else 0.6)).strikes(_stamp),
		EnemyMove.make(&"fake_run", 0.6, 0.0, 0.12).near(60.0, 200.0).lane(RUN_SPEED * RUN_TIME, 13.0).weighs(0.7, 8.0, 1).fake().when(_with_gate).then(&"thrust"),
		EnemyMove.make(&"throw_gate", 0.95, 0.35, 0.6).near(INF, INF).lane(330.0, 14.0).aims(0.7).sounds(&"boss_warning").strikes(_throw_gate),
		EnemyMove.make(&"long_thrust", 0.52, 0.12, 0.55).near(34.0, 106.0).lane(106.0, 8.0).hurts(1, 200.0).weighs(2.8, 0.6).aims(0.65).when(_bare_handed),
		EnemyMove.make(&"whirl", 0.62, 0.2, 0.75).near(0.0, 58.0).circle(60.0).hurts(1, 230.0).weighs(2.2, 2.6, 1).sounds(&"boss_sweep_windup") \
				.when(func(read: MarenRead) -> float: return _bare_handed(read) * (2.4 if read.side > 70.0 or read.just_dodged else 1.0)).strikes(_whirl),
		EnemyMove.make(&"flurry_1", 0.5, 0.1, 0.05).near(0.0, 84.0).lane(76.0, 7.0).hurts(1, 90.0).weighs(1.9, 5.0, 1).aims(0.7).when(_bare_handed).then(&"flurry_2"),
		EnemyMove.make(&"flurry_2", 0.36, 0.1, 0.05).near(INF, INF).lane(82.0, 7.0).hurts(1, 90.0).aims(0.7).then(&"flurry_3"),
		EnemyMove.make(&"flurry_3", 0.44, 0.12, 1.0).near(INF, INF).lane(96.0, 9.0).hurts(1, 260.0).aims(0.7),
		_leap_move(&"leap", 0.72, 0.42, 0.95, 32.0).near(70.0, 300.0).hurts(2, 260.0).weighs(1.9, 6.0, 1).sounds(&"boss_charge_windup") \
				.when(func(read: MarenRead) -> float: return _bare_handed(read) * (2.2 if read.eating or read.distance > 130.0 else 1.0)),
		EnemyMove.make(&"shove", 0.9, 0.14, 0.8).near(0.0, 44.0).arc(46.0, 58.0).hurts(1, 340.0).weighs(0.8, 5.0, 1).unblockable().aims(0.6) \
				.when(func(read: MarenRead) -> float: return _bare_handed(read) * (5.0 if read.guarding > 0.6 else 0.6)),
		EnemyMove.make(&"fake_thrust", 0.4, 0.0, 0.1).near(30.0, 100.0).lane(106.0, 8.0).weighs(0.7, 7.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return _bare_handed(read) * (2.0 if read.guarding > 0.2 else 0.7)).then(&"whirl"),
		EnemyMove.make(&"call", 0.9, 0.1, 0.5).near(0.0, 400.0).weighs(1.8, _md.summon_interval, 1).blind().quiet().sounds(&"boss_summon").when(_bare_handed).strikes(_call_men),
	]


func _with_gate(_read: MarenRead) -> float:
	return 0.0 if shield_gone else 1.0


func _bare_handed(_read: MarenRead) -> float:
	return 1.0 if shield_gone else 0.0


func art_phase() -> int:
	return 2 if shield_gone else 1


func art_action() -> StringName:
	var move: StringName = get_move()
	if move in [&"run", &"fake_run", &"throw_gate"]:
		return &"brace" if state == State.WINDUP else (&"charge" if move == &"run" and state == State.ATTACK else &"")
	if move == &"stand" and state in [State.WINDUP, State.ATTACK]:
		return &"brace"
	if move == &"whirl" and state == State.ATTACK:
		return &"swing"
	return &"leap" if move == &"leap" and state == State.ATTACK else &""


# --- the gate -----------------------------------------------------------------------------------------

func is_shield_up() -> bool:
	return not shield_gone and _open_left <= 0.0 and not state in [State.STUNNED, State.DEAD] and not kneeling


## A blow from the front rings off. An armour-breaking one thrown while he strikes opens the gate.
func _block(_damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> bool:
	if not is_shield_up():
		return false
	var from: Vector2 = source.global_position - global_position if source != null and is_instance_valid(source) else -knockback
	if from == Vector2.ZERO or absf(_facing.angle_to(from)) > BLOCK_ANGLE:
		return false
	if get_move() == &"stand":
		_answer = true
	elif effects != null and (effects.armor_break > 0.0 or effects.armored_flinch > 0.0) and state in [State.WINDUP, State.ATTACK, State.RECOVER]:
		_open_gate.call_deferred(OPENED_TIME)
		return false
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET + _facing * 14.0, -from, 0.4, true)
	MarenHint.once(target, &"hint_captain_shield", &"MAREN_HINT_CAPTAIN")
	return true


func _open_gate(seconds: float) -> void:
	if shield_gone or is_dead() or kneeling:
		return
	_open_left = maxf(_open_left, seconds)
	shake(0.3)
	_spawn_armor_shards()
	EventBus.sfx_requested.emit(&"armor_break")
	WorldText.over(self, tr(&"CAPTAIN_OPEN"), PROMPT_COLOR, 1.2)


func on_parried(by: Player, crack_amount: float, seconds: float) -> void:
	super.on_parried(by, crack_amount, seconds)
	_open_gate(OPENED_TIME)


func _on_phase() -> void:
	moves.tempo = 0.95
	moves.queue(&"throw_gate")


func _throw_gate() -> void:
	shield_gone = true
	_gate = FlungShield.throw_from(self, moves.aim)
	EventBus.sfx_requested.emit(&"boss_sweep")
	moves.stand_at = 82.0


func _physics_process(delta: float) -> void:
	_open_left = maxf(_open_left - delta, 0.0)
	super._physics_process(delta)
	queue_redraw()


# --- moves --------------------------------------------------------------------------------------------

func _run(_delta: float) -> void:
	velocity = moves.aim * RUN_SPEED
	moves.hit_touching(17.0)
	if is_on_wall():
		EventBus.sfx_requested.emit(&"beetle_crash")
		moves.finish()


func _stand(_delta: float) -> void:
	face(global_position.direction_to(target.global_position) if _has_target() else _facing)
	if _answer:
		_answer = false
		moves.current.next = &"answer"
		moves.finish()
	else:
		moves.current.next = &""


func _stamp() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"ground_slam")
	EventBus.screen_shake_requested.emit(0.4)
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.CRACK, 34.0, 3.0)
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 48.0)


func _whirl() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")


## Two of his men stand between him and her for a moment; then they fight like any other.
func _call_men() -> void:
	var men: Array[Enemy] = _summon(GUARD_SCENE, _md.summon_count, _md.summon_max, GUARDS)
	for i: int in men.size():
		men[i].stand_guard(self, moves.aim * 30.0 + moves.aim.orthogonal() * (20.0 if i == 0 else -20.0), POST_TIME)


## He turns slowly with the gate, so there is a way round him.
func _update_facing() -> void:
	if state == State.CHASE and _has_target() and not shield_gone:
		var wanted: float = global_position.angle_to_point(target.global_position)
		_facing = Vector2.from_angle(rotate_toward(_facing.angle(), wanted, turn_speed * get_physics_process_delta_time()))
	else:
		super._update_facing()


func begin_move(move: EnemyMove) -> void:
	if not shield_gone:
		var turn: float = 0.9 if move.id in [&"answer", &"thrust_again"] else 0.35
		moves.aim = Vector2.from_angle(rotate_toward(_facing.angle(), moves.aim.angle(), turn))
	super.begin_move(move)


# --- the end --------------------------------------------------------------------------------------------

## The gate he threw away lights up from behind: there were people on the other side of it.
func _farewell() -> void:
	if _alive(_gate):
		_gate.open_up()
	super._farewell()


func _draw() -> void:
	if state != State.DEAD and is_shield_up():
		draw_arc(Vector2(0, -8), 20.0, _facing.angle() - 0.8, _facing.angle() + 0.8, 14, Color(ShieldGuard.SHIELD_COLOR, 0.6), 2.0)
