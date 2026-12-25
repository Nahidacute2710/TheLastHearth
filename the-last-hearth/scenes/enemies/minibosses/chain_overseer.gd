class_name ChainOverseer
extends HollowMiner
## Mini-boss of Mine floor 1 (D1, COMBAT_V2.md §5.3): the Chain Overseer rules the distance. He wants
## Maren STAND_AT px away: steps back when she comes close, drags her in when she stays far.
## Moves: lash · two-beat lash (the second beat late) · ring sweep (safe hugging him) · hook that
## drags her in, then an elbow · leg bind (violet) · smashes a prop: rocks fall round her · throws the
## chain past her and jerks it back from behind · fake lash · calls the shift (phase 2).
## Phase 2 (D2): he drags his chains taut across the room, one after another (drag_chains).
## Phase 3: he whirls out, in, out: ring, circle, ring (whirl_out/in/last).
## A parried lash or hook wraps the chain round himself: deep crack, bound BOUND_TIME. The same
## answer again and again is worth less (HabitMemory) and he changes his beat.

signal bound(seconds: float)

const STAND_AT: float = 82.0
const REACH: float = 104.0
const RING_OUT: float = 80.0
const RING_SAFE: float = 27.0
const HOOK_REACH: float = 150.0
const BOUND_CRACK: float = 70.0
const BOUND_TIME: float = 2.0
const BIND_HOLD: float = 0.9
const YANK_DELAY: float = 0.42
const STEP_SPEED: float = 210.0
const CHAIN_EVERY: float = 0.75
const CHAIN_FUSE: float = 1.0
const CHAIN_LENGTH: float = 300.0
const FAST: float = 0.85
const MINER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")

var rage: MiniBossRage = null
var chain: ChainFx = null

var _md: MiniBossData = null
var _minions: Array = []
var _yank_left: float = 0.0
var _yank_from: Vector2 = Vector2.ZERO


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("ChainOverseer needs MiniBossData.")
		return
	glint.position = Vector2(10.0, -30.0)
	moves.stand_at = STAND_AT
	moves.breath = 0.75
	chain = ChainFx.new()
	chain.name = "ChainFx"
	add_child(chain)
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


## Each phase opens with what is new in it.
func _on_phase() -> void:
	moves.tempo = FAST
	moves.queue(&"drag_chains" if rage.phase == 2 else &"whirl_out")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	var pull: float = _md.pull_force if _md != null else 260.0
	return [
		EnemyMove.make(&"lash", 0.62, 0.16, 0.75).near(30.0, REACH).lane(REACH, 7.0).hurts(1, -pull * 0.5).weighs(3.0) \
				.sounds(&"whip_windup").strikes(_lash),
		EnemyMove.make(&"two_beat", 0.5, 0.14, 0.4).near(30.0, REACH).lane(REACH, 7.0).hurts(1, -40.0).weighs(1.4, 4.0, 1) \
				.answering(&"parry").sounds(&"whip_windup").strikes(_lash).then(&"late_beat"),
		EnemyMove.make(&"late_beat", 0.95, 0.16, 0.9).near(INF, INF).lane(REACH, 9.0).hurts(1, 180.0).aims(0.85).strikes(_lash),
		EnemyMove.make(&"ring", 0.85, 0.3, 0.9).near(0.0, RING_OUT).ring(RING_OUT, RING_SAFE).hurts(1, 200.0).weighs(1.6, 4.0, 1) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.just_dodged else 1.0).sounds(&"whip_windup").strikes(_ring),
		EnemyMove.make(&"hook", 0.75, 0.24, 0.12).near(70.0, HOOK_REACH).lane(HOOK_REACH, 6.0).hurts(1, 0.0).weighs(2.0, 4.0, 1) \
				.when(func(read: MarenRead) -> float: return 3.0 if read.distance > 100.0 or read.eating else 1.0) \
				.sounds(&"whip_windup").strikes(_hook),
		EnemyMove.make(&"elbow", 0.45, 0.14, 0.8).near(0.0, 30.0).arc(34.0, 60.0).hurts(1, 230.0).weighs(1.2, 1.5) \
				.sounds(&"enemy_windup").strikes(_swing.bind(1.4)),
		EnemyMove.make(&"bind", 0.95, 0.12, 0.9).near(30.0, 120.0).circle(20.0).hurts(1, 0.0).weighs(1.0, 7.0, 1).unblockable().aims(0.65) \
				.when(func(read: MarenRead) -> float: return 6.0 if read.guarding > 0.7 else 1.0) \
				.sounds(&"whip_windup").winds(_reach_for_legs).strikes(_bind),
		EnemyMove.make(&"prop", 0.7, 0.15, 0.7).near(40.0, 200.0).weighs(1.0, 8.0, 1).sounds(&"whip_windup").strikes(_smash_prop),
		EnemyMove.make(&"yank", 0.5, YANK_DELAY + 0.14, 0.8).near(40.0, REACH).weighs(1.3, 5.0, 1).answering(&"backstab") \
				.when(func(read: MarenRead) -> float: return 2.5 if read.guarding > 0.3 else 1.0) \
				.sounds(&"whip_windup").strikes(_throw_past).runs(_yank_back),
		EnemyMove.make(&"fake_lash", 0.45, 0.0, 0.3).near(30.0, REACH).lane(REACH, 7.0).weighs(0.6, 6.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if rage != null and rage.is_raging() or read.guarding > 0.2 else 0.5),
		EnemyMove.make(&"step_back", 0.14, 0.26, 0.05).near(0.0, 34.0).weighs(2.2, 3.0, 1).strikes(_kick_dust).runs(_step_back),
		EnemyMove.make(&"drag_chains", 0.7, 2.4, 1.2).near(0.0, 260.0).weighs(1.6, 13.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0) \
				.sounds(&"boss_warning").strikes(_drag_chains),
		EnemyMove.make(&"whirl_out", 0.9, 0.3, 0.1).near(0.0, RING_OUT + 20.0).ring(RING_OUT + 8.0, RING_SAFE + 4.0).hurts(1, 200.0).weighs(1.6, 11.0, 1) \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0) \
				.sounds(&"whip_windup").strikes(_ring).then(&"whirl_in"),
		EnemyMove.make(&"whirl_in", 0.85, 0.3, 0.1).near(INF, INF).circle(40.0).hurts(1, 220.0) \
				.sounds(&"whip_windup").strikes(_ring_in).then(&"whirl_last"),
		EnemyMove.make(&"whirl_last", 0.8, 0.3, 1.5).near(INF, INF).ring(RING_OUT + 8.0, RING_SAFE + 4.0).hurts(1, 200.0) \
				.sounds(&"whip_windup").strikes(_ring),
		EnemyMove.make(&"shift_call", 0.6, 0.2, 0.6).near(0.0, 260.0).weighs(4.0, 16.0, 1).blind().sounds(&"boss_summon") \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.is_raging() and get_minions().size() < _md.summon_max else 0.0) \
				.strikes(_summon_miners),
	]


