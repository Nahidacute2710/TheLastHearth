extends "res://tests/test_case.gd"
## R2 (Lô Rừng Tro): Ash Wolf (packs of 2–3, flank behind and to the sides, telegraphed pounce),
## Hollow Root (never moves, marks a root circle where the player stands, lots of health), Ash Wisp
## (drifts close, swells, bursts; only killing it stops the blast). Telegraphs are seen and heard,
## also through the Ash Fog.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const PACK_SCENE: String = "res://scenes/enemies/ash_wolf_pack.tscn"
const WOLF_SCENE: String = "res://scenes/enemies/ash_wolf.tscn"
const ROOT_SCENE: String = "res://scenes/enemies/hollow_root.tscn"
const WISP_SCENE: String = "res://scenes/enemies/ash_wisp.tscn"
const BURNER_SCENE: String = "res://scenes/enemies/hollow_burner.tscn"
const MINE_SCENES: Array[String] = [
	"res://scenes/enemies/hollow_miner.tscn", "res://scenes/enemies/ash_bat.tscn",
	"res://scenes/enemies/hollow_thrower.tscn", "res://scenes/enemies/coal_beetle.tscn",
]


## The forest's start room (lit, open ground around x 160–280, y 140–220) with no enemies.
func _empty_forest_start(player_at: Vector2) -> void:
	await start_main()
	AshForestScript.set("next_seed", 5)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	# D2: the entrance has a campfire and lamps; wisps would rather go to sleep there.
	for light: Node in tree.get_nodes_in_group(AshWisp.CALLING_LIGHTS):
		light.remove_from_group(AshWisp.CALLING_LIGHTS)
	await wait_physics(2)
	player().global_position = player_at
	player().reset_physics_interpolation()


func _spawn(path: String, at: Vector2) -> Node2D:
	var enemy: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	level().call("add_enemy", enemy, at)
	return enemy


## D2: enemies pick their moves; a test about one move starts that one.
func _start(enemy: Enemy, id: StringName) -> void:
	enemy.target = player()
	enemy.moves.start(enemy.moves.get_move(id))


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _player_health() -> int:
	return int(player().call("get_health").get("current_health"))


func _wait_for_state(enemy: Node, wanted: int, frames: int) -> bool:
	for i: int in frames:
		await tree.physics_frame
		if not is_instance_valid(enemy):
			return false
		if int(enemy.get("state")) == wanted:
			return true
	return false


func test_forest_enemies_look_sound_and_act_differently() -> void:
	var textures: Array = []
	var sounds: Array = []
	for path: String in MINE_SCENES + [WOLF_SCENE, ROOT_SCENE, WISP_SCENE, BURNER_SCENE]:
		var enemy: Node = (load(path) as PackedScene).instantiate()
		textures.append((enemy.get_node("Sprite") as Sprite2D).texture.resource_path)
		var data: EnemyData = enemy.get("data")
		sounds.append(data.windup_sfx)
		check(tr(data.name_key) != String(data.name_key), "%s has a name" % data.id)
		enemy.free()
	for i: int in textures.size():
		check_eq(textures.count(textures[i]), 1, "sprite %s is used by one enemy only" % textures[i])
		check_eq(sounds.count(sounds[i]), 1, "wind-up sound %s is used by one enemy only" % sounds[i])
	var wolf: EnemyData = load("res://data/enemies/ash_wolf.tres")
	var root: EnemyData = load("res://data/enemies/hollow_root.tres")
	var wisp: EnemyData = load("res://data/enemies/ash_wisp.tres")
	check(root.max_health > wolf.max_health and wolf.max_health > wisp.max_health, "root toughest, wisp frailest")
	check(root.super_armor and root.move_speed == 0.0, "the root is armoured and rooted")
	check(wolf.move_speed > 60.0, "wolves are fast")
	check(root.loot.size() > 0 and root.loot[0].item.id == &"tree_sap", "the root drops Tree Sap")
	check(wolf.loot.size() > 0 and wolf.loot[0].item.id == &"ash_wolf_meat", "wolves drop meat")
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ENEMY_ASH_WOLF_NAME"), "Sói Tro", "Vietnamese name")
	check_eq(tr(&"ENEMY_HOLLOW_ROOT_NAME"), "Gốc Rễ Tro", "Vietnamese name")
	check_eq(tr(&"ENEMY_ASH_WISP_NAME"), "Đốm Tro", "Vietnamese name")


