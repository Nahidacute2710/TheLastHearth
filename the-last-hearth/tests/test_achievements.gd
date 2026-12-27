extends "res://tests/test_case.gd"
## D6: the picture of the main menu, and the achievements.

const FIXTURES: String = "res://tests/fixtures/saves/"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _bus() -> Node:
	return tree.root.get_node("EventBus")


func _watcher() -> AchievementWatcher:
	return main.find_child("AchievementWatcher", true, false) as AchievementWatcher


func _panel() -> AchievementsPanel:
	return main.find_child("AchievementsPanel", true, false) as AchievementsPanel


func _toasts() -> String:
	return "\n".join(main.find_child("Toast", true, false).call("get_messages"))


func _open_fixture(file: String) -> void:
	write_save_text(FileAccess.get_file_as_string(FIXTURES + file))
	await boot_to_menu()


func test_far_hearths_burn_only_after_the_end() -> void:
	await boot_to_menu()
	var menu: MainMenu = main.find_child("MainMenu", true, false) as MainMenu
	var picture: MenuBackdrop = menu.find_child("Backdrop", true, false) as MenuBackdrop
	check(picture.is_visible_in_tree(), "the inn is behind the menu")
	check(not picture.far_fires, "no save: dark hills")
	await _drop_main()
	await _open_fixture("d5_midgame.json")
	check(not (main.find_child("Backdrop", true, false) as MenuBackdrop).far_fires, "in the middle of the game: dark hills")
	await _drop_main()
	await _open_fixture("d5_finished.json")
	check((main.find_child("Backdrop", true, false) as MenuBackdrop).far_fires, "after the end: other hearths")


func test_the_list_is_whole_and_translated() -> void:
	var all: Array[AchievementData] = Achievements.listed(false)
	check(all.size() >= 20 and all.size() <= 25, "20 to 25 of them: %d" % all.size())
	var seen: Array[StringName] = []
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		for entry: AchievementData in all:
			for key: StringName in [entry.name_key(), entry.text_key()]:
				check(tree.root.tr(key) != String(key), "%s in %s" % [key, locale])
	for entry: AchievementData in all:
		check(not seen.has(entry.id), "%s is there once" % entry.id)
		seen.append(entry.id)
		check(entry.icon != null, "%s has a picture" % entry.id)
		Achievements.is_met(entry.condition)  # an unknown condition is an error


func test_the_demo_does_not_name_the_later_ones() -> void:
	await boot_to_menu()
	_panel().open(null, true)
	var text: String = _panel().get_text()
	for entry: AchievementData in Achievements.listed(false):
		check_eq(text.contains(tree.root.tr(entry.name_key())), entry.in_demo, "%s in the demo's list" % entry.id)
	check(text.contains(tree.root.tr(&"ACH_LATER")), "it says that there are more")
	_panel().close()
	_panel().open(null, false)
	text = _panel().get_text()
	for entry: AchievementData in Achievements.listed(false):
		check_eq(text.contains(tree.root.tr(entry.text_key())), not entry.secret, "%s says what to do" % entry.id)


func test_an_old_save_gets_what_it_has_done() -> void:
	await _open_fixture("d4_finished.json")
	(main.find_child("ContinueButton", true, false) as Button).pressed.emit()
	await wait(0.6)
	_watcher().look()
	for id: StringName in [&"first_guest", &"keep_digging", &"last_shift", &"lamplighter", &"last_word", &"good_morning", &"own_tool"]:
		check(Achievements.is_earned(id), "%s counted" % id)
	check(not Achievements.is_earned(&"every_name"), "four of twelve people are not all of them")
	check_eq(_toasts().count(tree.root.tr(&"TOAST_ACHIEVEMENT").get_slice(":", 0) + ":"), 0, "one line for all, not one each: %s" % _toasts())
	# Kept through a New Game, and by a freshly started program.
	Achievements.forget()
	check(Achievements.is_earned(&"last_shift"), "read back from the file")
	_state().call("start_new_game")
	check(Achievements.is_earned(&"last_shift"), "a New Game does not take them away")


func test_one_is_told_once_and_shown_in_the_pause_menu() -> void:
	await start_main()
	_watcher().look()
	check_eq(Achievements.earned_count(Achievements.listed(false)), 0, "nothing on day one")
	_bus().emit_signal("parried", null)
	check(_toasts().contains(tree.root.tr(&"ACH_RIGHT_ON_TIME_NAME")), "told: %s" % _toasts())
	_bus().emit_signal("parried", null)
	check_eq(_toasts().count(tree.root.tr(&"ACH_RIGHT_ON_TIME_NAME")), 1, "once")
	var pause: PauseMenu = main.find_child("PauseMenu", true, false) as PauseMenu
	pause.open()
	(pause.find_child("AchievementsButton", true, false) as Button).pressed.emit()
	check(_panel().is_open() and not pause.visible, "the list opens over the pause menu")
	check(_panel().get_text().contains(tree.root.tr(&"ACH_DONE")), "marked as earned")
	var clock: float = tree.root.get_node("GameState").get(&"play_time")
	await wait(0.3)
	check_eq(tree.root.get_node("GameState").get(&"play_time"), clock, "reading the list is not play time")
	await tap(&"pause")
	check(pause.visible and not _panel().is_open(), "Esc goes back to it")
	check(tree.paused, "and the game still waits")


func test_a_fight_without_a_scratch() -> void:
	await start_main()
	var bus: Node = _bus()
	bus.emit_signal("player_health_changed", 6, 6)
	bus.emit_signal("boss_fight_started", &"X", 10, 10)
	bus.emit_signal("player_health_changed", 5, 6)
	bus.emit_signal("boss_fight_ended", true)
	check(not Achievements.is_earned(&"not_a_scratch"), "she was hurt")
	bus.emit_signal("boss_fight_started", &"X", 10, 10)
	bus.emit_signal("boss_fight_ended", false)
	check(not Achievements.is_earned(&"not_a_scratch"), "she walked away")
	bus.emit_signal("boss_fight_started", &"X", 10, 10)
	bus.emit_signal("boss_fight_ended", true)
	check(Achievements.is_earned(&"not_a_scratch"), "clean")
	var state: Node = _state()
	state.set("customer_served_day", {&"weary_traveler": state.get("day"), &"old_miner": state.get("day")} as Dictionary[StringName, int])
	state.call("pay_full_table")
	check(Achievements.is_earned(&"everyone_eats"), "everybody got their dish")


func test_the_shop_hears_of_each() -> void:
	var shop: RecordingPlatform = RecordingPlatform.new()
	Achievements.earn(&"first_guest")
	Achievements.platform = shop
	Achievements.earn(&"embers")
	check_eq(shop.heard, [&"embers"] as Array[StringName], "the new one")
	Achievements.send_all()
	check_eq(shop.heard.size(), 3, "and all of them when asked")
	Achievements.platform = AchievementPlatform.new()


class RecordingPlatform:
	extends AchievementPlatform

	var heard: Array[StringName] = []

	func unlock(id: StringName) -> void:
		heard.append(id)
