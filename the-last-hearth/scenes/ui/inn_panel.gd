class_name InnPanel
extends Control
## Guest rooms panel (R5), opened from the guest-room desk. One row per room: who stays and what
## they want. A lodger waiting for breakfast can be served from the stash (tip + affinity); a booked
## room pays rent next morning; a free room is taken by the next customer served.
## Pauses the world; Esc (pause) or Close closes it.

const BUTTON_WIDTH: float = 112.0
const DIM_TEXT: Color = Color(1.0, 1.0, 1.0, 0.75)

var _buttons: Array[Button] = []
var _details: Array[Label] = []

@onready var _list: VBoxContainer = %List
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.inn_panel_requested.connect(open)
	GameState.inn.changed.connect(_on_changed)
	GameState.stash.changed.connect(_on_changed)
	_close_button.pressed.connect(close)
	PanelFit.wrap(self, $Center/Frame as Control, _list)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_rows()


func open() -> void:
	if visible or get_tree().paused:
		return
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


func _on_changed() -> void:
	if visible:
		_build_rows()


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
	for i: int in GameState.inn.room_count():
		_list.add_child(_make_row(i))


func _make_row(index: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 0)
	var name_label: Label = Label.new()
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
	button.disabled = true
	row.add_child(button)
	for node: Control in [name_label, detail, button]:
		node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var guest: CustomerData = CustomerDB.get_customer(GameState.inn.get_guest(index))
	name_label.text = tr(&"INN_ROOM") % (index + 1)
	match GameState.inn.get_state(index):
		InnBook.RoomState.BREAKFAST:
			var dish: ItemData = guest.breakfast_item
			var have: int = GameState.stash.count_of(dish)
			name_label.text += " · " + tr(guest.name_key)
			detail.text = tr(&"INN_WANTS_BREAKFAST") % [tr(dish.name_key), have]
			button.text = tr(&"INN_SERVE_BREAKFAST")
			button.disabled = have <= 0
			button.pressed.connect(_on_serve_pressed.bind(index))
		InnBook.RoomState.BOOKED:
			name_label.text += " · " + tr(guest.name_key)
			detail.text = tr(&"INN_SLEEPING") % GameState.get_hearth_table().room_rent
			button.text = tr(&"INN_BOOKED")
		_:
			detail.text = tr(&"INN_FREE_DETAIL")
			button.text = tr(&"INN_FREE")
	_buttons.append(button)
	_details.append(detail)
	return row


func _on_serve_pressed(index: int) -> void:
	GameState.serve_breakfast(index)
