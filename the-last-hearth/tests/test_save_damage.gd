extends "res://tests/test_case.gd"
## D7 part 4: whatever happens to the file or the disk, the player never loses the whole game, and is
## told what happened.

const LATE_SAVE: String = "res://tests/fixtures/saves/film_late.json"


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _gs() -> Node:
	return tree.root.get_node("GameState")


func _path() -> String:
	return _saves().call("get_save_path")


func _put(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)


func _hud() -> String:
	var out: String = ""
	for label: Node in main.find_child("DayGoldDisplay", true, false).find_children("*", "Label", true, false):
		out += (label as Label).text + " "
	return out


## Three saves on three days: 11, 12 and 13 with 110, 120 and 130 gold.
func _three_saves() -> void:
	for i: int in 3:
		_gs().set("day", 11 + i)
		_gs().set("gold", 110 + 10 * i)
		check(_saves().call("save_game"), "saved")


## Opens the menu and goes on; the HUD must show the day and gold.
func _goes_on_with(day: int, gold: int, what: String) -> void:
	_gs().call("start_new_game")
	await boot_to_menu()
	var menu: MainMenu = main.get_node("%MainMenu") as MainMenu
	check((menu.get_node("%ContinueButton") as Button).visible, what + ": Continue is offered")
	main.call("continue_game")
	await wait(0.4)
	check_eq(_gs().get("day"), day, what + ": day")
	check_eq(_gs().get("gold"), gold, what + ": gold")
	check(_hud().contains(str(day)) and _hud().contains(str(gold)), "%s: the HUD shows it (%s)" % [what, _hud()])


func test_a_cut_off_or_empty_save_goes_back_to_the_copy() -> void:
	_three_saves()
	var whole: PackedByteArray = _bytes(_path())
	var zeros: PackedByteArray = []
	zeros.resize(whole.size())
	var ways: Dictionary[String, PackedByteArray] = {
		"empty": PackedByteArray(), "one letter": whole.slice(0, 1), "half": whole.slice(0, whole.size() / 2),
		"last letter missing": whole.slice(0, whole.size() - 1), "zeros": zeros, "another file": "hello".to_utf8_buffer(),
	}
	for way: String in ways:
		_put(_path(), ways[way])
		check(_saves().call("check_save"), "%s: a save is offered" % way)
		check_eq(_saves().get("last_error_key"), &"MENU_SAVE_RESTORED", "%s: and it says so" % way)
		check_eq((_saves().get("last_error_args") as Array)[0], 12, "%s: from which day" % way)
		check_eq(_bytes(_saves().call("get_backup_path")), ways[way], "%s: the damaged file is kept" % way)
		check(_saves().call("check_save") and _saves().get("last_error_key") == &"", "%s: said once, then all is well" % way)
	_put(_path(), ways["half"])
	await _goes_on_with(12, 120, "half a file")


func test_the_menu_tells_it_in_both_languages() -> void:
	_three_saves()
	_put(_path(), PackedByteArray())
	await boot_to_menu()
	var label: Label = main.get_node("%MainMenu").get_node("%ErrorLabel") as Label
	check(label.is_visible_in_tree() and label.text.contains("12") and label.text.contains("spare copy"), "English: %s" % label.text)
	_saves().call("set_locale", "vi")
	await wait(0.1)
	check(label.text.contains("12") and label.text.contains("bản dự phòng"), "Vietnamese: %s" % label.text)
	check(label.get_global_rect().end.x <= 640.0 and label.get_global_rect().position.y >= 0.0, "on the screen")


func test_the_power_goes_at_any_step_of_a_save() -> void:
	_three_saves()
	var new_one: PackedByteArray = _bytes(_path())
	var last: PackedByteArray = _bytes(_path() + SafeFile.LAST)
	# 1. while the new text is being written: the save is untouched.
	_put(_path() + SafeFile.TEMP, new_one.slice(0, 40))
	check(_saves().call("check_save") and _saves().get("last_error_key") == &"", "half a .tmp disturbs nobody")
	await _goes_on_with(13, 130, "half a .tmp")
	# 2. the old one is moved away, the new one not in place yet.
	_put(_path() + SafeFile.TEMP, new_one)
	_put(_path() + SafeFile.LAST, last)
	DirAccess.remove_absolute(_path())
	await _goes_on_with(13, 130, "between the two moves")
	# 3. the drive lost the last writes: all of them are empty, the settled one is not.
	_put(_path() + SafeFile.EARLIER, last)
	for ending: String in ["", SafeFile.TEMP, SafeFile.LAST]:
		_put(_path() + ending, PackedByteArray())
	await _goes_on_with(12, 120, "everything fresh is empty")


