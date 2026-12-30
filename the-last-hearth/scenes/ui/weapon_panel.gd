class_name WeaponPanel
extends Control
## Weapon rack panel (L3), opened from the rack in the tavern. One row per owned weapon (C4.1:
## nothing is sold here, weapons are forged at the Forge): icon, name, short description and a
## button pair (D1): "In hand" and "On her back"; the place a weapon holds is disabled. Pauses the
## world; Esc (pause) or Close closes it.

const ICON_SIZE: Vector2 = Vector2(32, 32)
const BUTTON_WIDTH: float = 100.0

var _weapons: Array[WeaponData] = []
var _buttons: Array[Button] = []
var _back_buttons: Array[Button] = []
## TECH-015: rows are kept while they would say the same (weapons, branches, language, device).
var _rows_shown: Array = []

@onready var _gold_label: Label = %GoldLabel
@onready var _list: VBoxContainer = %List
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.weapon_rack_requested.connect(open)
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.gold_changed.connect(_on_gold_changed)
	EventBus.weapon_equipped.connect(_on_weapon_equipped)
	_close_button.pressed.connect(close)
	PanelFit.wrap(self, $Center/Frame as Control, _list)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_rows()


func open(weapons: Array[WeaponData]) -> void:
	if visible or get_tree().paused:
		return
	_weapons = weapons.duplicate()
	_build_rows()
	show()
	get_tree().paused = true
	_close_button.grab_focus()


## The rows are made while the screen is still black (TECH-015).
func _on_level_changed(level_id: StringName) -> void:
	var level: Node = SceneRouter.get_current_level() if level_id == SceneRouter.TAVERN else null
	var rack: Node = level.find_child("WeaponRack", true, false) if level != null else null
	if rack != null and not visible:
		_weapons.assign(rack.call(&"get_offered_weapons"))
		_build_rows()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


func is_open() -> bool:
	return visible


func get_gold_text() -> String:
	return _gold_label.text


func get_row_count() -> int:
	return _buttons.size()


func get_button_text(index: int) -> String:
	return _buttons[index].text


func is_button_enabled(index: int) -> bool:
	return not _buttons[index].disabled


func press_button(index: int) -> void:
	if not _buttons[index].disabled:
		_buttons[index].pressed.emit()


func _build_rows() -> void:
	var shown: Array = [TranslationServer.get_locale()]
	for weapon: WeaponData in _weapons:
		shown.append([weapon, WeaponBranchLook.icon(weapon), move_list(weapon)])
	if shown == _rows_shown:
		_refresh()
		return
	_rows_shown = shown
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_back_buttons.clear()
	for weapon: WeaponData in _weapons:
		_list.add_child(_make_row(weapon))
	_refresh()


func _make_row(weapon: WeaponData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var icon: TextureRect = TextureRect.new()
	icon.texture = WeaponBranchLook.icon(weapon)
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 0)
	var name_label: Label = Label.new()
	name_label.text = tr(weapon.name_key)
	text.add_child(name_label)
	var description: Label = Label.new()
	description.text = tr(weapon.description_key)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.modulate = Color(1.0, 1.0, 1.0, 0.75)
	text.add_child(description)
	var moves: Label = Label.new()
	moves.text = move_list(weapon)
	moves.theme_type_variation = &"HudGoldLabel"
	moves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(moves)
	row.add_child(text)
	var places: VBoxContainer = VBoxContainer.new()
	places.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	places.add_theme_constant_override(&"separation", 2)
	row.add_child(places)
	_buttons.append(_make_button(places, _on_button_pressed.bind(weapon)))
	_back_buttons.append(_make_button(places, _on_back_pressed.bind(weapon)))
	for label: Label in [name_label, description, moves]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return row


## D2: what the weapon can do, in a few short lines: combo, the three finishers, the special, its branch.
static func move_list(weapon: WeaponData) -> String:
	var right: String = InputGlyphs.short_label(&"special")
	var names: PackedStringArray = []
	for step: AttackStep in weapon.finishers:
		names.append(TranslationServer.translate(step.name_key))
	var lines: PackedStringArray = []
	if not names.is_empty():
		lines.append(TranslationServer.translate(&"MOVES_FINISHERS") % [right, " · ".join(names)])
	lines.append(TranslationServer.translate(&"MOVES_SPECIAL") % [right, TranslationServer.translate(StringName("SPECIAL_" + String(weapon.special_id).to_upper()))])
	if weapon.can_charge():
		lines.append(TranslationServer.translate(&"MOVES_HAMMER_HOLD") % InputGlyphs.short_label(&"attack"))
	var branch: StringName = GameState.get_weapon_branch(weapon)
	if branch != &"":
		var key: String = "BRANCH_" + String(branch).to_upper()
		lines.append("%s: %s" % [TranslationServer.translate(StringName(key)), TranslationServer.translate(StringName(key + "_DESC"))])
	return "\n".join(lines)


func _make_button(places: Control, on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.theme_type_variation = &"CompactButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(on_pressed)
	places.add_child(button)
	return button


func _refresh() -> void:
	if not is_node_ready():
		return
	_gold_label.text = tr(&"WEAPON_RACK_GOLD") % GameState.gold
	for i: int in _buttons.size():
		var weapon: WeaponData = _weapons[i]
		var owned: bool = GameState.owns_weapon(weapon.id)
		var in_hand: bool = GameState.equipped_weapon == weapon
		var on_back: bool = GameState.second_weapon == weapon
		_buttons[i].text = tr(&"WEAPON_RACK_EQUIPPED" if in_hand else &"WEAPON_RACK_EQUIP")
		_buttons[i].disabled = in_hand or not owned
		_back_buttons[i].text = tr(&"WEAPON_RACK_ON_BACK" if on_back else &"WEAPON_RACK_TO_BACK")
		_back_buttons[i].disabled = on_back or not owned or (in_hand and GameState.second_weapon == null)


func _on_button_pressed(weapon: WeaponData) -> void:
	if GameState.owns_weapon(weapon.id):
		GameState.equip_weapon(weapon)
		EventBus.sfx_requested.emit(&"pickup")
	_refresh()


func press_back_button(index: int) -> void:
	if not _back_buttons[index].disabled:
		_back_buttons[index].pressed.emit()


func _on_back_pressed(weapon: WeaponData) -> void:
	GameState.set_second_weapon(weapon)
	EventBus.sfx_requested.emit(&"pickup")
	_refresh()


func _on_gold_changed(_gold: int) -> void:
	if visible:
		_refresh()


func _on_weapon_equipped(_weapon: WeaponData) -> void:
	if visible:
		_refresh()
