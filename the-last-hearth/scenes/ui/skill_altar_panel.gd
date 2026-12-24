class_name SkillAltarPanel
extends Control
## Fire Altar panel (C1): one row per slot that has an unlocked skill (Movement / Combat / Spell);
## each skill is a toggle button, the chosen one pressed. The line below describes the focused or
## chosen skill with its Warmth cost and cooldown. Pauses the world; Esc or Close closes it.

var _buttons: Dictionary[StringName, Button] = {}
## C6.5: one button per skill that can be awakened now.
var _awaken_buttons: Dictionary[StringName, Button] = {}

@onready var _list: VBoxContainer = %List
@onready var _description: Label = %Description
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.skill_altar_requested.connect(open)
	EventBus.skills_changed.connect(_on_skills_changed)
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
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_skill_ids() -> Array[StringName]:
	return _buttons.keys()


func is_chosen(id: StringName) -> bool:
	return _buttons.has(id) and _buttons[id].button_pressed


func choose(id: StringName) -> void:
	if _buttons.has(id):
		_buttons[id].pressed.emit()


func get_description_text() -> String:
	return _description.text


func _build_rows() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_awaken_buttons.clear()
	for slot: SkillData.Slot in SkillLoadout.SLOT_KEYS:
		var skills: Array[SkillData] = GameState.skills.unlocked_in(slot)
		if skills.is_empty():
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var label: Label = Label.new()
		label.text = tr(StringName("SKILL_SLOT_" + SkillLoadout.SLOT_KEYS[slot].to_upper()))
		label.custom_minimum_size = Vector2(88, 0)
		row.add_child(label)
		for skill: SkillData in skills:
			var button: Button = Button.new()
			button.toggle_mode = true
			button.text = tr(skill.name_key)
			button.theme_type_variation = &"CompactButton"
			button.pressed.connect(_on_skill_pressed.bind(slot, skill.id))
			button.focus_entered.connect(_describe.bind(skill))
			button.mouse_entered.connect(_describe.bind(skill))
			row.add_child(button)
			_buttons[skill.id] = button
		_list.add_child(row)
	if GameState.get_awakenings_left() > 0 and not GameState.get_awakenable_skills().is_empty():
		_build_awaken_row()
	_refresh()


## "Awaken (2 left)": each button wakes that skill for good (RUINS_DESIGN.md §7.2).
func _build_awaken_row() -> void:
	var title: Label = Label.new()
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.text = tr(&"SKILL_AWAKEN_TITLE") % GameState.get_awakenings_left()
	title.modulate = Color(1.0, 0.8, 0.4)
	_list.add_child(title)
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 6)
	for skill: SkillData in GameState.get_awakenable_skills():
		var button: Button = Button.new()
		button.text = tr(skill.name_key)
		button.theme_type_variation = &"CompactButton"
		button.pressed.connect(awaken.bind(skill.id))
		button.focus_entered.connect(_describe_awakening.bind(skill))
		button.mouse_entered.connect(_describe_awakening.bind(skill))
		row.add_child(button)
		_awaken_buttons[skill.id] = button
	_list.add_child(row)


func get_awaken_ids() -> Array[StringName]:
	return _awaken_buttons.keys()


func awaken(id: StringName) -> void:
	if GameState.awaken_skill(id):
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.toast_requested.emit(tr(&"TOAST_SKILL_AWAKENED") % tr(SkillDB.get_skill(id).name_key))
		_close_button.grab_focus()
		_describe_awakening(SkillDB.get_skill(id))


static func awaken_key(id: StringName) -> StringName:
	return StringName("SKILL_%s_AWAKE" % String(id).to_upper())


func _describe_awakening(skill: SkillData) -> void:
	_description.text = "%s: %s" % [tr(skill.name_key), tr(awaken_key(skill.id))]


func _refresh() -> void:
	var described: SkillData = null
	for id: StringName in _buttons:
		var skill: SkillData = SkillDB.get_skill(id)
		var chosen: bool = GameState.skills.get_equipped(skill.slot) == skill
		_buttons[id].set_pressed_no_signal(chosen)
		if chosen and described == null:
			described = skill
	_describe(described)


func _describe(skill: SkillData) -> void:
	if skill == null:
		_description.text = ""
		return
	_description.text = "%s: %s %s" % [tr(skill.name_key), tr(skill.description_key),
			tr(&"SKILL_COST_LINE") % [skill.warmth_cost, skill.cooldown]]
	if GameState.is_skill_awakened(skill.id):
		_description.text += "\n" + tr(&"SKILL_AWAKENED_LINE") % tr(awaken_key(skill.id))
	if skill.memory_key != &"":
		_description.text += "\n" + tr(&"SKILL_MEMORY_LINE") % tr(skill.memory_key)


func _on_skill_pressed(slot: SkillData.Slot, id: StringName) -> void:
	GameState.equip_skill(slot, id)
	EventBus.sfx_requested.emit(&"ui_click")
	_refresh()


func _on_skills_changed() -> void:
	if visible:
		_build_rows()
