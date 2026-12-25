class_name HollowWatchman
extends Enemy
## Hollow Watchman (D3): still walks his round through Ash Street with a pole, a lantern and a bell.
## knocks with the pole · a long sweep · turns his lantern on her (she walks slowly in it) ·
## rings the bell: the street wakes and people come. Any blow that lands cuts the ringing short.

const BEAM_REACH: float = 118.0
const BEAM_SLOW: float = 0.55
const BEAM_TIME: float = 1.8
const CALL_LIMIT: int = 2
const CALLED: int = 2
const BELL_CUT_STUN: float = 0.9
const WAKE_RADIUS: float = 260.0
const NEIGHBOUR: String = "res://scenes/enemies/ruins/hollow_townsfolk.tscn"

var calls_made: int = 0


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"knock", data.windup_time, 0.12, data.attack_recover_time).near(0.0, 30.0).arc(32.0, 34.0).hurts(data.attack_damage, data.attack_knockback).weighs(3.0),
		EnemyMove.make(&"sweep", 0.82, 0.16, 0.95).near(12.0, 50.0).arc(54.0, 64.0).hurts(data.attack_damage, 200.0).weighs(1.6, 2.6, 1) \
				.when(func(read: MarenRead) -> float: return 1.8 if read.just_dodged else 1.0),
		EnemyMove.make(&"beam", 0.6, 0.1, 0.7).near(46.0, BEAM_REACH).arc(BEAM_REACH, 13.0).hurts(0, 0.0).weighs(1.4, 6.0, 1).sounds(&"lantern_relight").strikes(_dazzle),
		EnemyMove.make(&"bell", 1.7, 0.1, 0.8).near(40.0, 260.0).weighs(3.0, 12.0, 1).blind().quiet().sounds(&"furnace_alarm") \
				.when(func(_read: MarenRead) -> float: return 1.0 if calls_made < CALL_LIMIT else 0.0).winds(_ring).strikes(_call_street),
	]


func is_ringing() -> bool:
	return state == State.WINDUP and moves.current != null and moves.current.id == &"bell"


func art_action() -> StringName:
	return &"bell" if is_ringing() else &""


func _dazzle() -> void:
	EventBus.sfx_requested.emit(&"wisp_puff")
	for victim: Node2D in moves.victims():
		if moves.current.covers(victim.global_position - global_position, moves.aim):
			SlowedSteps.on(victim, BEAM_SLOW, BEAM_TIME)


func _ring(ratio: float) -> void:
	if int(ratio * 5.0) != int((ratio - 0.02) * 5.0) and Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position + Vector2(8, -30), 16.0 + 14.0 * ratio)


## Everyone in earshot is awake, and neighbours come out of the nearest doors.
func _call_street() -> void:
	calls_made += 1
	EventBus.sfx_requested.emit(&"boss_summon")
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other != null and other != self and other.global_position.distance_to(global_position) <= WAKE_RADIUS:
			other.wake(target)
	var scene: PackedScene = load(NEIGHBOUR) as PackedScene
	for i: int in CALLED:
		var side: Vector2 = moves.aim.rotated(PI * 0.5 if i == 0 else -PI * 0.5)
		var comes: Enemy = scene.instantiate() as Enemy
		var paid: EnemyData = comes.data.duplicate() as EnemyData
		paid.loot = []
		comes.data = paid
		get_parent().add_child(comes)
		comes.global_position = FreeSpot.near(self, global_position, global_position + side * 44.0)
		comes.reset_physics_interpolation()
		comes.set_target(target)
		comes.rise(0.7)


func _cancel_attack() -> void:
	var cut: bool = is_ringing()
	super._cancel_attack()
	if cut and not is_dead() and not is_shattered():
		EventBus.sfx_requested.emit(&"rope_snap")
		WorldText.over(self, tr(&"BELL_CUT"), MEMORY_COLOR, 1.2)
		_stand_dumb.call_deferred()


func _stand_dumb() -> void:
	if not is_dead() and not is_shattered():
		stun(BELL_CUT_STUN, true)
