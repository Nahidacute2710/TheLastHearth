class_name BlessingPanel
extends Control
## Whispers of the Flame panel (C4.2): up to 3 cards from a floor altar, each the whisper's name, its
## line of fire-speech and the plain effect; Rare cards have a gold edge. Choosing one keeps it for
## this run and uses the altar. Pauses the world; Esc / Close leaves without choosing (the altar
## stays lit).

const CARD_WIDTH: float = 136.0
const RARE_COLOR: Color = Color(1.0, 0.82, 0.35)
const FIT_COLOR: Color = Color(0.75, 0.95, 0.75)

var _choices: Array[BlessingData] = []
var _altar_key: String = ""
var _buttons: Array[Button] = []

@onready var _cards: HBoxContainer = %Cards
@onready var _close_button: Button = %CloseButton
@onready var _count: Label = %Count


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.blessing_altar_requested.connect(open)
	_close_button.pressed.connect(close)
	PanelFit.wrap(self, $Center/Frame as Control, $Center/Frame/Rows/Cards as Control)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_cards()


func open(altar_key: String, choices: Array[BlessingData]) -> void:
	if visible or get_tree().paused or choices.is_empty():
		return
	_altar_key = altar_key
	_choices = choices
	_build_cards()
	show()
	get_tree().paused = true
	_buttons[0].grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_choice_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for blessing: BlessingData in _choices:
		ids.append(blessing.id)
	return ids


func get_card_text(index: int) -> String:
	return _buttons[index].text if index >= 0 and index < _buttons.size() else ""


func is_card_rare(index: int) -> bool:
	return index >= 0 and index < _choices.size() and _choices[index].rarity == BlessingData.Rarity.RARE


func choose(index: int) -> void:
	if index >= 0 and index < _buttons.size():
		_buttons[index].pressed.emit()


func _build_cards() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_buttons.clear()
	for i: int in _choices.size():
		var blessing: BlessingData = _choices[i]
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(CARD_WIDTH, 96)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.theme_type_variation = &"CompactButton"
		button.text = "%s\n«%s»\n%s" % [tr(blessing.name_key), tr(blessing.whisper_key), tr(blessing.description_key)]
		if blessing.rarity == BlessingData.Rarity.RARE:
			button.add_theme_color_override(&"font_color", RARE_COLOR)
			button.add_theme_color_override(&"font_focus_color", RARE_COLOR)
		elif RunModifiers.fits_loadout(blessing):
			button.add_theme_color_override(&"font_color", FIT_COLOR)
		button.pressed.connect(_on_card_pressed.bind(i))
		_cards.add_child(button)
		_buttons.append(button)
	_count.text = tr(&"BLESSING_PANEL_COUNT") % [GameState.blessings.taken.size(), RunModifiers.MAX_PER_RUN]


func _on_card_pressed(index: int) -> void:
	var blessing: BlessingData = _choices[index]
	if GameState.take_blessing(blessing.id, _altar_key):
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.toast_requested.emit(tr(&"TOAST_BLESSING_TAKEN") % tr(blessing.name_key))
	close()
