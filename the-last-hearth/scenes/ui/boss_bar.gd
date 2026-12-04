class_name BossBar
extends Control
## Boss health bar at the top centre of the screen (L4). Shown while a boss fights the player
## (EventBus.boss_fight_started), updated on boss_health_changed, hidden on boss_fight_ended.

@onready var _name_label: Label = %NameLabel
@onready var _fill: ColorRect = %Fill
@onready var _back: ColorRect = %Back

var _ratio: float = 1.0


func _ready() -> void:
	hide()
	EventBus.boss_fight_started.connect(_on_fight_started)
	EventBus.boss_health_changed.connect(_on_health_changed)
	EventBus.boss_fight_ended.connect(_on_fight_ended)
	EventBus.level_changed.connect(_on_level_changed)
	_back.resized.connect(_apply_ratio)


func get_name_text() -> String:
	return _name_label.text


func get_ratio() -> float:
	return _ratio


func _on_fight_started(name_key: StringName, current: int, maximum: int) -> void:
	_name_label.text = tr(name_key)
	_on_health_changed(current, maximum)
	show()


func _on_health_changed(current: int, maximum: int) -> void:
	_ratio = clampf(float(current) / maxf(float(maximum), 1.0), 0.0, 1.0)
	_apply_ratio()


func _on_fight_ended(_defeated: bool) -> void:
	hide()


func _on_level_changed(_level_id: StringName) -> void:
	hide()


func _apply_ratio() -> void:
	_fill.size = Vector2(_back.size.x * _ratio, _back.size.y)
