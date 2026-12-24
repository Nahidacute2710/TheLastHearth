extends "res://tests/test_case.gd"
## Shared by the Hollow Foreman tests (D1): Mine floor 3, nobody else on it, the fight started.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SEED: int = 5
const Shift: Dictionary = HollowForeman.Shift


func _boss() -> HollowForeman:
	return level().get("boss") as HollowForeman


## Floor 3, other enemies removed, god-mode player inside the arena, fight started.
func _fight() -> HollowForeman:
	await start_main()
	TranslationServer.set_locale("en")
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowForeman:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	var boss: HollowForeman = _boss()
	_teleport(boss.arena.get_center() + Vector2(-90, -50))
	await wait_physics(4)
	return boss


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _bar() -> Node:
	return main.find_child("BossBar", true, false)


## Moves the boss to phase `number` and waits out the transition.
func _to_phase(boss: HollowForeman, number: int) -> void:
	var ratio: float = 0.7 if number == 2 else 0.35
	var full: int = boss.get_health().max_health
	boss.get_health().take_damage(boss.get_health().current_health - int(full * ratio))
	await wait(boss.data.get("transition_time") + 0.1)


## Runs one move of his, aimed at Maren, and waits until it is over.
func _run(boss: HollowForeman, id: StringName, limit: float = 5.0) -> void:
	_ready_to_move(boss)
	boss.moves.start(boss.moves.get_move(id))
	for i: int in int(limit * 60.0):
		await tree.physics_frame
		if boss.get_move() != id:
			return


func _ready_to_move(boss: HollowForeman) -> void:
	boss.moves.cancel()
	boss.last_seen_position = player().global_position
	boss.call("_change_state", Enemy.State.CHASE)
	boss.set("_bell_due", false)


## Holds him still between two parts of a test (his own choices are random).
func _calm(boss: HollowForeman) -> void:
	for move: EnemyMove in boss.moves.moves:
		move.weight = 0.0
		move.next = &""
	boss.set("_bell_due", false)
	boss.moves.cancel()
	boss.call("_change_state", Enemy.State.CHASE)


func _lost() -> int:
	return 5 - (player() as Player).get_health().current_health


func _open_maren(at: Vector2) -> void:
	var maren: Player = player() as Player
	maren.call("set_god_mode", false)
	maren.get_health().heal(9)
	maren.get_hurtbox().set("_invulnerable_time_left", 0.0)
	maren.get_hurtbox().monitorable = true
	maren.velocity = Vector2.ZERO
	_teleport(at)
