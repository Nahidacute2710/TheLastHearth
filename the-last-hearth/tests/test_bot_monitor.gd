extends "res://tests/test_case.gd"
## B2: the bot's problem detector (tests/bot/bot_monitor.gd) and report (tests/bot/bot_report.gd).

const BotMonitor: GDScript = preload("res://tests/bot/bot_monitor.gd")
const BotReport: GDScript = preload("res://tests/bot/bot_report.gd")
const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const LOG_PATH: String = "user://test_saves/bot_report_test.jsonl"

var _events: Array[Dictionary] = []
var _monitor: Node = null


func after_each() -> void:
	if _monitor != null:
		_monitor.call("stop")
		_monitor.queue_free()
		_monitor = null
	_events.clear()
	await super.after_each()


func _watch() -> Node:
	_monitor = BotMonitor.new()
	tree.root.add_child(_monitor)
	_monitor.call("setup", main, null)
	_monitor.connect("logged", func(kind: StringName, data: Dictionary) -> void:
		var entry: Dictionary = data.duplicate()
		entry["ev"] = kind
		_events.append(entry))
	return _monitor


func _problems(kind: String) -> Array[Dictionary]:
	return _events.filter(func(e: Dictionary) -> bool: return e["ev"] == &"problem" and String(e["kind"]) == kind)


func test_difference_finder_ignores_clock_drift_only() -> void:
	check_eq(BotMonitor.call("_first_difference", {"a": [1, {"b": 2}]}, {"a": [1, {"b": 3}]}, ""), "/a[1]/b: 2 vs 3", "nested difference found")
	check_eq(BotMonitor.call("_first_difference", {"play_time": 10.0}, {"play_time": 11.5}, ""), "", "a few seconds of play clock is not a mismatch")
	check(BotMonitor.call("_first_difference", {"play_time": 10.0}, {"play_time": 60.0}, "") != "", "a big clock gap is")
	check(BotMonitor.call("_first_difference", {"x": 1}, {"x": 1, "y": 2}, "") != "", "a missing key is")


func test_clean_game_has_no_problems_and_saves_round_trip() -> void:
	await start_main()
	_watch()
	await wait(0.6)
	tree.root.get_node("GameState").call("advance_day")
	tree.root.get_node("EventBus").emit_signal("autosave_requested")
	await wait(0.3)
	check(_events.any(func(e: Dictionary) -> bool: return e["ev"] == &"save_ok"), "the day's save was read back and loaded with no difference")
	var failures_found: Array = _events.filter(func(e: Dictionary) -> bool: return e["ev"] == &"problem" and e["kind"] != &"slow_frame")
	check(failures_found.is_empty(), "no problems in a quiet tavern: %s" % str(failures_found))


func test_reports_hud_that_disagrees_with_gold() -> void:
	await start_main()
	_watch()
	var label: Label = main.find_child("GoldLabel", true, false) as Label
	label.text = "Gold: 999"
	await wait(0.4)
	check_eq(_problems("hud_mismatch").size(), 1, "one HUD mismatch reported (once, not every frame)")


func test_reports_script_and_engine_errors() -> void:
	allowed_errors = ["bot monitor test error"]
	await start_main()
	_watch()
	push_error("bot monitor test error")
	await wait_physics(3)
	var errors: Array[Dictionary] = _problems("error")
	check_eq(errors.size(), 1, "the error became a problem event")
	check(errors.size() == 1 and String(errors[0]["message"]).contains("bot monitor test error"), "with its message")


func test_reports_a_body_inside_a_wall() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	_watch()
	var walls: TileMapLayer = level().find_child("Walls", true, false) as TileMapLayer
	var wall_cell: Vector2i = walls.get_used_cells()[0]
	var body: CharacterBody2D = player()
	body.set_physics_process(false)
	body.global_position = walls.to_global(walls.map_to_local(wall_cell))
	await wait(0.4)
	check(not _problems("in_wall").is_empty() or not _problems("out_of_map").is_empty(), "a player inside a wall tile is reported")


