extends "res://tests/test_case.gd"
## D4 part E: one game carried through every big moment of the story, saved, left for the menu and
## continued at each of them. What comes back must be the same game, on the HUD and in the tavern too.


## The whole state as text; the play clock runs on and hints show up by themselves.
func _json(data: Dictionary) -> String:
	data.erase("play_time")
	data["story_flags"] = (data["story_flags"] as Array).filter(func(flag: Variant) -> bool: return not String(flag).begins_with("hint_"))
	return JSON.stringify(JSON.parse_string(JSON.stringify(data)), "", true)


func _flags(names: Array[StringName]) -> void:
	for flag: StringName in names:
		GameState.world.set_flag(flag)


func _kindle_to(level_wanted: int) -> void:
	while GameState.hearth_level < level_wanted and GameState.kindle_hearth(true):
		pass
	check_eq(GameState.hearth_level, level_wanted, "hearth %d" % level_wanted)


## What happens at each moment, in the order a player meets them.
func _reach(moment: String) -> void:
	match moment:
		"first coal":
			_kindle_to(2)
		"overseer down":
			_flags([&"miniboss_1_10", &"key_copper", &"lift_2", &"worker_harl"])
		"demo end":
			_kindle_to(5)
			_flags([&"miniboss_2_11", &"key_iron"])
			GameState.set_flag(GameState.DEMO_GOAL_FLAG)
			GameState.set_flag(GameState.DEMO_END_FLAG)
		"foreman down":
			GameState.record_foreman_kill(&"LETTER_FOREMAN")
		"antler down":
			_flags([&"miniboss_r1_10", &"worker_runa"])
			GameState.record_antler_kill(&"LETTER_ANTLER")
		"ruins open":
			_kindle_to(7)
			GameState.open_ruins_if_ready(false)
		"celebrant relit":
			GameState.record_celebrant_kill()
			_flags([&"root_coal_shard", &"worker_edda"])
		"cellar open":
			GameState.world.set_flag(CellarCrack.SEEN_WALL)
			_kindle_to(8)
		"after the end":
			Ending.finish()
	GameState.pay_owed_skills(false)
	GameState.add_gold(3)
	GameState.advance_day()


func _continue() -> void:
	main.call("return_to_menu")
	await wait(0.2)
	GameState.start_new_game()
	main.call("continue_game")
	await wait(0.6)


func test_every_big_moment_survives_quitting() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	for moment: String in ["first coal", "overseer down", "demo end", "foreman down", "antler down", "ruins open", "celebrant relit", "cellar open", "after the end"]:
		_reach(moment)
		check(SaveManager.save_game(), "%s: saved" % moment)
		var before: String = _json(GameState.to_dict())
		await _continue()
		check(_json(GameState.to_dict()) == before, "%s: the same game comes back" % moment)
		check_eq(SceneRouter.current_level_id, SceneRouter.TAVERN, "%s: in the tavern" % moment)
		var purse: Node = main.find_child("DayGoldDisplay", true, false)
		check((purse.call("get_gold_text") as String).contains(str(GameState.gold)), "%s: gold on the HUD" % moment)
		check((purse.call("get_day_text") as String).contains(str(GameState.day)), "%s: day on the HUD" % moment)
		check_eq(main.find_child("HUD", true, false).get("current_health"), player().call("get_health").get("current_health"), "%s: hearts on the HUD" % moment)
		var board: Control = main.find_child("MapPanel", true, false) as Control
		(level().find_child("MapBoard", true, false).find_child("Interactable", true, false) as Interactable).interacted.emit(player())
		var roads: int = 1 + int(GameState.is_area_id_unlocked(GameState.FOREST_AREA)) + int(GameState.is_area_id_unlocked(GameState.RUINS_AREA))
		check_eq(int(board.call("get_row_count")), roads, "%s: roads on the board" % moment)
		board.call("close")
		check_eq(Ending.is_cellar_open(), GameState.hearth_level == 8, "%s: the door under the stairs" % moment)
		check_eq(tree.get_first_node_in_group(&"ysolde") != null, moment == "after the end", "%s: the seat by the fire" % moment)


## Leaving in the middle of a trip loses the trip, never the game.
func test_quitting_down_in_the_cellar_wakes_up_in_the_tavern() -> void:
	await start_main()
	for moment: String in ["demo end", "foreman down", "antler down", "ruins open", "celebrant relit", "cellar open"]:
		_reach(moment)
	SaveManager.save_game()
	var before: String = _json(GameState.to_dict())
	for floor_number: int in [1, 2]:
		MineTravel.next_cellar_floor = floor_number
		router().call("go_to", &"cellar", &"entrance")
		await wait(0.8)
		check_eq(SceneRouter.current_level_id, &"cellar", "down on floor %d" % floor_number)
		await _continue()
		check_eq(SceneRouter.current_level_id, SceneRouter.TAVERN, "back upstairs")
		check(_json(GameState.to_dict()) == before, "nothing lost, nothing doubled")
		check(Ending.is_cellar_open() and Ending.step() == 0, "and the door is still open")
