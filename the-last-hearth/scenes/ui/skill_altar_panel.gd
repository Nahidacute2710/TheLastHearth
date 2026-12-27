class_name SkillAltarPanel
extends Control
## Fire Altar panel (C1, rebuilt in D1). Left: every ember Maren holds; the ones on a key show it.
## Right: the chosen ember's text and memory, three buttons that put it on a key (any ember fits any
## key), its two branches (only one can be held; a small price in Ember Coal to change) and, after
## the Ruins, Awaken. Pauses the world; Esc or Close closes it.

const DIM_TEXT: Color = Color(1.0, 1.0, 1.0, 0.75)
const GOLD_TEXT: Color = Color(1.0, 0.8, 0.4)
const ICON_ART: String = "res://assets/ui/skills/ui_skill_%s.png"
const SLOT_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3"]

var _buttons: Dictionary[StringName, Button] = {}
var _slot_buttons: Array[Button] = []
## Index 0 = branch A, 1 = branch B.
var _branch_buttons: Array[Button] = []
var _awaken_button: Button = null
var _shown: StringName = &""

@onready var _list: VBoxContainer = %List
@onready var _details: VBoxContainer = %Details
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.skill_altar_requested.connect(open)
	EventBus.skills_changed.connect(_on_skills_changed)
	_close_button.pressed.connect(close)
	PanelFit.wrap(self, $Center/Frame as Control, $Center/Frame/Rows/Columns as Control)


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
	_shown = &""
	_build_rows()
	show()
	get_tree().paused = true
	if _buttons.has(_shown):
		_buttons[_shown].grab_focus()
	else:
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


func get_shown() -> StringName:
	return _shown


## True while the skill sits on one of the three keys.
func is_chosen(id: StringName) -> bool:
	return GameState.skills.slot_of(id) >= 0


## Shows a skill on the right side (what focusing or clicking it does).
func show_skill(id: StringName) -> void:
	if not _buttons.has(id):
		return
	_shown = id
	for other: StringName in _buttons:
		_buttons[other].set_pressed_no_signal(other == id)
	_build_details()


func press_slot(slot: int) -> void:
	if slot < _slot_buttons.size() and not _slot_buttons[slot].disabled:
		_slot_buttons[slot].pressed.emit()


func press_branch(branch: int) -> void:
	if branch - 1 < _branch_buttons.size() and not _branch_buttons[branch - 1].disabled:
		_branch_buttons[branch - 1].pressed.emit()


func get_branch_text(branch: int) -> String:
	return _branch_buttons[branch - 1].text


func get_description_text() -> String:
	var parts: PackedStringArray = []
	for child: Node in _details.get_children():
		if child is Label and not child.is_queued_for_deletion():
			parts.append((child as Label).text)
	return "\n".join(parts)


static func branch_name_key(id: StringName, branch: int) -> StringName:
	return StringName("SKILL_%s_%s" % [String(id).to_upper(), "A" if branch == SkillLoadout.BRANCH_A else "B"])


static func branch_text_key(id: StringName, branch: int) -> StringName:
	return StringName(String(branch_name_key(id, branch)) + "_DESC")


static func awaken_key(id: StringName) -> StringName:
	return StringName("SKILL_%s_AWAKE" % String(id).to_upper())


func get_awaken_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if GameState.get_awakenings_left() > 0:
		for skill: SkillData in GameState.get_awakenable_skills():
			ids.append(skill.id)
	return ids


func awaken(id: StringName) -> void:
	if GameState.awaken_skill(id):
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.toast_requested.emit(tr(&"TOAST_SKILL_AWAKENED") % tr(SkillDB.get_skill(id).name_key))
		show_skill(id)


func _build_rows() -> void:
	var had_focus: bool = visible and _list.is_ancestor_of(get_viewport().gui_get_focus_owner()) if get_viewport().gui_get_focus_owner() != null else false
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	for skill: SkillData in GameState.skills.unlocked_skills():
		var button: Button = Button.new()
		button.toggle_mode = true
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.theme_type_variation = &"CompactButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = tr(skill.name_key)
		var slot: int = GameState.skills.slot_of(skill.id)
		if slot >= 0:
			button.text += "  [%s]" % InputGlyphs.short_label(SLOT_ACTIONS[slot])
		button.icon = ArtStyle.texture(ICON_ART % skill.id)
		button.pressed.connect(show_skill.bind(skill.id))
		button.focus_entered.connect(show_skill.bind(skill.id))
		_list.add_child(button)
		_buttons[skill.id] = button
	if not _buttons.has(_shown) and not _buttons.is_empty():
		_shown = _buttons.keys()[0]
	if had_focus and _buttons.has(_shown):
		_buttons[_shown].grab_focus()
	show_skill(_shown)


