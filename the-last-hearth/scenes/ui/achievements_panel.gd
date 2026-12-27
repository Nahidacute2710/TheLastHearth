class_name AchievementsPanel
extends Control
## The list of achievements (D6), from the main menu or the pause menu, which it hides while it is
## open. The demo lists only its own and says that there are more.

const EARNED: Color = Color(1.0, 0.8, 0.42)
const NOT_YET: Color = Color(0.62, 0.64, 0.72)
const ICON_DARK: Color = Color(0.32, 0.34, 0.44)
const ROW_WIDTH: float = 420.0
const ICON_SIZE: Vector2 = Vector2(20, 20)

var _return_to: Control = null
var _rows: VBoxContainer = null
var _count: Label = null
var _back: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.086, 0.078, 0.11, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Frame"
	center.add_child(frame)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	frame.add_child(column)
	var head: HBoxContainer = HBoxContainer.new()
	column.add_child(head)
	var title: Label = Label.new()
	title.text = "ACH_TITLE"
	title.add_theme_color_override(&"font_color", EARNED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = Label.new()
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(_count)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 5)
	column.add_child(_rows)
	_back = Button.new()
	_back.text = "HEARTH_CLOSE"
	_back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_back.pressed.connect(close)
	column.add_child(_back)
	PanelFit.wrap(self, frame, _rows)
	hide()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func open(from: Control = null, demo: bool = GameState.is_demo_build()) -> void:
	_return_to = from
	if from != null:
		from.hide()
	_fill(demo)
	show()
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	if _return_to != null:
		_return_to.show()
		if _return_to.has_method(&"focus_achievements_button"):
			_return_to.call(&"focus_achievements_button")
	_return_to = null


func is_open() -> bool:
	return visible


## Everything written in the list (tests).
func get_text() -> String:
	var lines: PackedStringArray = [_count.text]
	for label: Node in _rows.find_children("*", "Label", true, false):
		lines.append((label as Label).text)
	return "\n".join(lines)


func _fill(demo: bool) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var entries: Array[AchievementData] = Achievements.listed(demo)
	_count.text = tr(&"ACH_COUNT").format({"done": Achievements.earned_count(entries), "all": entries.size()})
	for entry: AchievementData in entries:
		_rows.add_child(_row(entry))
	if demo:
		_rows.add_child(_label(tr(&"ACH_LATER"), NOT_YET))


func _row(entry: AchievementData) -> Control:
	var done: bool = Achievements.is_earned(entry.id)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var icon: TextureRect = TextureRect.new()
	icon.texture = entry.icon
	icon.custom_minimum_size = ICON_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.modulate = Color.WHITE if done else ICON_DARK
	row.add_child(icon)
	var words: VBoxContainer = VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(_label(tr(entry.name_key()) + ("  ·  " + tr(&"ACH_DONE") if done else ""), EARNED if done else NOT_YET))
	words.add_child(_label(tr(&"ACH_SECRET") if entry.secret and not done else tr(entry.text_key()), Color.WHITE if done else NOT_YET))
	row.add_child(words)
	return row


func _label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = ROW_WIDTH
	return label