## BUG-009: enemies name their body shape "BodyShape", so the monitor used their feet instead of
## the shape; an enemy standing flush on top of a wall row (feet exactly on the tile edge) was
## reported "in wall". Its shape is on the floor; only a shape inside a wall tile is a problem.
func test_enemy_flush_against_a_wall_is_not_in_the_wall() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var walls: TileMapLayer = level().find_child("Walls", true, false) as TileMapLayer
	var floor_layer: TileMapLayer = level().find_child("Floor", true, false) as TileMapLayer
	var edge_cell: Vector2i = Vector2i(-9999, -9999)
	for cell: Vector2i in walls.get_used_cells():
		var above: Vector2i = cell + Vector2i.UP
		if walls.get_cell_source_id(above) == -1 and floor_layer.get_cell_source_id(above) != -1:
			edge_cell = cell
			break
	check(edge_cell.x != -9999, "found a wall tile with floor above it")
	var tile_top: Vector2 = walls.to_global(walls.map_to_local(edge_cell)) - Vector2(0, 8)
	var flush: Node2D = (load(MINER_SCENE) as PackedScene).instantiate() as Node2D
	var inside: Node2D = (load(MINER_SCENE) as PackedScene).instantiate() as Node2D
	for enemy: Node2D in [flush, inside]:
		level().call("add_enemy", enemy, tile_top)
		enemy.set_physics_process(false)
	await wait_physics(2)
	flush.global_position = tile_top  # feet on the tile edge, body shape on the floor above
	inside.global_position = tile_top + Vector2(0, 14)  # shape centre well inside the wall tile
	_watch()
	await wait(0.4)
	var reported: Array = _problems("in_wall").map(func(e: Dictionary) -> Vector2: return e["at"])
	check(not reported.has(flush.global_position), "an enemy flush against the wall is not in the wall")
	check(reported.has(inside.global_position), "an enemy whose body is inside a wall tile is reported")


## BUG-010: the monitor counted time while the game was paused (CHAOS opens the pause menu and
## panels), so an enemy frozen mid-chase was reported "cannot reach the player" after 8 s.
func test_paused_game_does_not_count_as_an_enemy_stuck() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	player().call("set_god_mode", true)
	var enemy: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + Vector2(90, 0))
	_watch()
	for i: int in 120:
		await tree.physics_frame
		if enemy.state == Enemy.State.CHASE:
			break
	check_eq(enemy.state, Enemy.State.CHASE, "the miner chases the player")
	tree.paused = true
	await wait(10.0)
	tree.paused = false
	await wait_physics(3)
	check(_problems("enemy_cannot_reach").is_empty(), "a paused game is not an enemy stuck in a chase")


## BUG-002 rule: the monitor keeps enemy references; one freed mid-list must not break it.
func test_enemy_freed_while_tracked() -> void:
	await start_main()
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	_watch()
	var enemy: Node2D = (load(MINER_SCENE) as PackedScene).instantiate() as Node2D
	level().call("add_enemy", enemy, player().global_position + Vector2(120, 0))
	await wait_physics(3)
	enemy.free()
	await wait_physics(5)
	check(_problems("error").is_empty(), "no error after the tracked enemy was freed")


func test_report_counts_deaths_boss_attempts_and_fight_length() -> void:
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	var lines: Array = [
		{"ev": "level", "to": "dungeon", "t": 0, "play": 0, "day": 1},
		{"ev": "run", "died": true, "t": 10, "play": 10, "day": 1},
		{"ev": "level", "to": "dungeon", "t": 20, "play": 20, "day": 2},
		{"ev": "boss_start", "t": 30, "play": 30, "day": 2},
		{"ev": "boss_start", "t": 35, "play": 35, "day": 2},
		{"ev": "run", "died": false, "t": 40, "play": 40, "day": 2},
		{"ev": "level", "to": "dungeon", "t": 50, "play": 50, "day": 3},
		{"ev": "boss_start", "t": 60, "play": 60, "day": 3},
		{"ev": "boss_defeated", "first": true, "t": 135, "play": 135, "day": 3},
		{"ev": "run", "died": false, "t": 140, "play": 140, "day": 3},
		{"ev": "demo_end", "t": 150, "play": 150, "day": 4},
		{"ev": "finish", "t": 151, "play": 151, "day": 4, "worst_frame_ms": 9.0},
	]
	for line: Dictionary in lines:
		file.store_line(JSON.stringify(line))
	file.close()
	var game: Dictionary = BotReport.call("summarize", {"style": "normal", "seed": 1, "chaos": false, "log": LOG_PATH})
	check_eq(game["runs"], 3, "three mine runs")
	check_eq(game["deaths"], 1, "one death")
	check_eq(game["boss_attempts"], 2, "two runs reached the boss (two starts in one run count once)")
	check_eq(game["boss_win_attempt"], 2, "won on the second attempt")
	check_eq(game["boss_fight"], 75.0, "winning fight from its first start to the kill")
	check(not game["crashed"], "the log has its finish line")
	_remove_test_file(LOG_PATH)


func test_reports_a_text_without_translation() -> void:
	await start_main()
	_watch()
	await wait(0.6)
	check(_problems("raw_key").is_empty(), "the tavern has none")
	var label: Label = Label.new()
	label.text = "NO_SUCH_TEXT_1"
	main.find_child("DayGoldDisplay", true, false).add_child(label)
	await wait(0.6)
	check_eq(_problems("raw_key").size(), 1, "a key on the screen is reported once")