func test_forest_rooms_hold_the_new_enemies() -> void:
	var counts: Dictionary = {}
	for scene: PackedScene in AshForestScript.call("all_room_scenes"):
		var room: Node = scene.instantiate()
		for child: Node in room.get_node("Entities").get_children():
			var key: String = child.scene_file_path.get_file()
			counts[key] = int(counts.get(key, 0)) + 1
		room.free()
	check(int(counts.get("ash_wolf_pack.tscn", 0)) >= 5, "wolf packs in most rooms (%s)" % str(counts))
	check(int(counts.get("hollow_root.tscn", 0)) >= 4, "roots in several rooms")
	check(int(counts.get("ash_wisp.tscn", 0)) >= 4, "wisps in several rooms")
	check(int(counts.get("hollow_burner.tscn", 0)) >= 5, "burners along the road")
	check(not counts.has("hollow_miner.tscn") and not counts.has("ash_bat_flock.tscn"), "no mine enemies in the forest")


func test_pack_spawns_two_or_three_wolves_on_different_flanks() -> void:
	await _empty_forest_start(Vector2(200, 180))
	_spawn(PACK_SCENE, Vector2(280, 180))
	await wait_physics(3)
	var wolves: Array[Node] = tree.get_nodes_in_group(&"enemies")
	check(wolves.size() >= 2 and wolves.size() <= 3, "a pack is 2–3 wolves (%d)" % wolves.size())
	var flanks: Array[Vector2] = []
	for wolf: Node in wolves:
		flanks.append((wolf as AshWolf).get_flank_point())
	for i: int in flanks.size():
		for j: int in range(i + 1, flanks.size()):
			check(flanks[i].distance_to(flanks[j]) > 40.0, "wolves take different flank spots")
	var facing: Vector2 = player().global_position.direction_to(player().call("get_aim_position"))
	var behind: Vector2 = (wolves[0] as AshWolf).get_flank_point() - player().global_position
	check(facing == Vector2.ZERO or behind.normalized().dot(facing) < -0.5, "the first wolf goes behind the player")


func test_wolf_growls_shows_the_pounce_and_hurts() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var wolf: AshWolf = _spawn(WOLF_SCENE, Vector2(250, 180)) as AshWolf
	_played().clear()
	await wait_physics(3)
	_start(wolf, &"pounce")
	await wait_physics(2)
	check_eq(int(wolf.state), int(Enemy.State.WINDUP), "winds up")
	check_eq(wolf.moves.current.shape, EnemyMove.Shape.LANE, "a lane shows where it will pounce")
	check(wolf.is_telegraphing(), "counts as a telegraph (shown through fog)")
	check(_played().has(&"wolf_growl"), "growl on the wind-up")
	# Stand in the pounce path (a pounce from a flank slot can fall short of where Maren was).
	var path: Vector2 = wolf.moves.aim
	player().global_position = wolf.global_position + path * 14.0
	player().reset_physics_interpolation()
	check(await _wait_for_state(wolf, Enemy.State.ATTACK, 60), "then pounces")
	await wait(0.5)
	check(_player_health() < 5, "the pounce hurts the player")
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), _player_health(), "HUD shows the health")


func test_root_marks_the_ground_and_stepping_out_dodges_it() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var root: HollowRoot = _spawn(ROOT_SCENE, Vector2(260, 180)) as HollowRoot
	var home: Vector2 = root.global_position
	_played().clear()
	await wait_physics(3)
	_start(root, &"burst")
	var marker: GroundMarker = root.get_node("%Marker") as GroundMarker
	check(marker.visible and not marker.get_circles().is_empty(), "a circle shows on the ground")
	check(root.get_eruption_position().distance_to(player().global_position) < 4.0, "under the player")
	check(marker.z_index > AshFog.FOG_Z and not marker.z_as_relative, "the circle draws above the fog")
	check(_played().has(&"root_creak"), "creak on the wind-up")
	player().global_position += Vector2(-60, 0)
	player().reset_physics_interpolation()
	check(await _wait_for_state(root, Enemy.State.ATTACK, 90), "roots burst")
	await wait_physics(10)
	check_eq(_player_health(), 5, "stepping out of the circle avoids the roots")
	check(root.global_position.distance_to(home) < 0.5, "the root never moves")
	player().global_position = Vector2(200, 180)
	player().reset_physics_interpolation()
	_start(root, &"burst")
	check(await _wait_for_state(root, Enemy.State.ATTACK, 90), "bursts again")
	await wait_physics(10)
	check(_player_health() < 5, "standing in the circle hurts")


