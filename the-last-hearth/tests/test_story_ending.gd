extends "res://tests/test_case.gd"
## D4: the end of the story (docs/redesign/CELLAR_DESIGN.md §5): six scenes, each saved when it is over,
## left by holding a key, picked up again after quitting; the menu at the end; the tavern afterwards.

const YSOLDE_SAYS: Array[String] = ["ENDING_MEET_1", "ENDING_MEET_3", "ENDING_MEET_4", "ENDING_MEET_6", "ENDING_MEET_8",
	"ENDING_SOUP_1", "ENDING_SOUP_3", "ENDING_SOUP_4", "ENDING_SOUP_6", "ENDING_STAIRS_2",
	"ENDING_LAST_TASTE", "ENDING_LAST_ASK", "ENDING_LAST_SIT"]
const CSV: String = "res://localization/translations.csv"


func _stage() -> EndingStage:
	return main.find_child("EndingStage", true, false) as EndingStage


func _begin(at_step: int = 1) -> void:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	GameState.world.set_flag(Ending.STEP_FLAG, at_step)
	EventBus.ending_requested.emit()
	await wait(0.3)


## Leaves the scene now playing, the way a player does.
func _hold_to_skip() -> void:
	var step: int = Ending.step()
	Input.action_press(&"interact")
	for i: int in 40:
		await wait(0.1)
		if Ending.step() != step or Ending.is_done():
			break
	Input.action_release(&"interact")
	await wait_physics(2)


func _saved_step() -> int:
	var text: String = FileAccess.get_file_as_string(SaveManager.get_save_path())
	var found: RegExMatch = RegEx.create_from_string("\"%s\":\\s*([0-9]+)" % Ending.STEP_FLAG).search(text)
	return int(found.get_string(1)) if found != null else 0