func _build_details() -> void:
	var focus: int = _focused_detail()
	for child: Node in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	_slot_buttons.clear()
	_branch_buttons.clear()
	_awaken_button = null
	var skill: SkillData = SkillDB.get_skill(_shown)
	if skill == null:
		return
	_add_label(tr(skill.name_key), GOLD_TEXT)
	var text: String = tr(skill.description_key)
	if not skill.passive:
		text += " " + tr(&"SKILL_COST_LINE") % [skill.warmth_cost, skill.cooldown]
	_add_label(text)
	if skill.memory_key != &"":
		_add_label(tr(skill.memory_key), DIM_TEXT)
	if skill.passive:
		_add_label(tr(&"SKILL_PASSIVE"), GOLD_TEXT)
	else:
		_add_slot_row(skill)
	for branch: int in [SkillLoadout.BRANCH_A, SkillLoadout.BRANCH_B]:
		_add_branch(skill, branch)
	if GameState.is_skill_awakened(skill.id):
		_add_label(tr(&"SKILL_AWAKENED_LINE") % tr(awaken_key(skill.id)), GOLD_TEXT)
	elif get_awaken_ids().has(skill.id):
		_awaken_button = _add_button(_details, tr(&"SKILL_AWAKEN_TITLE") % GameState.get_awakenings_left())
		_awaken_button.pressed.connect(awaken.bind(skill.id))
		_add_label(tr(awaken_key(skill.id)), DIM_TEXT)
	var buttons: Array[Button] = _detail_buttons()
	_link_focus()
	if focus >= 0 and not buttons.is_empty():
		var target: Button = buttons[mini(focus, buttons.size() - 1)]
		(target if not target.disabled else _close_button).grab_focus()


## D6: the d-pad's way through the right side. Left to itself Godot looks for the nearest button and
## jumps past the ones in the slot row.
func _link_focus() -> void:
	var usable: Array[Button] = _detail_buttons().filter(func(button: Button) -> bool: return not button.disabled)
	for id: StringName in _buttons:
		_buttons[id].focus_neighbor_right = _buttons[id].get_path_to(usable[0]) if not usable.is_empty() else ^""
	for i: int in usable.size():
		var button: Button = usable[i]
		button.focus_neighbor_left = button.get_path_to(_buttons[_shown])
		button.focus_neighbor_top = button.get_path_to(usable[maxi(i - 1, 0)])
		button.focus_neighbor_bottom = button.get_path_to(usable[i + 1] if i + 1 < usable.size() else _close_button)
		if _slot_buttons.has(button):
			if i > 0:
				button.focus_neighbor_left = button.get_path_to(usable[i - 1])
			if i + 1 < usable.size():
				button.focus_neighbor_right = button.get_path_to(usable[i + 1])


func _add_slot_row(skill: SkillData) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	_details.add_child(row)
	for slot: int in SkillLoadout.SLOT_COUNT:
		var key: String = InputGlyphs.short_label(SLOT_ACTIONS[slot])
		var here: bool = GameState.skills.slot_of(skill.id) == slot
		var button: Button = _add_button(row, tr(&"SKILL_IN_SLOT" if here else &"SKILL_PUT_IN_SLOT") % key)
		button.disabled = here
		button.pressed.connect(_on_slot_pressed.bind(slot, skill.id))
		_slot_buttons.append(button)


func _add_branch(skill: SkillData, branch: int) -> void:
	var branch_name: String = tr(branch_name_key(skill.id, branch))
	var chosen: bool = GameState.skills.get_branch(skill.id) == branch
	var coal: int = GameState.stash.count_of(GameState.get_hearth_table().cost_item)
	var text: String = tr(&"SKILL_BRANCH_CHOSEN") % branch_name if chosen \
			else tr(&"SKILL_BRANCH_COST") % [branch_name, GameState.get_branch_cost(skill.id), coal]
	var button: Button = _add_button(_details, text)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.disabled = chosen or not GameState.can_choose_branch(skill.id, branch)
	button.pressed.connect(_on_branch_pressed.bind(skill.id, branch))
	if chosen:
		button.modulate = GOLD_TEXT
	_branch_buttons.append(button)
	_add_label(tr(branch_text_key(skill.id, branch)), DIM_TEXT)


func _add_button(parent: Node, text: String) -> Button:
	var button: Button = Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.theme_type_variation = &"CompactButton"
	button.text = text
	parent.add_child(button)
	return button


func _add_label(text: String, color: Color = Color.WHITE) -> void:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 340.0
	label.modulate = color
	label.text = text
	_details.add_child(label)


func _detail_buttons() -> Array[Button]:
	var buttons: Array[Button] = _slot_buttons + _branch_buttons
	if _awaken_button != null:
		buttons.append(_awaken_button)
	return buttons


## Index of the focused button on the right side, -1 when the focus is elsewhere.
func _focused_detail() -> int:
	var buttons: Array[Button] = _detail_buttons()
	for i: int in buttons.size():
		if is_instance_valid(buttons[i]) and buttons[i].has_focus():
			return i
	return -1


func _on_slot_pressed(slot: int, id: StringName) -> void:
	GameState.equip_skill(slot, id)
	EventBus.sfx_requested.emit(&"ui_click")


func _on_branch_pressed(id: StringName, branch: int) -> void:
	if GameState.choose_skill_branch(id, branch):
		EventBus.sfx_requested.emit(&"hearth_kindle")


func _on_skills_changed() -> void:
	if visible:
		_build_rows()
