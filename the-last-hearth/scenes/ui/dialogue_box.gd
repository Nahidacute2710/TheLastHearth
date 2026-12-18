class_name DialogueBox
extends Control
## Dialogue box (S1) at the bottom of the screen, opened by EventBus.dialogue_requested.
## Speaker name, typewriter text, then either "click to continue" or 2-3 choice buttons.
## Click / E / Enter while the text types shows it all; once complete it goes on. Esc closes the
## whole dialogue (skip). Choices can call back the requester (`on_action`) and set story flags.
## Pauses the world while open.

## Typewriter speed 🧪.
const CHARS_PER_SECOND: float = 45.0

var _dialogue: DialogueData = null
var _args: Dictionary = {}
var _on_action: Callable = Callable()
var _index: int = -1
var _shown: float = 0.0
var _choices: Array[DialogueChoice] = []
var _buttons: Array[Button] = []

@onready var _speaker: Label = %Speaker
@onready var _text: Label = %Text
@onready var _choice_list: VBoxContainer = %Choices
@onready var _hint: Label = %Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.dialogue_requested.connect(open)
	EventBus.input_device_changed.connect(func(_pad: bool) -> void: _refresh_hint())
	_refresh_hint()


func _process(delta: float) -> void:
	if not visible or not is_typing():
		return
	_shown += delta * CHARS_PER_SECOND
	_text.visible_characters = int(_shown)
	if not is_typing():
		_on_text_complete()


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()
		return
	var click: bool = event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var key: bool = event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")
	if not click and not key:
		return
	if is_typing():
		get_viewport().set_input_as_handled()
		reveal()
	elif _choices.is_empty():
		get_viewport().set_input_as_handled()
		advance()
	# With choices on screen, clicks and Enter go to the buttons.


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_show_line(_index, false)


func open(dialogue: DialogueData, args: Dictionary = {}, on_action: Callable = Callable()) -> void:
	if visible or dialogue == null or dialogue.lines.is_empty():
		return
	_dialogue = dialogue
	_args = args
	_on_action = on_action
	show()
	get_tree().paused = true
	_show_line(0, true)


func is_open() -> bool:
	return visible


func get_dialogue_id() -> StringName:
	return _dialogue.id if _dialogue != null else &""


func get_line_index() -> int:
	return _index


func get_speaker_text() -> String:
	return _speaker.text if _speaker.visible else ""


## The whole text of the current line (also while it is still typing).
func get_text() -> String:
	return _text.text


func is_typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()


func get_choice_count() -> int:
	return _buttons.size() if not is_typing() else 0


func get_choice_text(index: int) -> String:
	return _buttons[index].text


func is_choice_enabled(index: int) -> bool:
	return not _buttons[index].disabled


## Shows the whole text of the current line at once.
func reveal() -> void:
	if is_typing():
		_text.visible_characters = -1
		_on_text_complete()


## Goes to the next line (lines without choices only).
func advance() -> void:
	if not visible or is_typing() or not _choices.is_empty():
		return
	var line: DialogueLine = _dialogue.lines[_index]
	if line.next == -2:
		_close(false)
	else:
		_goto(line.next if line.next >= 0 else _index + 1)


func choose(index: int) -> void:
	if index < 0 or index >= _buttons.size() or _buttons[index].disabled or is_typing():
		return
	var choice: DialogueChoice = _choices[index]
	GameState.set_flag(choice.set_flag)
	if choice.action != &"" and _on_action.is_valid():
		_on_action.call(choice.action)
	if not visible:
		return
	_goto(choice.next)


## Closes the dialogue now (Esc).
func skip() -> void:
	_close(true)


func _goto(index: int) -> void:
	if index < 0 or index >= _dialogue.lines.size():
		_close(false)
	else:
		_show_line(index, true)


func _show_line(index: int, restart: bool) -> void:
	_index = index
	var line: DialogueLine = _dialogue.lines[index]
	if restart:
		GameState.set_flag(line.set_flag)
	_speaker.visible = line.speaker_key != &""
	_speaker.text = tr(line.speaker_key).format(_args) if _speaker.visible else ""
	_text.text = tr(line.text_key).format(_args)
	_choices.clear()
	for choice: DialogueChoice in line.choices:
		if choice.requires_flag != &"" and not GameState.has_flag(choice.requires_flag):
			continue
		if choice.hidden_by_flag != &"" and GameState.has_flag(choice.hidden_by_flag):
			continue
		_choices.append(choice)
	_build_buttons()
	if restart:
		_shown = 0.0
		_text.visible_characters = 0
		_choice_list.hide()
		_hint.hide()
	else:
		_on_text_complete()


func _build_buttons() -> void:
	for child: Node in _choice_list.get_children():
		_choice_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	var disabled: Array = _args.get("disabled_actions", []) as Array
	for i: int in _choices.size():
		var button: Button = Button.new()
		button.theme_type_variation = &"CompactButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = "%d. %s" % [i + 1, tr(_choices[i].text_key).format(_args)]
		button.disabled = _choices[i].action != &"" and disabled.has(_choices[i].action)
		button.pressed.connect(choose.bind(i))
		_choice_list.add_child(button)
		_buttons.append(button)


func _on_text_complete() -> void:
	_text.visible_characters = -1
	_choice_list.visible = not _choices.is_empty()
	_hint.visible = _choices.is_empty()
	_refresh_hint()
	for button: Button in _buttons:
		if not button.disabled:
			button.grab_focus()
			return


func _close(skipped: bool) -> void:
	if not visible:
		return
	var id: StringName = get_dialogue_id()
	hide()
	get_tree().paused = false
	_dialogue = null
	_on_action = Callable()
	_index = -1
	EventBus.dialogue_finished.emit(id, skipped)


## P2: "E to continue · Esc to skip" with the buttons of the device in use.
func _refresh_hint() -> void:
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var next_key: String = InputGlyphs.label(&"interact")
	if not InputGlyphs.using_gamepad:
		next_key = tr(&"KEY_CLICK") + " / " + next_key
	var skip_key: String = InputGlyphs.label(&"pause") if not InputGlyphs.using_gamepad else InputGlyphs.label(&"ui_cancel")
	_hint.text = tr(&"DIALOGUE_HINT").format({"next": next_key, "skip": skip_key})
