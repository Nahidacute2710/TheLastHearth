extends "res://tests/test_case.gd"
## D2.1: the last scene of every boss. The key goes out when it is answered, the boss bar goes when
## he is beaten, nothing lies over him, and what he leaves appears afterwards, beside the place.


func _bag() -> Inventory:
	return (tree.root.get_node("GameState") as Node).get(&"bag") as Inventory


func _marks(boss: Enemy) -> int:
	return boss.find_children("*", "KneelMark", true, false).size()


func _drops() -> Array[Node]:
	return level().find_children("*", "Pickup", true, false)


func _bar() -> Control:
	return main.find_child("BossBar", true, false) as Control


func _ending_of(path: String, kneels: bool) -> void:
	await start_main()
	router().call("go_to", &"test_room")
	await wait(0.4)
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		node.queue_free()
	var room: Level = level() as Level
	var maren: Player = player() as Player
	_bag().clear()
	await wait_physics(2)
	var boss: Enemy = (load("res://scenes/enemies/%s.tscn" % path) as PackedScene).instantiate() as Enemy
	room.add_enemy(boss, maren.global_position + Vector2(44, 0))
	await wait_physics(2)
	_bar().show()
	check(boss.kneels() == kneels, "%s: kneels = %s" % [path, kneels])
	boss.get_health().take_damage(99999)
	await wait_physics(3)
	if kneels:
		check(boss.kneeling and _marks(boss) == 1, path + ": the key waits over him")
		check(not _bar().visible, path + ": the boss bar is gone")
		maren.global_position = boss.global_position + Vector2(-34, 0)  # one of them blinks away first
		maren.reset_physics_interpolation()
		await wait_physics(2)
		check(maren.get_relight().start(), path + ": the lantern goes up")
		await wait_physics(3)
		check(boss.answered and _marks(boss) == 0, path + ": the key is gone")
		await wait(PlayerRelight.ENDING_TIME + 0.1)
		check(is_instance_valid(boss) and _marks(boss) == 0, path + ": and never comes back")
	if not is_instance_valid(boss):
		return
	var at: Vector2 = boss.global_position
	room.spawn_pickup(load("res://data/items/ember_coal.tres") as ItemData, 2, Vector2.ZERO)  # as MiniBossSpawn does
	check(room.in_ending(), path + ": the last scene plays")
	(tree.root.get_node("EventBus") as Node).emit_signal(&"toast_requested", "later")
	check(not main.find_child("Toast", true, false).call("get_messages").has("later"), path + ": no words over it")
	var early: int = 0
	for i: int in 200:
		if not is_instance_valid(boss):
			break
		early = maxi(early, _drops().size())
		await wait(0.06)
	check_eq(early, 0, path + ": nothing falls while the scene plays")
	await wait_physics(3)
	check(not is_instance_valid(boss) and not room.in_ending(), path + ": it ends")
	check(main.find_child("Toast", true, false).call("get_messages").has("later"), path + ": the words come after it")
	check(not _drops().is_empty() or not _bag().is_empty(), path + ": then what he left is there")
	for drop: Node in _drops():
		var far: float = (drop as Node2D).global_position.distance_to(at)
		check(far >= 16.0, path + ": beside the place, not on it (%.0f px)" % far)


func test_chain_overseer() -> void:
	await _ending_of("minibosses/chain_overseer", true)


func test_hollow_demolisher() -> void:
	await _ending_of("minibosses/hollow_demolisher", true)


func test_brood_mother() -> void:
	await _ending_of("minibosses/brood_mother", false)


func test_hollow_foreman() -> void:
	await _ending_of("hollow_foreman", true)


func test_ash_alpha() -> void:
	await _ending_of("minibosses/ash_alpha", false)


func test_lamp_snuffer() -> void:
	await _ending_of("minibosses/lamp_snuffer", true)


func test_elder_root() -> void:
	await _ending_of("minibosses/elder_root", false)


func test_mother_wisp() -> void:
	await _ending_of("minibosses/mother_wisp", false)


func test_ash_antler() -> void:
	await _ending_of("ash_antler", true)


func test_leaving_before_the_end_loses_nothing() -> void:
	await start_main()
	router().call("go_to", &"test_room")
	await wait(0.4)
	_bag().clear()
	var room: Level = level() as Level
	var boss: Enemy = (load("res://scenes/enemies/minibosses/brood_mother.tscn") as PackedScene).instantiate() as Enemy
	room.add_enemy(boss, player().global_position + Vector2(60, 0))
	await wait_physics(2)
	boss.get_health().take_damage(99999)
	await wait_physics(3)
	room.spawn_pickup(load("res://data/items/ember_coal.tres") as ItemData, 2, Vector2.ZERO)
	room.collect_held()
	check(_bag().count_of(load("res://data/items/ember_coal.tres") as ItemData) >= 2, "it is in the bag")


## Dying while the ending plays costs what it left behind, like the rest of the bag.
func test_dying_during_the_ending_costs_the_loot() -> void:
	await start_main()
	router().call("go_to", &"test_room")
	await wait(0.4)
	_bag().clear()
	var room: Level = level() as Level
	var boss: Enemy = (load("res://scenes/enemies/minibosses/brood_mother.tscn") as PackedScene).instantiate() as Enemy
	room.add_enemy(boss, player().global_position + Vector2(60, 0))
	await wait_physics(2)
	boss.get_health().take_damage(99999)
	await wait_physics(3)
	var coal: ItemData = load("res://data/items/ember_coal.tres") as ItemData
	room.spawn_pickup(coal, 2, Vector2.ZERO)
	(player() as Player).get_health().take_damage(99999)
	room.collect_held()
	check_eq(_bag().count_of(coal), 0, "nothing of it in the bag")


## The stag's head goes down while she holds the light, stays down, and then he walks off.
func test_the_antler_bows_whole() -> void:
	await start_main()
	router().call("go_to", &"test_room")
	await wait(0.4)
	var maren: Player = player() as Player
	var boss: AshAntler = (load("res://scenes/enemies/ash_antler.tscn") as PackedScene).instantiate() as AshAntler
	(level() as Level).add_enemy(boss, maren.global_position + Vector2(30, 0))
	await wait_physics(2)
	boss.get_health().take_damage(99999)
	await wait_physics(3)
	maren.get_relight().start()
	await wait(PlayerRelight.ENDING_TIME + 0.3)
	check(boss.bow >= 1.0 and boss.healed, "his head is on the ground and the fire has left him")
	var picture: AnimatedSprite2D = boss.find_children("*", "SpriteAnimator", true, false)[0] as AnimatedSprite2D
	check_eq(picture.animation, &"bow", "drawn bowing")
	check_eq(picture.frame, 4, "all the way down")
	check(absf(boss.global_position.x - maren.global_position.x) >= AshAntler.BOW_SPACE - 1.0, "beside her, not on her")
	await wait(AshAntler.BOW_TIME - 0.6)
	check(boss.bow >= 1.0, "for a long time")
	await wait(AshAntler.RISE_TIME + 1.4)
	check(boss.leaving, "and he goes")
