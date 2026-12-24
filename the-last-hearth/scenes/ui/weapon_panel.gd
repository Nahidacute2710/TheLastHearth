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

@onready var _gold_label: Label = %GoldLabel
@onready var _list: VBoxContainer = %List
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.weapon_rack_requested.connect(open)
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
	_weapons = weapons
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
	icon.texture = weapon.icon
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
	row.add_child(text)
	var places: VBoxContainer = VBoxContainer.new()
	places.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	places.add_theme_constant_override(&"separation", 2)
	row.add_child(places)
	_buttons.append(_make_button(places, _on_button_pressed.bind(weapon)))
	_back_buttons.append(_make_button(places, _on_back_pressed.bind(weapon)))
	for label: Label in [name_label, description]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return row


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
	_refresh()


func _on_weapon_equipped(_weapon: WeaponData) -> void:
	_refresh()
