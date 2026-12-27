extends "res://tests/test_case.gd"
## D4: three falls in a row in one room, a word from somebody who knows it, and a borrowed lifeline.


func _world() -> WorldFlags:
	return GameState.world


func _hud() -> Control:
	return main.find_child("HUD", true, false) as Control


func test_three_falls_in_a_row_in_the_same_room() -> void:
	await start_main()
	RoadAdvice.fell(&"1-07", &"hollow_miner")
	RoadAdvice.fell(&"1-07", &"hollow_miner")
	check(not RoadAdvice.is_waiting(), "twice is just bad luck")
	RoadAdvice.fell(&"1-09", &"ash_bat")
	RoadAdvice.fell(&"1-07", &"hollow_miner")
	check(not RoadAdvice.is_waiting(), "somewhere else in between starts the count again")
	RoadAdvice.fell(&"1-07", &"hollow_miner")
	RoadAdvice.fell(&"1-07", &"steam_pipe")
	check(RoadAdvice.is_waiting(), "three in a row")
	check_eq(RoadAdvice.waiting_room(), &"1-07", "that room")
	check_eq(RoadAdvice.tip_key(), &"ADVICE_STEAM_PIPE", "about what did it last")
	RoadAdvice.fell(&"V3-04", &"something_new")
	RoadAdvice.fell(&"V3-04", &"")
	RoadAdvice.fell(&"V3-04", &"something_new")
	check_eq(RoadAdvice.tip_key(), &"ADVICE_RUINS", "an unknown killer: a word about the area")


## Before anybody is home the first guest says it; the rope is saved and shows on the HUD.
func test_the_first_guest_says_it_and_lends_the_rope() -> void:
	await start_main()
	for i: int in 3:
		RoadAdvice.fell(&"1-07", &"hollow_miner")
	GameState.advance_day()
	await wait(0.2)
	var traveler: Node2D = level().find_child("WearyTraveler", true, false) as Node2D
	check(bool(traveler.call("has_new_dialogue")), "something to say")
	check(not bool(_hud().call("shows_lifeline")), "no rope on the HUD yet")
	traveler.call("_on_interacted", player())
	await wait(0.3)
	check(dialogue_box().visible, "the talk opens")
	check(not RoadAdvice.is_waiting(), "said once")
	check_eq(RoadAdvice.lifeline_room(), &"1-07", "the rope is lent for that room")
	check(bool(_hud().call("shows_lifeline")), "HUD shows the rope")
	var saved: Dictionary = _world().to_save()
	_world().clear()
	EventBus.skills_changed.emit()
	check(not bool(_hud().call("shows_lifeline")), "HUD without it")
	_world().from_save(saved)
	EventBus.skills_changed.emit()
	check(bool(_hud().call("shows_lifeline")), "back with the save")


## D6: a light word, once, that the pace can be changed; nothing changes by itself.
func test_afterwards_one_word_that_the_pace_can_be_changed() -> void:
	await start_main()
	SaveManager.settings.show_hints = true
	var banner: HintBanner = tree.root.find_children("*", "HintBanner", true, false)[0] as HintBanner
	banner.clear()
	var before: int = GameState.difficulty
	for round_number: int in 2:
		for i: int in 3:
			RoadAdvice.fell(&"1-07", &"hollow_miner")
		RoadAdvice.open_talk(&"CUSTOMER_OLD_MINER_NAME")
		await wait(0.2)
		check(not banner.is_showing(), "not over the talk itself")
		dialogue_box().call("skip")
		await wait(0.2)
		if round_number == 0:
			check(banner.get_queue().has(&"difficulty") or banner.get_current() == &"difficulty", "said after the first talk")
			if banner.get_current() == &"difficulty":
				check(banner.get_text().contains(InputGlyphs.label(&"pause")), "with the key of the pause menu")
			banner.clear()
			GameState.set_flag(HintBanner.flag_for(&"difficulty"))
		else:
			check(not banner.get_queue().has(&"difficulty") and banner.get_current() != &"difficulty", "never twice")
	check_eq(GameState.difficulty, before, "the difficulty is untouched")


func test_somebody_from_that_area_waits_by_the_map() -> void:
	await start_main()
	for id: StringName in [&"harl", &"wenna", &"runa", &"osk"]:
		_world().set_flag(StringName("worker_%s" % id))
		_world().set_flag(StringName("worker_%s_thanked" % id))
	for i: int in 3:
		RoadAdvice.fell(&"R2-05", &"ash_wolf")
	GameState.advance_day()
	await wait(0.2)
	var folk: TavernFolk = level().find_child("TavernFolk", true, false) as TavernFolk
	var advisor: FolkFigure = null
	for figure: FolkFigure in folk.get_folk():
		if figure.get_advice() != null:
			advisor = figure
	check(advisor != null, "somebody waits")
	if advisor == null:
		return
	check_eq(WorkerDb.get_worker(advisor.id).area, &"forest", "who knows the forest")
	player().global_position = advisor.global_position + Vector2(0, 12)
	await wait(0.3)
	await tap(&"interact")
	await wait(0.3)
	check(dialogue_box().visible, "the talk opens")
	check_eq(RoadAdvice.lifeline_room(), &"R2-05", "the rope for the forest room")


## In its room the rope catches her once; elsewhere it does nothing; home again it goes back.
func test_the_rope_holds_once_in_its_room() -> void:
	await start_main()
	no_room_lock()
	router().call("go_to", SceneRouter.DUNGEON)
	await wait(1.0)
	var here: StringName = (player() as Player).get_room_id()
	check(here != &"", "a room with a name")
	var health: HealthComponent = (player() as Player).get_health()
	_world().set_flag(StringName("lifeline:%s" % here))
	health.take_damage(99)
	await wait(0.2)
	check(not health.is_dead(), "it holds")
	check_eq(health.current_health, RoadAdvice.LIFELINE_HEALTH, "a few hearts back")
	check_eq(int(_hud().get("current_health")), RoadAdvice.LIFELINE_HEALTH, "HUD shows them")
	check(not bool(_hud().call("shows_lifeline")), "and the rope is gone")
	_world().set_flag(&"lifeline:3-99")
	health.take_damage(99)
	check(health.is_dead(), "a rope for another room does not hold")
	check_eq(_world().get_value(StringName("falls:%s" % here)), 1, "one fall counted here")
	RoadAdvice.came_home()
	check(RoadAdvice.lifeline_room() == &"3-99", "not used, not entered: still hers")
	_world().set_flag(&"lifeline:3-99", 2)
	RoadAdvice.came_home()
	check(RoadAdvice.lifeline_room() == &"", "it has been where it was meant for")


func test_there_is_a_word_about_everything_that_kills() -> void:
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var id: String = file.get_basename()
		if id in ["training_dummy", "baker_maeve", "hollow_foreman_old"]:
			continue
		for locale: String in ["en", "vi"]:
			var text: String = TranslationServer.get_translation_object(locale).get_message(StringName("ADVICE_" + id.to_upper()))
			check(text != "" and text.length() <= 120, "%s %s (%d)" % [id, locale, text.length()])
