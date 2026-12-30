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


func _ready() -> void:
	var watcher: InputWatcher = InputWatcher.new()
	watcher.name = "InputWatcher"
	add_child(watcher)
	add_child(ScreenFit.new())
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
	get_tree().set_auto_accept_quit(false)
	SaveManager.load_settings()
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
	_leave_level_and_save_if_in_tavern()
	_main_menu.open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_ending.stop()
		_leave_level_and_save_if_in_tavern()
		if quit_on_close:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause_for_focus_loss()


## P3: the window lost focus (alt-tab): open the pause menu when the setting is on and the game is
## being played (not already paused, no menu or transition). True when it paused.
func pause_for_focus_loss() -> bool:
	if not SaveManager.settings.pause_on_focus_loss or get_tree().paused:
		return false
	if SceneRouter.get_current_level() == null or SceneRouter.is_transitioning() or _pause_menu.visible:
		return false
	_pause_menu.open()
	return true


func _exit_tree() -> void:
	get_tree().set_auto_accept_quit(true)


## Unload first: a pot still cooking finishes when the tavern leaves the tree, so the save includes it.
## Leaving from the mine saves nothing (the run is lost).
func _leave_level_and_save_if_in_tavern() -> void:
	var in_tavern: bool = SceneRouter.current_level_id == SceneRouter.TAVERN
	SceneRouter.unload()
	if in_tavern:
		SaveManager.save_game()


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