func test_root_shrugs_off_hits_and_drops_sap() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var root: HollowRoot = _spawn(ROOT_SCENE, Vector2(240, 180)) as HollowRoot
	await wait_physics(3)
	_start(root, &"burst")
	root.get_node("%Hurtbox").call("receive_hit", 2, Vector2(300, 0), player())
	await wait_physics(2)
	check_eq(int(root.get("state")), Enemy.State.WINDUP, "a hit does not stop the roots (super armor)")
	var at: Vector2 = root.global_position
	var marker: GroundMarker = root.get_node("%Marker") as GroundMarker
	root.call("get_health").call("take_damage", 99)
	await wait_physics(1)
	check(not is_instance_valid(marker) or not marker.visible, "no circle left after death")
	await wait(0.4)
	var sap: int = 0
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup and (child as Pickup).item.id == &"tree_sap" and (child as Node2D).global_position.distance_to(at) < 20.0:
			sap += (child as Pickup).count
	check(sap >= 1 and sap <= 2, "drops 1–2 Tree Sap (%d)" % sap)


func test_wisp_swells_and_bursts_unless_killed() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var wisp: AshWisp = _spawn(WISP_SCENE, Vector2(240, 180)) as AshWisp
	_played().clear()
	await wait_physics(3)
	_start(wisp, &"burst")
	check(_played().has(&"wisp_hiss"), "hiss on the wind-up")
	check((wisp.get_node("%Marker") as GroundMarker).visible, "its blast circle shows")
	wisp.get_node("%Hurtbox").call("receive_hit", 1, Vector2(300, 0), player())
	await wait_physics(2)
	check_eq(int(wisp.get("state")), Enemy.State.WINDUP, "a light hit does not stop the swelling")
	var kills: Array[StringName] = []
	var on_died: Callable = func(data: EnemyData, _at: Vector2) -> void: kills.append(data.id)
	tree.root.get_node("EventBus").connect("enemy_died", on_died)
	check(await _wait_for_state(wisp, Enemy.State.ATTACK, 90), "bursts")
	check(wisp.exploded, "exploded")
	await wait(0.6)
	check(_player_health() <= 3, "the blast hurts (2) (%d)" % _player_health())
	check(not is_instance_valid(wisp), "the wisp is gone after its blast")
	check(not kills.has(&"ash_wisp"), "its own blast is not a kill")
	tree.root.get_node("EventBus").disconnect("enemy_died", on_died)


func test_killing_a_wisp_mid_swell_stops_the_blast() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var wisp: AshWisp = _spawn(WISP_SCENE, Vector2(240, 180)) as AshWisp
	await wait_physics(3)
	_start(wisp, &"burst")
	wisp.call("get_health").call("take_damage", 99)
	await wait(0.6)
	check(not wisp.exploded if is_instance_valid(wisp) else true, "no blast")
	check_eq(_player_health(), 5, "killing it in time keeps Maren safe")


func test_fog_shows_telegraphs_and_survives_freed_enemies() -> void:
	await _empty_forest_start(Vector2(500, 200))
	var forest: Node2D = level()
	var fog: AshFog = forest.call("get_fog")
	var wolf: AshWolf = _spawn(WOLF_SCENE, Vector2(440, 200)) as AshWolf
	var wisp: Node2D = _spawn(WISP_SCENE, Vector2(590, 200))
	forest.call("get_fog").set("vision_radius", 10.0)
	fog.set("_lit_rooms", [] as Array[Rect2])
	(fog.get("_lights") as Dictionary).clear()
	await wait_physics(3)
	(wisp as AshWisp).moves.cancel()  # it may have begun something in those three frames
	(wisp as AshWisp).call("_change_state", Enemy.State.CHASE)
	(wisp as AshWisp).moves.rest(60.0)
	await wait(0.5)
	check(EnemyRim.of(wisp as Enemy).look == EnemyRim.Look.DARK, "a wisp in the dark shows by its rim")
	wisp.queue_free()
	await wait_physics(2)
	_start(wolf, &"pounce")
	await tree.process_frame
	await tree.process_frame
	check(wolf.visible and wolf.z_index > AshFog.FOG_Z, "its wind-up shows above the fog")



func _press_alt(keycode: Key) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = keycode
	key.keycode = keycode
	key.alt_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await tree.process_frame
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await tree.process_frame


func test_debug_alt_keys_spawn_each_forest_enemy() -> void:
	await _empty_forest_start(Vector2(200, 180))
	await _press_alt(KEY_F6)
	await wait_physics(3)
	check(tree.get_nodes_in_group(&"enemies").size() >= 2, "Alt+F6 spawns a wolf pack")
	await _press_alt(KEY_F7)
	await _press_alt(KEY_F8)
	await wait_physics(2)
	var kinds: Array[StringName] = []
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		kinds.append((enemy.get("data") as EnemyData).id)
	check(kinds.has(&"hollow_root"), "Alt+F7 spawns a Hollow Root")
	check(kinds.has(&"ash_wisp"), "Alt+F8 spawns an Ash Wisp")


# --- D2 --------------------------------------------------------------------------------------------

