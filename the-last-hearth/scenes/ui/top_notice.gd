class_name TopNotice
extends PanelContainer
## D7: a plate at the top of the screen for things the player has to know about the program itself (the
## game cannot be saved, it ran into an error). Never takes a press.

const WIDTH: float = 420.0

var _line: Label = null
var _left: float = 0.0
## What stays when the time is over ("" = nothing).
var _afterwards: String = ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 6.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_line = make_label()
	add_child(_line)
	hide()


static func make_label() -> Label:
	var label: Label = Label.new()
	label.custom_minimum_size = Vector2(WIDTH, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


func say(text: String, seconds: float, afterwards: String = "") -> void:
	_put(text, WIDTH)
	_left = seconds
	_afterwards = afterwards
	show()


func get_text() -> String:
	return _line.text


func _process(delta: float) -> void:
	if not visible or _left <= 0.0:
		return
	_left -= delta
	if _left > 0.0:
		return
	if _afterwards == "":
		hide()
	else:
		_put(_afterwards, 0.0)


func _put(text: String, width: float) -> void:
	_line.custom_minimum_size.x = width
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > 0.0 else TextServer.AUTOWRAP_OFF
	_line.text = text
	reset_size()
