extends Node
## Boot scene root. Lives for the whole game; SceneRouter swaps levels inside LevelRoot.
## Starts on the main menu. New Game / Continue load the tavern; the pause menu can return here.
## Closing the window (X) saves when in the tavern, never in the mine.

const INTRO: DialogueData = preload("res://data/dialogue/intro.tres")

## D3: watching the bot play. Debug builds only; the demo leaves tests/ out altogether.
const WATCH_SCRIPT: String = "res://tests/bot/watch/bot_watch.gd"
## Command line (after --): open the watch mode at once (xem_bot.bat).
const WATCH_ARGUMENT: String = "watch_bot"
const MEASURE_SCRIPT: String = "res://tests/bot/perf_probe.gd"
const MEASURE_ARGUMENT: String = "measure"

@onready var _level_root: Node2D = %LevelRoot
@onready var _main_menu: MainMenu = %MainMenu
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _ending: EndingStage = %EndingStage

## Tests turn this off so a simulated close request does not end the test run.
var quit_on_close: bool = true

var _achievements: AchievementsPanel = null
var _save_trouble: SaveTrouble = SaveTrouble.new()
var _error_log: ErrorLog = ErrorLog.new()
## The window lost focus while the levels were changing: pause as soon as there is something to pause.
var _pause_once_there: bool = false


func _ready() -> void:
	add_child(_error_log)
	var watcher: InputWatcher = InputWatcher.new()
	watcher.name = "InputWatcher"
	add_child(watcher)
	add_child(ScreenFit.new())
	add_child(_save_trouble)
	var art: ArtSwapper = ArtSwapper.new()
	art.name = "ArtSwapper"
	add_child(art)
	add_child(GlowEnvironment.new())
	var achievements: AchievementWatcher = AchievementWatcher.new()
	achievements.name = "AchievementWatcher"
	add_child(achievements)
	_achievements = AchievementsPanel.new()
	_achievements.name = "AchievementsPanel"
	_settings_menu.add_sibling(_achievements)
	_main_menu.achievements_requested.connect(func() -> void: _achievements.open(_main_menu))
	_pause_menu.achievements_requested.connect(func() -> void: _achievements.open(_pause_menu))
	_main_menu.continue_requested.connect(continue_game)
	_main_menu.new_game_requested.connect(func() -> void: start_new_game(true, _main_menu.chosen_difficulty))
	_ending.finished.connect(return_to_menu)  # D4: the credits end at the menu; Continue comes home
	EventBus.dialogue_finished.connect(_on_dialogue_finished)
	_main_menu.quit_requested.connect(_on_quit_requested)
	_pause_menu.main_menu_requested.connect(return_to_menu)
	_main_menu.settings_requested.connect(func() -> void: _settings_menu.open(_main_menu))
	_pause_menu.settings_requested.connect(func() -> void: _settings_menu.open(_pause_menu))
	Input.joy_connection_changed.connect(_on_pad_changed)
	get_tree().set_auto_accept_quit(false)
	SaveManager.load_settings()
	if _error_log.was_closed_badly():
		_main_menu.tell_closed_badly(_error_log.get_path_for_player())
	_main_menu.open()
	_main_menu.offer_watch(can_watch_bot())
	_main_menu.watch_requested.connect(watch_bot)
	if can_watch_bot() and OS.get_cmdline_user_args().has(WATCH_ARGUMENT):
		watch_bot.call_deferred()
	if can_watch_bot() and OS.get_cmdline_user_args().has(MEASURE_ARGUMENT):
		measure_frames()


## D6: writes how fast every visited room ran to user://perf.txt when the game closes
## (do_hieu_nang.bat). Debug builds only; whoever plays, a person or the bot.
func measure_frames() -> void:
	var probe: Node = (load(MEASURE_SCRIPT) as GDScript).new() as Node
	probe.name = &"PerfProbe"
	add_child(probe)
	probe.call(&"setup", {"perf": "100000"})


func can_watch_bot() -> bool:
	return OS.is_debug_build() and ResourceLoader.exists(WATCH_SCRIPT)


## Opens the bot watch mode over the menu. It keeps its own save folder and gives this one back.
func watch_bot() -> CanvasLayer:
	var watch: CanvasLayer = (load(WATCH_SCRIPT) as GDScript).new() as CanvasLayer
	watch.name = "BotWatch"
	get_tree().root.add_child(watch)
	watch.call(&"open", self)
	return watch


