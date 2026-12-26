class_name HollowDemolisher
extends HollowThrower
## Mini-boss of Mine floor 2 (D1, COMBAT_V2.md §5.3): the Hollow Demolisher lays out a field of powder.
## Moves: sets a keg · throws dynamite (a parry gives it back) · kicks a keg at Maren · lights every
## keg one after another · hammer when she is close · buries mines · blows out the wall (violet): rock
## changes the room · pretends to light the fuses.
## Phase 2 (D2): he brings the roof down, the rock stays as cover (cave_in). Phase 3: his last fuse,
## kegs all round, lit one after another (last_fuse): kick one away and walk out through the gap.
## Every keg is Maren's too: a blow kicks it the way she aims. A blast that reaches him cracks him
## and stops him, less each time (HabitMemory): then he keeps away from his kegs.

signal blasted(worth: float)

const MAX_KEGS: int = 4
const MAX_MINES: int = 3
const KICK_REACH: float = 52.0
const BLAST_CRACK: float = 55.0
const BLAST_DAMAGE: int = 5
const BLAST_DAZE: float = 1.3
const STICK_SPEED: float = 175.0
const WALL_RADIUS: float = 62.0
const RUBBLE_COUNT: int = 5
const RUBBLE_LIFE: float = 16.0
const CAVE_ROCKS: int = 7
const CAVE_EVERY: float = 0.55
const FUSE_KEGS: int = 4
const FAST: float = 0.85
const SHAKE_BLAST: float = 1.0

var rage: MiniBossRage = null
var _md: MiniBossData = null


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("HollowDemolisher needs MiniBossData.")
		return
	glint.position = HAND_OFFSET
	moves.stand_at = 92.0
	moves.breath = 1.1
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func _on_phase() -> void:
	moves.tempo = FAST
	# D4: the last phase opens with what she already knows, then the new thing on top of it.
	if rage.phase == 2:
		moves.queue(&"cave_in")
	else:
		moves.queue(&"cave_in", &"last_fuse")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"set_keg", 0.45, 0.1, 0.45).near(0.0, 260.0).weighs(3.0, 3.5, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 0.0 if get_kegs().size() >= MAX_KEGS else (2.0 if get_kegs().size() < 2 else 0.8)) \
				.strikes(_set_keg),
		EnemyMove.make(&"dynamite", 0.65, 0.05, 0.7).near(48.0, 190.0).hurts(1, 120.0).weighs(2.2, 1.0, 2).aims(0.7) \
				.sounds(&"fuse_burn").winds(_aim_along).strikes(_throw_dynamite).finishes(_hide_line),
		EnemyMove.make(&"kick_keg", 0.5, 0.12, 0.5).near(40.0, 220.0).lane(120.0, 8.0).weighs(2.2, 3.0, 1) \
				.when(func(_read: MarenRead) -> float: return 1.0 if _keg_at_hand() != null else 0.0) \
				.sounds(&"enemy_windup").strikes(_kick_keg),
		EnemyMove.make(&"light_chain", 0.8, 0.2, 0.8).near(0.0, 260.0).weighs(2.5, 7.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return float(get_kegs().size() - 1) * 0.8 if get_kegs().size() >= 2 else 0.0) \
				.sounds(&"fuse_burn").strikes(_light_chain),
		EnemyMove.make(&"hammer", 0.7, 0.14, 0.8).near(0.0, 38.0).circle(30.0, 14.0).hurts(1, 260.0).weighs(4.0, 1.2, 2) \
				.sounds(&"enemy_windup").strikes(_hammer),
		EnemyMove.make(&"bury_mine", 0.4, 0.1, 0.4).near(30.0, 220.0).weighs(1.3, 4.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_tree().get_nodes_in_group(TripMine.GROUP).size() < MAX_MINES else 0.0) \
				.strikes(_bury_mine),
		EnemyMove.make(&"blow_wall", 1.4, 0.2, 1.3).near(0.0, 90.0).circle(WALL_RADIUS).hurts(1, 300.0).weighs(0.9, 11.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 3.0 if read.guarding > 0.7 else (1.5 if rage != null and rage.is_raging() else 0.7)) \
				.sounds(&"boss_roar").strikes(_blow_wall),
		EnemyMove.make(&"cave_in", 0.8, 0.6, 1.3).near(0.0, 260.0).weighs(1.3, 16.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 2 else 0.0) \
				.sounds(&"boss_warning").strikes(_cave_in),
		EnemyMove.make(&"last_fuse", 1.0, 0.6, 2.2).near(0.0, 260.0).weighs(1.3, 18.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0) \
				.sounds(&"boss_warning").strikes(_last_fuse),
		EnemyMove.make(&"fake_light", 0.6, 0.0, 0.3).near(0.0, 200.0).weighs(0.5, 8.0, 1).fake().blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_kegs().size() >= 2 else 0.0),
		EnemyMove.make(&"hop_back", 0.12, 0.24, 0.05).near(0.0, 40.0).weighs(1.6, 2.5, 1).runs(_hop_back),
	]


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


