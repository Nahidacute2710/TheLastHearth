class_name GameSettings
extends RefCounted
## Player settings, kept apart from the game save (user://settings.cfg, read and written by SaveManager):
## language, bus volumes, fullscreen, first-play hints and key bindings. "New Game" never touches them.
## Key bindings are stored as plain dictionaries ({"type": "key", "physical_keycode": n},
## {"type": "mouse", "button_index": n}, {"type": "joy_button", "button_index": n} or
## {"type": "joy_axis", "axis": n, "value": ±1}); nothing else in the file is turned into an object.
## P2: keyboard/mouse and gamepad are bound separately: rebinding one never removes the other, and
## an action with no custom binding for a device keeps that device's defaults.

const SETTINGS_VERSION: int = 1
const LOCALES: Array[String] = ["en", "vi"]
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"UI"]
## P3 text size: pixel fonts only render cleanly at their native sizes, so "large" moves the small
## HUD font (Galmuri9 10 px) to the main one (Galmuri11 12 px); body text is already 12 px.
const HUD_FONT_NORMAL: FontVariation = preload("res://resources/ui/fnt_hud.tres")
const HUD_FONT_LARGE: FontVariation = preload("res://resources/ui/fnt_main.tres")
const HUD_SIZE_NORMAL: int = 10
const HUD_SIZE_LARGE: int = 12

## P3 reduced flashes, read by visual effects (enemy blink, glints, screen edge, crits).
static var flashes_reduced: bool = false
## D6: patterns over the danger zones, not only colours. Read by WarningPattern.
static var clear_warnings: bool = false
## D6: the soft halo round fire, the dearest part of a frame on a weak graphics card. Read by GlowEnvironment.
static var glow_on: bool = true
const SHAKE_OFF: int = 0
const SHAKE_LIGHT: int = 1
const SHAKE_STRONG: int = 2
## VFX batch: optional screen shake for very heavy hits only (SHAKE_*). Read by ScreenShake.
static var shake_level: int = SHAKE_LIGHT
## Phong cách v2: Settings "Độ tối: Thường / Sáng hơn" (true = brighter). Read by SceneLight.
static var brighter_scenes: bool = false
## Actions the player can rebind. `pause` (Esc) stays fixed so menus can always be closed.
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"movement_up", &"movement_down", &"movement_left", &"movement_right",
	&"interact", &"attack", &"dodge", &"inventory",
	&"special", &"guard", &"skill_1", &"skill_2", &"skill_3", &"swap_weapon", &"lunch",
]
## D1: settings written before the slots became free keep their keys under the new names.
const RENAMED_ACTIONS: Dictionary[String, StringName] = {
	"skill_combat": &"skill_1", "skill_spell": &"skill_2", "skill_move": &"skill_3",
}
const FIXED_ACTIONS: Array[StringName] = [&"pause"]

var locale: String = "en"
var volumes: Dictionary[StringName, float] = {}
var fullscreen: bool = false
## S4: first-play hints on screen.
var show_hints: bool = true
## P3 accessibility and comfort.
var large_text: bool = false
var reduced_flashes: bool = false
## D6: "Báo đòn: Thường / Rõ hơn".
var clearer_warnings: bool = false
## D6: "Quầng sáng: Bật / Tắt (nhẹ máy)".
var soft_glow: bool = true
var pause_on_focus_loss: bool = true
## Lô Art Thử Nghiệm: "Đồ họa: Mới / Tạm" (true = new pixel art where it exists).
var new_art: bool = true
## VFX batch: Settings "Rung màn hình: Tắt / Nhẹ / Mạnh", default Light (owner 2026-12-23).
var screen_shake: int = SHAKE_LIGHT
## Phong cách v2: "Độ tối: Thường / Sáng hơn" (dark dungeons lit by fire, or a lighter ambient).
var brighter: bool = false
## Only actions that differ from the defaults are stored here (custom events of either device).
var bindings: Dictionary[StringName, Array] = {}

