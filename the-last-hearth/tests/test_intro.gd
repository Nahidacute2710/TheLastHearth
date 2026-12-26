extends "res://tests/test_case.gd"
## S4: the New Game intro (Maren arrives, reads the letter, lights the Hearth Flame).


func _state() -> Node:
	return tree.root.get_node("GameState")


func _flame() -> Node:
	return level().find_child("HearthFlame", true, false)


func _new_game_from_menu() -> void:
	await boot_to_menu()
	(main.find_child("NewGameButton", true, false) as Button).pressed.emit()
	press_normal()
	await wait(0.4)


func test_new_game_from_menu_plays_intro_over_a_cold_hearth() -> void:
	await _new_game_from_menu()
	TranslationServer.set_locale("en")
	var box: Node = dialogue_box()
	check(box.call("is_open"), "intro opens on New Game")
	check_eq(box.call("get_dialogue_id"), &"intro", "it is the intro")
	check(tree.paused, "world paused during the intro")
	check(not _flame().call("is_lit"), "hearth is cold before the intro lights it")
	check(not _state().call("has_flag", &"hearth_lit"), "not lit yet")
	box.call("reveal")
	check(String(box.call("get_text")).begins_with("Three days on the Ash Road"), "first line in English")
	for i: int in 3:
		box.call("advance")
		box.call("reveal")
	check_eq(box.call("get_speaker_text"), "The letter", "the letter speaks")
	box.call("advance")
	box.call("reveal")
	check_eq(box.call("get_choice_count"), 2, "light / read again")
	box.call("choose", 1)
	box.call("reveal")
	check_eq(box.call("get_line_index"), 3, "read again goes back to the letter")
	box.call("advance")
	box.call("reveal")
	box.call("choose", 0)
	check(_state().call("has_flag", &"hearth_lit"), "the fire catches on the lighting line")
	box.call("reveal")
	box.call("advance")
	box.call("reveal")
	box.call("advance")
	check(not box.call("is_open"), "intro ends")
	await wait(0.1)
	check(_flame().call("is_lit"), "hearth burns after the intro")
	check(_state().call("has_flag", &"intro_seen"), "intro marked seen")
	check((_state().get("hearth_letters") as Array).has(&"LETTER_INTRO"), "intro letter kept at the hearth")
	var saved: Dictionary = tree.root.get_node("SaveManager").call("read_save")["data"]["game_state"]
	check((saved["story_flags"] as Array).has("intro_seen"), "saved after the intro")


func test_esc_skips_intro_and_still_lights_the_hearth() -> void:
	await _new_game_from_menu()
	var box: Node = dialogue_box()
	check(box.call("is_open"), "intro open")
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await tree.process_frame
	esc = InputEventAction.new()
	esc.action = &"pause"
	Input.parse_input_event(esc)
	await tree.process_frame
	check(not box.call("is_open"), "Esc skips the whole intro")
	check(not main.find_child("PauseMenu", true, false).call("is_open"), "the same Esc does not open the pause menu")
	check(not tree.paused, "world running")
	check(_state().call("has_flag", &"hearth_lit"), "skipping still lights the hearth")
	await wait(0.1)
	check(_flame().call("is_lit"), "fire visible")


func test_tests_and_continue_skip_the_intro() -> void:
	await start_main()
	check(not dialogue_box().call("is_open"), "start_new_game() without intro")
	check(_flame().call("is_lit"), "fire lit without the intro")
	check(not (_state().get("hearth_letters") as Array).has(&"LETTER_INTRO"), "no intro letter when it was not shown")
	var saves: Node = tree.root.get_node("SaveManager")
	var data: Dictionary = _state().call("to_dict")
	data["story_flags"] = ["met_maren"]
	write_save_text(JSON.stringify({"save_version": 2, "game_state": data}))
	check_eq(saves.call("load_game"), 0, "pre-S4 save loads")
	check(_state().call("has_flag", &"hearth_lit"), "old save: fire lit")
	check(_state().call("has_flag", &"hint_take_weapon"), "old save: no first-play hints")


func test_debug_replay_and_letter_not_duplicated() -> void:
	await start_main()
	main.call("play_intro")
	await tree.process_frame
	dialogue_box().call("skip")
	main.call("play_intro")
	await tree.process_frame
	dialogue_box().call("skip")
	check_eq((_state().get("hearth_letters") as Array).count(&"LETTER_INTRO"), 1, "intro letter once")
	check_eq((_state().get("hearth_letters") as Array).find(&"LETTER_INTRO"), 0, "first in the letter list")
