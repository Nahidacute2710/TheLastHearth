class_name NameWallPanel
extends Control
## D1: reading the Name Wall. The names of the lost with where they are now, and how many
## nameless people Maren has relit. Pauses the world; Esc or Close closes it.

var _close_button: Button = null
var _names: VBoxContainer = null
var _count: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.086, 0.078, 0.11, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Frame"
	center.add_child(frame)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	frame.add_child(rows)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override(&"separation", 6)
	rows.add_child(texts)
	texts.add_child(_label("NAME_WALL_TITLE", Color(1.0, 0.8, 0.4)))
	texts.add_child(_label("NAME_WALL_BODY", Color.WHITE))
	_names = VBoxContainer.new()
	_names.add_theme_constant_override(&"separation", 3)
	texts.add_child(_names)
	_count = _label("", Color(1.0, 0.88, 0.62))
	texts.add_child(_count)
	_close_button = Button.new()
	_close_button.text = "HEARTH_CLOSE"
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_button.pressed.connect(close)
	rows.add_child(_close_button)
	PanelFit.wrap(self, frame, texts)
	hide()
	EventBus.name_wall_requested.connect(open)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	if visible or get_tree().paused:
		return
	_fill()
	show()
	get_tree().paused = true
	_close_button.grab_focus()


func close() -> void:
	if visible:
		hide()
		get_tree().paused = false


func is_open() -> bool:
	return visible


## Everything written on the wall (tests).
func get_text() -> String:
	var lines: PackedStringArray = []
	for child: Node in _names.get_children():
		lines.append((child as Label).text)
	lines.append(_count.text)
	return "\n".join(lines)


func _fill() -> void:
	for child: Node in _names.get_children():
		_names.remove_child(child)
		child.queue_free()
	for worker: WorkerData in WorkerDb.on_the_wall():
		var saved: bool = WorkerDb.is_saved(worker.id)
		var state: String = tr(StringName("NAME_WALL_%s" % String(worker.id).to_upper())) if saved else tr(&"NAME_WALL_MISSING")
		_names.add_child(_label("%s — %s" % [tr(worker.name_key), state], Color(1.0, 0.8, 0.42) if saved else Color(0.6, 0.66, 0.74)))
	if NameWall.page_count() > 0:
		_names.add_child(_label(tr(StringName("NAME_WALL_PAGES_%d" % NameWall.page_count())), Color(0.93, 0.9, 0.82)))
	_count.text = tr(&"NAME_WALL_COUNT") % NameWall.relit_count()


func _label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(400, 0)
	label.modulate = color
	return label
