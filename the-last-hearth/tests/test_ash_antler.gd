extends "res://tests/test_case.gd"
## R4 (Lô Rừng Tro): the Ash Antler, boss of the Ash Forest. Fixed boss room at the end of the forest,
## 64×64 sprite, 2 phases; antler sweep (sector), charge stopped by trees (stun), calls 2 Ash Wolves.
## Its antlers light the fog; phase 2 thickens the fog. First kill: letter part, smoked stew recipe,
## lots of Ash Wood.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const SEED: int = 5


func _state() -> Node:
	return tree.root.get_node("GameState")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _toasts() -> PackedStringArray:
	return main.find_child("Toast", true, false).call("get_messages")


func _boss() -> AshAntler:
	return level().get("boss") as AshAntler


func _fog() -> AshFog:
	return level().call("get_fog") as AshFog


## Forest with seed SEED; other enemies removed; player at the boss door.
func _at_boss_gate(god: bool = true) -> AshAntler:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ash_forest")
	AshForestScript.set("next_seed", SEED)
	AshForestScript.set("start_at_boss_gate", true)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if not enemy is AshAntler:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	player().call("set_god_mode", god)
	level().call("move_player_to_boss_gate")
	await wait_physics(3)
	return _boss()


func _teleport(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()


func _wood_near(at: Vector2) -> int:
	var wood: int = 0
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup and (child as Pickup).item.id == &"ash_wood" and (child as Node2D).global_position.distance_to(at) < 40.0:
			wood += (child as Pickup).count
	return wood


func test_antler_looks_and_sounds_its_own() -> void:
	var scene: Node = (load("res://scenes/enemies/ash_antler.tscn") as PackedScene).instantiate()
	var texture: Texture2D = (scene.get_node("Sprite") as Sprite2D).texture
	check_eq(texture.get_size(), Vector2(64, 64), "64×64 canvas")
	var data: BossData = scene.get("data")
	var foreman: BossData = load("res://data/enemies/hollow_foreman.tres")
	for field: String in ["slam_windup_sfx", "slam_sfx", "charge_windup_sfx", "summon_sfx", "roar_sfx"]:
		check(data.get(field) != foreman.get(field), "%s differs from the Foreman's" % field)
	check_eq(foreman.slam_windup_sfx, &"boss_slam_windup", "the Foreman keeps its sounds")
	check_eq(foreman.slam_arc_degrees, 360.0, "the Foreman keeps its round slam")
	# C3: the Foreman has 3 phases (260); the Antler gets its own 3 phases and 320 in C5.
	check(data.max_health > 0, "the Antler has its own health")
	scene.free()
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ENEMY_ASH_ANTLER_NAME"), "Lão Gạc Tro", "Vietnamese name")


func test_boss_room_is_the_deepest_and_the_bar_shows_the_antler() -> void:
	var boss: AshAntler = await _at_boss_gate()
	check(boss != null, "the forest boss is the Ash Antler")
	check(boss.arena.size != Vector2.ZERO, "it has an arena")
	check_eq(level().get("floor_data").boss_room(), &"R3-12", "C5.1: the boss clearing is R3-12 on forest floor 3")
	_teleport(boss.arena.get_center() + Vector2(-80, 0))
	await wait(0.5)
	var bar: Node = main.find_child("BossBar", true, false)
	check(bar.visible, "the boss bar shows")
	check_eq(bar.call("get_name_text"), "The Ash Antler", "with its name")


func test_antler_fire_lights_the_dark() -> void:
	var boss: AshAntler = await _at_boss_gate()
	await wait_physics(3)
	var fog: AshFog = _fog()
	check(fog.is_point_lit(boss.global_position), "the boss stands in its own light")
	check(boss.visible, "so it is visible in the dark room")
	check(not fog.is_point_lit(boss.global_position + Vector2(0, -boss.light_radius - 60)), "the light has an edge")


func test_sweep_is_aimed_and_hurts_in_front_only() -> void:
	var boss: AshAntler = await _at_boss_gate(false)
	boss.set("_summon_cooldown_left", 99.0)
	_played().clear()
	_teleport(boss.global_position + Vector2(36, 0))
	var marker: GroundMarker = boss.get_node("%GroundMarker")
	var saw_sector: bool = false
	for i: int in 180:
		await tree.physics_frame
		if boss.state == Enemy.State.WINDUP and boss.current_attack == BossEnemy.Attack.SLAM:
			saw_sector = saw_sector or (marker.visible and marker.get_sector().size() == 5)
		if _played().has(&"antler_sweep"):
			break
	check(saw_sector, "a sector on the ground shows the sweep")
	check(absf(wrapf(boss.get_sweep_angle(), -PI, PI)) < 0.6, "aimed at Maren (to the right)")
	check(marker.z_index > AshFog.FOG_Z and not marker.z_as_relative, "drawn above the fog")
	check(_played().has(&"antler_sweep_windup"), "sweep wind-up sound")
	await wait(0.2)
	check(int(player().call("get_health").get("current_health")) < 5, "the sweep hurts in front")
	# Behind the boss: the next sweep aims at Maren again, so test the shape directly.
	var shape: ConvexPolygonShape2D = (boss.get_node("%SlamHitbox/CollisionShape2D") as CollisionShape2D).shape as ConvexPolygonShape2D
	check(shape != null, "the sweep area is a sector, not a circle")
	var behind: bool = Geometry2D.is_point_in_polygon(Vector2(-30, 0), shape.points)
	var front: bool = Geometry2D.is_point_in_polygon(Vector2(30, 0), shape.points)
	check(front and not behind, "only the front is hit")


func test_charge_into_a_tree_stuns() -> void:
	var boss: AshAntler = await _at_boss_gate()
	boss.set("_summon_cooldown_left", 99.0)
	_teleport(Vector2(boss.arena.position.x + 6.0, boss.global_position.y))
	var line: Line2D = boss.get_node("%ChargeLine")
	var saw_line: bool = false
	var stunned: bool = false
	_played().clear()
	for i: int in 360:
		await tree.physics_frame
		saw_line = saw_line or line.visible
		if boss.is_stunned():
			stunned = true
			break
	check(saw_line, "the charge path is shown")
	check(line.z_index > AshFog.FOG_Z, "the path draws above the fog")
	check(_played().has(&"antler_charge_windup"), "charge wind-up sound")
	check(stunned, "running into the trees stuns it")
	check(_played().has(&"wood_break"), "crash sound")
	var before: int = boss.get_health().current_health
	boss.get_node("%Hurtbox").call("receive_hit", 2, Vector2(100, 0), player())
	check_eq(boss.get_health().current_health, before - 4, "double damage while stunned")


func test_call_brings_two_wolves_on_different_flanks() -> void:
	var boss: AshAntler = await _at_boss_gate()
	boss.set("_summon_cooldown_left", 0.0)
	_played().clear()
	_teleport(boss.arena.get_center() + Vector2(-80, 0))
	for i: int in 180:
		await tree.physics_frame
		if boss.get_alive_minions() > 0:
			break
	check(_played().has(&"antler_call"), "the call sound")
	check_eq(boss.get_alive_minions(), 2, "two Ash Wolves")
	var slots: Array[int] = []
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is AshWolf:
			slots.append((enemy as AshWolf).pack_slot)
			check((enemy.get("data") as EnemyData).loot.is_empty(), "called wolves drop nothing")
	check(slots.size() == 2 and slots[0] != slots[1], "on different flanks (%s)" % str(slots))


func test_a_called_wolf_freed_mid_list_is_dropped() -> void:
	var boss: AshAntler = await _at_boss_gate()
	boss.set("_summon_cooldown_left", 99.0)
	boss.call("_summon_minion", boss.global_position + Vector2(-30, -20))
	boss.call("_summon_minion", boss.global_position + Vector2(-30, 20))
	var wolves: Array[Node2D] = []
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is AshWolf:
			wolves.append(enemy as Node2D)
	check_eq(wolves.size(), 2, "two wolves")
	(wolves[0].call("get_health") as HealthComponent).take_damage(999)
	wolves[0].free()
	check_eq(boss.get_alive_minions(), 1, "the freed wolf leaves the list")
	await wait_physics(5)
	check_eq(boss.get_alive_minions(), 1, "no error after a frame")


func test_phase_two_thickens_the_fog() -> void:
	var boss: AshAntler = await _at_boss_gate()
	_teleport(boss.arena.get_center() + Vector2(-80, 0))
	await wait(0.2)
	boss.set("_summon_cooldown_left", 99.0)
	var fog: AshFog = _fog()
	var sight: float = fog.get_vision_radius()
	_played().clear()
	boss.get_health().take_damage(boss.get_health().max_health / 2)
	check_eq(boss.phase, 2, "phase 2 at half health")
	check(_played().has(&"antler_roar"), "roar on phase 2")
	check(fog.get_vision_radius() < sight * 0.7, "Maren sees less (%.0f → %.0f)" % [sight, fog.get_vision_radius()])
	check(boss.get_light_radius() < boss.light_radius, "the antler light shrinks")
	await wait_physics(2)
	check(fog.is_point_lit(boss.global_position), "the boss is still lit by its antlers")


func test_first_kill_rewards_then_wood_only() -> void:
	var boss: AshAntler = await _at_boss_gate()
	_teleport(boss.arena.get_center() + Vector2(-80, 0))
	await wait(0.3)
	boss.get_health().take_damage(boss.get_health().max_health / 2)
	await wait_physics(2)
	var at: Vector2 = boss.global_position
	boss.get_health().take_damage(999)
	await wait(0.5)
	var fog: AshFog = _fog()
	check(_state().get("antler_defeated"), "defeat recorded")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_ANTLER"), "a new letter part")
	check(_toasts().has(tr(&"ANTLER_FIRST_KILL")), "first-kill toast")
	check(_wood_near(at) >= 14, "lots of Ash Wood (%d)" % _wood_near(at))
	check_eq(fog.thickness_factor, 1.0, "the fog thins again")
	check(not (fog.get("_lights") as Dictionary).has(AshAntler.LIGHT_ID), "the antler light is gone")
	check(not (_state().get("foreman_defeated") as bool), "the mine boss is not counted")
	var stew: RecipeData = load("res://data/recipes/smoked_wolf_stew.tres")
	check(stew.is_unlocked(), "the smoked stew recipe unlocks")
	AshForestScript.set("next_seed", SEED)
	router().call("go_to", &"tavern", &"front_door")
	await wait(0.8)
	MineTravel.next_forest_floor = 3
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	var again: AshAntler = _boss()
	var letters: int = (_state().get("hearth_letters") as Array).size()
	at = again.global_position
	again.get_health().take_damage(999)
	await wait(0.5)
	var wood: int = _wood_near(at)
	check(wood >= 4 and wood <= 6, "later kills: 4–6 wood (%d)" % wood)
	check_eq((_state().get("hearth_letters") as Array).size(), letters, "no new letter part")
	check(_toasts().has(tr(&"ANTLER_KILL")), "later-kill toast")


func test_defeat_saved_shown_in_the_hearth_panel_and_reset() -> void:
	await start_main()
	var saves: Node = tree.root.get_node("SaveManager")
	var stew: RecipeData = load("res://data/recipes/smoked_wolf_stew.tres")
	check(not stew.is_unlocked(), "stew locked before the Antler")
	_state().call("record_antler_kill", &"LETTER_ANTLER")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check(not _state().get("antler_defeated"), "new game: not defeated")
	check_eq(saves.call("load_game"), 0, "load")
	check(_state().get("antler_defeated"), "defeat from the save")
	TranslationServer.set_locale("en")
	var panel: Node = main.find_child("HearthPanel", true, false)
	panel.call("open")
	var texts: PackedStringArray = panel.call("get_letter_texts")
	panel.call("close")
	check(texts.has(tr(&"LETTER_ANTLER")), "the hearth panel shows the new letter part")
	check(not tr(&"LETTER_ANTLER").contains("Ysolde"), "the letter does not name her")


func test_smoked_stew_heals_every_three_kills() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ash_forest")
	_state().call("record_antler_kill", &"LETTER_ANTLER")
	var stew: ItemData = load("res://data/items/smoked_wolf_stew.tres")
	check_eq(stew.get_buff_text(), "heal 1 every 3 kills", "buff text")
	(_state().get("stash") as Inventory).add(stew, 1)
	check(_state().call("eat_from_stash", stew), "ate the stew")
	AshForestScript.set("next_seed", SEED)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	var health: HealthComponent = player().call("get_health")
	health.take_damage(2)
	var bus: Node = tree.root.get_node("EventBus")
	var wolf: EnemyData = load("res://data/enemies/ash_wolf.tres")
	bus.emit_signal("enemy_died", wolf, Vector2.ZERO)
	bus.emit_signal("enemy_died", wolf, Vector2.ZERO)
	check_eq(health.current_health, health.max_health - 2, "two kills: no heal yet")
	bus.emit_signal("enemy_died", wolf, Vector2.ZERO)
	check_eq(health.current_health, health.max_health - 1, "the third kill heals 1")
	await wait_physics(1)
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), health.current_health, "HUD shows it")


func test_debug_alt_f10_counts_the_antler_as_defeated() -> void:
	await start_main()
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F10
	key.keycode = KEY_F10
	key.alt_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await tree.process_frame
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await tree.process_frame
	check(_state().get("antler_defeated"), "Alt+F10 counts the Antler as defeated")
	check(not _state().get("foreman_defeated"), "not the Foreman (Ctrl+F4 does that)")