## The name of the move he is making (bot, reports).
func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func is_bound() -> bool:
	return chain != null and chain.is_bound()


func is_feinting() -> bool:
	return _feint


func _lash() -> void:
	var move: EnemyMove = moves.current
	chain.throw_to(moves.aim * move.size, 0.32)
	EventBus.sfx_requested.emit(&"whip_snap")
	moves.land_shape()


func _ring() -> void:
	chain.spin(RING_OUT, 0.35)
	EventBus.sfx_requested.emit(&"boss_sweep")
	moves.land_shape()


func _ring_in() -> void:
	chain.spin(40.0, 0.35)
	EventBus.sfx_requested.emit(&"boss_sweep")
	moves.land_shape()


## Three (four in phase 3) chains snap tight across the room, each through where Maren stands then.
func _drag_chains() -> void:
	var count: int = 4 if rage.phase >= 3 else 3
	var turn: float = randf() * PI
	for i: int in count:
		get_tree().create_timer(i * CHAIN_EVERY, false, true).timeout.connect(_one_chain.bind(turn + i * 1.1))


func _one_chain(angle: float) -> void:
	if is_dead() or kneeling or is_shattered() or target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"whip_windup")
	LaneStrike.across(self, target.global_position, Vector2.from_angle(angle), CHAIN_LENGTH, CHAIN_FUSE)


## Caught: she is dragged to arm's length and the elbow comes next.
func _hook() -> void:
	var move: EnemyMove = moves.current
	chain.throw_to(moves.aim * move.size, 0.45)
	EventBus.sfx_requested.emit(&"whip_snap")
	var hit: bool = moves.land_shape()
	if not hit or target == null or not is_instance_valid(target) or state != State.ATTACK:
		return
	if target is Player:
		var gap: float = maxf(global_position.distance_to(target.global_position) - 26.0, 0.0)
		(target as Player).shove(target.global_position.direction_to(global_position) * gap * 5.0)
	moves.history.append(&"hook")
	moves.rest(0.0)
	moves.queue(&"elbow")


## The circle on the floor follows her feet while he aims.
func _reach_for_legs(ratio: float) -> void:
	if ratio < moves.current.track and target != null and is_instance_valid(target):
		moves.current.ahead = minf(global_position.distance_to(target.global_position), 120.0)


func _bind() -> void:
	var move: EnemyMove = moves.current
	chain.throw_to(moves.aim * move.ahead, 0.5)
	EventBus.sfx_requested.emit(&"whip_snap")
	var hit: bool = moves.land_shape()
	if hit and target is Player and is_instance_valid(target):
		(target as Player).stagger(BIND_HOLD)


