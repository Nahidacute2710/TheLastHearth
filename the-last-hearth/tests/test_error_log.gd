extends "res://tests/test_case.gd"
## D7 part 4: an error is written down on this computer, the player is told where, the game goes on.

const FOLDER: String = "user://test_logs/"


func _clear() -> void:
	for file: String in [ErrorLog.FILE, ErrorLog.OLDER, ErrorLog.RUNNING]:
		_remove_test_file(FOLDER + file)


func _log() -> ErrorLog:
	var log: ErrorLog = ErrorLog.new()
	log.folder = FOLDER
	tree.root.add_child(log)
	return log


func _text() -> String:
	return FileAccess.get_file_as_string(FOLDER + ErrorLog.FILE)


func test_an_error_is_written_once_told_and_not_repeated_for_ever() -> void:
	_clear()
	allowed_errors = ["the soup is burning", "at home"]
	var log: ErrorLog = _log()
	EventBus.level_changed.emit(&"tavern")
	push_warning("smells odd")
	for i: int in 50:
		push_error("the soup is burning")
	push_error("lost something at home: %s/secret" % OS.get_environment("HOME"))
	await wait(0.1)
	var text: String = _text()
	check_eq(text.count("the soup is burning"), ErrorLog.TIMES, "written three times, not fifty")
	check(text.contains("level tavern") and text.contains("smells odd"), "with what came before")
	check(text.contains("test_error_log.gd"), "and the line of code")
	check(text.contains("~/secret") and not text.contains(OS.get_environment("HOME")), "without the player's folder")
	check(log.get_notice().visible and log.get_notice().get_text().contains("error_log.txt"), "told: %s" % log.get_notice().get_text())
	check(log.get_notice().get_text().contains("test_logs"), "and where it is")
	log.queue_free()
	await wait(0.1)
	check(not FileAccess.file_exists(FOLDER + ErrorLog.RUNNING), "a proper end leaves no mark")
	_clear()


func test_nothing_is_written_when_nothing_happens() -> void:
	_clear()
	var log: ErrorLog = _log()
	await wait(0.2)
	check(not FileAccess.file_exists(FOLDER + ErrorLog.FILE), "no file")
	check(not log.get_notice().visible, "no word")
	log.queue_free()
	await wait(0.1)


func test_a_game_that_died_is_noticed_at_the_next_start() -> void:
	_clear()
	var mark: String = ErrorLog.FOLDER + ErrorLog.RUNNING
	DirAccess.make_dir_recursive_absolute(ErrorLog.FOLDER)
	FileAccess.open(mark, FileAccess.WRITE).store_string("yesterday")
	await boot_to_menu()
	var label: Label = main.get_node("%MainMenu").get_node("%ErrorLabel") as Label
	check(label.is_visible_in_tree() and label.text.contains("error_log.txt"), "the menu says so: %s" % label.text)
	check(FileAccess.get_file_as_string(ErrorLog.FOLDER + ErrorLog.FILE).contains("yesterday"), "and the file knows when")
	main.call("start_new_game")
	await wait(0.3)
	main.call("return_to_menu")
	await wait(0.2)
	check(not label.visible, "said once")


func test_the_file_does_not_grow_for_ever() -> void:
	_clear()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	FileAccess.open(FOLDER + ErrorLog.FILE, FileAccess.WRITE).store_string("x".repeat(ErrorLog.LARGEST + 10))
	var log: ErrorLog = _log()
	log._listener.write_note("a new page")
	check(_text().length() < 1000 and _text().contains("a new page"), "a new file")
	check(FileAccess.file_exists(FOLDER + ErrorLog.OLDER), "the old one is kept beside it")
	log.queue_free()
	await wait(0.1)
	_clear()
