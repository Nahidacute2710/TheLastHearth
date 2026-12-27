class_name DemoEndScreen
extends Control
## S5: "End of the demo" screen. Opens by itself once (story flag `demo_end_seen`) when, with nothing
## else open, GameState.should_show_demo_end() is true. C4: that is right after the Foreman's roar at
## the stairs of 2-13 (in the mine). Thanks, days and play time, a wishlist line (placeholder).
## "Keep playing" or Esc closes it and the game goes on. Pauses the world while open.

@onready var _summary: Label = %Summary
@onready var _copy_button: Button = %CopyButton
@onready var _keep_playing_button: Button = %KeepPlayingButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_keep_playing_button.pressed.connect(close)
	_copy_button.pressed.connect(_on_copy_pressed)


func _process(_delta: float) -> void:
	if visible or get_tree().paused or SceneRouter.is_transitioning():
		return
	if SceneRouter.get_current_level() != null and GameState.should_show_demo_end():
		open()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh()


func open() -> void:
	GameState.set_flag(GameState.DEMO_END_FLAG)
	_copy_button.text = "DEMO_END_COPY"
	_refresh()
	show()
	get_tree().paused = true
	_keep_playing_button.grab_focus()
	EventBus.sfx_requested.emit(&"hearth_kindle")
	if SceneRouter.current_level_id == SceneRouter.TAVERN:
		SaveManager.save_game()  # mid-run states are never saved; the flags go with the next save


func close() -> void:
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_summary_text() -> String:
	return _summary.text


## D6: for a playtester to paste into a message. It goes to the clipboard and nowhere else.
func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(RunSummary.text())
	_copy_button.text = "DEMO_END_COPIED"
	EventBus.sfx_requested.emit(&"ui_click")


func _refresh() -> void:
	_summary.text = tr(&"DEMO_END_SUMMARY").format({
		"days": GameState.day,
		"time": GameState.format_play_time(GameState.play_time),
	})