## Fresh session in the tavern. Overwrites the save right away (the menu asked first).
## S4: from the menu (`with_intro`) the short intro plays over the cold tavern; tests skip it.
func start_new_game(with_intro: bool = false, difficulty: int = Difficulty.Level.NORMAL) -> void:
	GameState.start_new_game()
	GameState.set_difficulty(difficulty)
	if not with_intro:
		GameState.mark_intro_seen(false)
	_main_menu.close()
	SceneRouter.start(_level_root, SceneRouter.TAVERN)
	SaveManager.save_game()
	if with_intro:
		play_intro.call_deferred()


## The New Game intro (dialogue): Maren arrives, reads the letter, lights the Hearth. Esc skips it.
func play_intro() -> void:
	EventBus.dialogue_requested.emit(INTRO, {}, Callable())


func _on_dialogue_finished(dialogue_id: StringName, _skipped: bool) -> void:
	if dialogue_id != INTRO.id:
		return
	GameState.mark_intro_seen(true)
	if SceneRouter.current_level_id == SceneRouter.TAVERN:
		SaveManager.save_game()


## Loads the save and enters the tavern at its spawn point. Back to the menu (with the error) on failure.
func continue_game() -> void:
	if SaveManager.load_game() != SaveManager.LoadResult.OK:
		_main_menu.open()
		return
	_main_menu.close()
	SceneRouter.start(_level_root, SceneRouter.TAVERN)
	if Ending.is_playing():
		_ending.play()  # the game was left in the middle of it


## From the pause menu. Saves only in the tavern; leaving from the mine loses the run.
func return_to_menu() -> void:
	_ending.stop()
	get_tree().paused = false
	if _leave_level_and_save_if_in_tavern():
		_main_menu.open()
	else:
		_save_trouble.ask(_main_menu.open)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_close_window()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause_for_focus_loss()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_pause_once_there = false


func _process(_delta: float) -> void:
	if _pause_once_there and not SceneRouter.is_transitioning():
		_pause_once_there = false
		pause_for_focus_loss()


## D7: the gamepad in use came off (cable, battery): nothing stays pressed, and the game waits.
func _on_pad_changed(_device: int, connected: bool) -> void:
	if connected or not Input.get_connected_joypads().is_empty():
		return
	for action: StringName in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)
	if not InputGlyphs.using_gamepad:
		return
	InputGlyphs.using_gamepad = false
	EventBus.input_device_changed.emit(false)
	if _can_pause():
		_pause_menu.open(&"PAUSE_PAD_LOST")


func _can_pause() -> bool:
	return SceneRouter.get_current_level() != null and not SceneRouter.is_transitioning() and not get_tree().paused


## The X of the window. A game that cannot be saved is not thrown away without a word (D7).
func _close_window() -> void:
	_ending.stop()
	if not _leave_level_and_save_if_in_tavern() and quit_on_close:
		_save_trouble.ask(get_tree().quit)
	elif quit_on_close:
		get_tree().quit()


## P3: the window lost focus (alt-tab): open the pause menu when the setting is on and the game is
## being played (not already paused, no menu or transition). True when it paused.
func pause_for_focus_loss() -> bool:
	if not SaveManager.settings.pause_on_focus_loss:
		return false
	_pause_once_there = SceneRouter.is_transitioning()
	if not _can_pause():
		return false
	_pause_menu.open()
	return true


func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)


## Unload first: a pot still cooking finishes when the tavern leaves the tree, so the save includes it.
## Leaving from the mine saves nothing (the run is lost). False: there was something to save and it failed.
func _leave_level_and_save_if_in_tavern() -> bool:
	var in_tavern: bool = SceneRouter.current_level_id == SceneRouter.TAVERN
	SceneRouter.unload()
	return SaveManager.save_game() if in_tavern else true


## The bot watch mode is over: nothing of its game stays (GameState was wiped by the caller).
func back_from_watch() -> void:
	get_tree().paused = false
	SceneRouter.unload()


func show_menu() -> void:
	_main_menu.open()


func hide_menu() -> void:
	_main_menu.close()


func _on_quit_requested() -> void:
	get_tree().quit()
