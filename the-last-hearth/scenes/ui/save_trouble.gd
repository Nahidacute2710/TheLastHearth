class_name SaveTrouble
extends CanvasLayer
## D7: tells the player when the game cannot be saved, and why. A plate at the top stays until a save
## works again (SaveManager keeps trying); leaving the inn or closing the window with the game unsaved
## asks first: try again, or go without.

const LAYER: int = 70
## Seconds the whole text stays before only the short line is left.
const WHOLE_FOR: float = 14.0

var _plate: TopNotice = TopNotice.new()
var _panel: PanelContainer = null
var _question: Label = null
var _again: Button = null
var _without: Button = null
var _then: Callable = Callable()


func _init() -> void:
	name = "SaveTrouble"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	add_child(_plate)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	_panel.add_child(column)
	_question = TopNotice.make_label()
	column.add_child(_question)
	_again = _button(column, "SAVE_TROUBLE_AGAIN", _on_again)
	_without = _button(column, "SAVE_TROUBLE_WITHOUT", _on_without)
	_again.focus_neighbor_top = _again.get_path_to(_without)
	_without.focus_neighbor_bottom = _without.get_path_to(_again)
	_panel.hide()
	EventBus.save_failed.connect(_on_save_failed)
	EventBus.game_saved.connect(_on_game_saved)


## The game could not be saved on the way out: `then` runs once it is, or when the player goes without.
func ask(then: Callable) -> void:
	_then = then
	_question.text = explain() + "\n\n" + tr(&"SAVE_TROUBLE_ASK")
	_plate.hide()
	_panel.show()
	_again.grab_focus()


func is_asking() -> bool:
	return _panel.visible


func is_warning() -> bool:
	return _plate.visible


func get_text() -> String:
	return _question.text if _panel.visible else _plate.get_text()


func get_again_button() -> Button:
	return _again


func get_without_button() -> Button:
	return _without


## Why, what is still safe, and where the files are.
static func explain() -> String:
	var why: StringName = &"SAVE_TROUBLE_FOLDER" if SaveManager.last_write_error in [ERR_FILE_CANT_OPEN, ERR_FILE_NO_PERMISSION, ERR_CANT_CREATE, ERR_FILE_NOT_FOUND, ERR_FILE_BAD_PATH] else &"SAVE_TROUBLE_DISK"
	return TranslationServer.translate(why) + "\n" + TranslationServer.translate(&"SAVE_TROUBLE_SAFE") % folder()


static func folder() -> String:
	return ProjectSettings.globalize_path(SaveManager.save_dir)


func _on_save_failed(_error: Error) -> void:
	if _panel.visible or _plate.visible:
		return
	_plate.say(explain(), WHOLE_FOR, tr(&"SAVE_TROUBLE_SHORT"))


func _on_game_saved() -> void:
	_plate.hide()


func _on_again() -> void:
	if SaveManager.save_game():
		_done()
		return
	_question.text = explain() + "\n\n" + tr(&"SAVE_TROUBLE_ASK")


func _on_without() -> void:
	_done()


func _done() -> void:
	_panel.hide()
	_plate.hide()
	var then: Callable = _then
	_then = Callable()
	if then.is_valid():
		then.call()


func _button(parent: Control, key: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button
