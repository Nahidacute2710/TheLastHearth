extends "res://tests/test_case.gd"
## S5: play-time counter (saved, pause menu) and the one-time "End of the demo" screen.
## C4: the demo ends at the stairs of 2-13 once the Iron Key is found (MIGRATION.md §6).


func _state() -> Node:
	return tree.root.get_node("GameState")


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _screen() -> Node:
	return main.find_child("DemoEndScreen", true, false)


func _pause() -> Node:
	return main.find_child("PauseMenu", true, false)


func _reach_goal() -> void:
	_state().call("set_flag", &"demo_goal_reached")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


## Floor 2, standing by the stairs down of 2-13; returns them.
func _at_demo_stairs() -> MineStairs:
	MineTravel.next_floor = 2
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var stairs: MineStairs = null
	for node: Node in level().find_children("*", "MineStairs", true, false):
		if (node as MineStairs).ends_demo():
			stairs = node
	if stairs != null:
		player().global_position = stairs.global_position + Vector2(0, 14)
		player().reset_physics_interpolation()
	return stairs


func test_the_stairs_of_2_13_end_the_demo_after_the_iron_key() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().set("day", 6)
	_state().set("play_time", 3000.0)
	var stairs: MineStairs = await _at_demo_stairs()
	check(stairs != null, "2-13 has the stairs that end the demo")
	if stairs == null:
		return
	(_state().get("world") as WorldFlags).set_flag(&"key_iron")
	stairs.call("_use", player())
	check(not _state().call("has_flag", &"demo_goal_reached") and stairs.is_cold(), "the cold holds below hearth 5")
	_state().set("hearth_level", 5)
	_played().clear()
	stairs.call("_use", player())
	check(_played().has(&"boss_roar"), "the Foreman roars from below")
	await wait_physics(2)
	var lines: Array[String] = []
	for node: Node in level().find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	check(lines.has("KEEP DIGGING!"), "KEEP DIGGING! over the stairs")
	check_eq(int(MineTravel.next_floor), 0, "nobody goes down yet")
	check(not _screen().call("is_open"), "the roar first")
	await wait(MineStairs.ROAR_TIME + 0.2)
	check(_screen().call("is_open"), "then the demo end screen, right there in the mine")
	check(tree.paused, "world paused")
	check(String(_screen().call("get_summary_text")).begins_with("Days at the inn: 6 · Play time: 50:0"), "days and play time")
	(_screen().find_child("KeepPlayingButton", true, false) as Button).pressed.emit()
	check(not tree.paused, "keep playing")
	stairs.call("_use", player())
	check_eq(int(MineTravel.next_floor), 3, "debug / full build: the stairs go down to floor 3 now")
	await wait(0.8)  # let the fade finish before the scene is taken down


func test_without_the_iron_key_the_stairs_just_go_down() -> void:
	await start_main()
	var stairs: MineStairs = await _at_demo_stairs()
	_played().clear()
	stairs.call("_use", player())
	check(not _played().has(&"boss_roar"), "no roar without the Iron Key")
	check(not _state().call("has_flag", &"demo_goal_reached"), "no demo end")
	check(not GameState.is_demo_build(), "tests run a debug build: floor 3 stays open")


func test_play_time_counts_in_game_not_in_pause_and_is_saved() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var start: float = _state().get("play_time")
	await wait(0.5)
	var played: float = float(_state().get("play_time")) - start
	check(played > 0.35 and played < 0.8, "counts while playing (%.2f)" % played)
	_pause().call("open")
	check(String(_pause().call("get_play_time_text")).begins_with("Play time: 0:0"), "pause menu shows play time")
	var paused_at: float = _state().get("play_time")
	await wait(0.3)
	check_eq(_state().get("play_time"), paused_at, "pause menu does not count")
	_pause().call("close")
	_state().set("play_time", 3725.0)
	_pause().call("open")
	check_eq(_pause().call("get_play_time_text"), "Play time: 1:02:05", "hours format")
	TranslationServer.set_locale("vi")
	_pause().call("refresh_play_time")
	check_eq(_pause().call("get_play_time_text"), "Thời gian chơi: 1:02:05", "Vietnamese")
	_pause().call("close")
	check(_saves().call("save_game"), "save")
	var saved: float = _saves().call("read_save")["data"]["game_state"]["play_time"]
	check(saved >= 3725.0 and saved < 3727.0, "play time in the save")
	_state().call("start_new_game")
	check_eq(_state().get("play_time"), 0.0, "new game resets play time")
	check_eq(_saves().call("load_game"), 0, "load")
	check(float(_state().get("play_time")) >= 3725.0, "play time loaded")