func is_feinting() -> bool:
	return _feint


func get_kegs() -> Array[PowderKeg]:
	var found: Array[PowderKeg] = []
	for node: Node in get_tree().get_nodes_in_group(PowderKeg.GROUP):
		if node is PowderKeg and not node.is_queued_for_deletion():
			found.append(node as PowderKeg)
	return found


func _keg_at_hand() -> PowderKeg:
	for keg: PowderKeg in get_kegs():
		if keg.global_position.distance_to(global_position) <= KICK_REACH:
			return keg
	return null


## Between him and her (to kick) or beside her (to fence her in), on free floor.
func _set_keg() -> void:
	var keg: PowderKeg = PowderKeg.new()
	get_parent().add_child(keg)
	var near_him: bool = _keg_at_hand() == null
	var center: Vector2 = global_position + moves.aim * 22.0
	if not near_him and target != null and is_instance_valid(target):
		center = target.global_position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 52.0)
	keg.global_position = _free_spot(center)
	keg.toss(global_position + HAND_OFFSET)
	EventBus.sfx_requested.emit(&"rock_throw")


func _free_spot(center: Vector2) -> Vector2:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 8.0
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for i: int in 10:
		var spot: Vector2 = center + Vector2.from_angle(i * 2.4) * i * 5.0
		if SummonSpot.is_free(space, spot, circle):
			return spot
	return global_position


func _throw_dynamite() -> void:
	_hide_line()
	var count: int = 2 if rage.is_raging() else 1
	var from: Vector2 = global_position + Vector2(-4, -10)
	var far: float = global_position.distance_to(target.global_position) if target != null and is_instance_valid(target) else 90.0
	for i: int in count:
		var way: Vector2 = moves.aim.rotated(0.0 if count == 1 else (i - 0.5) * 0.45)
		DynamiteStick.throw(self, from, global_position + way * maxf(far, 40.0), STICK_SPEED)
	EventBus.sfx_requested.emit(&"rock_throw")


func _kick_keg() -> void:
	var keg: PowderKeg = _keg_at_hand()
	if keg == null:
		return
	keg.light(1.2)
	var way: Vector2 = keg.global_position.direction_to(target.global_position) if target != null and is_instance_valid(target) else moves.aim
	keg.roll(way, false)


