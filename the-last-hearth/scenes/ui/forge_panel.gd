class_name ForgePanel
extends Control
## Forge panel (S0), opened from the forge in the tavern. One row per weapon: icon, name with its
## level (x/3), what the next level gives, its cost (gold + Ember Coal, have/need) and an Upgrade
## button. When the upgrade cannot be bought the button is disabled and says why (not owned,
## max level, Hearth Flame level, gold, coal). Pauses the world; Esc (pause) or Close closes it.
## C4.1: a weapon whose blueprint was found but not forged yet has a Forge row instead (cost in
## gold + Ember Coal (+ Ash Wood), GameState.craft_weapon); forging it also carries it.

const ICON_SIZE: Vector2 = Vector2(32, 32)
const BUTTON_WIDTH: float = 112.0
const SHORT_COLOR: Color = Color(1.0, 0.55, 0.5)

var _weapons: Array[WeaponData] = []
var _buttons: Array[Button] = []
var _level_labels: Array[Label] = []
var _next_labels: Array[Label] = []
var _cost_labels: Array[Label] = []
## D2: the two branch buttons of each row (shown when the weapon is fully forged).
var _branch_buttons: Array[Array] = []
var _icons: Array[TextureRect] = []

@onready var _gold_label: Label = %GoldLabel
@onready var _list: VBoxContainer = %List
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.forge_panel_requested.connect(open)
	EventBus.gold_changed.connect(_on_state_changed.unbind(1))
	EventBus.weapon_upgraded.connect(_on_state_changed.unbind(2))
	EventBus.weapon_equipped.connect(_on_state_changed.unbind(1))
	GameState.stash.changed.connect(_on_state_changed)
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
	_focus_first_enabled()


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


func get_level_text(index: int) -> String:
	return _level_labels[index].text


func get_next_text(index: int) -> String:
	return _next_labels[index].text


func get_cost_text(index: int) -> String:
	return _cost_labels[index].text


func get_button_text(index: int) -> String:
	return _buttons[index].text


func is_button_enabled(index: int) -> bool:
	return not _buttons[index].disabled


func press_upgrade(index: int) -> void:
	if not _buttons[index].disabled:
		_buttons[index].pressed.emit()


func _build_rows() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_level_labels.clear()
	_next_labels.clear()
	_cost_labels.clear()
	_branch_buttons.clear()
	_icons.clear()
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
	_icons.append(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 0)
	var level_label: Label = Label.new()
	var next_label: Label = Label.new()
	next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_label.modulate = Color(1.0, 1.0, 1.0, 0.75)
	var cost_label: Label = Label.new()
	for label: Label in [level_label, next_label, cost_label]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		text.add_child(label)
	var pair: Array[Button] = []
	for branch: StringName in weapon.branches:
		var choice: Button = Button.new()
		choice.theme_type_variation = &"CompactButton"
		choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		choice.visible = false
		choice.pressed.connect(_on_branch_pressed.bind(weapon, branch))
		text.add_child(choice)
		pair.append(choice)
	_branch_buttons.append(pair)
	row.add_child(text)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.theme_type_variation = &"CompactButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(_on_upgrade_pressed.bind(weapon))
	row.add_child(button)
	_buttons.append(button)
	_level_labels.append(level_label)
	_next_labels.append(next_label)
	_cost_labels.append(cost_label)
	return row


