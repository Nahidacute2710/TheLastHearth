class_name HollowBurner
extends Enemy
## Hollow Burner (D2): one of those who set fire to the forest edge and forgot why. Fire is his only
## tool, and it does not care whose side it is on.
## torch sweep · flask of lamp oil lobbed (a puddle that slows) · brand thrown at a puddle beside her
## (it catches, then burns everyone in it) · runs at her trailing fire · violet shove against a guard.
## Struck while he has a flask over his head, it breaks at his own feet.

const HAND_OFFSET: Vector2 = Vector2(5, -30)
const LOB_TIME: float = 0.85
const PUDDLE_RADIUS: float = 23.0
const MAX_PUDDLES: int = 3
const RUN_SPEED: float = 185.0
const TRAIL_EVERY: float = 20.0
const NEAR_OIL: float = 46.0

var _trail_from: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	glint.position = HAND_OFFSET
	moves.stand_at = data.keep_distance


## The flask over his head has its own picture (SpriteAnimator).
func art_action() -> StringName:
	return &"lob" if state == State.WINDUP and moves.current != null and moves.current.id in [&"flask", &"brand"] else &""


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"sweep", 0.58, 0.14, 0.7).near(0.0, 36.0).arc(37.0, 64.0).hurts(data.attack_damage, 150.0).weighs(3.0, 0.8).strikes(_sweep),
		EnemyMove.make(&"flask", 0.7, 0.05, 0.7).near(44.0, data.projectile_range).weighs(2.4, 2.6, 1).blind().sounds(&"thrower_aim") \
				.when(func(_read: MarenRead) -> float: return 1.0 if puddles().size() < MAX_PUDDLES else 0.0).strikes(_throw_flask),
		EnemyMove.make(&"brand", 0.6, 0.05, 0.8).near(20.0, data.projectile_range).weighs(4.0, 2.4, 1).blind().sounds(&"fuse_burn") \
				.when(func(_read: MarenRead) -> float: return 1.0 if _puddle_by_her() != null else 0.0).strikes(_throw_brand),
		EnemyMove.make(&"fire_run", 0.55, 0.5, 1.0).near(54.0, 130.0).lane(RUN_SPEED * 0.5, 8.0).hurts(data.attack_damage, 130.0).weighs(1.3, 5.0, 1) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.eating else 1.0).begins(func() -> void: _trail_from = Vector2.INF).runs(_fire_run),
		EnemyMove.make(&"shove", 0.7, 0.12, 0.8).near(0.0, 28.0).arc(30.0, 50.0).hurts(data.attack_damage, 290.0).weighs(0.7, 3.0, 1).unblockable() \
				.when(func(read: MarenRead) -> float: return 6.0 if read.guarding > 0.6 else 0.4),
	]


## Oil still on the floor of his fight, burning or not.
func puddles() -> Array[OilPuddle]:
	var found: Array[OilPuddle] = []
	for node: Node in get_tree().get_nodes_in_group(RoomTrap.GROUP):
		if node is OilPuddle and not node.is_queued_for_deletion() and (node as Node2D).global_position.distance_to(global_position) < 260.0:
			found.append(node as OilPuddle)
	return found


func _puddle_by_her() -> OilPuddle:
	if target == null or not is_instance_valid(target):
		return null
	for puddle: OilPuddle in puddles():
		if not puddle.burning and not puddle.is_catching() and puddle.global_position.distance_to(target.global_position) <= NEAR_OIL \
				and puddle.global_position.distance_to(global_position) > puddle.radius + 6.0:
			return puddle
	return null


func _sweep() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	if Vfx.enabled():
		for i: int in 5:
			SkillFx.sparks(get_parent(), global_position + moves.aim.rotated((i - 2) * 0.45) * 26.0 + Vector2(0, -8), moves.aim, 3, 60.0)
	Reactions.touch_with_fire(get_tree(), global_position + moves.aim * 22.0, 18.0)


func _throw_flask() -> void:
	if target != null and is_instance_valid(target):
		OilFlask.throw_at(self, global_position + HAND_OFFSET, target.global_position, PUDDLE_RADIUS, LOB_TIME)


func _throw_brand() -> void:
	var puddle: OilPuddle = _puddle_by_her()
	if puddle != null:
		FireBrand.throw_at(self, global_position + HAND_OFFSET, puddle.global_position, 0.5)


func _fire_run(_delta: float) -> void:
	velocity = moves.aim * RUN_SPEED
	moves.hit_touching(10.0)
	if _trail_from == Vector2.INF or _trail_from.distance_to(global_position) >= TRAIL_EVERY:
		_trail_from = global_position
		drop_flame(self, global_position - moves.aim * 6.0, 9.0, 1.8)


## A small burning spot that also lights oil.
static func drop_flame(who: Enemy, at: Vector2, wide: float, seconds: float) -> void:
	var flame: BurnZone = BurnZone.new()
	flame.radius = wide
	flame.life = seconds
	flame.player = who.get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	who.get_parent().add_child(flame)
	flame.global_position = at
	Reactions.touch_with_fire(who.get_tree(), at, wide)


func _cancel_attack() -> void:
	# The flask breaks over him, and the torch is right there.
	if state == State.WINDUP and moves != null and moves.current != null and moves.current.id == &"flask" and _health.current_health > 0:
		var puddle: OilPuddle = OilPuddle.spill(get_parent(), global_position, PUDDLE_RADIUS)
		puddle.touch_fire(global_position, PUDDLE_RADIUS)
	super._cancel_attack()
