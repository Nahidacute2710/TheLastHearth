class_name SettingsMenu
extends Control
## Settings: language, bus volumes, fullscreen, first-play hints (S4) and key bindings. Opened from the main menu or the pause
## menu (which it hides and shows again on close). Every change is applied at once and written to
## settings.cfg through SaveManager. Esc (pause) closes it, or cancels a key capture first.
## Runs while the tree is paused. Rows are built in code from GameSettings.

signal closed

const SLIDER_STEP: float = 0.05
const KEY_BUTTON_WIDTH: float = 96.0
## Over the main menu the world must not show through; over the pause menu it is dimmed.
const DIM_OVER_MENU: float = 1.0
const DIM_OVER_GAME: float = 0.85
const VOLUME_ROWS: Dictionary[StringName, StringName] = {
	&"Master": &"SETTINGS_VOLUME_MASTER",
	&"Music": &"SETTINGS_VOLUME_MUSIC",
	&"SFX": &"SETTINGS_VOLUME_SFX",
	&"UI": &"SETTINGS_VOLUME_UI",
}
## P3 rows built in code, inserted after the hints switch.
const OPTION_BUTTON_WIDTH: float = 90.0
const SHAKE_KEYS: Array[StringName] = [&"SETTINGS_SHAKE_OFF", &"SETTINGS_SHAKE_LIGHT", &"SETTINGS_SHAKE_STRONG"]

@onready var _dim: ColorRect = $Dim
@onready var _language_button: Button = %LanguageButton
@onready var _volume_grid: GridContainer = %VolumeGrid
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _hints_check: CheckButton = %HintsCheck
@onready var _key_grid: GridContainer = %KeyGrid
@onready var _reset_keys_button: Button = %ResetKeysButton
@onready var _back_button: Button = %BackButton
@onready var _error_label: Label = %KeyError