func _refresh() -> void:
	if not is_node_ready():
		return
	_gold_label.text = tr(&"WEAPON_RACK_GOLD") % GameState.gold
	var coal: ItemData = GameState.get_hearth_table().cost_item
	var coal_have: int = GameState.stash.count_of(coal)
	for i: int in _buttons.size():
		var weapon: WeaponData = _weapons[i]
		_refresh_branches(i, weapon)
		if not GameState.owns_weapon(weapon.id):
			_refresh_craft_row(i, weapon, coal, coal_have)
			continue
		var level: int = GameState.get_weapon_level(weapon.id)
		if GameState.can_temper(weapon):
			_refresh_temper_row(i, weapon, coal, coal_have)
			continue
		var next: WeaponUpgrade = GameState.get_next_upgrade(weapon)
		var block: StringName = GameState.get_upgrade_block(weapon)
		_level_labels[i].text = tr(&"FORGE_LEVEL") % [tr(weapon.name_key), level, weapon.max_forge_level()]
		_next_labels[i].text = tr(&"FORGE_TEMPERED" if GameState.is_weapon_tempered(weapon.id) else &"FORGE_MAX_LEVEL") if next == null else tr(&"FORGE_NEXT") % tr(next.description_key)
		if next == null and GameState.get_weapon_branch(weapon) == &"" and not GameState.is_weapon_tempered(weapon.id):
			_next_labels[i].text = tr(&"FORGE_BRANCH_CHOOSE")
		_cost_labels[i].visible = next != null
		if next != null:
			_cost_labels[i].text = tr(&"FORGE_COST") % [GameState.get_upgrade_gold_cost(next), next.coal_cost, tr(coal.name_key), coal_have]
			if next.material != null:
				_cost_labels[i].text += tr(&"FORGE_COST_WOOD") % [next.material_count, tr(next.material.name_key), GameState.stash.count_of(next.material)]
			var short: bool = block in [GameState.UPGRADE_NEED_GOLD, GameState.UPGRADE_NEED_EMBER, GameState.UPGRADE_NEED_MATERIAL]
			_cost_labels[i].modulate = SHORT_COLOR if short else Color.WHITE
		var button: Button = _buttons[i]
		button.disabled = block != GameState.UPGRADE_OK
		button.text = _button_text(block, next)
		button.modulate = SHORT_COLOR if button.disabled and block != GameState.UPGRADE_MAX_LEVEL else Color.WHITE


## D2 (§8.6): a fully forged weapon goes one of two ways; the first choice is free.
func _refresh_branches(i: int, weapon: WeaponData) -> void:
	var done: bool = GameState.owns_weapon(weapon.id) and GameState.get_weapon_level(weapon.id) >= weapon.max_forge_level()
	var chosen: StringName = GameState.get_weapon_branch(weapon)
	_icons[i].texture = WeaponBranchLook.icon(weapon)
	var cost: int = GameState.get_forge_branch_cost(weapon)
	for n: int in _branch_buttons[i].size():
		var choice: Button = _branch_buttons[i][n]
		choice.visible = done
		if not done:
			continue
		var branch: StringName = weapon.branches[n]
		var key: String = "BRANCH_" + String(branch).to_upper()
		var line: String = "%s: %s" % [tr(StringName(key)), tr(StringName(key + "_DESC"))]
		if chosen != branch and cost > 0:
			line += " (%s)" % (tr(&"FORGE_BRANCH_PRICE") % cost)
		choice.text = ("» " if chosen == branch else "") + line
		choice.disabled = not GameState.can_choose_forge_branch(weapon, branch)


func get_branch_text(index: int, branch: int) -> String:
	return (_branch_buttons[index][branch] as Button).text


func press_branch(index: int, branch: int) -> void:
	var choice: Button = _branch_buttons[index][branch]
	if choice.visible and not choice.disabled:
		choice.pressed.emit()


func _on_branch_pressed(weapon: WeaponData, branch: StringName) -> void:
	if GameState.choose_forge_branch(weapon, branch):
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.toast_requested.emit("%s: %s" % [tr(weapon.name_key), tr(StringName("BRANCH_" + String(branch).to_upper()))])
	_refresh()


## C6.5: fully forged and its old plan found: temper it (looks only).
func _refresh_temper_row(i: int, weapon: WeaponData, coal: ItemData, coal_have: int) -> void:
	var block: StringName = GameState.get_temper_block(weapon)
	_level_labels[i].text = tr(&"FORGE_LEVEL") % [tr(weapon.name_key), GameState.get_weapon_level(weapon.id), weapon.max_forge_level()]
	_next_labels[i].text = tr(&"FORGE_TEMPER_DESC")
	_cost_labels[i].visible = true
	_cost_labels[i].text = tr(&"FORGE_COST") % [GameState.TEMPER_GOLD, GameState.TEMPER_COAL, tr(coal.name_key), coal_have]
	_cost_labels[i].modulate = SHORT_COLOR if block != GameState.UPGRADE_OK else Color.WHITE
	var button: Button = _buttons[i]
	button.disabled = block != GameState.UPGRADE_OK
	button.text = tr(&"FORGE_TEMPER_BUTTON") if block == GameState.UPGRADE_OK else _button_text(block, null)
	button.modulate = SHORT_COLOR if button.disabled else Color.WHITE


