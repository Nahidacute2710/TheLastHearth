class_name Torchbearer
extends RuinsMiniBoss
## Mini-boss of the Temple, room V5-06, optional (C6, rebuilt in D3): the Torchbearer. He led the
## procession, and kept his torch at arm's length from the great flame so that it would never be fed a
## name. He burns the floor, never himself: his fire decides where one can stand.
## torch round · torch down (a line of fire) · walks forward behind the flame · shakes embers · plants
## the torch and the floor answers in a ring · snatches at her light (violet) · fake round.
## Phase 2: the torch burns at both ends. Phase 3: the procession: rows of flame march through the room.
## The end: he holds the torch out to Maren, and she takes it.

const FIRE_RADIUS: float = 10.0
const MARCH_SPEED: float = 92.0
const MARCH_TIME: float = 1.7
const PLANT_TIME: float = 1.5
const ROWS: int = 4
const ROW_EVERY: float = 0.62
const ROW_LENGTH: float = 118.0

var _march_wait: float = 0.0
var _plant_wait: float = 0.0
var _rings: int = 0
var _rows_left: int = 0
var _row_wait: float = 0.0
var _row_way: Vector2 = Vector2.RIGHT


func _ready() -> void:
	super._ready()
	glint.position = Vector2(12.0, -46.0)
	moves.stand_at = 64.0
	moves.breath = 1.1


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"round", 0.68, 0.16, 0.7).near(0.0, 62.0).arc(64.0, 80.0).hurts(1, 210.0).weighs(3.0, 0.6).sounds(&"boss_sweep_windup").strikes(_round) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() < 2 else 0.0),
		EnemyMove.make(&"both_ends", 0.64, 0.16, 0.05).near(0.0, 62.0).arc(64.0, 80.0).hurts(1, 120.0).weighs(3.2, 0.8).sounds(&"boss_sweep_windup").strikes(_round) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 2 else 0.0).then(&"both_ends_back"),
		EnemyMove.make(&"both_ends_back", 0.46, 0.16, 0.8).near(INF, INF).circle(68.0).hurts(1, 230.0).sounds(&"boss_sweep_windup").strikes(_full_round),
		EnemyMove.make(&"down", 0.82, 0.14, 0.85).near(30.0, 120.0).lane(116.0, 10.0).hurts(2, 170.0).weighs(2.3, 2.0, 1).aims(0.62).strikes(_down),
		EnemyMove.make(&"march", 0.7, MARCH_TIME, 0.8).near(60.0, 260.0).hurts(1, 200.0).weighs(2.0, 6.0, 1).sounds(&"antler_stomp").runs(_march) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating or read.distance > 130.0 else 1.0),
		EnemyMove.make(&"embers", 0.6, 0.1, 0.6).near(40.0, 260.0).weighs(1.9, 3.6, 1).blind().sounds(&"wisp_spit").strikes(_embers),
		EnemyMove.make(&"plant", 0.8, PLANT_TIME, 0.9).near(0.0, 150.0).weighs(1.7, 8.0, 1).sounds(&"boss_slam_windup").strikes(_plant).runs(_plant_rings),
		EnemyMove.make(&"snatch", 0.95, 0.14, 0.9).near(0.0, 46.0).arc(48.0, 55.0).hurts(1, 90.0).weighs(0.8, 6.0, 1).unblockable().aims(0.6).strikes(_snatch) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.6 else 0.7),
		EnemyMove.make(&"fake_round", 0.5, 0.0, 0.1).near(0.0, 64.0).arc(64.0, 80.0).weighs(0.7, 7.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6).then(&"down"),
		EnemyMove.make(&"procession", 1.0, ROWS * ROW_EVERY + 0.5, 1.5).near(0.0, 400.0).weighs(1.7, 17.0, 1).blind().sounds(&"boss_warning") \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase() >= 3 else 0.0).strikes(_begin_rows).runs(_send_rows),
	]


