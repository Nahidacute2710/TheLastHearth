extends "res://tests/test_case.gd"
## D7 part 4: Alt+Tab, a small or huge window, another language, a gamepad that comes off: in every place
## of the game, in the middle of a fight, the game waits and then goes on where it was.

const LATE_SAVE: String = "res://tests/fixtures/saves/film_late.json"
const PLACES: Array[StringName] = [&"tavern", &"dungeon", &"forest", &"ruins", &"cellar", &"test_room"]
const WINDOWS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(3440, 1440), Vector2i(800, 600), Vector2i(320, 200), Vector2i(1, 1), Vector2i(1280, 720)]


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _late_game() -> void:
	write_save_text(FileAccess.get_file_as_string(LATE_SAVE))
	await boot_to_menu()
	main.call("continue_game")
	await wait(0.4)


func _pause() -> PauseMenu:
	return main.get_node("%PauseMenu") as PauseMenu


func _go(place: StringName) -> void:
	if router().get("current_level_id") == place:
		return
	router().call("go_to", place, &"default")
	await wait(0.9)
	check_eq(router().get("current_level_id"), place, "got to %s" % place)


## Where everybody and everything that moves stands.
func _still_picture() -> Dictionary:
	var out: Dictionary = {}
	for node: Node in level().find_children("*", "Node2D", true, false):
		if node is CharacterBody2D or node is Area2D or node is AnimatedSprite2D:
			out[node.get_path()] = [(node as Node2D).global_position, (node as AnimatedSprite2D).frame if node is AnimatedSprite2D else 0]
	return out


func _texts() -> PackedStringArray:
	var out: PackedStringArray = []
	for node: Node in main.find_children("*", "Control", true, false):
		if (node as Control).is_visible_in_tree() and (node is Label or node is Button):
			var text: String = str(node.get(&"text"))
			out.append(tr(text) if (node as Node).can_auto_translate() else text)
	out.sort()
	return out


func test_every_place_waits_and_goes_on() -> void:
	await _late_game()
	for place: StringName in PLACES:
		await _go(place)
		player().call("get_health").call("set_max_health", 500) if player().call("get_health").has_method("set_max_health") else null
		Input.action_press(&"movement_right")
		await wait(0.5)
		# Alt+Tab.
		main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await tree.process_frame
		check(tree.paused and _pause().visible, "%s: waits" % place)
		if not tree.paused:
			continue
		await wait(0.1)
		var before: Dictionary = _still_picture()
		await wait(0.5)
		check_eq(_still_picture(), before, "%s: nothing moves meanwhile" % place)
		# Every kind of window, and the other language, while it waits.
		for size: Vector2i in WINDOWS:
			tree.root.size = size
			await tree.process_frame
			await tree.process_frame
			_saves().call("set_locale", "vi" if size.x % 3 == 0 else "en")
		check_eq(tree.root.content_scale_size, ScreenFit.WIDE, "%s: the usual view again (window %s)" % [place, tree.root.size])
		var day: int = int(tree.root.get_node("GameState").get("day"))
		var where: Vector2 = player().global_position
		main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		_pause().close()
		Input.action_release(&"movement_right")
		await wait(0.2)
		check(not tree.paused and player().global_position.distance_to(where) < 40.0, "%s: goes on where it was" % place)
		check_eq(tree.root.get_node("GameState").get("day"), day, "%s: same day" % place)
		await wait(0.2)


func test_the_gamepad_comes_off_in_a_fight() -> void:
	await _late_game()
	await _go(&"test_room")
	InputGlyphs.using_gamepad = true
	Input.action_press(&"movement_left")
	Input.action_press(&"guard")
	await wait_physics(3)
	Input.joy_connection_changed.emit(0, false)
	await tree.process_frame
	check(tree.paused and _pause().visible, "the game waits")
	check(_pause().get_reason().contains("gamepad"), "and says why: %s" % _pause().get_reason())
	check(not InputGlyphs.using_gamepad, "the labels show the keyboard")
	check(not Input.is_action_pressed(&"movement_left") and not Input.is_action_pressed(&"guard"), "nothing stays pressed")
	Input.joy_connection_changed.emit(0, true)
	await tree.process_frame
	check(tree.paused, "plugging it in again does not start the fight by itself")
	_pause().close()
	await wait(0.2)
	check(not tree.paused, "and on")
	_pause().open()
	check_eq(_pause().get_reason(), "", "the reason is gone the next time")
	_pause().close()
	# Somebody who plays with the keyboard is left in peace.
	Input.joy_connection_changed.emit(0, false)
	await tree.process_frame
	check(not tree.paused, "a pad nobody used")


func test_the_window_is_left_while_the_levels_change() -> void:
	await _late_game()
	router().call("go_to", &"dungeon", &"default")
	await wait(0.1)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not tree.paused, "nothing to pause yet")
	await wait(0.8)
	check(tree.paused and _pause().visible, "waits as soon as she is there")
	_pause().close()
	router().call("go_to", &"tavern", &"default")
	await wait(0.1)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait(0.8)
	check(not tree.paused, "back before it was over: no pause")


## Words that were put together in one language must follow when the player takes the other one.
func test_the_language_can_change_in_the_middle_of_a_game() -> void:
	for place: StringName in [&"tavern", &"dungeon"]:
		for paused: bool in [false, true]:
			var seen: Array[PackedStringArray] = []
			for first: String in ["vi", "en"]:
				await _late_game()
				_saves().call("set_locale", first)
				await _go(place)
				await wait(6.0)  # the notes of the arrival are gone
				if paused:
					_pause().open()
				_saves().call("set_locale", "vi")
				await wait(0.3)
				seen.append(_texts())
				if paused:
					_pause().close()
			var odd: Array = Array(seen[1]).filter(func(text: String) -> bool: return not seen[0].has(text) and not text.is_empty() and not text.contains(":") and not text.begins_with("\""))  # a line she just said may finish
			check(odd.is_empty(), "%s%s: still in the other language: %s" % [place, " (menu)" if paused else "", odd])


func test_the_window_shrinks_during_the_last_scene_and_the_talk() -> void:
	await _late_game()
	EventBus.dialogue_requested.emit(load("res://data/dialogue/intro.tres"), {}, Callable())
	await wait(0.2)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await tree.process_frame
	check(tree.paused and not _pause().visible, "a talk already waits: no menu over it")
	for size: Vector2i in WINDOWS:
		tree.root.size = size
		_saves().call("set_locale", "vi" if size.x % 3 == 0 else "en")
		await tree.process_frame
	EventBus.ending_requested.emit()
	await wait(0.5)
	for size: Vector2i in WINDOWS:
		tree.root.size = size
		await tree.process_frame
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	main.call("return_to_menu")
	await wait(0.2)
	check((main.get_node("%MainMenu") as MainMenu).visible and not tree.paused, "home from anywhere")