func test_the_settled_copy_is_never_a_fresh_one() -> void:
	_three_saves()
	check(not FileAccess.file_exists(_path() + SafeFile.EARLIER), "seconds old: not settled")
	if OS.get_name() != "Linux":
		return
	check_eq(OS.execute("touch", ["-d", "2 minutes ago", ProjectSettings.globalize_path(_path() + SafeFile.LAST)]), 0, "aged")
	var aged: PackedByteArray = _bytes(_path() + SafeFile.LAST)
	_saves().call("save_game")
	check_eq(_bytes(_path() + SafeFile.EARLIER), aged, "two minutes old: kept as the settled one")
	_saves().call("save_game")
	check_eq(_bytes(_path() + SafeFile.EARLIER), aged, "and the next quick saves leave it alone")


## A real full disk: 128 KB of memory mounted as one (Linux as root, as on the build machine).
func test_a_full_disk_keeps_the_last_save_and_tells_the_player() -> void:
	const DISK: String = "/tmp/nita_tiny_disk"
	DirAccess.make_dir_recursive_absolute(DISK)
	if OS.get_name() != "Linux" or OS.execute("mount", ["-t", "tmpfs", "-o", "size=128k", "tmpfs", DISK]) != 0:
		print("note: no small disk to fill here, test_a_full_disk skipped")
		return
	await start_main()
	_saves().set("save_dir", DISK + "/saves/")
	check(_saves().call("save_game"), "saved while there is room")
	var good: PackedByteArray = _bytes(_path())
	_fill(DISK + "/film.bin")
	_gs().call("add_gold", 77)
	EventBus.autosave_requested.emit()
	await wait(0.1)
	check_eq(_bytes(_path()), good, "the good save is as it was")
	check(not FileAccess.file_exists(_path() + SafeFile.TEMP), "no half file left")
	var trouble: SaveTrouble = main.get_node("SaveTrouble") as SaveTrouble
	check(trouble.is_warning() and trouble.get_text().contains("disk is full"), "the player is told: %s" % trouble.get_text())
	check(trouble.get_text().contains("nita_tiny_disk"), "with the folder")
	check(_hud().contains(str(_gs().get("gold"))), "the game goes on with the gold")
	await wait(5.4)
	check(trouble.is_warning(), "still full, still said")
	DirAccess.remove_absolute(DISK + "/film.bin")
	await wait(5.4)
	check(not trouble.is_warning(), "room again: saved by itself")
	check(FileAccess.get_file_as_string(_path()).contains("\"gold\": %d" % _gs().get("gold")), "with everything")
	_saves().set("save_dir", TEST_SAVE_DIR)
	OS.execute("umount", [DISK])


