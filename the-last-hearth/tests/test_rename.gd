extends "res://tests/test_case.gd"
## D6.1: The Last Hearth became Names in the Ash. What a player had under the old name comes along, the
## old folder stays as it was, the demo leaves a full game's save alone, and no screen shows the old name.

const OLD: String = "user://test_rename/The Last Hearth"
const NEW: String = "user://test_rename/Names in the Ash"
const FIXTURES: String = "res://tests/fixtures/saves/%s.json"
const D6: String = "d6_demo"


func _fresh(save_name: String) -> String:
	for dir: String in [OLD + "/saves", OLD, NEW + "/saves", NEW]:
		DirAccess.make_dir_recursive_absolute(dir)
		for file_name: String in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(file_name))
	var text: String = FileAccess.get_file_as_string(FIXTURES % save_name)
	_put(OLD + "/saves/slot_1.json", text)
	_put(OLD + "/settings.cfg", "[general]\n\nlocale=\"vi\"\n[display]\n\nlarge_text=true\n")
	_put(OLD + "/achievements.json", "{\"version\":1,\"earned\":{\"first_name\":1}}")
	return text


func _put(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_old_files_come_over_once_and_stay_where_they_were() -> void:
	for save_name: String in ["d4_midgame", "d5_finished", D6]:
		var text: String = _fresh(save_name)
		check_eq(OldFolder.carry_over(OLD, NEW), 3, save_name + ": settings, achievements, save")
		check_eq(_text(NEW + "/saves/slot_1.json"), text, save_name + ": the same save")
		check_eq(_text(OLD + "/saves/slot_1.json"), text, save_name + ": the old folder is untouched")
		check(FileAccess.file_exists(OLD + "/achievements.json") and FileAccess.file_exists(OLD + "/settings.cfg"), "nothing moved away")
		_put(NEW + "/saves/slot_1.json", "{\"save_version\": 2}")
		check_eq(OldFolder.carry_over(OLD, NEW), 0, "a second start copies nothing")
		check_eq(_text(NEW + "/saves/slot_1.json"), "{\"save_version\": 2}", "what was played since stays")


func test_never_replaces_and_finishes_an_interrupted_copy() -> void:
	_fresh("d5_midgame")
	_put(NEW + "/saves/slot_1.json", "mine")
	check_eq(OldFolder.carry_over(OLD, NEW), 2, "only what was missing")
	check_eq(_text(NEW + "/saves/slot_1.json"), "mine", "the save that was there")


func test_a_stranger_s_save_stays_out() -> void:
	_fresh("d5_midgame")
	_put(OLD + "/saves/slot_1.json", "{\"level\": 4}")
	OldFolder.carry_over(OLD, NEW)
	check(not FileAccess.file_exists(NEW + "/saves/slot_1.json"), "a save of another game called the same")


func test_the_folder_is_named_after_the_game_and_the_old_one_lies_beside_it() -> void:
	check_eq(ProjectSettings.get_setting("application/config/name"), "Names in the Ash", "project name")
	check_eq(OldFolder.default_path().get_file(), "The Last Hearth", "old folder")
	check(OS.get_user_data_dir().ends_with("Names in the Ash"), "new folder: " + OS.get_user_data_dir())


func test_carried_saves_open_in_the_game() -> void:
	for save_name: String in ["d4_midgame", "d4_finished", "d5_midgame", "d5_finished", D6, "d7_demo", "d7_finished"]:
		_fresh(save_name)
		OldFolder.carry_over(OLD, NEW)
		await boot_to_menu()
		SaveManager.save_dir = NEW + "/saves/"
		var state: Dictionary = (JSON.parse_string(_text(FIXTURES % save_name)) as Dictionary)["game_state"]
		main.call("continue_game")
		await wait(0.4)
		check_eq(GameState.day, int(state["day"]), save_name + ": day")
		check_eq(GameState.gold, int(state["gold"]), save_name + ": gold")
		check_eq(GameState.hearth_level, int(state["hearth_level"]), save_name + ": hearth")
		var shown: String = " ".join(main.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).is_visible_in_tree()).map(func(n: Node) -> String: return (n as Label).text))
		check(shown.contains(str(int(state["gold"]))), save_name + ": the HUD shows the gold")
		SaveManager.save_dir = TEST_SAVE_DIR


func test_the_demo_leaves_a_later_save_alone() -> void:
	SaveManager.is_demo = true
	for save_name: String in ["d4_midgame", "d5_finished"]:
		_put(TEST_SAVE_DIR + "slot_1.json", _text(FIXTURES % save_name))
		check(not SaveManager.check_save(), save_name + ": the demo offers no Continue")
		check_eq(SaveManager.last_error_key, &"", "and reports no broken save")
		check(SaveManager.save_game(), "a demo game is saved")
		check_eq(_text(TEST_SAVE_DIR + "slot_1.json"), _text(FIXTURES % save_name), save_name + ": the full save is as it was")
		check(SaveManager.get_save_path().ends_with("slot_demo.json"), "in its own file")
		DirAccess.remove_absolute(TEST_SAVE_DIR + "slot_demo.json")
	_put(TEST_SAVE_DIR + "slot_1.json", _text(FIXTURES % D6))
	check(SaveManager.check_save() and SaveManager.get_save_path().ends_with("slot_1.json"), "a demo save goes on as before")
	SaveManager.is_demo = false
	check(SaveManager.check_save(), "and the full game opens it")


func test_no_words_carry_the_old_name() -> void:
	var words: FileAccess = FileAccess.open("res://localization/translations.csv", FileAccess.READ)
	while not words.eof_reached():
		var row: PackedStringArray = words.get_csv_line()
		check(not " ".join(row).to_lower().contains("last hearth"), "%s still says the old name" % row[0])
	TranslationServer.set_locale("vi")
	check_eq(String(TranslationServer.translate(&"GAME_TITLE")), "Những Cái Tên Trong Tro", "Vietnamese name")
	check(RunSummary.text().begins_with("Những Cái Tên Trong Tro"), "run summary")


func test_logo_and_window_follow_the_language() -> void:
	await boot_to_menu()
	var logo: TextureRect = main.find_child("Logo", true, false) as TextureRect
	for locale: String in ["vi", "en"]:
		SaveManager.set_locale(locale)
		await tree.process_frame
		check(logo.texture.resource_path.ends_with("ui_logo_%s.png" % locale), "logo " + locale)
		check_eq(tree.root.title, "Những Cái Tên Trong Tro" if locale == "vi" else "Names in the Ash", "window title " + locale)


func test_players_do_not_see_our_tools() -> void:
	await boot_to_menu()
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	var row: Control = main.find_child("ArtButton", true, false).get_parent() as Control
	check(row.visible, "debug builds keep the switch")
	menu.offer_placeholders(false)
	check(not row.visible, "a release has none")
	var watch: MainMenu = main.find_child("MainMenu", true, false) as MainMenu
	watch.offer_watch(false)
	check(not (main.find_child("WatchBotButton", true, false) as Control).visible, "nor the bot")
