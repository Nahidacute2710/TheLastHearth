extends "res://tests/test_case.gd"
## B3: bugs the playtest bot found (BUG-003 to BUG-008) and the boss tuning. Each test failed before its fix.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const SEED: int = 5
const STEW: String = "res://data/items/mushroom_stew.tres"
const MUSHROOM: String = "res://data/items/cave_mushroom.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _boss() -> HollowForeman:
	return level().get("boss") as HollowForeman


func _bar() -> Node:
	return main.find_child("BossBar", true, false)


## Mine with seed SEED, other enemies removed, player (god mode) in the arena.
func _in_arena() -> HollowForeman:
	await start_main()
	AbandonedMineScript.set("next_seed", SEED)
	AbandonedMineScript.set("start_at_boss_gate", true)  # C2: the Foreman is on floor 3
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is HollowForeman:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", true)
	_teleport(_boss().arena.get_center() + Vector2(-70, 0))
	await wait_physics(3)
	return _boss()


## The boss room in global px (border wall included).
func _room() -> Rect2:
	var mine: Node2D = level()
	var rect: Rect2 = (mine.get("rooms") as Array)[(mine.get("layout") as MineLayout).boss_room]["inner"]
	return Rect2(mine.to_global(rect.position), rect.size).grow(16.0)


func _walls() -> TileMapLayer:
	return level().find_child("Walls", true, false) as TileMapLayer


func _is_wall(at: Vector2) -> bool:
	var walls: TileMapLayer = _walls()
	return walls.get_cell_source_id(walls.local_to_map(walls.to_local(at))) != -1


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


## BUG-003: standing on the floor right against the boss room wall counted as "outside the arena",
## so the boss lost the player for a moment and the boss bar blinked off and on.
func test_boss_keeps_a_player_who_hugs_the_room_wall() -> void:
	var boss: HollowForeman = await _in_arena()
	await wait(0.5)
	check(boss.is_engaged(), "fight started")
	var room: Rect2 = _room()
	# Player's feet circle (radius 5, 5 px up) touching the inner side of the west wall.
	var hug: Vector2 = Vector2(room.position.x + 16.0 + 6.0, boss.arena.get_center().y)
	check(not _is_wall(hug + Vector2(0, -5)), "the spot is floor")
	_teleport(hug)
	var hidden: Array[bool] = [false]
	var on_end: Callable = func(_defeated: bool) -> void: hidden[0] = true
	tree.root.get_node("EventBus").connect("boss_fight_ended", on_end)
	await wait(1.5)
	tree.root.get_node("EventBus").disconnect("boss_fight_ended", on_end)
	check(boss.can_see_target(400.0), "the boss still sees the player by the wall")
	check(not hidden[0], "the boss bar never hid")
	check(_bar().visible, "boss bar visible")


## BUG-004: a boss pushed against a wall stunned itself on every charge, even charging away from
## the wall, and never left it: the fight could not end.
func test_charge_away_from_a_touching_wall_does_not_stun() -> void:
	var boss: HollowForeman = await _in_arena()
	var room: Rect2 = _room()
	var wall_top: float = room.end.y - 16.0
	# Body circle (radius 11, centre 8 px up) pressed 3 px into the south wall.
	# C3: away from the furnace in the middle of the south wall.
	boss.global_position = Vector2(boss.arena.get_center().x + 50.0, wall_top)
	boss.reset_physics_interpolation()
	_teleport(Vector2(boss.global_position.x, wall_top - 130.0))
	await wait_physics(2)
	var start: Vector2 = boss.global_position
	boss.set("_bell_due", false)
	boss.moves.cancel()
	boss.last_seen_position = player().global_position
	boss.moves.start(boss.moves.get_move(&"charge"))
	await wait(boss.moves.windup_time() + 0.25)
	check(boss.state != Enemy.State.STUNNED, "not stunned by the wall behind it (state %s)" % Enemy.State.keys()[boss.state])
	check(start.y - boss.global_position.y > 20.0, "it charged away from the wall (moved %.1f px)" % (start.y - boss.global_position.y))


