class_name MapPanel
extends Control
## Map board panel (R0): one row per area with its name, a line of text and a button. "Set out"
## for open areas; locked areas show how to open them, areas without a level show "not open yet".
## Choosing an area packs what it needs (AreaData.pack_ember_coal) and goes there.
## C4.1: only areas Maren knows are listed (unlocked ones); the Ruins and a still-locked Ash Forest
## are not shown at all.
## Pauses the world; Esc (pause) or Close closes it.

const BUTTON_WIDTH: float = 112.0
const DIM_TEXT: Color = Color(1.0, 1.0, 1.0, 0.75)

var _areas: Array[AreaData] = []
var _buttons: Array[Button] = []
var _details: Array[Label] = []

@onready var _list: VBoxContainer = %List
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.map_board_requested.connect(open)
	_close_button.pressed.connect(close)
	PanelFit.wrap(self, $Center/Frame as Control, _list)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_rows()


func open(areas: Array[AreaData]) -> void:
	if visible or get_tree().paused:
		return
	_areas = []
	for area: AreaData in areas:
		if GameState.is_area_unlocked(area):
			_areas.append(area)
	_build_rows()
	show()
	get_tree().paused = true
	var first: Button = _first_enabled_button()
	(first if first != null else _close_button).grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_row_count() -> int:
	return _buttons.size()


func get_button_text(index: int) -> String:
	return _buttons[index].text


func get_detail_text(index: int) -> String:
	return _details[index].text


func is_button_enabled(index: int) -> bool:
	return not _buttons[index].disabled


func press_button(index: int) -> void:
	if not _buttons[index].disabled:
		_buttons[index].pressed.emit()


## Open areas can be chosen: unlocked and with a level to go to.
static func is_open_area(area: AreaData) -> bool:
	return GameState.is_area_unlocked(area) and SceneRouter.has_level(area.level_id)


func _first_enabled_button() -> Button:
	for button: Button in _buttons:
		if not button.disabled:
			return button
	return null


func _build_rows() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_details.clear()
	for area: AreaData in _areas:
		_list.add_child(_make_row(area))


func _make_row(area: AreaData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 0)
	var name_label: Label = Label.new()
	name_label.text = tr(area.name_key)
	text.add_child(name_label)
	var detail: Label = Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.modulate = DIM_TEXT
	text.add_child(detail)
	row.add_child(text)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.theme_type_variation = &"CompactButton"
	button.pressed.connect(_on_go_pressed.bind(area))
	row.add_child(button)
	for node: Control in [name_label, detail, button]:
		node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if is_open_area(area):
		detail.text = tr(area.description_key)
		button.text = tr(&"MAP_BOARD_GO")
	elif not GameState.is_area_unlocked(area) and area.locked_hint_key != &"":
		detail.text = tr(area.locked_hint_key)
		button.text = tr(&"MAP_BOARD_LOCKED")
		button.disabled = true
	else:
		detail.text = tr(area.description_key)
		button.text = tr(&"MAP_BOARD_NOT_OPEN")
		button.disabled = true
	_buttons.append(button)
	_details.append(detail)
	return row


func _on_go_pressed(area: AreaData) -> void:
	if not is_open_area(area):
		return
	close()
	GameState.pack_for_area(area)
	EventBus.sfx_requested.emit(&"pickup")
	SceneRouter.go_to(area.level_id, &"entrance")
