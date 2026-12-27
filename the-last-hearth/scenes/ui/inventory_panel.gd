extends Control
## Bag + tavern stash panel. The `inventory` action (Tab, I) opens and closes it; `pause` (Esc) closes it.
## The world is paused while it is open. Input is read in _input and marked handled, so Tab never
## reaches GUI focus navigation (TECH-006). D1: slots take the focus, so a gamepad can walk them.
## Hovering, focusing or clicking a slot shows the item name below the grids. Selecting food in the
## stash (in the tavern) shows Eat and "Put in the lunch box"; a click on a packed dish puts it back.
## S3: below, a minimal quest log: active quests (title + what to do), then done ones.

const SLOT_SIZE: Vector2 = Vector2(20.0, 20.0)
const SLOT_COLOR: Color = Color(0.16, 0.13, 0.15)
const FOCUS_COLOR: Color = Color(1.0, 0.78, 0.4)
const SLOT_BORDER: Color = Color(0.0862745, 0.0784314, 0.109804)

@onready var _bag_grid: GridContainer = %BagGrid
@onready var _stash_grid: GridContainer = %StashGrid
@onready var _item_name: Label = %ItemName
@onready var _eat_button: Button = %EatButton
@onready var _pack_button: Button = %PackButton
@onready var _lunch_title: Label = %LunchTitle
@onready var _lunch_grid: GridContainer = %LunchGrid
@onready var _quest_log: Label = %QuestLog

var _focus_before: Control = null
var _selected_slot: Control = null
var _slot_items: Dictionary[Control, ItemData] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	GameState.bag.changed.connect(_refresh)
	GameState.stash.changed.connect(_refresh)
	EventBus.lunchbox_changed.connect(_refresh)
	_pack_button.pressed.connect(_on_pack_pressed)
	_eat_button.pressed.connect(_on_eat_pressed)
	PanelFit.wrap(self, $Center/Frame as Control, _quest_log)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if visible:
			close()
		elif SceneRouter.get_current_level() != null and not SceneRouter.is_transitioning() and not get_tree().paused:
			open()
	elif visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_selected_slot = null
	_refresh()
	show()
	get_tree().paused = true
	_focus_before = get_viewport().gui_get_focus_owner()
	(_stash_grid.get_child(0) as Control).grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false
	if is_instance_valid(_focus_before):
		_focus_before.grab_focus()
	_focus_before = null


func is_open() -> bool:
	return visible


## Count text of each used slot, for tests. which = &"bag" or &"stash".
func get_slot_texts(which: StringName) -> PackedStringArray:
	var grid: GridContainer = _bag_grid if which == &"bag" else _stash_grid
	var texts: PackedStringArray = []
	for slot: Node in grid.get_children():
		var label: Label = slot.get_node("Count") as Label
		if label.text != "":
			texts.append(label.text)
	return texts


func _refresh() -> void:
	_fill(_bag_grid, GameState.bag)
	_fill(_stash_grid, GameState.stash)
	_fill_lunch()
	_show_item(_selected_item())
	_update_eat_button()
	_quest_log.text = get_quest_log_text()


## Quest log text: "• title: summary" per active quest, then "✓ title" per done quest.
func get_quest_log_text() -> String:
	var lines: PackedStringArray = []
	for quest: QuestData in GameState.get_quests(QuestData.State.ACTIVE):
		var found: String = " " + tr(&"QUEST_ITEM_FOUND") if GameState.has_quest_item(quest) else ""
		lines.append("- %s: %s%s" % [tr(quest.title_key), tr(quest.summary_key), found])
	for quest: QuestData in GameState.get_quests(QuestData.State.DONE):
		lines.append("- %s (%s)" % [tr(quest.title_key), tr(quest.done_key)])
	return "\n".join(lines) if not lines.is_empty() else tr(&"QUEST_LOG_EMPTY")


func _fill_lunch() -> void:
	_lunch_title.text = tr(&"UI_LUNCHBOX") % [GameState.lunchbox.size(), GameState.LUNCH_SLOTS]
	while _lunch_grid.get_child_count() < GameState.LUNCH_SLOTS:
		_lunch_grid.add_child(_make_slot())
	for i: int in GameState.LUNCH_SLOTS:
		var slot: Control = _lunch_grid.get_child(i) as Control
		var item: ItemData = GameState.lunchbox[i] if i < GameState.lunchbox.size() else null
		(slot.get_node("Icon") as TextureRect).texture = item.icon if item != null else null
		_slot_items[slot] = item


## Ids of the packed dishes as shown (tests).
func get_lunch_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for slot: Node in _lunch_grid.get_children():
		var item: ItemData = _slot_items.get(slot as Control, null)
		if item != null:
			ids.append(item.id)
	return ids


func _draw_focus(slot: Control) -> void:
	if slot.has_focus():
		slot.draw_rect(Rect2(Vector2.ZERO, slot.size).grow(-0.5), FOCUS_COLOR, false, 1.0)


func _fill(grid: GridContainer, inventory: Inventory) -> void:
	while grid.get_child_count() < inventory.slot_count:
		grid.add_child(_make_slot())
	var stacks: Array[ItemStack] = inventory.get_stacks()
	for i: int in grid.get_child_count():
		var slot: Control = grid.get_child(i) as Control
		var icon: TextureRect = slot.get_node("Icon") as TextureRect
		var count: Label = slot.get_node("Count") as Label
		if i < stacks.size():
			icon.texture = stacks[i].item.icon
			count.text = str(stacks[i].count) if stacks[i].count > 1 or stacks[i].item.max_stack > 1 else ""
			_slot_items[slot] = stacks[i].item
		else:
			icon.texture = null
			count.text = ""
			_slot_items[slot] = null


