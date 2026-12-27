extends "res://tests/test_case.gd"
## D3 (A): the bot watch mode (tests/bot/watch/bot_watch.gd). The one thing it must never do is touch
## the player's own save or settings.

const MINE: String = "user://test_saves/"


func _player_files() -> Dictionary:
	var files: Dictionary = {}
	for file_name: String in DirAccess.get_files_at(MINE):
		files[file_name] = FileAccess.get_md5(MINE.path_join(file_name)) + str(FileAccess.get_modified_time(MINE.path_join(file_name)))
	return files


## A player's game on day 7 with 123 gold, saved, back on the menu.
func _a_players_game() -> void:
	await start_main()
	state().set("gold", 123)
	state().set("day", 7)
	check(saves().call("save_game"), "the player's game is saved")
	saves().call("save_settings")
	main.call("return_to_menu")
	await tree.process_frame


func state() -> Node:
	return tree.root.get_node("GameState")


func saves() -> Node:
	return tree.root.get_node("SaveManager")


func test_the_menu_offers_it_in_this_build() -> void:
	await boot_to_menu()
	var button: Button = main.find_child("WatchBotButton", true, false) as Button
	check(button.visible, "a debug build with the bot inside shows the button")
	button.pressed.emit()
	await tree.process_frame
	var watch: Node = tree.root.get_node_or_null("BotWatch")
	check(watch != null, "it opens the watch mode")
	check(not (main.find_child("MainMenu", true, false) as Control).visible, "in place of the menu")
	watch.call("leave")
	await tree.process_frame
	await tree.process_frame
	check((main.find_child("MainMenu", true, false) as Control).visible, "leaving brings the menu back")
	check(tree.root.get_node_or_null("BotWatch") == null, "and it is gone")


func test_never_touches_the_players_save() -> void:
	await _a_players_game()
	var before: Dictionary = _player_files()
	check(before.size() >= 2, "a save and settings to look after")
	for place: String in ["demo", "forest", "boss:overseer", "cellar", "story", "boss:breath"]:
		var watch: Node = main.call("watch_bot")
		watch.call("start", &"good", place, &"smith_hammer", 3)
		check_eq(saves().get("save_dir"), "user://bot_watch/", place + ": the bot has its own folder")
		await wait(3.5)
		saves().call("save_game")
		saves().call("save_settings")
		tree.root.get_node("EventBus").emit_signal("autosave_requested")
		watch.call("leave")
		await tree.process_frame
		await tree.process_frame
		check_eq(_player_files(), before, place + ": the player's files are byte for byte the same")
		check_eq(saves().get("save_dir"), MINE, place + ": and the folder is the player's again")
		check_eq(saves().get("settings_dir"), MINE, place + ": settings too")
	main.call("continue_game")
	await tree.process_frame
	await tree.process_frame
	check_eq(state().get("gold"), 123, "Continue brings the player's game back")
	check_eq(state().get("day"), 7, "on the same day")
	var shown: String = ""
	for label: Node in main.find_child("DayGoldDisplay", true, false).find_children("*", "Label", true, false):
		shown += (label as Label).text + " "
	check(shown.contains("123"), "and the HUD shows it (%s)" % shown)


func test_closing_the_window_while_watching_keeps_the_save() -> void:
	await _a_players_game()
	var before: Dictionary = _player_files()
	var watch: Node = main.call("watch_bot")
	watch.call("start", &"normal", "ruins", &"rusty_pickaxe", 1)
	await wait(2.0)
	main.set("quit_on_close", false)
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	watch.free()
	check_eq(_player_files(), before, "the player's files are the same")
	check_eq(saves().get("save_dir"), MINE, "the folder is given back")


func test_pause_speed_and_what_it_says() -> void:
	await boot_to_menu()
	var watch: Node = main.call("watch_bot")
	watch.call("start", &"good", "boss:overseer", &"rusty_pickaxe", 2)
	await wait(2.0)
	check((watch.get("_says") as Label).text.begins_with("Bot: "), "it says what the bot is about to do")
	watch.call("set_speed", 5)
	check_eq(Engine.time_scale, 4.0, "4x")
	check_eq(Engine.physics_ticks_per_second, 240, "a physics step stays 1/60 s of game time")
	watch.call("set_speed", 99)
	check_eq(watch.get("speed_index"), 5, "4x is the most")
	watch.call("set_speed", 0)
	check_eq(Engine.time_scale, 0.5, "0.5x")
	watch.call("set_paused", true)
	check(tree.paused, "paused")
	var clock: float = (watch.get("bot") as Node).get("_time")
	for i: int in 10:
		await tree.process_frame
	check_eq((watch.get("bot") as Node).get("_time"), clock, "the bot waits too")
	watch.call("set_paused", false)
	check(not tree.paused, "goes on")
	watch.call("leave")
	await tree.process_frame
	check_eq(Engine.time_scale, 1.0, "normal speed after leaving")
	check_eq(Engine.physics_ticks_per_second, 60, "and normal ticks")


func test_every_boss_on_the_list_exists() -> void:
	var watch: GDScript = load("res://tests/bot/watch/bot_watch.gd")
	var targets: Dictionary = (load("res://tests/bot/mini_boss_fighter.gd") as GDScript).get_script_constant_map()["TARGETS"]
	var listed: Array = []
	for place: Array in watch.get_script_constant_map()["PLACES"]:
		if String(place[0]).begins_with("boss:"):
			listed.append(String(place[0]).trim_prefix("boss:"))
	for target: String in targets:
		check(listed.has(target), "%s can be watched" % target)
	check_eq(listed.size(), targets.size(), "and nothing else")


## D6: do_hieu_nang.bat. The table is written when the game closes, whoever played.
func test_measuring_writes_a_table_of_the_rooms() -> void:
	await start_main()
	const TABLE: String = "user://perf.txt"
	if FileAccess.file_exists(TABLE):
		DirAccess.remove_absolute(TABLE)
	main.call(&"measure_frames")
	await wait(3.0)
	var probe: Node = main.get_node("PerfProbe")
	probe.queue_free()
	await tree.process_frame
	await tree.process_frame
	var text: String = FileAccess.get_file_as_string(TABLE)
	check(text.contains("tavern"), "the tavern has a row: %s" % text)
	check(text.contains("memory:"), "and the memory is there")
	DirAccess.remove_absolute(TABLE)
