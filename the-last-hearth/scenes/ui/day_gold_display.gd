extends HBoxContainer
## Top-right "Day X" and gold, on one line (D6: two lines reached down over the fireplace of the tavern). Text comes from translation keys and refreshes on locale change.

@onready var _day_label: Label = %DayLabel
@onready var _gold_label: Label = %GoldLabel


func _ready() -> void:
	EventBus.day_changed.connect(_on_changed)
	EventBus.gold_changed.connect(_on_changed)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func get_day_text() -> String:
	return _day_label.text


func get_gold_text() -> String:
	return _gold_label.text


func _on_changed(_value: int) -> void:
	_refresh()


func _refresh() -> void:
	_day_label.text = tr(&"HUD_DAY") % GameState.day
	_gold_label.text = tr(&"HUD_GOLD") % GameState.gold
	queue_redraw()


## D5: the same dark plate as behind the hearts (HudPlate), as wide as the words.
func _draw() -> void:
	var wide: float = float(get_theme_constant(&"separation"))
	for label: Label in [_day_label, _gold_label]:
		wide += label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x
	draw_style_box(HudPlate.style(), Rect2(size.x - wide - 5.0, -2.0, wide + 9.0, size.y + 4.0))
