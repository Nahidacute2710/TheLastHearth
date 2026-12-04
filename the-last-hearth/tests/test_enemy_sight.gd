extends "res://tests/test_case.gd"
## L1: enemies see the player only with a clear line through World walls; when they lose sight
## they go to where the player was last seen, then walk home.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"


## A mine whose first room is right of the start room, with no enemies. Returns the new miner.
func _mine_with_one_miner(miner_at: Vector2, player_at: Vector2) -> CharacterBody2D:
	var seed_value: int = 1
	while MineLayout.generate(seed_value, 8, 4, 6).room_at_cell(Vector2i(1, 0)) != 1:
		seed_value += 1
	await start_main()
	AbandonedMineScript.set("next_seed", seed_value)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	player().global_position = player_at
	player().reset_physics_interpolation()
	var miner: CharacterBody2D = (load(MINER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	level().call("add_enemy", miner, miner_at)
	await wait_physics(3)
	return miner


func test_no_sight_through_a_wall() -> void:
	# Player in the start room, miner in the next room, 80 px apart, the wall between (not the door).
	var miner: CharacterBody2D = await _mine_with_one_miner(Vector2(424, 44), Vector2(344, 44))
	await wait(0.5)
	check(not miner.call("can_see_target", 500.0), "the wall blocks the line of sight")
	check_eq(miner.get("state"), 0, "stays idle behind the wall")
	check(miner.global_position.distance_to(Vector2(424, 44)) < 2.0, "does not move")


func test_sees_through_the_door_and_chases() -> void:
	var miner: CharacterBody2D = await _mine_with_one_miner(Vector2(424, 136), Vector2(344, 136))
	await wait(0.3)
	check(miner.call("can_see_target", 120.0), "clear line through the door")
	check_eq(miner.get("state"), 1, "chases")


func test_lost_sight_goes_to_last_seen_then_home() -> void:
	var miner: CharacterBody2D = await _mine_with_one_miner(Vector2(424, 136), Vector2(344, 136))
	await wait(0.2)
	check_eq(miner.get("state"), 1, "chasing")
	var seen_at: Vector2 = player().global_position
	# Hide far away behind walls (top-left of the start room).
	player().global_position = Vector2(40, 40)
	player().reset_physics_interpolation()
	await wait(1.0)
	check_eq(miner.get("state"), 7, "searching after losing sight")
	check(miner.get("last_seen_position").distance_to(seen_at) < 24.0, "remembers where the player was")
	await wait(4.0)
	var state: int = miner.get("state")
	check(state == 8 or state == 0, "walks home after looking around (state %d)" % state)
	await wait(4.0)
	check_eq(miner.get("state"), 0, "back home and idle")
	check(miner.global_position.distance_to(Vector2(424, 136)) < 10.0, "stands at home (%s)" % str(miner.global_position))


func test_a_hit_from_out_of_sight_makes_it_turn() -> void:
	var miner: CharacterBody2D = await _mine_with_one_miner(Vector2(424, 44), Vector2(344, 44))
	miner.get_node("%Hurtbox").call("receive_hit", 1, Vector2.ZERO, player())
	await wait_physics(2)
	check_eq(miner.get("state"), 5, "hurt")
	check(miner.get("last_seen_position").distance_to(player().global_position) < 1.0, "knows where the hit came from")
