class_name MainMenu
extends Control
## Main menu: Continue (only with a valid save), New Game (asks before overwriting), Settings, Quit.
## Shows one line when the save could not be read. All text is translation keys.

signal continue_requested
## The player has also chosen a level by now: chosen_difficulty.
signal new_game_requested
signal quit_requested
signal settings_requested
signal achievements_requested
## Watch the playtest bot play (only in builds that carry it).
signal watch_requested

const LOGOS: Dictionary[String, Texture2D] = {
	"en": preload("res://assets/ui/menu/ui_logo_en.png"), "vi": preload("res://assets/ui/menu/ui_logo_vi.png"),
}

@onready var _logo: TextureRect = %Logo
@onready var _backdrop: MenuBackdrop = %Backdrop
@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _achievements_button: Button = %AchievementsButton
@onready var _quit_button: Button = %QuitButton
@onready var _watch_button: Button = %WatchBotButton
@onready var _error_label: Label = %ErrorLabel
@onready var _buttons: Control = %Buttons
@onready var _confirm: Control = %Confirm
@onready var _confirm_yes: Button = %ConfirmYes
@onready var _confirm_no: Button = %ConfirmNo


var chosen_difficulty: int = Difficulty.Level.NORMAL

var _difficulty: DifficultyChoice = null
## Where the log is, when the game before this one was not closed properly.
var _log_path: String = ""


func _ready() -> void:
	_show_name()
	_difficulty = DifficultyChoice.new()
	_confirm.add_sibling(_difficulty)
	_difficulty.chosen.connect(_on_difficulty_chosen)
	_difficulty.cancelled.connect(_on_choice_cancelled)
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(func() -> void: settings_requested.emit())
	_achievements_button.pressed.connect(func() -> void: achievements_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())
	_watch_button.pressed.connect(func() -> void: watch_requested.emit())
	_confirm_yes.pressed.connect(_on_confirm_yes)
	_confirm_no.pressed.connect(_close_confirm)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_name()
		_show_error()


## The name of the game is a picture, one for each language.
func _show_name() -> void:
	_logo.texture = LOGOS.get(TranslationServer.get_locale().left(2), LOGOS["en"])


func _input(event: InputEvent) -> void:
	if _confirm.is_visible_in_tree() and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_choice_cancelled()


## Re-checks the save (a bad file is moved to .bak here) and shows the menu.
func open() -> void:
	var has_valid_save: bool = SaveManager.check_save()
	_continue_button.visible = has_valid_save
	_show_error()
	_close_confirm()
	_backdrop.far_fires = are_far_fires_lit()
	show()
	(_continue_button if has_valid_save else _new_game_button).grab_focus()


## D7: said on the first menu after a crash; a save that needs attention is told before it.
func tell_closed_badly(log_path: String) -> void:
	_log_path = log_path


func _show_error() -> void:
	var text: String = tr(SaveManager.last_error_key) if SaveManager.last_error_key != &"" else ""
	_error_label.text = text % SaveManager.last_error_args if not SaveManager.last_error_args.is_empty() else text
	if text == "" and _log_path != "":
		_error_label.text = tr(&"MENU_CLOSED_BADLY") % _log_path
	_error_label.visible = _error_label.text != ""


## D6: other hearths burn on the hills for whoever has seen the end. The demo knows nothing of it.
func are_far_fires_lit() -> bool:
	if GameState.is_demo_build():
		return false
	var save: Dictionary = (SaveManager.read_save()["data"] as Dictionary).get("game_state", {})
	return (save.get("world_flags", {}) as Dictionary).has(String(Ending.DONE_FLAG))


func close() -> void:
	_log_path = ""
	hide()


func is_open() -> bool:
	return visible


## The button that opens the bot watch mode (main.gd: debug builds with tests/bot/ inside).
func offer_watch(offered: bool) -> void:
	_watch_button.visible = offered


## Called by the settings menu when it closes.
func focus_settings_button() -> void:
	_settings_button.grab_focus()


func focus_achievements_button() -> void:
	_achievements_button.grab_focus()


func is_confirm_open() -> bool:
	return _confirm.visible


func _on_continue_pressed() -> void:
	continue_requested.emit()


func _on_new_game_pressed() -> void:
	if SaveManager.has_save_file():
		_buttons.hide()
		_confirm.show()
		_confirm_no.grab_focus()
	else:
		_ask_difficulty()


func _on_confirm_yes() -> void:
	_ask_difficulty()


func _ask_difficulty() -> void:
	_confirm.hide()
	_buttons.hide()
	_difficulty.open()


func is_choosing_difficulty() -> bool:
	return _difficulty.visible


func _on_difficulty_chosen(level: int) -> void:
	chosen_difficulty = level
	_close_confirm()
	new_game_requested.emit()


func _on_choice_cancelled() -> void:
	_close_confirm()
	_new_game_button.grab_focus()


func _close_confirm() -> void:
	_confirm.hide()
	_difficulty.hide()
	_buttons.show()
