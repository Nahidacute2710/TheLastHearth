extends RefCounted
## Base for headless tests. Provides checks, waits and helpers to boot Main.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const _ACTIONS: Array[StringName] = [
	&"movement_up", &"movement_down", &"movement_left", &"movement_right",
	&"interact", &"attack", &"dodge", &"inventory", &"pause",
]

var tree: SceneTree = null
var failures: Array[String] = []
## Engine errors a test provokes on purpose (substring match). Anything else logged fails the test.
var allowed_errors: PackedStringArray = []
var main: Node = null


const TEST_SAVE_DIR: String = "user://test_saves/"


func before_each() -> void:
	tree.root.get_node("GameState").call("start_new_game")
	var saves: Node = tree.root.get_node("SaveManager")
	saves.set("save_dir", TEST_SAVE_DIR)
	saves.set("settings_dir", TEST_SAVE_DIR)
	saves.call("delete_save")
	_remove_test_file(saves.call("get_settings_path"))
	_remove_test_file(saves.call("get_backup_path"))
	_remove_test_file(TEST_SAVE_DIR + "achievements.json")
	(load("res://scripts/save/achievements.gd") as GDScript).call("forget")
	# D7: guests sit in their places at once; test_living_tavern.gd lets them walk.
	(load("res://scenes/tavern/guest_visit.gd") as GDScript).set("on_foot", false)


func after_each() -> void:
	for action: StringName in _ACTIONS:
		Input.action_release(action)
	# C5: a test that drove the game with simulated input (the bot) must not leave any action held.
	for action: StringName in InputMap.get_actions():
		if not String(action).begins_with("ui_"):
			Input.action_release(action)
	tree.paused = false
	Engine.time_scale = 1.0
	if main != null:
		main.queue_free()
		main = null
	var saves: Node = tree.root.get_node("SaveManager")
	saves.call("reset_settings")
	TranslationServer.set_locale("en")
	saves.call("delete_save")
	_remove_test_file(saves.call("get_settings_path"))
	_remove_test_file(saves.call("get_backup_path"))
	_remove_test_file(TEST_SAVE_DIR + "achievements.json")
	(load("res://scripts/save/achievements.gd") as GDScript).call("forget")
	await tree.process_frame
	await tree.process_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])


func wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func wait_physics(frames: int) -> void:
	for i: int in frames:
		await tree.physics_frame


## Boots Main, starts a new game (tavern) and waits for the fade-in to finish.
func start_main() -> Node:
	InputGlyphs.using_gamepad = false
	await _drop_main()
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	tree.root.add_child(main)
	main.call("start_new_game")
	await wait(0.4)
	return main


## A test that boots Main again (a loop over weapons) must not leave the first one running behind it.
func _drop_main() -> void:
	if main == null or not is_instance_valid(main):
		return
	main.queue_free()
	main = null
	await tree.process_frame


## Boots Main and stays on the main menu.
func boot_to_menu() -> Node:
	InputGlyphs.using_gamepad = false
	await _drop_main()
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	return main


## D5: New Game asks for the difficulty; tests play on Normal.
func press_normal() -> void:
	(main.find_child("Level%d" % Difficulty.Level.NORMAL, true, false) as Button).pressed.emit()


func router() -> Node:
	return tree.root.get_node("SceneRouter")


func level() -> Node2D:
	return router().call("get_current_level") as Node2D


## D1: Mine rooms shut their doors and wake everyone in them; tests that set up one creature at a
## time switch that off.
func no_room_lock() -> void:
	var mine: FixedDungeon = level() as FixedDungeon
	if mine != null and mine.room_lock != null:
		mine.room_lock.process_mode = Node.PROCESS_MODE_DISABLED


func player() -> CharacterBody2D:
	var current: Node2D = level()
	return current.find_child("Player", true, false) as CharacterBody2D if current != null else null


func node_count() -> int:
	return tree.get_node_count()


## Sends a press + release of an input action through the normal input pipeline.
func tap(action: StringName) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await tree.process_frame
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await tree.process_frame


## With the stove's CookPanel open, presses Cook on row `index` (0 = Mushroom Stew).
func cook_in_panel(index: int = 0) -> void:
	var panel: Node = main.find_child("CookPanel", true, false)
	check(panel.call("is_open"), "cook panel is open")
	panel.call("press_cook", index)
	await tree.process_frame


## S1: the open DialogueBox (null when Main is not loaded).
func dialogue_box() -> Node:
	return main.find_child("DialogueBox", true, false) if main != null else null


## With a customer's dialogue open (after interact): picks "serve" (choice 1) and reads to the end.
## Closes the dialogue anyway when serving is greyed out.
## B0: with the wanted dish and nothing new to say, E already served it (quick serve, no dialogue).
func serve_in_dialogue() -> void:
	var box: Node = dialogue_box()
	if not box.call("is_open"):
		return
	box.call("reveal")
	box.call("choose", 0)
	box.call("reveal")
	box.call("advance")
	if box.call("is_open"):
		box.call("skip")
	await tree.process_frame


func hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await wait(seconds)
	Input.action_release(action)


func _remove_test_file(path: String) -> void:
	for ending: String in ["", ".tmp", ".old1", ".old2"]:  # SafeFile's copies too
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)


func write_save_text(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(TEST_SAVE_DIR)
	var file: FileAccess = FileAccess.open(tree.root.get_node("SaveManager").call("get_save_path"), FileAccess.WRITE)
	file.store_string(text)
	file.close()


## D2.1: until the boss's last scene is over and what he left lies there.
func see_ending() -> void:
	for i: int in 200:
		if not bool(level().call("in_ending")):
			break
		await wait(0.1)
	await wait_physics(2)


## D2: the last blow. A boss who is a person falls to his knees first and has to be lit.
func finish(enemy: Enemy) -> void:
	enemy.get_health().take_damage(99999)
	await wait_physics(2)
	if is_instance_valid(enemy) and enemy.kneeling:
		enemy.relit(player() as Player)