func art_action() -> StringName:
	match get_move():
		&"plant", &"procession":
			return &"plant" if state in [State.WINDUP, State.ATTACK] else &""
		&"both_ends_back":
			return &"spin" if state == State.ATTACK else &""
	return &""


func _on_phase() -> void:
	moves.tempo = 0.93 if rage.phase == 2 else 0.87
	moves.queue(&"both_ends" if rage.phase == 2 else &"procession")


func _burn(at: Vector2, seconds: float = -1.0) -> void:
	RiteFire.light(get_parent(), at, FIRE_RADIUS, seconds if seconds > 0.0 else _md.burn_time, 1, target)
	Reactions.touch_with_fire(get_tree(), at, FIRE_RADIUS)


func _round() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	for i: int in 4:
		_burn(global_position + moves.aim.rotated(-1.1 + i * 0.73) * 52.0)


func _full_round() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	for i: int in 8:
		_burn(global_position + Vector2.from_angle(TAU * i / 8.0) * 56.0, 1.6)


func _down() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_slam")
	EventBus.screen_shake_requested.emit(0.35)
	for i: int in range(1, 6):
		_burn(global_position + moves.aim * (22.0 * i))


## The pace of the procession, the flame held out in front of him.
func _march(delta: float) -> void:
	if _has_target():
		moves.aim = Vector2.from_angle(rotate_toward(moves.aim.angle(), global_position.angle_to_point(target.global_position), 1.3 * delta))
	face(moves.aim)
	velocity = moves.aim * MARCH_SPEED
	moves.hit_touching(17.0)
	_march_wait -= delta
	if _march_wait <= 0.0:
		_march_wait = 0.24
		_burn(global_position + moves.aim * 8.0, 2.2)


func _embers() -> void:
	if not _has_target():
		return
	for i: int in 3 if phase() == 1 else 5:
		var at: Vector2 = target.global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(30.0, 62.0))
		LobbedEmber.throw_at(self, global_position + Vector2(0, -48), at, 14.0, 0.75 + 0.13 * i, 1.2)


## Rings run outward from the pole: be close when the first goes, or step over it by dodging.
func _plant() -> void:
	EventBus.sfx_requested.emit(&"boss_slam")
	EventBus.screen_shake_requested.emit(0.4)
	_rings = 2 if phase() == 1 else 3
	_plant_wait = 0.0


func _plant_rings(delta: float) -> void:
	_plant_wait -= delta
	if _plant_wait > 0.0 or _rings <= 0:
		return
	_rings -= 1
	_plant_wait = 0.5
	FlameRing.go(self, 150.0, 1)


func _snatch() -> void:
	if moves.land_shape():
		GameState.spend_warmth(mini(GameState.get_warmth(), 25))
		SkillFx.sparks(get_parent(), global_position + moves.aim * 30.0, -moves.aim, 12, 90.0)


## Everyone who walked behind him walks once more: rows of flame with room for one between them.
func _begin_rows() -> void:
	_rows_left = ROWS
	_row_wait = 0.0
	_row_way = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN].pick_random()


func _send_rows(delta: float) -> void:
	_row_wait -= delta
	if _row_wait > 0.0 or _rows_left <= 0 or not _has_target():
		return
	_rows_left -= 1
	_row_wait = ROW_EVERY
	var side: Vector2 = _row_way.orthogonal()
	var gap: float = 46.0
	for i: int in 3:
		var middle: Vector2 = target.global_position + side * ((i - 1) * gap + (0.0 if _rows_left % 2 == 1 else gap * 0.5))
		var lane: LaneStrike = LaneStrike.across(self, middle, _row_way, ROW_LENGTH * 2.0, 0.85, &"fire")
		lane.half_width = 8.0
		lane.sound = &"wisp_burst"


# --- the end --------------------------------------------------------------------------------------------

func _quiet_field() -> void:
	super._quiet_field()
	for node: Node in get_tree().get_nodes_in_group(&"rite_fires"):
		node.queue_free()


func _farewell() -> void:
	var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if maren != null:
		GivenTorch.pass_on(self, maren)
	super._farewell()
