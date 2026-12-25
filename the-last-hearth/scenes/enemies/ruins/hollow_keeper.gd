class_name HollowKeeper
extends Enemy
## Hollow Hearthkeeper (C6, D3 moves): kept a fire all his life and still feeds one nobody needs.
## blows a line of fire along the floor · flings a shovel of coals · hugs the fire to himself (violet) ·
## the bellows: no harm in the wind itself, only in what it pushes her into.

const HAND_OFFSET: Vector2 = Vector2(5, -20)
const LINE_LENGTH: float = 112.0
const LINE_STEPS: int = 6
const COAL_SPREAD: float = 30.0
const WIND_REACH: float = 74.0
const WIND_PUSH: float = 330.0


func _ready() -> void:
	super._ready()
	moves.stand_at = data.keep_distance


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"fire_line", 0.85, 0.1, data.attack_recover_time).near(20.0, LINE_LENGTH).lane(LINE_LENGTH, 9.0).hurts(data.attack_damage, 90.0).weighs(3.0, 1.0) \
				.sounds(&"burner_torch").strikes(_blow_line),
		EnemyMove.make(&"coals", 0.75, 0.05, 1.0).near(50.0, 160.0).weighs(1.6, 4.0, 1).blind().sounds(&"furnace_load").strikes(_fling_coals),
		EnemyMove.make(&"embrace", 0.8, 0.14, 1.1).near(0.0, 30.0).circle(32.0).hurts(data.attack_damage, 200.0).weighs(1.5, 3.0, 1).unblockable() \
				.sounds(&"furnace_alarm").strikes(_embrace),
		EnemyMove.make(&"bellows", 0.65, 0.12, 0.8).near(0.0, WIND_REACH).arc(WIND_REACH, 34.0).hurts(0, 0.0).weighs(1.0, 4.0, 1) \
				.when(func(_read: MarenRead) -> float: return 4.0 if _fire_behind_her() else 0.7).strikes(_wind),
	]


func _blow_line() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"wisp_puff")
	for i: int in LINE_STEPS:
		var at: Vector2 = global_position + moves.aim * (LINE_LENGTH * (float(i) + 0.8) / LINE_STEPS)
		if not _open_floor(at):
			break
		RiteFire.light(get_parent(), at, 9.0, 1.1 + 0.08 * i, 1, _maren())
		Reactions.touch_with_fire(get_tree(), at, 9.0)


func _fling_coals() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"furnace_fed")
	for i: int in 3:
		var at: Vector2 = target.global_position + (Vector2.from_angle(moves.aim.angle() + PI * 0.5) * COAL_SPREAD * (i - 1))
		LobbedEmber.throw_at(self, global_position + HAND_OFFSET, at, 13.0, 0.8 + 0.14 * i, 1.4)


func _embrace() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"coal_blast")
	Reactions.touch_with_fire(get_tree(), global_position, 32.0)
	if Vfx.enabled():
		SkillFx.flame_burst(get_parent(), global_position, 32.0)


func _wind() -> void:
	EventBus.sfx_requested.emit(&"wisp_hiss")
	for victim: Node2D in moves.victims():
		if victim is Player and moves.current.covers(victim.global_position - global_position, moves.aim) and (victim as Player).time_since_dodge > 0.2:
			(victim as Player).shove(global_position.direction_to(victim.global_position) * WIND_PUSH)
	if Vfx.enabled():
		for i: int in 5:
			SkillFx.sparks(get_parent(), global_position + moves.aim.rotated((i - 2) * 0.22) * 22.0 + Vector2(0, -10), moves.aim, 4, 190.0)


## Something burns on the far side of her: that is when the bellows are worth it.
func _fire_behind_her() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var behind: Vector2 = target.global_position + global_position.direction_to(target.global_position) * 34.0
	for node: Node in get_tree().get_nodes_in_group(&"rite_fires"):
		if (node as Node2D).global_position.distance_to(behind) < 26.0:
			return true
	return false


func _open_floor(at: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + EYE_OFFSET, at + EYE_OFFSET, WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _maren() -> Node2D:
	return get_tree().get_first_node_in_group(Player.GROUP) as Node2D
