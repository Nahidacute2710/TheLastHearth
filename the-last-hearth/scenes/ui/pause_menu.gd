class_name PauseMenu
extends Control
## Esc pause menu: Resume / Settings / Back to main menu. Uses get_tree().paused; this node runs while paused.
## While the settings menu is open this node is hidden but the game stays paused.
## Reads Esc in _unhandled_input, so an open inventory (which handles Esc in _input) closes first.

signal main_menu_requested
signal settings_requested
signal achievements_requested

@onready var _resume_button: Button = %ResumeButton
@onready var _settings_button: Button = %SettingsButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _play_time: Label = %PlayTime

var _difficulty_button: Button = null
var _achievements_button: Button = null
## Why the game stopped by itself, under the title (D7).
var _reason: Label = null


func _ready() -> void:
	hide()
	_reason = Label.new()
	_reason.name = "Reason"
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_time.add_sibling(_reason)
	_difficulty_button = Button.new()
	_difficulty_button.name = "DifficultyButton"
	_difficulty_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_difficulty_button.pressed.connect(_on_difficulty_pressed)
	_settings_button.add_sibling(_difficulty_button)
	_achievements_button = Button.new()
	_achievements_button.name = "AchievementsButton"
	_achievements_button.text = "ACH_TITLE"
	_achievements_button.pressed.connect(func() -> void: achievements_requested.emit())
	_difficulty_button.add_sibling(_achievements_button)
	_resume_button.pressed.connect(close)
	_settings_button.pressed.connect(func() -> void: settings_requested.emit())
	_main_menu_button.pressed.connect(_on_main_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()
		return
	if not event.is_action_pressed(&"pause") or event.is_echo():
		return
	if visible:
		get_viewport().set_input_as_handled()
		close()
	elif SceneRouter.get_current_level() != null and not SceneRouter.is_transitioning() and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open()


func open(reason: StringName = &"") -> void:
	_reason.text = reason
	_reason.visible = reason != &""
	refresh_play_time()
	_refresh_difficulty()
	show()
	get_tree().paused = true
	_resume_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


## S5: "Play time: 12:05" (this save).
func refresh_play_time() -> void:
	_play_time.text = tr(&"PAUSE_PLAY_TIME").format({"time": GameState.format_play_time(GameState.play_time)})


func get_play_time_text() -> String:
	return _play_time.text


## D5: Story → Normal → Hard, at once and at any time; saved with the game.
func _on_difficulty_pressed() -> void:
	GameState.set_difficulty(Difficulty.next(GameState.difficulty))
	_refresh_difficulty()


func _refresh_difficulty() -> void:
	_difficulty_button.text = tr(&"PAUSE_DIFFICULTY").format({"level": tr(Difficulty.NAME_KEYS[GameState.difficulty])})
	_difficulty_button.tooltip_text = Difficulty.TEXT_KEYS[GameState.difficulty]


func get_reason() -> String:
	return tr(_reason.text) if _reason.visible else ""


## The language can be changed from here (settings).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _difficulty_button != null:
		refresh_play_time()
		_refresh_difficulty()


func get_difficulty_text() -> String:
	return _difficulty_button.text


func is_open() -> bool:
	return visible


## Called by the settings menu when it closes.
func focus_settings_button() -> void:
	_settings_button.grab_focus()


func focus_achievements_button() -> void:
	_achievements_button.grab_focus()


func _on_main_menu_pressed() -> void:
	hide()
	main_menu_requested.emit()