func _smash_prop() -> void:
	EventBus.sfx_requested.emit(&"ground_slam")
	chain.throw_to(moves.aim * 40.0 + Vector2(0, -46), 0.35)
	var count: int = 5 if rage.is_raging() else 3
	for i: int in count:
		var rock: FallingRock = FallingRock.new()
		rock.player = target
		rock.radius = 20.0
		rock.fuse = 0.85 + 0.22 * i
		rock.damage = 1
		get_parent().add_child(rock)
		var at: Vector2 = target.global_position if target != null and is_instance_valid(target) else global_position
		rock.global_position = at + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / (count - 1) + randf()) * randf_range(30.0, 46.0))


func _throw_past() -> void:
	_yank_left = YANK_DELAY
	_yank_from = global_position + moves.aim * (REACH + 16.0)
	chain.throw_to(moves.aim * (REACH + 16.0), YANK_DELAY + 0.3)
	EventBus.sfx_requested.emit(&"knife_throw")


## The end of the chain lies behind her, glowing; then it comes home. Guard it by facing it.
func _yank_back(delta: float) -> void:
	if _yank_left <= 0.0:
		return
	_yank_left -= delta
	queue_redraw()
	if _yank_left > 0.0:
		return
	queue_redraw()
	EventBus.sfx_requested.emit(&"whip_snap")
	var from: BlowFrom = BlowFrom.at(self, _yank_from)
	for victim: Node2D in moves.victims():
		var offset: Vector2 = victim.global_position - global_position
		if absf(offset.dot(moves.aim.orthogonal())) <= 14.0 and offset.dot(moves.aim) > 4.0 and offset.dot(moves.aim) < REACH + 18.0:
			var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(victim)
			if hurtbox != null:
				hurtbox.receive_hit(1, -moves.aim * 210.0, from)


func _draw() -> void:
	if _yank_left <= 0.0 or state != State.ATTACK:
		return
	draw_set_transform(Vector2.ZERO, 0.0, MoveTelegraph.unscaled(self))
	var tip: Vector2 = _yank_from - global_position
	var grown: float = 1.0 - _yank_left / YANK_DELAY
	var side: Vector2 = moves.aim.orthogonal() * 9.0
	var back: Vector2 = tip.lerp(Vector2.ZERO, grown)
	draw_colored_polygon(PackedVector2Array([tip + side, back + side, back - side, tip - side]), Color(MoveTelegraph.RED, 0.3))
	draw_line(tip + side, side, Color(MoveTelegraph.RED, 0.8), 1.0)
	draw_line(tip - side, -side, Color(MoveTelegraph.RED, 0.8), 1.0)
	draw_circle(tip, 5.0 + 3.0 * grown, Color(1, 1, 1, 0.8))


func _kick_dust() -> void:
	SkillFx.smoke(get_parent(), global_position, 12.0)


func _step_back(_delta: float) -> void:
	velocity = -moves.aim * STEP_SPEED


## D1: a turned lash or hook wraps round himself.
func on_parried(by: Player, crack_amount: float, seconds: float) -> void:
	var move: StringName = get_move()
	if not move in [&"lash", &"two_beat", &"late_beat", &"hook", &"yank"] or crack == null or is_shattered():
		super.on_parried(by, crack_amount, seconds)
		return
	var worth: float = crack.habits.factor(&"parry")
	if crack.add(BOUND_CRACK, &"parry"):
		return
	_cancel_attack()
	_feint = false
	if worth < 0.3:
		crack.show_wary()
		interrupt_attack(0.3)
		return
	stun(BOUND_TIME * worth, true)
	chain.bind(BOUND_TIME * worth)
	EventBus.sfx_requested.emit(&"rope_snap")
	bound.emit(BOUND_TIME * worth)


## Hollow Miners it called that are still up (freed ones dropped first, BUG-002).
func get_minions() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for miner: Variant in _minions:
		if is_instance_valid(miner) and not (miner as Node).is_queued_for_deletion() and not (miner as Enemy).is_dead():
			alive.append(miner as Node2D)
	_minions = alive
	return alive


func _summon_miners() -> void:
	if target == null or not is_instance_valid(target):
		return
	var room: int = _md.summon_max - get_minions().size()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for i: int in mini(_md.summon_count, room):
		var miner: Enemy = MINER_SCENE.instantiate() as Enemy
		var miner_data: EnemyData = miner.data.duplicate()
		miner_data.loot = []
		miner.data = miner_data
		var at: Vector2 = SummonSpot.find(self, target.global_position, rng, Rect2(), global_position)
		SummonSpot.place(self, miner, at, target)
		_minions.append(miner)


func _cancel_attack() -> void:
	super._cancel_attack()
	_yank_left = 0.0
	queue_redraw()
	if chain != null:
		chain.clear()


func _quiet_field() -> void:
	for miner: Node2D in get_minions():
		(miner as Enemy).crumble()
	super._quiet_field()
