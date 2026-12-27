extends VBoxContainer
## Short messages at the bottom of the screen (e.g. "Stored 3 Cave Mushroom"). Text comes from translation keys.

const SHOW_TIME: float = 2.0
const FADE_TIME: float = 0.4
const MAX_LINES: int = 4
## Bottom edge of the messages (px from the bottom of the screen) and the gap over Maren's band.
const BOTTOM_EDGE: float = 24.0
const BAND_GAP: float = 4.0
## D1: longer messages wrap at this width (px). D6: the skill keys on the left stay clear.
const MAX_WIDTH: float = 296.0


func _ready() -> void:
	EventBus.items_stored.connect(_on_items_stored)
	EventBus.toast_requested.connect(_on_toast_requested)


func _process(_delta: float) -> void:
	if get_child_count() > 0:
		var edge: float = maxf(BOTTOM_EDGE, ScreenInsets.bottom(get_tree()) + BAND_GAP)
		offset_top += -edge - offset_bottom
		offset_bottom = -edge


## D2.1: words wait until a boss's last scene is over.
func _on_toast_requested(message: String) -> void:
	var level: Level = SceneRouter.get_current_level()
	if level != null:
		level.after_ending(show_message.bind(message))
	else:
		show_message(message)


func show_message(message: String) -> void:
	while get_child_count() >= MAX_LINES:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var line: Label = Label.new()
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.text = message
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.add_theme_stylebox_override(&"normal", _plate())
	add_child(line)
	if line.get_combined_minimum_size().x > MAX_WIDTH:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = MAX_WIDTH
	var tween: Tween = line.create_tween()
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(line, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(line.queue_free)


## D6: the same dark plate as the corners of the HUD, with room for the words.
static func _plate() -> StyleBoxFlat:
	var plate: StyleBoxFlat = HudPlate.style().duplicate() as StyleBoxFlat
	plate.content_margin_left = 6.0
	plate.content_margin_right = 6.0
	return plate


func get_messages() -> PackedStringArray:
	var messages: PackedStringArray = []
	for child: Node in get_children():
		if child is Label and not child.is_queued_for_deletion():
			messages.append((child as Label).text)
	return messages


func _on_items_stored(item: ItemData, count: int) -> void:
	show_message(tr(&"TOAST_ITEMS_STORED") % [count, tr(item.name_key)])
