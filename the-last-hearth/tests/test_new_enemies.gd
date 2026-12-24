extends "res://tests/test_case.gd"
## L2: Ash Bat (flock, circle then dash), Hollow Thrower (keeps distance, aim line, rock blocked by
## walls), Coal Beetle (armoured charge, stunned by walls, drops coal). Telegraphs are seen and heard.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const FLOCK_SCENE: String = "res://scenes/enemies/ash_bat_flock.tscn"
const BAT_SCENE: String = "res://scenes/enemies/ash_bat.tscn"
const THROWER_SCENE: String = "res://scenes/enemies/hollow_thrower.tscn"
const BEETLE_SCENE: String = "res://scenes/enemies/coal_beetle.tscn"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const ROCK_SCENE: String = "res://scenes/enemies/thrown_rock.tscn"


## The mine's start room (open floor x 16–368, y 16–240) with no enemies; player at `player_at`.
func _empty_start_room(player_at: Vector2) -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = player_at
	player().reset_physics_interpolation()


func _spawn(path: String, at: Vector2) -> Node2D:
	var enemy: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	level().call("add_enemy", enemy, at)
	return enemy


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _player_health() -> int:
	return int(player().call("get_health").get("current_health"))


func test_each_enemy_looks_and_sounds_different() -> void:
	var textures: Array = []
	var sounds: Array = []
	for path: String in [MINER_SCENE, BAT_SCENE, THROWER_SCENE, BEETLE_SCENE]:
		var enemy: Node = (load(path) as PackedScene).instantiate()
		textures.append((enemy.get_node("Sprite") as Sprite2D).texture.resource_path)
		var data: EnemyData = enemy.get("data")
		sounds.append(data.windup_sfx)
		check(tr(data.name_key) != String(data.name_key), "%s has a name" % data.id)
		enemy.free()
	for i: int in textures.size():
		check_eq(textures.count(textures[i]), 1, "sprite %s is used by one enemy only" % textures[i])
		check_eq(sounds.count(sounds[i]), 1, "wind-up sound %s is used by one enemy only" % sounds[i])
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ENEMY_COAL_BEETLE_NAME"), "Bọ Giáp Than", "Vietnamese name")
	check_eq(tr(&"ITEM_BAT_WING_NAME"), "Cánh Dơi", "Vietnamese item name")


func test_floors_bring_in_enemy_kinds_one_by_one() -> void:
	var per_floor: Array[Dictionary] = []
	for data: FloorData in AbandonedMineScript.get("FLOORS"):
		var kinds: Dictionary = {}
		for room_data: RoomData in data.rooms:
			var room: MineRoom = room_data.scene.instantiate() as MineRoom
			for child: Node in room.get_entities().get_children():
				var enemy_data: Variant = child.get("data")
				if enemy_data is EnemyData:
					kinds[(enemy_data as EnemyData).id] = true
					if data == AbandonedMineScript.get("FLOORS")[0] and (enemy_data as EnemyData).id == &"coal_beetle":
						# D1: the last room of floor 1 teaches the beetle, with gas to crack its shell.
						check_eq(room_data.id, &"1-12", "the only beetle of floor 1 is in its last room")
			room.free()
		per_floor.append(kinds)
	check(per_floor[0].has(&"coal_beetle"), "floor 1 ends with the first beetle")
	check(per_floor[1].has(&"coal_beetle"), "floor 2 brings the beetle (Armor Break)")
	var all_kinds: Dictionary = {}
	for kinds: Dictionary in per_floor:
		all_kinds.merge(kinds)
	check(all_kinds.size() >= 4, "all 4 kinds of mine enemies appear (%d)" % all_kinds.size())


func test_bat_flock_spawns_three_or_four_bats() -> void:
	await _empty_start_room(Vector2(60, 200))
	_spawn(FLOCK_SCENE, Vector2(300, 60))
	await wait_physics(3)
	var bats: Array[Node] = tree.get_nodes_in_group(&"enemies")
	check(bats.size() >= 3 and bats.size() <= 4, "3–4 bats (%d)" % bats.size())
	for bat: Node in bats:
		check(bat is AshBat, "a flock is made of Ash Bats")
		check_eq(bat.get("target"), player(), "each bat targets the player")


func test_bat_circles_then_dashes_with_a_screech() -> void:
	await _empty_start_room(Vector2(300, 220))
	var bat: Node2D = _spawn(BAT_SCENE, Vector2(380, 220))
	# D1: the plain dive (it has other moves now, test_enemy_moves.gd).
	for id: StringName in [&"loop", &"shriek", &"pincer"]:
		(bat as Enemy).moves.get_move(id).weight = 0.0
	_played().clear()
	var saw_windup: bool = false
	var still_in_windup: bool = true
	var dashed: bool = false
	for i: int in 240:
		await tree.physics_frame
		var state: int = bat.get("state")
		if state == Enemy.State.WINDUP:
			# The frame it starts winding up still carries its circling speed.
			if saw_windup:
				still_in_windup = still_in_windup and (bat as CharacterBody2D).velocity == Vector2.ZERO
			saw_windup = true
		if state == Enemy.State.ATTACK:
			dashed = true
			break
	check(saw_windup, "winds up before dashing")
	check(still_in_windup, "hovers still during the wind-up")
	check(_played().has(&"bat_screech"), "screech sound on the wind-up")
	check(dashed, "dashes within 4 s")
	await wait(0.5)
	check(_player_health() < 5, "the dash hurts the player")


