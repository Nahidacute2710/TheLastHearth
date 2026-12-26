class_name BossBar
extends Control
## Boss health bar at the top centre of the screen (L4). Shown while a boss fights the player
## (EventBus.boss_fight_started), updated on boss_health_changed, hidden on boss_fight_ended.
## C3.1: thin marks where later phases start (boss_phases_set) and the loop clock right of the bar
## (boss_loop_changed), both made in code.

const MARK_COLOR: Color = Color(0.95, 0.9, 0.8, 0.9)
const CLOCK_GAP: float = 4.0

@onready var _name_label: Label = %NameLabel
@onready var _fill: ColorRect = %Fill
@onready var _back: ColorRect = %Back

var _ratio: float = 1.0
var _marks: PackedFloat32Array = PackedFloat32Array()
var _mark_rects: Array[ColorRect] = []
var _clock: BossLoopClock = null
## D1: the crack under the health.
var _crack: float = 0.0
var _crack_back: ColorRect = null
var _crack_fill: ColorRect = null
## D5: phase 3 of the Breath: no health any more, a row of hearths to light.
var _share: FireShareRow = null


func _ready() -> void:
	add_to_group(ScreenInsets.TOP)
	hide()
	EventBus.boss_fight_started.connect(_on_fight_started)
	EventBus.boss_health_changed.connect(_on_health_changed)
	EventBus.boss_fight_ended.connect(_on_fight_ended)
	EventBus.boss_knelt.connect(func(_boss: Enemy) -> void: hide())  # beaten: the bar has nothing more to say
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.boss_phases_set.connect(_on_phases_set)
	EventBus.boss_loop_changed.connect(_on_loop_changed)
	_back.resized.connect(_apply_ratio)
	EventBus.boss_crack_changed.connect(_on_crack_changed)
	_crack_back = ColorRect.new()
	_crack_back.color = CrackMeter.COLD_DARK
	_crack_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_crack_back)
	_crack_fill = ColorRect.new()
	_crack_fill.color = CrackMeter.COLD
	_crack_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crack_back.add_child(_crack_fill)
	EventBus.fire_share_changed.connect(_on_share_changed)
	_share = FireShareRow.new()
	_share.name = "FireShareRow"
	_share.hide()
	add_child(_share)
	_clock = BossLoopClock.new()
	_clock.name = "LoopClock"
	_clock.visible = false
	_back.add_child(_clock)


func get_name_text() -> String:
	return _name_label.text


func get_ratio() -> float:
	return _ratio


## Phase marks shown now (tests).
func get_marks() -> PackedFloat32Array:
	return _marks


func get_clock() -> BossLoopClock:
	return _clock


func _on_fight_started(name_key: StringName, current: int, maximum: int) -> void:
	_name_label.text = tr(name_key)
	_on_phases_set(PackedFloat32Array())
	_crack = 0.0
	_clock.visible = false
	_share.hide()
	_back.show()
	_on_health_changed(current, maximum)
	show()


## The health bar leaves; nothing of it comes back while the fire is shared.
func _on_share_changed(done: int, total: int) -> void:
	_back.hide()
	_share.visible = done >= 0
	visible = done >= 0
	_name_label.text = tr(&"BOSS_SHARE_TITLE")
	_share.set_state(maxi(done, 0), total)


func get_share_row() -> FireShareRow:
	return _share


func is_health_shown() -> bool:
	return visible and _back.visible


func get_crack_ratio() -> float:
	return _crack


func _on_crack_changed(ratio: float, shattered: bool) -> void:
	_crack = ratio
	_crack_fill.color = CrackMeter.COLD.lightened(0.6) if shattered else CrackMeter.COLD
	_apply_ratio()


func _on_health_changed(current: int, maximum: int) -> void:
	_ratio = clampf(float(current) / maxf(float(maximum), 1.0), 0.0, 1.0)
	_apply_ratio()


func _on_fight_ended(_defeated: bool) -> void:
	hide()


func _on_level_changed(_level_id: StringName) -> void:
	hide()


func _on_phases_set(ratios: PackedFloat32Array) -> void:
	_marks = ratios
	for rect: ColorRect in _mark_rects:
		rect.queue_free()
	_mark_rects.clear()
	for ratio: float in ratios:
		var rect: ColorRect = ColorRect.new()
		rect.color = MARK_COLOR
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_back.add_child(rect)
		_mark_rects.append(rect)
	_apply_ratio()


func _on_loop_changed(label_key: StringName, progress: float, window_open: bool) -> void:
	_clock.visible = true
	_clock.set_state(tr(label_key) if label_key != &"" else "", progress, window_open)


func _apply_ratio() -> void:
	_fill.size = Vector2(_back.size.x * _ratio, _back.size.y)
	for i: int in _mark_rects.size():
		_mark_rects[i].position = Vector2(roundf(_back.size.x * _marks[i]), -1.0)
		_mark_rects[i].size = Vector2(1.0, _back.size.y + 2.0)
	if _crack_back != null:
		_crack_back.position = Vector2(0.0, _back.size.y + 2.0)
		_crack_back.size = Vector2(_back.size.x, 3.0)
		_crack_fill.position = Vector2(0.0, 0.5)
		_crack_fill.size = Vector2(_back.size.x * _crack, 2.0)
	if _clock != null:
		_clock.position = Vector2(_back.size.x + CLOCK_GAP, (_back.size.y - _clock.custom_minimum_size.y) * 0.5)