## A blueprint row: "Blueprint: <name>", the cost and a Forge button (or why it cannot be forged).
func _refresh_craft_row(i: int, weapon: WeaponData, coal: ItemData, coal_have: int) -> void:
	var block: StringName = GameState.get_craft_block(weapon)
	_level_labels[i].text = tr(&"FORGE_BLUEPRINT") % tr(weapon.name_key)
	_next_labels[i].text = tr(weapon.description_key)
	_cost_labels[i].visible = true
	var cost: String = tr(&"FORGE_COST") % [weapon.craft_gold, weapon.craft_coal, tr(coal.name_key), coal_have]
	if weapon.craft_wood > 0:
		var wood: ItemData = GameState.get_hearth_table().wood_item
		cost += tr(&"FORGE_COST_WOOD") % [weapon.craft_wood, tr(wood.name_key), GameState.stash.count_of(wood)]
	_cost_labels[i].text = cost
	_cost_labels[i].modulate = SHORT_COLOR if block != GameState.CRAFT_OK else Color.WHITE
	var button: Button = _buttons[i]
	button.disabled = block != GameState.CRAFT_OK
	match block:
		GameState.CRAFT_NEED_GOLD:
			button.text = tr(&"FORGE_NEED_GOLD")
		GameState.CRAFT_NEED_EMBER:
			button.text = tr(&"FORGE_NEED_EMBER")
		GameState.CRAFT_NEED_WOOD:
			button.text = tr(&"FORGE_NEED_WOOD")
		_:
			button.text = tr(&"FORGE_CRAFT_BUTTON")
	button.modulate = SHORT_COLOR if button.disabled else Color.WHITE


func _button_text(block: StringName, next: WeaponUpgrade) -> String:
	match block:
		GameState.UPGRADE_NOT_OWNED:
			return tr(&"FORGE_NOT_OWNED")
		GameState.UPGRADE_MAX_LEVEL:
			return tr(&"FORGE_BUTTON_MAX")
		GameState.UPGRADE_NEED_HEARTH:
			return tr(&"FORGE_NEED_HEARTH") % next.min_hearth_level
		GameState.UPGRADE_NEED_GOLD:
			return tr(&"FORGE_NEED_GOLD")
		GameState.UPGRADE_NEED_MATERIAL:
			return tr(&"FORGE_NEED_MATERIAL")
		GameState.UPGRADE_NEED_EMBER:
			return tr(&"FORGE_NEED_EMBER")
	return tr(&"FORGE_BUTTON")


func _focus_first_enabled() -> void:
	for button: Button in _buttons:
		if not button.disabled:
			button.grab_focus()
			return
	_close_button.grab_focus()


func _on_upgrade_pressed(weapon: WeaponData) -> void:
	if not GameState.owns_weapon(weapon.id):
		if GameState.craft_weapon(weapon):
			EventBus.sfx_requested.emit(&"coin")
			EventBus.toast_requested.emit(tr(&"FORGE_CRAFTED") % tr(weapon.name_key))
	elif GameState.temper_weapon(weapon):
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.toast_requested.emit(tr(&"FORGE_TEMPER_DONE") % tr(weapon.name_key))
	elif GameState.upgrade_weapon(weapon):
		EventBus.sfx_requested.emit(&"coin")
		EventBus.toast_requested.emit(tr(&"FORGE_UPGRADED") % [tr(weapon.name_key), GameState.get_weapon_level(weapon.id)])
	_refresh()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or (focused is Button and (focused as Button).disabled):
		_focus_first_enabled()


func _on_state_changed() -> void:
	if visible:
		_refresh()
