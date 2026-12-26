class_name CellarPanel
extends Control
## The stone under the cellar stairs (C6.5, D4): what Maren sees there, what it still waits for
## (hearth 8, the warm wall in Vael), and once both are done the way down. From the first time she sat
## at the table laid for two there is a second button straight to it. Pauses the world; Esc closes it.

const WIDTH: float = 400.0
const STATE_COLOR: Color = Color(1.0, 0.8, 0.4)

var _close_button: Button = null
var _down_button: Button = null
var _table_button: Button = null
var _body: Label = null
var _state: Label = null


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
	frame.custom_minimum_size = Vector2(WIDTH, 0)
	center.add_child(frame)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 8)
	frame.add_child(rows)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override(&"separation", 8)
	rows.add_child(texts)
	_add_label(texts, "CELLAR_TITLE").modulate = STATE_COLOR
	_body = _add_label(texts, "CELLAR_BODY")
	_state = _add_label(texts, "CELLAR_CLOSED")
	_state.modulate = STATE_COLOR
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override(&"separation", 8)
	rows.add_child(buttons)
	_down_button = _add_button(buttons, "CELLAR_GO_DOWN", go_down.bind(false))
	_table_button = _add_button(buttons, "CELLAR_GO_TABLE", go_down.bind(true))
	_close_button = _add_button(buttons, "HEARTH_CLOSE", close)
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
	_refresh()
	show()
	get_tree().paused = true
	EventBus.sfx_requested.emit(&"name_whisper")
	(_down_button if _down_button.visible else _close_button).grab_focus()


func close() -> void:
	if visible:
		hide()
		get_tree().paused = false


## Down the stairs, or straight to the table laid for two on floor 2.
func go_down(to_table: bool) -> void:
	if not Ending.is_cellar_open():
		return
	close()
	MineTravel.next_cellar_floor = MineTravel.CELLAR_FLOORS if to_table else 1
	SceneRouter.go_to(SceneRouter.CELLAR, &"table" if to_table else &"entrance")


func _refresh() -> void:
	var door: bool = CellarCrack.look_now() == CellarCrack.Look.DOOR
	var open_now: bool = Ending.is_cellar_open()
	_body.text = "CELLAR_BODY_AFTER" if Ending.is_done() else ("CELLAR_BODY_DOOR" if door else "CELLAR_BODY")
	_down_button.visible = open_now
	_table_button.visible = open_now and GameState.world.has(SupperTable.TABLE_FLAG)
	_state.visible = not Ending.is_done()
	if open_now:
		_state.text = tr(&"CELLAR_OPEN")
		return
	var lines: PackedStringArray = [tr(&"CELLAR_CLOSED")]
	if not door:
		lines.append(tr(&"CELLAR_NEED_WALL"))
	if GameState.hearth_level < Ending.HEARTH_NEEDED:
		lines.append(tr(&"CELLAR_NEED_HEARTH") % GameState.hearth_level)
	_state.text = "\n".join(lines)


func _add_label(parent: Control, key: String) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - 20.0, 0)
	parent.add_child(label)
	return label


func _add_button(parent: Control, key: String, pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func is_open() -> bool:
	return visible