var _default_events: Dictionary[StringName, Array] = {}


func _init() -> void:
	for action: StringName in REBINDABLE_ACTIONS + FIXED_ACTIONS:
		if InputMap.has_action(action):
			_default_events[action] = InputMap.action_get_events(action).duplicate()
	reset_to_defaults()


func reset_to_defaults() -> void:
	locale = _default_locale()
	for bus: StringName in BUSES:
		volumes[bus] = 1.0
	fullscreen = false
	show_hints = true
	large_text = false
	reduced_flashes = false
	clearer_warnings = false
	soft_glow = true
	pause_on_focus_loss = true
	new_art = true
	screen_shake = SHAKE_LIGHT
	brighter = false
	bindings.clear()


## Applies everything to the engine: locale, bus volumes, window mode and the InputMap.
func apply() -> void:
	apply_locale()
	for bus: StringName in BUSES:
		apply_volume(bus)
	apply_fullscreen()
	apply_text_size()
	apply_flashes()
	apply_art()
	apply_shake()
	apply_brightness()
	apply_bindings()


## Swaps the HUD font in the project theme (every Label using HudLabel follows at once).
func apply_text_size() -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme == null:
		return
	theme.set_font(&"font", &"HudLabel", HUD_FONT_LARGE if large_text else HUD_FONT_NORMAL)
	theme.set_font_size(&"font_size", &"HudLabel", HUD_SIZE_LARGE if large_text else HUD_SIZE_NORMAL)


func apply_flashes() -> void:
	flashes_reduced = reduced_flashes
	clear_warnings = clearer_warnings
	glow_on = soft_glow


func apply_shake() -> void:
	shake_level = clampi(screen_shake, SHAKE_OFF, SHAKE_STRONG)


func apply_brightness() -> void:
	brighter_scenes = brighter
	SceneLight.refresh_current()


## The placeholders are for whoever makes the game: a release build always shows the drawn art, whatever
## an older settings file says.
func apply_art() -> void:
	ArtStyle.set_use_new(new_art or not OS.is_debug_build(), true)


func apply_locale() -> void:
	TranslationServer.set_locale(locale)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.title = TranslationServer.translate(&"GAME_TITLE")


func apply_volume(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var linear: float = volumes.get(bus, 1.0)
	AudioServer.set_bus_mute(index, linear <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))


func apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window: Window = Engine.get_main_loop().root as Window
	if window == null:
		return
	var wanted: Window.Mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	if window.mode != wanted:
		window.mode = wanted


func apply_bindings() -> void:
	for action: StringName in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		for event: InputEvent in get_events(action):
			InputMap.action_add_event(action, event)


## Events currently bound to an action: per device (keyboard/mouse, gamepad), the custom binding
## when there is one, else the default.
func get_events(action: StringName) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	var custom: Array = bindings.get(action, [])
	for gamepad: bool in [false, true]:
		var source: Array = custom if _has_device(custom, gamepad) else _default_events.get(action, [])
		for event: Variant in source:
			if event is InputEvent and is_gamepad(event as InputEvent) == gamepad:
				events.append(event as InputEvent)
	return events


## The rebindable or fixed action that already uses this key/button, or &"".
func find_action_using(event: InputEvent) -> StringName:
	for action: StringName in REBINDABLE_ACTIONS + FIXED_ACTIONS:
		for bound: InputEvent in get_events(action):
			if same_input(bound, event):
				return action
	return &""


## Binds one key, mouse button or gamepad input to an action, replacing only that device's binding.
## Returns the action that already uses it (and changes nothing), or &"" on success.
func rebind(action: StringName, event: InputEvent) -> StringName:
	if not REBINDABLE_ACTIONS.has(action) or not is_bindable(event):
		return &"invalid"
	event = dict_to_event(event_to_dict(event))
	var owner: StringName = find_action_using(event)
	if owner != &"" and owner != action:
		return owner
	var kept: Array = []
	for custom: Variant in bindings.get(action, []):
		if custom is InputEvent and is_gamepad(custom as InputEvent) != is_gamepad(event):
			kept.append(custom)
	kept.append(event)
	bindings[action] = kept
	apply_bindings()
	return &""


