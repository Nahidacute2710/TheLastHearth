extends "res://tests/test_case.gd"
## D5: the tavern in the evening (TavernNight, TavernDayNight): dark panes, brighter lamps, its own music.


func _gs() -> Node:
	return tree.root.get_node("GameState")


func _light() -> TavernDayNight:
	return level().find_child("DayNight", true, false) as TavernDayNight


## Serves everybody of today without playing it.
func _serve_everyone() -> void:
	for guest: Node in tree.get_nodes_in_group(&"tavern_customers"):
		(guest as Node2D).visible = false
	(_gs().get("customer_served_day") as Dictionary)[&"weary_traveler"] = _gs().get("day")


func test_evening_falls_when_the_last_guest_is_served_and_lifts_the_next_day() -> void:
	await start_main()
	await wait(0.5)
	var light: TavernDayNight = _light()
	var flame: float = light._flames[0].energy
	check_eq(light.share, 0.0, "day at first")
	_serve_everyone()
	await wait(1.5)
	check(light.share > 0.0 and light.share < 1.0, "it glides over (%.2f)" % light.share)
	await wait(TavernDayNight.FALLS_IN)
	check(light.is_dark(), "evening")
	check(light._flames[0].energy > flame * 1.4, "the lamps burn brighter")
	check(SceneLight.current.room_ambient.get_luminance() < TavernDayNight.room_light(GameState.hearth_level, 0.0).get_luminance() - 0.1, "the room is darker")
	check_eq((main.get_node("Music") as MusicDirector).get_playing(), &"tavern_night", "and has its evening music")
	check(level().find_child("DayNight", true, false).find_children("*", "CollisionObject2D", true, false).is_empty(), "nothing to bump into")
	# Left for the menu and continued on the same day: evening at once.
	main.call("return_to_menu")
	await wait(0.8)
	main.call("continue_game")
	await wait(0.4)
	check(_light().is_dark(), "still evening after loading")
	# A trip down takes the night: a new day when she comes back.
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check_eq(_light().share, 0.0, "a new day")
	check((main.find_child("DayGoldDisplay", true, false) as Control).visible, "HUD is there")


func test_the_credits_name_music_instruments_and_sounds() -> void:
	for locale: String in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		var all: String = ""
		for key: StringName in EndingScenes.CREDITS:
			check(tr(key) != String(key), "%s in %s" % [key, locale])
			all += tr(key)
		check(all.contains("FluidR3 GM") and all.contains("Frank Wen") and all.contains("MIT"), "the instruments are credited (%s)" % locale)
		check(all.contains("Godot") and all.contains("Galmuri"), "so are engine and typeface")
	TranslationServer.set_locale("en")