func _rows() -> Dictionary[String, PackedStringArray]:
	var rows: Dictionary[String, PackedStringArray] = {}
	var file: FileAccess = FileAccess.open(CSV, FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			rows[row[0]] = row
	return rows


# --- the scenes ---------------------------------------------------------------------------------------

func test_every_scene_is_saved_and_the_last_one_leads_to_the_menu() -> void:
	await _begin()
	check(_stage().is_open(), "the picture fills the screen")
	check(tree.paused, "and the world waits behind it")
	for step: int in range(1, Ending.LAST):
		check_eq(Ending.step(), step, "scene %d plays" % step)
		await _hold_to_skip()
		check_eq(Ending.step(), step + 1, "holding E leaves scene %d" % step)
		check_eq(_saved_step(), step + 1, "and it is on disk")
	await _hold_to_skip()
	await wait(1.0)
	check(Ending.is_done(), "all seen")
	check(bool(main.find_child("MainMenu", true, false).call("is_open")), "the main menu is back")
	check(not _stage().is_open(), "the stage is dark")
	check(not tree.paused, "nothing is left paused")


func test_quitting_in_the_middle_of_any_scene_comes_back_to_it() -> void:
	await start_main()
	for step: int in range(1, Ending.LAST + 1):
		await _begin(step)
		GameState.add_gold(7)
		var gold: int = GameState.gold
		main.call("return_to_menu")
		await wait(0.3)
		check(not _stage().is_open(), "scene %d is off the screen" % step)
		GameState.start_new_game()
		main.call("continue_game")
		await wait(0.8)
		check(_stage().is_open(), "Continue plays scene %d again" % step)
		check_eq(Ending.step(), step, "the same scene")
		check_eq(GameState.gold, gold, "and the purse is as it was")
		check((main.find_child("DayGoldDisplay", true, false).call("get_gold_text") as String).contains(str(gold)), "also on the HUD")
		_stage().close()
		await wait_physics(3)


func test_a_short_press_only_turns_the_page() -> void:
	await _begin(2)
	var first: String = ""
	for i: int in 100:
		first = _stage().get_line_text()
		if first != "":
			break
		await wait(0.1)
	check(first != "", "somebody speaks")
	await wait(0.4)
	await tap(&"interact")
	await wait(0.1)
	check(_stage().get_line_text() != first, "a tap goes on")
	check_eq(Ending.step(), 2, "but stays in the scene")


func test_from_the_table_downstairs_to_the_tavern_behind_the_picture() -> void:
	await start_main()
	MineTravel.next_cellar_floor = 2
	router().call("go_to", &"cellar", &"entrance")
	await wait(0.8)
	GameState.bag.add(GameState.HEARTH_TABLE.cost_item, 3)
	var coal: int = GameState.stash.count_of(GameState.HEARTH_TABLE.cost_item)
	(level() as HearthCellar).boss.emit_signal(&"shared_out")
	await wait(2.0)
	check(Ending.is_playing() and _stage().is_open(), "the story goes on by itself")
	check_eq(SceneRouter.current_level_id, SceneRouter.TAVERN, "home behind the picture")
	check_eq(GameState.stash.count_of(GameState.HEARTH_TABLE.cost_item), coal + 3, "with what she carried")
	check_eq(_saved_step(), Ending.step(), "saved on the way")


func test_nobody_brought_home_and_everybody_brought_home() -> void:
	for count: int in [0, 1, WorkerDb.IDS.size()]:
		if main == null:
			await start_main()
		for i: int in count:
			GameState.world.set_flag(StringName("worker_%s" % WorkerDb.IDS[i]))
		for step: int in [3, 4]:
			await _begin(step)
			await wait(8.0 if step == 3 else 4.0)
			check(_stage().figures.get_child_count() >= (5 if step == 3 else 1), "scene %d has its people with %d saved" % [step, count])
			_stage().close()
			await wait_physics(3)


# --- the words ----------------------------------------------------------------------------------------

func test_ysolde_says_the_word_once() -> void:
	var rows: Dictionary[String, PackedStringArray] = _rows()
	var times: int = 0
	for key: String in rows:
		var hers: bool = key in YSOLDE_SAYS or key.begins_with("YSOLDE_TALK") or key == "CALL_YSOLDE" or key.begins_with("LETTER_")
		if hers and rows[key][2].to_lower().contains("cháu"):
			times += 1
			check_eq(key, "ENDING_LAST_ASK", "the one place she says it")
	check_eq(times, 1, "once, days later, over a bowl of stew")
	for key: String in rows:
		check(not rows[key][2].to_lower().contains("bà ngoại"), "%s never says it" % key)
		check(not rows[key][1].to_lower().contains("grandmother"), "%s neither" % key)


# --- afterwards ----------------------------------------------------------------------------------------

func test_the_tavern_afterwards() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	check(tree.get_first_node_in_group(&"ysolde") == null, "an empty place by the fire")
	Ending.finish()
	SaveManager.save_game()
	main.call("return_to_menu")
	main.call("continue_game")
	await wait(0.6)
	check(not _stage().is_open(), "the end does not play again")
	var after: TavernAfter = main.find_children("*", "TavernAfter", true, false)[0] as TavernAfter
	check(after.is_after() and tree.get_first_node_in_group(&"ysolde") != null, "she sits by the fire")
	var heard: Array[StringName] = []
	for i: int in TavernAfter.LINES:
		heard.append(after.line_key())
		check(tr_en(after.line_key()) != String(after.line_key()), "%s has words" % after.line_key())
		GameState.advance_day()
	check_eq(heard.size(), TavernAfter.LINES, "a line for every day")
	for i: int in heard.size():
		check_eq(heard.count(heard[i]), 1, "and never the same twice in a row")
	player().global_position = TavernAfter.SEAT + Vector2(0, 20)
	await wait_physics(4)
	await tap(&"interact")
	await wait(0.2)
	check(not GameState.world.has(&"worker_harl"), "Harl has not been found yet")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	check(SceneRouter.is_expedition(SceneRouter.current_level_id), "every road is still open")


func tr_en(key: StringName) -> String:
	return TranslationServer.get_translation_object("en").get_message(key)