func test_play_time_stops_on_main_menu_and_old_or_bad_saves() -> void:
	await start_main()
	main.call("return_to_menu")
	var at_menu: float = _state().get("play_time")
	await wait(0.3)
	check_eq(_state().get("play_time"), at_menu, "main menu does not count")
	var data: Dictionary = _state().call("to_dict")
	data.erase("play_time")
	write_save_text(JSON.stringify({"save_version": 2, "game_state": data}))
	check_eq(_saves().call("load_game"), 0, "pre-S5 save loads")
	check_eq(_state().get("play_time"), 0.0, "starts at zero")
	data["play_time"] = "long"
	write_save_text(JSON.stringify({"save_version": 2, "game_state": data}))
	check_eq(_saves().call("load_game"), 2, "non-number play time: CORRUPT")
	check_eq(GameState.format_play_time(65.9), "1:05", "minutes format")


func test_demo_end_shows_once_in_tavern_with_summary() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().set("day", 9)
	_state().set("play_time", 1500.0)
	_state().set("foreman_defeated", true)
	await wait(0.1)
	check(not _screen().call("is_open"), "C4: the Foreman is no longer the demo goal")
	_reach_goal()
	await tree.process_frame
	await tree.process_frame
	check(_screen().call("is_open"), "demo goal reached: demo end screen")
	check(tree.paused, "world paused")
	check(String(_screen().call("get_summary_text")).begins_with("Days at the inn: 9 · Play time: 25:0"), "days and play time")
	check(_state().call("has_flag", &"demo_end_seen"), "seen flag")
	var flags: Array = _saves().call("read_save")["data"]["game_state"]["story_flags"]
	check(flags.has("demo_end_seen"), "saved at once")
	TranslationServer.set_locale("vi")
	await tree.process_frame
	check(String(_screen().call("get_summary_text")).begins_with("Số ngày ở quán: 9"), "Vietnamese summary")
	(_screen().find_child("KeepPlayingButton", true, false) as Button).pressed.emit()
	check(not _screen().call("is_open"), "Keep playing closes it")
	check(not tree.paused, "game goes on")
	await wait(0.2)
	check(not _screen().call("is_open"), "never again in this save")


func test_demo_end_waits_for_the_fade_and_for_open_menus() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	_reach_goal()
	await tree.process_frame
	check(not _screen().call("is_open"), "not during the fade")
	_pause().call("open")
	await wait(0.8)
	check(not _screen().call("is_open"), "waits while the pause menu is open")
	_pause().call("close")
	await tree.process_frame
	await tree.process_frame
	check(_screen().call("is_open"), "then shown (in the mine too)")
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await tree.process_frame
	check(not _screen().call("is_open"), "Esc closes it")
	check(not _pause().call("is_open"), "the same Esc does not open the pause menu")
	_state().call("start_new_game")
	check(not _state().call("should_show_demo_end"), "new game: goal reset")


## D6: the summary a playtester can paste: falls by room, difficulty, controls; nothing personal.
func test_a_summary_of_the_game_can_be_copied() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().set("play_time", 3000.0)
	for room: StringName in [&"2-09", &"2-11", &"2-09"]:
		RoadAdvice.fell(room, &"hollow_miner")
	_saves().call("save_game")
	_saves().call("load_game")
	_screen().call("open")
	(_screen().find_child("CopyButton", true, false) as Button).pressed.emit()
	check_eq((_screen().find_child("CopyButton", true, false) as Button).text, "DEMO_END_COPIED", "the button says so")
	var text: String = RunSummary.text()
	for part: String in ["50:00", "3 (2-09 ×2, 2-11 ×1)", "Difficulty: Normal", "keyboard and mouse"]:
		check(text.contains(part), "%s in: %s" % [part, text])
	check(not text.contains("/") and not text.contains("\\"), "no path in it: %s" % text)
	_screen().call("close")
