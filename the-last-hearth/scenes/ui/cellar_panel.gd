class_name CellarPanel
extends Control
## C6.5: what Maren sees at the crack under the cellar stairs, and that area 4 is not open yet.
## Pauses the world; Esc or Close closes it. Built in code like StaffPanel.

var _close_button: Button = null
var _body: Label = null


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
	frame.custom_minimum_size = Vector2(400, 0)
	center.add_child(frame)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 8)
	frame.add_child(rows)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override(&"separation", 8)
	rows.add_child(texts)
	for key: String in ["CELLAR_TITLE", "CELLAR_BODY", "CELLAR_CLOSED"]:
		var label: Label = Label.new()
		label.text = key
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(380, 0)
		if key != "CELLAR_BODY":
			label.modulate = Color(1.0, 0.8, 0.4)
		else:
			_body = label
		texts.add_child(label)
	_close_button = Button.new()
	_close_button.text = "HEARTH_CLOSE"
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_button.pressed.connect(close)
	rows.add_child(_close_button)
	PanelFit.wrap(self, frame, texts)
	hide()
	EventBus.cellar_panel_requested.connect(open)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	if visible or get_tree().paused:
		return
	_body.text = "CELLAR_BODY_DOOR" if CellarCrack.look_now() == CellarCrack.Look.DOOR else "CELLAR_BODY"
	show()
	get_tree().paused = true
	EventBus.sfx_requested.emit(&"name_whisper")
	_close_button.grab_focus()


func close() -> void:
	if visible:
		hide()
		get_tree().paused = false


func is_open() -> bool:
	return visible