## BUG-005: when a summon spot was blocked, the fallback was 14 px below the boss without a check,
## so next to the south wall the miner appeared inside the wall (or outside the map).
func test_summoned_miners_never_start_inside_a_wall() -> void:
	var boss: HollowForeman = await _in_arena()
	var room: Rect2 = _room()
	# South-west corner, player straight north: one side spot is in the west wall, and the old
	# fallback (14 px south) is in the south wall.
	boss.global_position = Vector2(room.position.x + 16.0 + 20.0, room.end.y - 16.0 - 4.0)
	boss.reset_physics_interpolation()
	_teleport(boss.global_position + Vector2(0, -80))
	await wait_physics(2)
	boss.call("_start_summon")
	var spots: Array = boss.get("_summon_spots")
	for spot: Vector2 in spots:
		check(not _is_wall(spot) and not _is_wall(spot + Vector2(0, -8)), "summon spot %s is on the floor" % spot)
		check(room.grow(-16.0).has_point(spot), "summon spot %s is inside the room" % spot)


## BUG-006: a dead player lying on loot (dropped by the enemy that died with them) still picked it
## up after the death penalty had emptied the bag, so it survived the death.
func test_dead_player_does_not_pick_up() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", SEED)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	var body: Player = player() as Player
	body.get_health().take_damage(999)
	await wait_physics(2)
	check(body.is_dead(), "player died")
	var pickup: Pickup = (load("res://scenes/items/pickup.tscn") as PackedScene).instantiate() as Pickup
	pickup.item = load(MUSHROOM)
	pickup.position = level().to_local(body.global_position)
	level().find_child("Entities", true, false).add_child(pickup)
	await wait_physics(4)
	check_eq((_state().get("bag") as Inventory).count_of(load(MUSHROOM)), 0, "nothing picked up while dead")
	check(is_instance_valid(pickup) and not pickup.is_queued_for_deletion(), "the loot stays on the floor")


## BUG-007: serving saved the game before adding the bond points (and milestone gifts), so a crash
## or a kill of the game right after serving lost them.
func test_serving_saves_the_bond_points() -> void:
	await start_main()
	var traveler: Node = main.find_child("WearyTraveler", true, false)
	(_state().get("stash") as Inventory).add(load(STEW), 1)
	check(traveler.call("serve"), "served")
	await wait(0.05)  # D6.1: the save is written once, at the end of the frame
	var saved: Dictionary = tree.root.get_node("SaveManager").call("read_save")["data"]
	check(not saved.is_empty(), "the serve saved the game")
	var affinity: Dictionary = saved.get("game_state", {}).get("affinity", {})
	check_eq(int(affinity.get("weary_traveler", 0)), 3, "the save holds the bond points")


## BUG-008: the boss only noticed a player inside its arena, so a player standing in the doorway
## (just outside) could hit it again and again while it stood still and never struck back.
func test_boss_strikes_back_at_a_player_in_the_doorway() -> void:
	var boss: HollowForeman = await _in_arena()
	var gate: Node2D = level().get("boss_gate")
	var into_room: Vector2 = Vector2.RIGHT.rotated(gate.global_rotation)
	# The doorway: the boss room's border tiles, outside the arena.
	var doorway: Vector2 = gate.global_position + into_room * 12.0
	check(not boss.arena.has_point(doorway), "the doorway is outside the arena")
	boss.set("_summon_cooldown_left", 99.0)
	boss.global_position = doorway + into_room * 30.0
	boss.reset_physics_interpolation()
	_teleport(doorway)
	var slammed: bool = false
	var made: Array[StringName] = []
	boss.moves.started.connect(func(move: EnemyMove) -> void: made.append(move.id))
	for i: int in 900:  # orders and the bell of the first shift may ring before
		await tree.physics_frame
		if boss.state == Enemy.State.WINDUP and boss.get_move() in [&"staff", &"late_staff", &"shovel", &"breath"]:
			slammed = true
			break
	check(slammed, "the boss strikes a player who hits it from the doorway (%s, %s)" % [made, Enemy.State.keys()[boss.state]])



## D1: he never makes the same move more than twice running, and rests between two moves.
func test_he_varies_his_moves_and_leaves_an_opening() -> void:
	var boss: HollowForeman = await _in_arena()
	var made: Array[StringName] = []
	boss.moves.started.connect(func(move: EnemyMove) -> void: made.append(move.id))
	var open_frames: int = 0
	for i: int in 1200:  # D2: he rests longer between blows
		await tree.physics_frame
		_teleport(boss.global_position + Vector2(-30, 0))
		open_frames += int(boss.state in [Enemy.State.RECOVER, Enemy.State.CHASE])
	check(made.size() >= 5, "he fights (%s)" % [made])
	check(open_frames > 200, "with openings (%d frames of 1200)" % open_frames)
	for i: int in made.size() - 2:
		check(made[i] != made[i + 1] or made[i] != made[i + 2], "never three times the same: %s" % [made.slice(i, i + 3)])