class_name DifficultyChoice
extends VBoxContainer
## D5: the three levels under each other with one line of what they mean. Shown by the main menu before
## a new game. Normal has the focus, so one press starts the game as it always was.

signal chosen(level: int)
signal cancelled

const WIDTH: float = 300.0

var _buttons: Dictionary[int, Button] = {}
var _text: Label = null


func _ready() -> void:
	name = "DifficultyChoice"
	add_theme_constant_override(&"separation", 4)
	var title: Label = Label.new()
	title.text = "DIFFICULTY_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	for level: int in Difficulty.ORDER:
		var button: Button = Button.new()
		button.name = "Level%d" % level
		button.text = Difficulty.NAME_KEYS[level]
		button.custom_minimum_size = Vector2(140, 0)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(func() -> void: chosen.emit(level))
		button.focus_entered.connect(_explain.bind(level))
		button.mouse_entered.connect(_explain.bind(level))
		add_child(button)
		_buttons[level] = button
	_text = Label.new()
	_text.custom_minimum_size = Vector2(WIDTH, 44)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	hide()


func open() -> void:
	show()
	_buttons[Difficulty.Level.NORMAL].grab_focus()
	_explain(Difficulty.Level.NORMAL)


func get_button(level: int) -> Button:
	return _buttons[level]


func get_text() -> String:
	return tr(_text.text)


func _explain(level: int) -> void:
	_text.text = Difficulty.TEXT_KEYS[level]


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		cancelled.emit()