func _fill(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	var block: PackedByteArray = []
	block.resize(4096)
	for i: int in 64:
		file.store_buffer(block)
	file.close()


func test_leaving_with_a_folder_that_cannot_be_written() -> void:
	await start_main()
	_put(TEST_SAVE_DIR + "file.txt", "x".to_utf8_buffer())
	_gs().call("add_gold", 5)
	_saves().set("save_dir", TEST_SAVE_DIR + "file.txt/saves/")
	allowed_errors = ["Could not create directory", "make_dir"]
	main.call("return_to_menu")
	await wait(0.1)
	var trouble: SaveTrouble = main.get_node("SaveTrouble") as SaveTrouble
	var menu: MainMenu = main.get_node("%MainMenu") as MainMenu
	check(trouble.is_asking() and not menu.visible, "asks before the menu")
	check(trouble.get_again_button().has_focus(), "Try again has the focus")
	trouble.get_again_button().pressed.emit()
	check(trouble.is_asking(), "still not possible")
	_saves().set("save_dir", TEST_SAVE_DIR)
	trouble.get_again_button().pressed.emit()
	check(not trouble.is_asking() and menu.visible, "saved: on to the menu")
	check(FileAccess.get_file_as_string(_path()).contains("\"gold\": %d" % _gs().get("gold")), "with the gold")
	DirAccess.remove_absolute(TEST_SAVE_DIR + "file.txt")


## In the inn, on any system: something sits where the new file should go.
func test_a_folder_that_takes_nothing_new_is_told_and_heals() -> void:
	await start_main()
	DirAccess.make_dir_absolute(_path() + SafeFile.TEMP)
	EventBus.autosave_requested.emit()
	await wait(0.1)
	var trouble: SaveTrouble = main.get_node("SaveTrouble") as SaveTrouble
	check(trouble.is_warning() and trouble.get_text().contains("folder"), "told: %s" % trouble.get_text())
	DirAccess.remove_absolute(_path() + SafeFile.TEMP)
	await wait(5.4)
	check(not trouble.is_warning(), "saved by itself")


func test_settings_and_achievements_have_copies_too() -> void:
	_saves().call("set_large_text", true)
	_saves().call("set_locale", "vi")
	_saves().call("set_reduced_flashes", true)
	_put(_saves().call("get_settings_path"), PackedByteArray())
	_saves().call("load_settings")
	check(bool((_saves().get("settings") as GameSettings).large_text), "large text is still on")
	check_eq((_saves().get("settings") as GameSettings).locale, "vi", "still Vietnamese")
	var file: String = TEST_SAVE_DIR + "achievements.json"
	SafeFile.write(file, JSON.stringify({"version": 1, "earned": {"first_dish": 5}}))
	SafeFile.write(file, JSON.stringify({"version": 1, "earned": {"first_dish": 5, "second": 6}}))
	_put(file, "{\"version\": 1, \"ear".to_utf8_buffer())
	Achievements.forget()
	Achievements._read()
	check(Achievements._earned.has(&"first_dish"), "achievements come from the copy")


func test_the_demo_does_not_touch_the_copies_of_a_full_game() -> void:
	write_save_text(FileAccess.get_file_as_string(LATE_SAVE))
	SafeFile.write(_path(), FileAccess.get_file_as_string(LATE_SAVE))
	_put(_path(), PackedByteArray())
	_saves().set("is_demo", true)
	check((_saves().call("get_save_path") as String).ends_with("slot_demo.json"), "the demo uses its own file")
	_saves().set("is_demo", false)


## Any value may be anything: the save is refused, or the game opens. Never an error, never a crash.
func test_nonsense_inside_a_save_never_breaks_the_game() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var junk: Array = [null, -1, 1e18, "", "x", true, [], {}, [1, null, {}], {"a": [1]}, -0.5, "9999999999999999999", [[[]]], {"id": 5, "count": "many"}]
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LATE_SAVE))
	var places: Array[Array] = []
	_collect(original["game_state"], [], places)
	var opened: int = 0
	var refused: int = 0
	var keys: Array = (original["game_state"] as Dictionary).keys()
	for i: int in keys.size() * junk.size() + 500:
		var data: Dictionary = original.duplicate(true)
		if i < keys.size() * junk.size():
			(data["game_state"] as Dictionary)[keys[i / junk.size()]] = junk[i % junk.size()]
		else:
			var way: Array = places[rng.randi_range(0, places.size() - 1)]
			_set_at(data["game_state"], way, junk[rng.randi_range(0, junk.size() - 1)])
		if not SaveCheck.is_whole(data["game_state"]):
			refused += 1
			continue
		var before: int = failures.size()
		_gs().call("from_dict", data["game_state"])
		check(int(_gs().get("day")) >= 1 and int(_gs().get("gold")) >= 0, "day and gold make sense")
		_gs().call("to_dict")
		opened += 1
		if failures.size() > before:
			break
	check(opened > 50 and refused > 50, "%d opened, %d refused" % [opened, refused])


func _collect(value: Variant, way: Array, out: Array[Array]) -> void:
	if value is Dictionary:
		for key: Variant in value as Dictionary:
			out.append(way + [key])
			_collect((value as Dictionary)[key], way + [key], out)
	elif value is Array:
		for i: int in (value as Array).size():
			out.append(way + [i])
			_collect((value as Array)[i], way + [i], out)


func _set_at(root: Variant, way: Array, value: Variant) -> void:
	var at: Variant = root
	for i: int in way.size() - 1:
		at = at[way[i]]
	at[way[-1]] = value
