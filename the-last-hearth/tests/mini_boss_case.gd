extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §5.3): the three Mine mini-bosses: every move does what its warning says, the
## answer each one has, tricks that wear off, no stun from walls, phase 2, the boss bar and
## "freed midway" safety for the things they leave on the floor (BUG-002).

const OVERSEER: PackedScene = preload("res://scenes/enemies/minibosses/chain_overseer.tscn")
const DEMOLISHER: PackedScene = preload("res://scenes/enemies/minibosses/hollow_demolisher.tscn")
const BROOD: PackedScene = preload("res://scenes/enemies/minibosses/brood_mother.tscn")


## Floor 1, no other enemies; returns the new mini-boss next to the player (god mode).
func _spawn(scene: PackedScene, offset: Vector2) -> Enemy:
	await start_main()
	TranslationServer.set_locale("en")
	MineTravel.next_floor = 1
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var mine: AbandonedMine = level() as AbandonedMine
	var room: Rect2 = mine.rooms[mine.room_index_of(&"1-02")]["rect"]
	player().global_position = mine.to_global(room.get_center())
	player().reset_physics_interpolation()
	var enemy: Enemy = scene.instantiate() as Enemy
	(level() as Level).add_enemy(enemy, player().global_position + offset)
	await wait_physics(3)
	return enemy


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _lost() -> int:
	return 5 - (player() as Player).get_health().current_health


## Maren whole again, vulnerable, standing `offset` from the boss.
func _ready_maren(boss: Enemy, offset: Vector2) -> void:
	var maren: Player = player() as Player
	maren.call("set_god_mode", false)
	maren.get_health().heal(9)
	maren.get_hurtbox().set("_invulnerable_time_left", 0.0)
	maren.get_hurtbox().monitorable = true
	maren.global_position = boss.global_position + offset
	maren.reset_physics_interpolation()
	maren.velocity = Vector2.ZERO


func _run(boss: Enemy, id: StringName, limit: float = 4.0) -> void:
	boss.last_seen_position = player().global_position
	boss.call("_change_state", Enemy.State.CHASE)
	boss.moves.start(boss.moves.get_move(id))
	for i: int in int(limit * 60.0):
		await tree.physics_frame
		if boss.moves.current == null or boss.moves.current.id != id:
			return


## Turns the blow of the move at the right moment: guard raised just before it lands.
func _parry(boss: Enemy, id: StringName) -> void:
	var maren: Player = player() as Player
	maren.get_guard().reset()
	maren.set("_pointer", maren.get_canvas_transform() * boss.global_position)
	boss.call("_change_state", Enemy.State.CHASE)
	boss.last_seen_position = maren.global_position
	boss.moves.start(boss.moves.get_move(id))
	await wait(boss.moves.windup_time() - 0.08)
	maren.get_guard().press()
	await wait(0.25)
	maren.get_guard().release()


func _to_phase_2(boss: Enemy) -> void:
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * 0.5))