func reset_bindings() -> void:
	bindings.clear()
	apply_bindings()


func to_config() -> ConfigFile:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("meta", "settings_version", SETTINGS_VERSION)
	config.set_value("general", "locale", locale)
	for bus: StringName in BUSES:
		config.set_value("audio", String(bus).to_lower(), volumes.get(bus, 1.0))
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("general", "show_hints", show_hints)
	config.set_value("general", "pause_on_focus_loss", pause_on_focus_loss)
	config.set_value("display", "large_text", large_text)
	config.set_value("display", "reduced_flashes", reduced_flashes)
	config.set_value("display", "clearer_warnings", clearer_warnings)
	config.set_value("display", "soft_glow", soft_glow)
	config.set_value("display", "new_art", new_art)
	config.set_value("display", "screen_shake", screen_shake)
	config.set_value("display", "brighter", brighter)
	for action: StringName in bindings:
		var list: Array = []
		for event: Variant in bindings[action]:
			if event is InputEvent:
				list.append(event_to_dict(event as InputEvent))
		config.set_value("keys", String(action), list)
	return config


## Reads values from a config; anything missing or of the wrong type keeps its default.
func from_config(config: ConfigFile) -> void:
	reset_to_defaults()
	var saved_locale: Variant = config.get_value("general", "locale", locale)
	if saved_locale is String and LOCALES.has(saved_locale):
		locale = saved_locale
	for bus: StringName in BUSES:
		var value: Variant = config.get_value("audio", String(bus).to_lower(), 1.0)
		if value is float or value is int:
			volumes[bus] = clampf(float(value), 0.0, 1.0)
	var saved_fullscreen: Variant = config.get_value("display", "fullscreen", false)
	if saved_fullscreen is bool:
		fullscreen = saved_fullscreen
	var saved_hints: Variant = config.get_value("general", "show_hints", true)
	if saved_hints is bool:
		show_hints = saved_hints
	var saved_focus: Variant = config.get_value("general", "pause_on_focus_loss", true)
	if saved_focus is bool:
		pause_on_focus_loss = saved_focus
	var saved_large: Variant = config.get_value("display", "large_text", false)
	if saved_large is bool:
		large_text = saved_large
	var saved_flashes: Variant = config.get_value("display", "reduced_flashes", false)
	if saved_flashes is bool:
		reduced_flashes = saved_flashes
	var saved_warnings: Variant = config.get_value("display", "clearer_warnings", false)
	if saved_warnings is bool:
		clearer_warnings = saved_warnings
	var saved_glow: Variant = config.get_value("display", "soft_glow", true)
	if saved_glow is bool:
		soft_glow = saved_glow
	var saved_art: Variant = config.get_value("display", "new_art", true)
	if saved_art is bool:
		new_art = saved_art
	var saved_shake: Variant = config.get_value("display", "screen_shake", SHAKE_LIGHT)
	if saved_shake is int and saved_shake >= SHAKE_OFF and saved_shake <= SHAKE_STRONG:
		screen_shake = saved_shake
	var saved_brighter: Variant = config.get_value("display", "brighter", false)
	if saved_brighter is bool:
		brighter = saved_brighter
	if config.has_section("keys"):
		for key: String in config.get_section_keys("keys"):
			var action: StringName = RENAMED_ACTIONS.get(key, StringName(key))
			var list: Variant = config.get_value("keys", key)
			if not REBINDABLE_ACTIONS.has(action) or not list is Array:
				continue
			var events: Array = []
			for entry: Variant in list:
				var event: InputEvent = dict_to_event(entry)
				if event != null and not (RENAMED_ACTIONS.has(key) and _is_default_of_other(action, event)):
					events.append(event)
			if not events.is_empty():
				bindings[action] = events