func test_every_forest_enemy_has_four_moves_and_a_name_for_each() -> void:
	await _empty_forest_start(Vector2(200, 180))
	player().call("set_god_mode", true)
	for path: String in [WOLF_SCENE, ROOT_SCENE, WISP_SCENE, BURNER_SCENE]:
		var enemy: Enemy = _spawn(path, Vector2(270, 180)) as Enemy
		await wait_physics(3)
		check(enemy.moves != null and enemy.moves.moves.size() >= 4, "%s has at least 4 moves" % path.get_file())
		for move: EnemyMove in enemy.moves.moves:
			if not is_instance_valid(enemy) or enemy.is_dead():
				enemy = _spawn(path, Vector2(270, 180)) as Enemy
				await wait_physics(3)
			_start(enemy, move.id)
			await wait(0.3)
		if is_instance_valid(enemy):
			enemy.queue_free()
		await wait_physics(2)


## BUG-023: it blinked "behind her" to the far side of a wall, where nobody could reach it.
func test_a_wisp_does_not_blink_through_a_wall() -> void:
	await _empty_forest_start(Vector2(320, 180))
	var wisp: AshWisp = _spawn(WISP_SCENE, Vector2(280, 180)) as AshWisp
	wisp.set_physics_process(false)
	wisp.set_target(player())
	var wall: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(6, 120)
	shape.shape = box
	wall.add_child(shape)
	level().add_child(wall)
	wall.global_position = Vector2(343, 180)
	await wait_physics(3)
	wisp.call(&"_blink_behind")
	check(wisp.global_position.x < 340.0, "stays on her side of the wall (x %.0f)" % wisp.global_position.x)
	wall.queue_free()
	await wait_physics(3)
	wisp.call(&"_blink_behind")
	check(wisp.global_position.x > 340.0, "in the open it does get behind her (x %.0f)" % wisp.global_position.x)


func test_a_burning_lamp_calls_a_wisp_and_it_sleeps() -> void:
	await _empty_forest_start(Vector2(200, 180))
	var lamp: Lantern = (load("res://scenes/dungeon/lantern.tscn") as PackedScene).instantiate() as Lantern
	level().get_node("Entities").add_child(lamp)
	lamp.global_position = Vector2(270, 180)
	var wisp: AshWisp = _spawn(WISP_SCENE, Vector2(300, 180)) as AshWisp
	await wait_physics(5)
	check(not wisp.is_lulled(), "a dark lamp calls nobody")
	var homes: Array[int] = [0]
	wisp.lulled.connect(func() -> void: homes[0] += 1)
	var warmth: int = (tree.root.get_node("GameState").call("get_warmth") as int)
	lamp.light(true)
	await wait_physics(3)
	check(wisp.is_lulled(), "a burning one does")
	await wait(3.2)
	check_eq(homes[0], 1, "it went to sleep in the light")
	check((tree.root.get_node("GameState").call("get_warmth") as int) > warmth, "and left a little warmth")
	check_eq(_player_health(), 5, "nobody was hurt")
	# BUG-002: the lamp is freed while a wisp is on its way.
	var other: AshWisp = _spawn(WISP_SCENE, Vector2(300, 180)) as AshWisp
	await wait_physics(4)
	check(other.is_lulled(), "the next one is called too")
	lamp.queue_free()
	await wait_physics(4)
	check(not other.is_lulled(), "no lamp, no sleep, no error")


func test_burner_sets_oil_alight() -> void:
	await _empty_forest_start(Vector2(200, 180))
	player().call("set_god_mode", true)
	var burner: Enemy = _spawn(BURNER_SCENE, Vector2(280, 180)) as Enemy
	await wait_physics(3)
	_start(burner, &"flask")
	await wait(2.2)
	var puddles: Array[Node] = tree.get_nodes_in_group(RoomTrap.GROUP).filter(func(n: Node) -> bool: return n is OilPuddle)
	check(not puddles.is_empty(), "a flask leaves oil on the ground")
	puddles[0].queue_free()
	await wait_physics(3)
	check(is_instance_valid(burner), "a freed puddle is nobody's problem (BUG-002)")


## TECH-014: a script the forest rooms load must not name AshForest, or the rooms wait for themselves
## ("Parse Error: Busy") whenever a lantern is loaded before the forest, as the exporter does.
func test_nothing_inside_the_forest_names_the_forest_class() -> void:
	for folder: String in ["res://scenes/characters", "res://scenes/enemies", "res://scenes/dungeon", "res://scripts"]:
		_check_folder(folder)


func _check_folder(folder: String) -> void:
	for sub: String in DirAccess.get_directories_at(folder):
		_check_folder(folder.path_join(sub))
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".gd") or file == "ash_forest.gd":
			continue
		for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
			check(not line.get_slice("#", 0).contains("AshForest"), "%s names AshForest: %s" % [file, line.strip_edges()])