func _make_slot() -> Control:
	var slot: Panel = Panel.new()
	slot.custom_minimum_size = SLOT_SIZE
	slot.focus_mode = Control.FOCUS_ALL
	slot.focus_entered.connect(_select.bind(slot))
	slot.draw.connect(_draw_focus.bind(slot))
	slot.focus_exited.connect(slot.queue_redraw)
	slot.mouse_entered.connect(_on_slot_hovered.bind(slot))
	slot.mouse_exited.connect(_on_slot_unhovered)
	slot.gui_input.connect(_on_slot_gui_input.bind(slot))
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = SLOT_COLOR
	style.border_color = SLOT_BORDER
	style.set_border_width_all(1)
	slot.add_theme_stylebox_override(&"panel", style)
	var icon: TextureRect = TextureRect.new()
	icon.name = "Icon"
	icon.position = Vector2(2.0, 2.0)
	icon.size = Vector2(16.0, 16.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	var count: Label = Label.new()
	count.name = "Count"
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	count.theme_type_variation = &"SlotCountLabel"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count.offset_right = -1.0
	count.offset_bottom = 2.0
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(count)
	return slot


func get_item_name_text() -> String:
	return _item_name.text


## Shows the item name of a slot (index in the grid). which = &"bag" or &"stash". Used by tests.
func hover_slot(which: StringName, index: int) -> void:
	var grid: GridContainer = _bag_grid if which == &"bag" else _stash_grid
	_on_slot_hovered(grid.get_child(index) as Control)


func select_slot(which: StringName, index: int) -> void:
	var grid: GridContainer = _bag_grid if which == &"bag" else _stash_grid
	_select(grid.get_child(index) as Control)


func is_eat_button_visible() -> bool:
	return _eat_button.visible


func is_eat_button_enabled() -> bool:
	return _eat_button.visible and not _eat_button.disabled


func get_eat_button_text() -> String:
	return _eat_button.text


func press_eat_button() -> void:
	if is_eat_button_enabled():
		_eat_button.pressed.emit()


func _selected_item() -> ItemData:
	return _slot_items.get(_selected_slot, null) if _selected_slot != null else null


func _on_slot_hovered(slot: Control) -> void:
	_show_item(_slot_items.get(slot, null))


func _on_slot_unhovered() -> void:
	_show_item(_selected_item())


## D6: the focus selects as it goes, so walking down to the buttons with a gamepad would select whatever
## lies on the way. A on a dish goes straight to its buttons instead.
func _on_slot_gui_input(event: InputEvent, slot: Control) -> void:
	if event.is_action_pressed(&"ui_accept"):
		_select(slot)
		var button: Button = _eat_button if is_eat_button_enabled() else _pack_button
		if button.visible and not button.disabled:
			button.grab_focus()
			slot.accept_event()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_select(slot)


func _select(slot: Control) -> void:
	_selected_slot = slot
	_show_item(_selected_item())
	_update_eat_button()


func _show_item(item: ItemData) -> void:
	_item_name.text = tr(item.name_key) if item != null else ""


## Eat button: only for food selected in the stash grid. Disabled with a reason when it cannot be eaten.
func _update_eat_button() -> void:
	_update_pack_button()
	var item: ItemData = _selected_item()
	var in_stash: bool = _selected_slot != null and _selected_slot.get_parent() == _stash_grid
	_eat_button.visible = item != null and in_stash and item.is_food()
	if not _eat_button.visible:
		return
	_eat_button.disabled = not GameState.can_eat(item)
	if not _eat_button.disabled:
		_eat_button.text = tr(&"UI_EAT_FOOD") % item.get_buff_text()
	elif GameState.has_food_buff():
		_eat_button.text = tr(&"UI_EAT_ALREADY")
	else:
		_eat_button.text = tr(&"UI_EAT_TAVERN_ONLY")


func _update_pack_button() -> void:
	var item: ItemData = _selected_item()
	var packed: bool = _selected_slot != null and _selected_slot.get_parent() == _lunch_grid
	var in_stash: bool = _selected_slot != null and _selected_slot.get_parent() == _stash_grid
	_pack_button.visible = item != null and item.is_food() and (packed or in_stash)
	if not _pack_button.visible:
		return
	_pack_button.text = tr(&"UI_LUNCH_TAKE_OUT" if packed else &"UI_LUNCH_PACK")
	_pack_button.disabled = SceneRouter.current_level_id != SceneRouter.TAVERN if packed else not GameState.can_pack_lunch(item)


func is_pack_button_enabled() -> bool:
	return _pack_button.visible and not _pack_button.disabled


func press_pack_button() -> void:
	if is_pack_button_enabled():
		_pack_button.pressed.emit()


func select_lunch(index: int) -> void:
	_select(_lunch_grid.get_child(index) as Control)


func _on_pack_pressed() -> void:
	var item: ItemData = _selected_item()
	if _selected_slot != null and _selected_slot.get_parent() == _lunch_grid:
		GameState.unpack_lunch(_selected_slot.get_index())
	elif item != null and GameState.pack_lunch(item):
		EventBus.sfx_requested.emit(&"pickup")
	_refresh()
	if not is_pack_button_enabled() and _selected_slot != null:
		_selected_slot.grab_focus()


func _on_eat_pressed() -> void:
	var item: ItemData = _selected_item()
	if item != null and GameState.eat_from_stash(item):
		EventBus.toast_requested.emit(tr(&"TOAST_ATE_FOOD") % [tr(item.name_key), item.get_buff_text()])
	_refresh()