var _sliders: Dictionary[StringName, HSlider] = {}
var _volume_labels: Dictionary[StringName, Label] = {}
var _key_buttons: Dictionary[StringName, Button] = {}
var _capturing: StringName = &""
var _text_size_button: Button = null
var _flashes_button: Button = null
var _warnings_button: Button = null
var _glow_button: Button = null
var _art_button: Button = null
var _shake_button: Button = null
var _brightness_button: Button = null
var _focus_pause_check: CheckButton = null
var _return_to: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_build_volume_rows()
	_build_key_rows()
	_build_comfort_rows()
	_language_button.pressed.connect(_on_language_pressed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_hints_check.toggled.connect(SaveManager.set_show_hints)
	_reset_keys_button.pressed.connect(_on_reset_keys_pressed)
	_back_button.pressed.connect(close)
	_wrap_columns()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _capturing != &"":
		_capture(event)
		return
	if (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


## Shows the menu over `from` (hidden until the menu closes).
func open(from: Control = null) -> void:
	_return_to = from
	_dim.color.a = DIM_OVER_GAME if from is PauseMenu else DIM_OVER_MENU
	if from != null:
		from.hide()
	_error_label.text = ""
	_capturing = &""
	_refresh()
	show()
	_back_button.grab_focus()


func close() -> void:
	_capturing = &""
	hide()
	if _return_to != null:
		_return_to.show()
		if _return_to.has_method(&"focus_settings_button"):
			_return_to.call(&"focus_settings_button")
	_return_to = null
	closed.emit()


func is_open() -> bool:
	return visible


func is_capturing() -> bool:
	return _capturing != &""


func press_language() -> void:
	_on_language_pressed()


func set_volume_slider(bus: StringName, value: float) -> void:
	_sliders[bus].value = value


func get_volume_text(bus: StringName) -> String:
	return _volume_labels[bus].text


func get_language_text() -> String:
	return _language_button.text


func set_fullscreen_check(enabled: bool) -> void:
	_fullscreen_check.button_pressed = enabled


func set_hints_check(enabled: bool) -> void:
	_hints_check.button_pressed = enabled


func is_hints_checked() -> bool:
	return _hints_check.button_pressed


func press_text_size() -> void:
	_text_size_button.pressed.emit()


func get_text_size_text() -> String:
	return _text_size_button.text


func press_art() -> void:
	_art_button.pressed.emit()


func get_art_text() -> String:
	return _art_button.text


func press_shake() -> void:
	_shake_button.pressed.emit()


func get_shake_text() -> String:
	return _shake_button.text


func press_brightness() -> void:
	_brightness_button.pressed.emit()


func get_brightness_text() -> String:
	return _brightness_button.text


func press_warnings() -> void:
	_warnings_button.pressed.emit()


func get_warnings_text() -> String:
	return _warnings_button.text


func press_glow() -> void:
	_glow_button.pressed.emit()


func get_glow_text() -> String:
	return _glow_button.text


func press_flashes() -> void:
	_flashes_button.pressed.emit()


func get_flashes_text() -> String:
	return _flashes_button.text


func set_focus_pause_check(enabled: bool) -> void:
	_focus_pause_check.button_pressed = enabled


func start_rebind(action: StringName) -> void:
	_key_buttons[action].pressed.emit()


func get_key_text(action: StringName) -> String:
	return _key_buttons[action].text


func get_error_text() -> String:
	return _error_label.text


func press_reset_keys() -> void:
	_reset_keys_button.pressed.emit()


func _build_volume_rows() -> void:
	for bus: StringName in VOLUME_ROWS:
		var label: Label = Label.new()
		label.text = VOLUME_ROWS[bus]
		_volume_grid.add_child(label)
		var slider: HSlider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = SLIDER_STEP
		slider.custom_minimum_size = Vector2(90.0, 0.0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(_on_volume_changed.bind(bus))
		_volume_grid.add_child(slider)
		_sliders[bus] = slider
		var percent: Label = Label.new()
		percent.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		percent.custom_minimum_size = Vector2(30.0, 0.0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_volume_grid.add_child(percent)
		_volume_labels[bus] = percent


func _build_comfort_rows() -> void:
	var column: Node = _hints_check.get_parent()
	var at: int = _hints_check.get_index() + 1
	_text_size_button = _add_option_row(column, at, &"SETTINGS_TEXT_SIZE", "TextSizeButton")
	_text_size_button.pressed.connect(func() -> void:
		SaveManager.set_large_text(not SaveManager.settings.large_text)
		_refresh())
	_flashes_button = _add_option_row(column, at + 1, &"SETTINGS_FLASHES", "FlashesButton")
	_flashes_button.pressed.connect(func() -> void:
		SaveManager.set_reduced_flashes(not SaveManager.settings.reduced_flashes)
		_refresh())
	_warnings_button = _add_option_row(column, at + 2, &"SETTINGS_WARNINGS", "WarningsButton")
	_warnings_button.pressed.connect(func() -> void:
		SaveManager.set_clearer_warnings(not SaveManager.settings.clearer_warnings)
		_refresh())
	_glow_button = _add_option_row(column, at + 3, &"SETTINGS_GLOW", "GlowButton")
	_glow_button.pressed.connect(func() -> void:
		SaveManager.set_soft_glow(not SaveManager.settings.soft_glow)
		_refresh())
	_art_button = _add_option_row(column, at + 4, &"SETTINGS_ART", "ArtButton")
	_art_button.pressed.connect(func() -> void:
		SaveManager.set_new_art(not SaveManager.settings.new_art)
		_refresh())
	offer_placeholders(OS.is_debug_build())
	_shake_button = _add_option_row(column, at + 5, &"SETTINGS_SHAKE", "ShakeButton")
	_shake_button.pressed.connect(func() -> void:
		SaveManager.set_screen_shake((SaveManager.settings.screen_shake + 1) % (GameSettings.SHAKE_STRONG + 1))
		_refresh())
	_brightness_button = _add_option_row(column, at + 6, &"SETTINGS_DARKNESS", "BrightnessButton")
	_brightness_button.pressed.connect(func() -> void:
		SaveManager.set_brighter(not SaveManager.settings.brighter)
		_refresh())
	_focus_pause_check = CheckButton.new()
	_focus_pause_check.name = "FocusPauseCheck"
	_focus_pause_check.text = "SETTINGS_PAUSE_ON_FOCUS_LOSS"
	_focus_pause_check.toggled.connect(SaveManager.set_pause_on_focus_loss)
	column.add_child(_focus_pause_check)
	column.move_child(_focus_pause_check, at + 7)


## D6.1: "Đồ họa: Mới / Tạm" is a tool of ours; players never see it.
func offer_placeholders(offered: bool) -> void:
	(_art_button.get_parent() as Control).visible = offered


func _add_option_row(column: Node, at: int, label_key: StringName, button_name: String) -> Button:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = label_key
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button: Button = Button.new()
	button.name = button_name
	button.theme_type_variation = &"CompactButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(OPTION_BUTTON_WIDTH, 0.0)
	row.add_child(button)
	column.add_child(row)
	column.move_child(row, at)
	return button


func _build_key_rows() -> void:
	for action: StringName in GameSettings.REBINDABLE_ACTIONS:
		var label: Label = Label.new()
		label.text = "ACTION_" + String(action).to_upper()
		_key_grid.add_child(label)
		var button: Button = Button.new()
		button.name = String(action)
		button.theme_type_variation = &"CompactButton"
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(KEY_BUTTON_WIDTH, 0.0)
		button.pressed.connect(_on_key_button_pressed.bind(action))
		_key_grid.add_child(button)
		_key_buttons[action] = button


func _refresh() -> void:
	var settings: GameSettings = SaveManager.settings
	_language_button.text = tr(&"LANGUAGE_NAME")
	for bus: StringName in _sliders:
		_sliders[bus].set_value_no_signal(settings.volumes.get(bus, 1.0))
		_volume_labels[bus].text = "%d%%" % roundi(settings.volumes.get(bus, 1.0) * 100.0)
	_fullscreen_check.set_pressed_no_signal(settings.fullscreen)
	_text_size_button.text = tr(&"SETTINGS_TEXT_LARGE" if settings.large_text else &"SETTINGS_TEXT_NORMAL")
	_warnings_button.text = tr(&"SETTINGS_WARNINGS_CLEARER" if settings.clearer_warnings else &"SETTINGS_WARNINGS_NORMAL")
	_flashes_button.text = tr(&"SETTINGS_FLASHES_REDUCED" if settings.reduced_flashes else &"SETTINGS_FLASHES_FULL")
	_glow_button.text = tr(&"SETTINGS_GLOW_ON" if settings.soft_glow else &"SETTINGS_GLOW_OFF")
	_art_button.text = tr(&"SETTINGS_ART_NEW" if settings.new_art else &"SETTINGS_ART_PLACEHOLDER")
	_shake_button.text = tr(SHAKE_KEYS[clampi(settings.screen_shake, 0, SHAKE_KEYS.size() - 1)])
	_brightness_button.text = tr(&"SETTINGS_DARKNESS_BRIGHTER" if settings.brighter else &"SETTINGS_DARKNESS_NORMAL")
	_focus_pause_check.set_pressed_no_signal(settings.pause_on_focus_loss)
	_hints_check.set_pressed_no_signal(settings.show_hints)
	for action: StringName in _key_buttons:
		if action == _capturing:
			_key_buttons[action].text = tr(&"SETTINGS_PRESS_KEY")
			continue
		_key_buttons[action].text = describe_binding(settings.get_events(action))


## "Key / Gamepad" text of a binding row: every key or mouse button, then the first gamepad input.
static func describe_binding(events: Array[InputEvent]) -> String:
	var names: PackedStringArray = []
	var pad_name: String = ""
	for event: InputEvent in events:
		if GameSettings.is_gamepad(event):
			if pad_name == "":
				pad_name = GameSettings.describe_event(event)
		elif not names.has(GameSettings.describe_event(event)):
			names.append(GameSettings.describe_event(event))
	if pad_name != "":
		names.append(pad_name)
	return " / ".join(names)


func _capture(event: InputEvent) -> void:
	var device_input: bool = event is InputEventKey or event is InputEventMouseButton or GameSettings.is_gamepad(event)
	var pressed: bool = device_input and event.is_pressed() and not event.is_echo()
	if event is InputEventJoypadMotion:
		pressed = GameSettings.is_bindable(event)
	if device_input or event.is_action(&"pause"):
		get_viewport().set_input_as_handled()
	if not pressed:
		return
	var action: StringName = _capturing
	# Esc, or the gamepad's fixed pause button (Start/Options), cancels the capture.
	var cancel: bool = event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE
	cancel = cancel or (event is InputEventJoypadButton and event.is_action(&"pause"))
	if cancel:
		_capturing = &""
		_refresh()
		_key_buttons[action].grab_focus()
		return
	if not GameSettings.is_bindable(event):
		return
	var conflict: StringName = SaveManager.rebind_action(action, event)
	_capturing = &""
	if conflict != &"":
		_error_label.text = tr(&"SETTINGS_KEY_IN_USE") % tr("ACTION_" + String(conflict).to_upper())
	else:
		_error_label.text = ""
	_refresh()
	_key_buttons[action].grab_focus()


func _on_key_button_pressed(action: StringName) -> void:
	_capturing = action
	_error_label.text = ""
	_refresh()


func _on_language_pressed() -> void:
	SaveManager.set_locale("vi" if SaveManager.settings.locale == "en" else "en")


func _on_volume_changed(value: float, bus: StringName) -> void:
	SaveManager.set_volume(bus, value)
	_volume_labels[bus].text = "%d%%" % roundi(value * 100.0)


func _on_fullscreen_toggled(enabled: bool) -> void:
	SaveManager.set_fullscreen(enabled)


func _on_reset_keys_pressed() -> void:
	SaveManager.reset_key_bindings()
	_error_label.text = ""
	_refresh()


## D1: the settings scroll when they do not fit; the Back button stays below them.
func _wrap_columns() -> void:
	var frame: Control = $Center/Frame as Control
	var columns: Control = $Center/Frame/Columns as Control
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	columns.owner = null
	frame.remove_child(columns)
	frame.add_child(rows)
	rows.add_child(columns)
	_back_button.owner = null
	_back_button.get_parent().remove_child(_back_button)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back_button.custom_minimum_size.x = 160.0
	rows.add_child(_back_button)
	PanelFit.wrap(self, frame, columns)