func test_thrower_keeps_distance_aims_and_throws() -> void:
	await _empty_start_room(Vector2(60, 130))
	var thrower: Node2D = _spawn(THROWER_SCENE, Vector2(100, 130))
	_played().clear()
	await wait(0.8)
	check(thrower.global_position.distance_to(player().global_position) > 60.0, "backs off when the player is close (%.0f px)" % thrower.global_position.distance_to(player().global_position))
	var aimed: bool = false
	var rock_seen: bool = false
	for i: int in 300:
		await tree.physics_frame
		aimed = aimed or bool(thrower.call("is_aiming"))
		for child: Node in level().get_node("Entities").get_children():
			rock_seen = rock_seen or child is ThrownRock
		if rock_seen:
			break
	check(aimed, "shows an aim line before throwing")
	check(_played().has(&"thrower_aim"), "aim sound")
	check(rock_seen, "throws a rock")
	check(_played().has(&"rock_throw"), "throw sound")
	await wait(1.2)
	check(_player_health() < 5, "the rock hurts a player who does not dodge")


func test_rock_is_blocked_by_walls_and_dodged() -> void:
	await _empty_start_room(Vector2(200, 200))
	var data: EnemyData = load("res://data/enemies/hollow_thrower.tres")
	var rock: Node2D = (load(ROCK_SCENE) as PackedScene).instantiate() as Node2D
	level().get_node("Entities").add_child(rock)
	rock.call("launch", Vector2(64, 100), Vector2.LEFT, data, null)  # the wall of 1-01 starts at x = 48
	await wait(0.5)
	check(not is_instance_valid(rock), "a rock thrown at a wall breaks on it")
	# Dodge i-frames: the rock passes.
	var dodged: Node2D = (load(ROCK_SCENE) as PackedScene).instantiate() as Node2D
	player().get_node("%Hurtbox").call("start_invulnerability", 1.0)
	level().get_node("Entities").add_child(dodged)
	dodged.call("launch", player().global_position + Vector2(-80, -8), Vector2.RIGHT, data, null)
	await wait(0.8)
	check_eq(_player_health(), 5, "no damage while dodging")


func test_beetle_charges_into_the_wall_and_is_stunned() -> void:
	await _empty_start_room(Vector2(60, 130))
	var beetle: Node2D = _spawn(BEETLE_SCENE, Vector2(150, 130))
	player().call("set_god_mode", true)
	for id: StringName in [&"stamp", &"spit", &"curl"]:
		(beetle as Enemy).moves.get_move(id).weight = 0.0
	_played().clear()
	var saw_line: bool = false
	var stunned: bool = false
	for i: int in 300:
		await tree.physics_frame
		saw_line = saw_line or (beetle.get_node("%ChargeLine") as Line2D).visible
		if beetle.call("is_stunned"):
			stunned = true
			break
	check(saw_line, "the charge path is shown during the wind-up")
	check(_played().has(&"beetle_windup"), "wind-up rumble")
	check(stunned, "stunned after charging into the wall")
	check(_played().has(&"beetle_crash"), "crash sound")
	var health: HealthComponent = beetle.call("get_health")
	var before: int = health.current_health
	beetle.get_node("%Hurtbox").call("receive_hit", 1, Vector2(50, 0), player())
	check_eq(health.current_health, before - 2, "takes double damage while stunned")
	await wait(2.0)
	check(not beetle.call("is_stunned"), "the stun ends")


func test_beetle_shrugs_off_hits_and_drops_coal() -> void:
	await _empty_start_room(Vector2(60, 200))
	var beetle: Node2D = _spawn(BEETLE_SCENE, Vector2(300, 60))
	await wait_physics(3)
	beetle.get_node("%Hurtbox").call("receive_hit", 1, Vector2(300, 0), player())
	await wait_physics(2)
	check(int(beetle.get("state")) != Enemy.State.HURT, "a hit does not stun it (super armor)")
	check((beetle as CharacterBody2D).velocity.length() < 100.0, "no knockback")
	check_eq(int(beetle.call("get_health").get("current_health")), 11, "the hit still deals damage")
	var at: Vector2 = beetle.global_position
	beetle.call("get_health").call("take_damage", 99)
	await wait(0.4)
	var coal: int = 0
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup and (child as Pickup).item.id == &"ember_coal" and (child as Node2D).global_position.distance_to(at) < 20.0:
			coal += (child as Pickup).count
	check(coal >= 2 and coal <= 3, "drops 2–3 Ember Coal (%d)" % coal)


func test_bat_drops_bat_wing() -> void:
	await _empty_start_room(Vector2(60, 200))
	var bat: Node2D = (load(BAT_SCENE) as PackedScene).instantiate() as Node2D
	var data: EnemyData = (bat.get("data") as EnemyData).duplicate(true)
	data.loot[0].chance = 1.0
	bat.set("data", data)
	level().call("add_enemy", bat, Vector2(300, 60))
	await wait_physics(2)
	bat.call("get_health").call("take_damage", 2)
	await wait(0.4)
	var wings: int = 0
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup and (child as Pickup).item.id == &"bat_wing":
			wings += (child as Pickup).count
	check_eq(wings, 1, "a Bat Wing drops")
	check(ItemDB.has_item(&"bat_wing"), "Bat Wing is in ItemDB (saves)")