## Keys, mouse buttons, gamepad buttons and a pushed stick/trigger can be bound; the wheel only as one input.
static func is_bindable(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return true
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) >= 0.5
	if event is InputEventMouseButton:
		var index: MouseButton = (event as InputEventMouseButton).button_index
		return index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	return event is InputEventKey and not event_to_dict(event).is_empty()


static func is_gamepad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## Short name of a key, mouse button (translated) or gamepad input for menus and the HUD.
static func describe_event(event: InputEvent) -> String:
	if is_gamepad(event):
		return InputGlyphs.describe(event)
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		return key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return TranslationServer.translate(&"KEY_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return TranslationServer.translate(&"KEY_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return TranslationServer.translate(&"KEY_MOUSE_MIDDLE")
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				return TranslationServer.translate(&"KEY_MOUSE_WHEEL")
			var other:
				return TranslationServer.translate(&"KEY_MOUSE_OTHER") % int(other)
	return "?"


static func normalize_locale(value: String) -> String:
	for code: String in LOCALES:
		if value.begins_with(code):
			return code
	return ""


static func same_input(a: InputEvent, b: InputEvent) -> bool:
	var da: Dictionary = event_to_dict(a)
	return not da.is_empty() and da == event_to_dict(b)


static func event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: int = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return {"type": "key", "physical_keycode": code}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button_index": (event as InputEventMouseButton).button_index}
	if event is InputEventJoypadButton:
		return {"type": "joy_button", "button_index": (event as InputEventJoypadButton).button_index}
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		return {"type": "joy_axis", "axis": motion.axis, "value": 1 if motion.axis_value > 0.0 else -1}
	return {}


static func dict_to_event(value: Variant) -> InputEvent:
	if not value is Dictionary:
		return null
	var data: Dictionary = value as Dictionary
	var type: Variant = data.get("type")
	if type == "key" and (data.get("physical_keycode") is int or data.get("physical_keycode") is float):
		var code: int = int(data["physical_keycode"])
		if code <= 0:
			return null
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code as Key
		return key
	if type == "mouse" and (data.get("button_index") is int or data.get("button_index") is float):
		var index: int = int(data["button_index"])
		if index < MOUSE_BUTTON_LEFT or index > MOUSE_BUTTON_XBUTTON2:
			return null
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = index as MouseButton
		return button
	if type == "joy_button" and (data.get("button_index") is int or data.get("button_index") is float):
		var joy_index: int = int(data["button_index"])
		if joy_index < 0 or joy_index >= JOY_BUTTON_SDL_MAX:
			return null
		var joy_button: InputEventJoypadButton = InputEventJoypadButton.new()
		joy_button.button_index = joy_index as JoyButton
		return joy_button
	if type == "joy_axis" and (data.get("axis") is int or data.get("axis") is float) \
			and (data.get("value") is int or data.get("value") is float):
		var axis: int = int(data["axis"])
		var direction: float = float(data["value"])
		if axis < 0 or axis >= JOY_AXIS_SDL_MAX or absf(direction) < 0.5:
			return null
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = axis as JoyAxis
		motion.axis_value = signf(direction)
		return motion
	return null


static func _default_locale() -> String:
	var from_os: String = normalize_locale(OS.get_locale_language())
	return from_os if from_os != "" else "en"


## An old skill binding that now is another action's default key (Shift is the guard) is dropped.
func _is_default_of_other(action: StringName, event: InputEvent) -> bool:
	for other: StringName in _default_events:
		if other == action:
			continue
		for bound: Variant in _default_events[other]:
			if bound is InputEvent and same_input(bound as InputEvent, event):
				return true
	return false


static func _has_device(events: Array, gamepad: bool) -> bool:
	for event: Variant in events:
		if event is InputEvent and is_gamepad(event as InputEvent) == gamepad:
			return true
	return false