## One after another, nearest to him first: the way out is behind the spark.
func _light_chain() -> void:
	var kegs: Array[PowderKeg] = get_kegs()
	kegs.sort_custom(func(a: PowderKeg, b: PowderKeg) -> bool: return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
	for i: int in kegs.size():
		kegs[i].light(1.3 + 0.55 * i)


## Rock after rock where she stands; each leaves rubble that stops kegs, sticks and him.
func _cave_in() -> void:
	EventBus.sfx_requested.emit(&"barrel_blast")
	EventBus.screen_shake_requested.emit(SHAKE_BLAST)
	for i: int in CAVE_ROCKS:
		get_tree().create_timer(i * CAVE_EVERY, false, true).timeout.connect(_one_rock.bind(i % 2 == 1))


func _one_rock(beside: bool) -> void:
	if is_dead() or kneeling or target == null or not is_instance_valid(target):
		return
	var rock: FallingRock = FallingRock.new()
	rock.player = target
	rock.radius = 21.0
	rock.fuse = 1.1
	get_parent().add_child(rock)
	rock.global_position = target.global_position + (Vector2.from_angle(randf() * TAU) * randf_range(34.0, 60.0) if beside else Vector2.ZERO)
	rock.landed.connect(_leave_rubble.bind(rock))


func _leave_rubble(_hit_boss: bool, rock: FallingRock) -> void:
	_pile_rubble(rock.global_position)


## Kegs in a ring round Maren, lit one after another.
func _last_fuse() -> void:
	if target == null or not is_instance_valid(target):
		return
	var turn: float = randf() * TAU
	for keg: PowderKeg in get_kegs():
		keg.light(0.9)
	for i: int in FUSE_KEGS:
		var keg: PowderKeg = PowderKeg.new()
		get_parent().add_child(keg)
		keg.global_position = _free_spot(target.global_position + Vector2.from_angle(turn + TAU * i / FUSE_KEGS) * 52.0)
		keg.toss(global_position + HAND_OFFSET)
		keg.light(1.9 + 0.5 * i)
	EventBus.sfx_requested.emit(&"fuse_burn")


func _hammer() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"ground_slam")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position + moves.aim * 14.0, 30.0)
	for keg: PowderKeg in get_kegs():
		if keg.global_position.distance_to(global_position + moves.aim * 14.0) <= 34.0:
			keg.light(1.1)


func _bury_mine() -> void:
	if target == null or not is_instance_valid(target):
		return
	var mine: TripMine = TripMine.new()
	get_parent().add_child(mine)
	var at: Vector2 = target.global_position + (target as CharacterBody2D).velocity.normalized() * 44.0 if target is CharacterBody2D else global_position
	mine.global_position = _free_spot(at if at.distance_to(target.global_position) > 20.0 else at + Vector2.from_angle(randf() * TAU) * 40.0)
	EventBus.sfx_requested.emit(&"egg_lay")


## The wall behind him comes down: rock lies about for a while (cover, and in the way).
func _blow_wall() -> void:
	moves.land_shape()
	KegBlast.go(self, global_position, WALL_RADIUS * 0.6, 0, self)
	for i: int in RUBBLE_COUNT:
		# A taken spot is tried again a little further round: the wall always leaves something behind.
		for turn: int in 4:
			if _pile_rubble(global_position + Vector2.from_angle(TAU * i / RUBBLE_COUNT + randf() * 0.6 + turn * 0.5) * randf_range(46.0, 74.0)):
				break


func _pile_rubble(at: Vector2) -> bool:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 9.0
	var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if not SummonSpot.is_free(get_world_2d().direct_space_state, at, circle) or (maren != null and maren.global_position.distance_to(at) < 20.0):
		return false
	var rubble: Rubble = Rubble.new()
	rubble.life = RUBBLE_LIFE
	get_parent().add_child(rubble)
	rubble.global_position = at
	return true


## KegBlast calls it when he stands in a blast.
func on_powder_blast(_at: Vector2) -> void:
	if state == State.DEAD:
		return
	var worth: float = crack.habits.factor(&"blast") if crack != null else 1.0
	_health.take_damage(maxi(ceili(BLAST_DAMAGE * maxf(worth, 0.2)), 1))
	if state == State.DEAD:
		return
	_flash_time_left = HURT_FLASH_TIME
	shake(0.3)
	blasted.emit(worth)
	if crack != null and crack.add(BLAST_CRACK, &"blast"):
		return
	if worth >= 0.3:
		stun(BLAST_DAZE * worth, true)


func _quiet_field() -> void:
	for keg: PowderKeg in get_kegs():
		keg.queue_free()
	for mine: Node in get_tree().get_nodes_in_group(TripMine.GROUP):
		mine.queue_free()
	super._quiet_field()
