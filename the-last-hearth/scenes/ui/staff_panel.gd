class_name StaffPanel
extends Control
## The Hiring Board (Lô Nhân Viên): one row per applicant with their job, hire cost and daily wage;
## Hire / Dismiss. A line at the bottom sums the wages paid each morning. Pauses the world;
## Esc / Close closes it. Built in code (placeholder layout until VS-B).

const BUTTON_WIDTH: float = 104.0
const DIM_TEXT: Color = Color(1.0, 1.0, 1.0, 0.75)
const OFF_TEXT: Color = Color(1.0, 0.6, 0.45)

var _staff: Array[StaffData] = []
var _buttons: Array[Button] = []
var _details: Array[Label] = []
var _list: VBoxContainer = null
var _wage_label: Label = null
var _close_button: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_frame()
	hide()
	EventBus.staff_panel_requested.connect(open)
	EventBus.staff_changed.connect(_on_changed)
	EventBus.gold_changed.connect(_on_changed.unbind(1))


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
	var first: Button = null
	for button: Button in _buttons:
		if not button.disabled:
			first = button
			break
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


func get_staff_id(index: int) -> StringName:
	return _staff[index].id


func get_button_text(index: int) -> String:
	return _buttons[index].text


func get_detail_text(index: int) -> String:
	return _details[index].text


func get_wage_text() -> String:
	return _wage_label.text


func is_button_enabled(index: int) -> bool:
	return not _buttons[index].disabled


func press_button(index: int) -> void:
	if not _buttons[index].disabled:
		_buttons[index].pressed.emit()


func _on_changed() -> void:
	if visible:
		_build_rows()


func _build_frame() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.086, 0.078, 0.11, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Frame"
	frame.custom_minimum_size = Vector2(470, 0)
	center.add_child(frame)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	frame.add_child(rows)
	var title: Label = Label.new()
	title.text = "STAFF_BOARD_TITLE"
	rows.add_child(title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 6)
	rows.add_child(_list)
	_wage_label = Label.new()
	_wage_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_wage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_wage_label)
	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "HEARTH_CLOSE"
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_button.pressed.connect(close)
	rows.add_child(_close_button)
	PanelFit.wrap(self, frame, _list)


func _build_rows() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_staff.clear()
	_buttons.clear()
	_details.clear()
	for data: StaffData in GameState.STAFF_TABLE.staff:
		_staff.append(data)
		_list.add_child(_make_row(data))
	_wage_label.text = tr(&"STAFF_WAGE_TOTAL") % GameState.staff.total_wage(GameState.STAFF_TABLE)


func _make_row(data: StaffData) -> Control:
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
	row.add_child(button)
	for node: Control in [name_label, detail, button]:
		node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text = "%s · %s" % [tr(data.name_key), tr(data.role_key)]
	detail.text = "%s\n%s" % [tr(data.intro_key), effect_text(data)]
	if GameState.staff.is_hired(data.id):
		if not GameState.staff.is_working(data.id):
			name_label.text += " · " + tr(&"STAFF_OFF_TODAY")
			name_label.modulate = OFF_TEXT
		button.text = tr(&"STAFF_DISMISS") % data.wage
		button.pressed.connect(_on_dismiss_pressed.bind(data))
	else:
		button.text = tr(&"STAFF_HIRE") % [data.hire_cost, data.wage]
		button.disabled = GameState.get_hire_block(data) != GameState.HIRE_OK
		button.pressed.connect(_on_hire_pressed.bind(data))
	_buttons.append(button)
	_details.append(detail)
	return row


## The job's effect line with its numbers.
func effect_text(data: StaffData) -> String:
	match data.role:
		StaffData.Role.COOK:
			return tr(data.effect_key) % [data.cook_per_day, roundi((1.0 - data.cook_time_factor) * 100.0)]
		StaffData.Role.SERVER:
			return tr(data.effect_key) % data.tip
		_:
			return tr(data.effect_key) % StaffWork.describe(GameState, _delivery_preview(data))


func _delivery_preview(data: StaffData) -> Dictionary[ItemData, int]:
	var items: Dictionary[ItemData, int] = {}
	var lines: Array[RecipeIngredient] = data.deliveries.duplicate()
	if GameState.is_area_id_unlocked(GameState.FOREST_AREA):
		lines.append_array(data.forest_deliveries)
	for line: RecipeIngredient in lines:
		items[line.item] = items.get(line.item, 0) + line.count
	return items


func _on_hire_pressed(data: StaffData) -> void:
	GameState.hire_staff(data)


func _on_dismiss_pressed(data: StaffData) -> void:
	GameState.dismiss_staff(data)
