class_name CookPanel
extends Control
## Stove panel (L5), opened from the stove. One row per recipe: dish icon, name, ingredients
## (need / have in the stash), the buff it gives when eaten, and a Cook button (disabled with the
## reason when something is missing). A recipe that needs the Hollow Foreman is shown as "???".
## Cooking closes the panel. Pauses the world; Esc (pause) or Close closes it.

const ICON_SIZE: Vector2 = Vector2(32, 32)
const BUTTON_WIDTH: float = 96.0
const LOCKED_ICON_TINT: Color = Color(0.0, 0.0, 0.0, 0.6)
## The recipe list scrolls past this height so the panel always fits the 640×360 screen (8 recipes
## since the Ash Forest ran off the top and bottom).
const MAX_LIST_HEIGHT: float = 262.0

var _stove: Node2D = null
var _recipes: Array[RecipeData] = []
var _buttons: Array[Button] = []
var _needs_labels: Array[Label] = []

@onready var _list: VBoxContainer = %List
@onready var _scroll: ScrollContainer = %Scroll
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	EventBus.cook_panel_requested.connect(open)
	_close_button.pressed.connect(close)


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_build_rows()


func open(stove: Node2D) -> void:
	if visible or get_tree().paused or stove == null:
		return
	_stove = stove
	_recipes = stove.call(&"get_offered_recipes")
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


func get_row_count() -> int:
	return _buttons.size()


func get_button_text(index: int) -> String:
	return _buttons[index].text


func is_button_enabled(index: int) -> bool:
	return not _buttons[index].disabled


func get_needs_text(index: int) -> String:
	return _needs_labels[index].text


func press_cook(index: int) -> void:
	if not _buttons[index].disabled:
		_buttons[index].pressed.emit()


func _build_rows() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_needs_labels.clear()
	for recipe: RecipeData in _recipes:
		_list.add_child(_make_row(recipe))
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, MAX_LIST_HEIGHT)
	_scroll.scroll_vertical = 0


func _make_row(recipe: RecipeData) -> Control:
	var unlocked: bool = recipe.is_unlocked()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var icon: TextureRect = TextureRect.new()
	icon.texture = recipe.result.icon
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not unlocked:
		icon.modulate = LOCKED_ICON_TINT
	row.add_child(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 0)
	var name_label: Label = _label(tr(recipe.result.name_key) if unlocked else tr(&"COOK_LOCKED_NAME"))
	text.add_child(name_label)
	var needs: Label = _label(_needs_text(recipe) if unlocked else tr(&"COOK_LOCKED"))
	needs.modulate = Color(1.0, 1.0, 1.0, 0.75)
	text.add_child(needs)
	if unlocked:
		var buff: Label = _label(tr(&"COOK_BUFF") % recipe.result.get_buff_text())
		buff.theme_type_variation = &"HudGoldLabel"
		text.add_child(buff)
	row.add_child(text)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 0.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.theme_type_variation = &"CompactButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var batch: int = _stove.call(&"get_batch_size", recipe) if unlocked else 0
	if not unlocked:
		button.text = "—"
		button.disabled = true
	elif _stove.call(&"is_cooking"):
		button.text = tr(&"COOK_BUSY")
		button.disabled = true
	elif not GameState.stash.can_add(recipe.result, recipe.result_count):
		button.text = tr(&"COOK_STASH_FULL")
		button.disabled = true
	elif batch <= 0:
		button.text = tr(&"COOK_MISSING")
		button.disabled = true
	else:
		button.text = tr(&"COOK_BUTTON") if batch == 1 else tr(&"COOK_BUTTON_BATCH") % batch
	button.pressed.connect(_on_cook_pressed.bind(recipe))
	row.add_child(button)
	_buttons.append(button)
	_needs_labels.append(needs)
	return row


func _label(value: String) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	return label


func _needs_text(recipe: RecipeData) -> String:
	var parts: PackedStringArray = []
	for ingredient: RecipeIngredient in recipe.ingredients:
		parts.append(tr(&"COOK_INGREDIENT") % [ingredient.count, tr(ingredient.item.name_key), GameState.stash.count_of(ingredient.item)])
	return tr(&"COOK_NEEDS") % ", ".join(parts)


func _focus_first_enabled() -> void:
	for button: Button in _buttons:
		if not button.disabled:
			button.grab_focus()
			return
	_close_button.grab_focus()


func _on_cook_pressed(recipe: RecipeData) -> void:
	if _stove != null and is_instance_valid(_stove) and _stove.call(&"cook", recipe):
		EventBus.sfx_requested.emit(&"ui_click")
		close()
