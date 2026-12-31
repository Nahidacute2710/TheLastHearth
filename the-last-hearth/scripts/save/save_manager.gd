extends Node
## Reads and writes the JSON save (one slot) through SafeFile, which keeps the two saves before it.
## A save that cannot be read (bad JSON, empty, missing fields) is renamed to .bak, reported, never
## applied, and the newest good copy takes its place (D7). One that cannot be written is reported with
## save_failed and tried again until it works. A save from an older save_version
## (the redesign broke old saves on purpose, 2026-12-11) is kept as a copy next to the save and the
## menu asks for a new game; there is no migration.
## Saved: day, gold, stash, equipped weapon, served customers, food buff, hearth level and letters,
## weapon forge levels, story flags, affinity, quests. Not saved: player position, bag.
## Player settings (language, volumes, fullscreen, keys) live apart in user://settings.cfg (GameSettings),
## so "New Game" never resets them. Saves from before VS-A kept the language in "settings.locale":
## it is read once, when no settings file exists yet, and moved to settings.cfg.

## UNREADABLE: the file is there and the system will not open it (locked, no right to). Left alone.
enum LoadResult { OK, NO_SAVE, CORRUPT, UNSUPPORTED_VERSION, OUTDATED_VERSION, UNREADABLE }

## 2: gameplay redesign (C1). Version 1 saves are not migrated.
const SAVE_VERSION: int = 2
const SAVE_DIR: String = "user://saves/"
const SAVE_FILE_NAME: String = "slot_1.json"
## D6.1: the demo writes here when slot_1 belongs to a full game that went past the demo.
const DEMO_FILE_NAME: String = "slot_demo.json"
const GAME_VERSION_FALLBACK: String = "0.1.0"
const SETTINGS_DIR: String = "user://"
const SETTINGS_FILE_NAME: String = "settings.cfg"
## Seconds until a save that failed is tried again by itself.
const TRY_AGAIN: float = 5.0

## Changeable so tests never touch the real save.
var save_dir: String = SAVE_DIR
## The demo and the full game share the folder; the demo keeps its hands off a save it cannot hold.
var is_demo: bool = GameState.is_demo_build()
## Autosave is ignored while false (tests, or before a game has started).
var autosave_enabled: bool = true
## Changeable so tests never touch the real settings.
var settings_dir: String = SETTINGS_DIR
var settings: GameSettings = null
var _autosave_waiting: bool = false

## Translation key describing the last load problem, or &"" (shown by the main menu).
var last_error_key: StringName = &""
## What belongs into its %s and %d.
var last_error_args: Array = []
## OK, or why the last save_game() did not reach the disk.
var last_write_error: Error = OK
var _try_again_in: float = -1.0


func _ready() -> void:
	OldFolder.carry_over()
	settings = GameSettings.new()
	EventBus.autosave_requested.connect(_on_autosave_requested)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _try_again_in < 0.0:
		return
	_try_again_in -= delta
	if _try_again_in < 0.0:
		_on_autosave_requested()


func get_settings_path() -> String:
	return settings_dir.path_join(SETTINGS_FILE_NAME)


## Reads settings.cfg (or migrates the language from an old save) and applies everything.
## A missing or unreadable file gives defaults and never crashes.
func load_settings() -> void:
	var config: ConfigFile = _read_settings()
	if config != null:
		settings.from_config(config)
	else:
		settings.reset_to_defaults()
		var migrated: String = _locale_from_old_save()
		if migrated != "":
			settings.locale = migrated
		save_settings()
	settings.apply()


## The settings file, or its newest copy that can be read; null when there is none.
func _read_settings() -> ConfigFile:
	for path: String in SafeFile.copies(get_settings_path()):
		var config: ConfigFile = ConfigFile.new()
		if config.load(path) == OK and not config.get_sections().is_empty():
			return config
		push_warning("SaveManager: unreadable settings file %s." % path)
	return null


func save_settings() -> bool:
	var error: Error = SafeFile.write(get_settings_path(), settings.to_config().encode_to_text())
	if error != OK:
		push_error("SaveManager: cannot write settings (%s)." % error_string(error))
		return false
	return true


## Back to defaults in memory and in the engine, without writing the file (tests).
func reset_settings() -> void:
	settings.reset_to_defaults()
	settings.apply()


func set_locale(locale: String) -> void:
	var code: String = GameSettings.normalize_locale(locale)
	if code == "":
		return
	settings.locale = code
	settings.apply_locale()
	save_settings()


func set_volume(bus: StringName, linear: float) -> void:
	settings.volumes[bus] = clampf(linear, 0.0, 1.0)
	settings.apply_volume(bus)
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	settings.fullscreen = enabled
	settings.apply_fullscreen()
	save_settings()


func set_show_hints(enabled: bool) -> void:
	settings.show_hints = enabled
	save_settings()


func set_large_text(enabled: bool) -> void:
	settings.large_text = enabled
	settings.apply_text_size()
	save_settings()


func set_reduced_flashes(enabled: bool) -> void:
	settings.reduced_flashes = enabled
	settings.apply_flashes()
	save_settings()


func set_clearer_warnings(enabled: bool) -> void:
	settings.clearer_warnings = enabled
	settings.apply_flashes()
	save_settings()


func set_soft_glow(enabled: bool) -> void:
	settings.soft_glow = enabled
	settings.apply_flashes()
	save_settings()


func set_new_art(enabled: bool) -> void:
	settings.new_art = enabled
	settings.apply_art()
	save_settings()


func set_screen_shake(level: int) -> void:
	settings.screen_shake = clampi(level, GameSettings.SHAKE_OFF, GameSettings.SHAKE_STRONG)
	settings.apply_shake()
	save_settings()


func set_brighter(enabled: bool) -> void:
	settings.brighter = enabled
	settings.apply_brightness()
	save_settings()


func set_pause_on_focus_loss(enabled: bool) -> void:
	settings.pause_on_focus_loss = enabled
	save_settings()


## Returns the action already using the input (nothing changed), or &"" when the binding was saved.
func rebind_action(action: StringName, event: InputEvent) -> StringName:
	var conflict: StringName = settings.rebind(action, event)
	if conflict == &"":
		save_settings()
	return conflict


func reset_key_bindings() -> void:
	settings.reset_bindings()
	save_settings()


func get_save_path() -> String:
	return save_dir.path_join(_file_name())


func get_backup_path() -> String:
	return get_save_path() + ".bak"


func _file_name() -> String:
	return DEMO_FILE_NAME if is_demo and DemoSave.any_goes_past(save_dir.path_join(SAVE_FILE_NAME)) else SAVE_FILE_NAME


## Where an outdated save is copied before New Game may overwrite it ("slot_1.v1.json").
func get_outdated_backup_path(version: int) -> String:
	return save_dir.path_join("%s.v%d.json" % [_file_name().get_basename(), version])


## Copy of a save from before the D1 combat rules, made the first time it is opened.
func get_before_d1_path() -> String:
	return save_dir.path_join("%s.before_d1.json" % _file_name().get_basename())


func has_save_file() -> bool:
	return FileAccess.file_exists(get_save_path())


func save_game() -> bool:
	var data: Dictionary = {
		"save_version": SAVE_VERSION,
		"game_version": _game_version(),
		"timestamp": Time.get_datetime_string_from_system(),
		"game_state": GameState.to_dict(),
	}
	last_write_error = SafeFile.write(get_save_path(), JSON.stringify(data, "\t"))
	_try_again_in = -1.0 if last_write_error == OK else TRY_AGAIN
	if last_write_error != OK:
		push_warning("SaveManager: cannot write %s (%s)." % [get_save_path(), error_string(last_write_error)])
		EventBus.save_failed.emit(last_write_error)
		return false
	EventBus.game_saved.emit()
	return true


## Reads and validates the save without applying it. Returns {"result": LoadResult, "data": Dictionary}.
func read_save() -> Dictionary:
	if not has_save_file():
		return {"result": LoadResult.NO_SAVE, "data": {}}
	return _read_file(get_save_path())


func _read_file(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty() and FileAccess.get_open_error() != OK:
		return {"result": LoadResult.UNREADABLE, "data": {}}
	var json: JSON = JSON.new()
	if text.strip_edges().is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		return {"result": LoadResult.CORRUPT, "data": {}}
	var data: Dictionary = json.data as Dictionary
	var version: Variant = data.get("save_version")
	if not (version is float or version is int):
		return {"result": LoadResult.CORRUPT, "data": {}}
	if int(version) < SAVE_VERSION:
		return {"result": LoadResult.OUTDATED_VERSION, "data": {"save_version": int(version)}}
	if int(version) != SAVE_VERSION:
		return {"result": LoadResult.UNSUPPORTED_VERSION, "data": {}}
	if not SaveCheck.is_whole(data.get("game_state")):
		return {"result": LoadResult.CORRUPT, "data": {}}
	return {"result": LoadResult.OK, "data": data}


## Checks the save at boot. A bad file is moved to .bak, the newest good copy takes its place, and
## last_error_key says so.
## Returns true when a valid save exists (the menu then offers "Continue").
func check_save() -> bool:
	last_error_key = &""
	last_error_args = []
	var read: Dictionary = read_save()
	var result: LoadResult = read["result"]
	match result:
		LoadResult.OK:
			return true
		LoadResult.NO_SAVE:
			return _go_back_to_a_copy()
		LoadResult.CORRUPT:
			_backup_bad_save()
			if _go_back_to_a_copy():
				return true
			last_error_key = &"MENU_ERROR_SAVE_CORRUPT"
		LoadResult.UNREADABLE:
			last_error_key = &"MENU_ERROR_SAVE_LOCKED"
			last_error_args = [ProjectSettings.globalize_path(get_save_path())]
		LoadResult.UNSUPPORTED_VERSION:
			_backup_bad_save()
			last_error_key = &"MENU_ERROR_SAVE_VERSION"
		LoadResult.OUTDATED_VERSION:
			_backup_outdated_save(int((read["data"] as Dictionary)["save_version"]))
			last_error_key = &"MENU_SAVE_OUTDATED"
	return false


## Applies the save to GameState. Returns the LoadResult. Settings are not part of the save.
func load_game() -> LoadResult:
	var read: Dictionary = read_save()
	var result: LoadResult = read["result"]
	if result != LoadResult.OK:
		return result
	var data: Dictionary = read["data"]
	if not (data["game_state"] as Dictionary).has("combat_rules"):
		_copy_save_before_d1()
	GameState.from_dict(data["game_state"] as Dictionary)
	return LoadResult.OK


## Language stored by saves from before VS-A, or "". The save file itself is left untouched.
func _locale_from_old_save() -> String:
	var read: Dictionary = read_save()
	if read["result"] != LoadResult.OK:
		return ""
	var old: Variant = (read["data"] as Dictionary).get("settings")
	if not old is Dictionary:
		return ""
	return GameSettings.normalize_locale(str((old as Dictionary).get("locale", "")))


func delete_save() -> void:
	SafeFile.remove_all(get_save_path())


## D7: the save is damaged or gone (the power went while it was being replaced): the newest whole copy
## becomes the save. The copies themselves stay.
func _go_back_to_a_copy() -> bool:
	for path: String in SafeFile.copies(get_save_path()):
		var read: Dictionary = _read_file(path)
		if path == get_save_path() or read["result"] != LoadResult.OK:
			continue
		var error: Error = DirAccess.copy_absolute(path, get_save_path())
		if error != OK:
			push_error("SaveManager: cannot put the copy %s back (%s)." % [path, error_string(error)])
			continue
		var data: Dictionary = read["data"]
		last_error_key = &"MENU_SAVE_RESTORED"
		last_error_args = [int((data["game_state"] as Dictionary)["day"]), str(data.get("timestamp", "?")).replace("T", " ")]
		push_warning("SaveManager: went back to %s." % path)
		return true
	return false


func _copy_save_before_d1() -> void:
	if FileAccess.file_exists(get_before_d1_path()):
		return
	var error: Error = DirAccess.copy_absolute(get_save_path(), get_before_d1_path())
	if error != OK:
		push_error("SaveManager: cannot copy the old save (%s)." % error_string(error))


func _backup_bad_save() -> void:
	if FileAccess.file_exists(get_backup_path()):
		DirAccess.remove_absolute(get_backup_path())
	var error: Error = DirAccess.rename_absolute(get_save_path(), get_backup_path())
	if error != OK:
		push_error("SaveManager: cannot back up the bad save (%s)." % error_string(error))
	else:
		push_warning("SaveManager: unreadable save moved to %s." % get_backup_path())


## Moves an old-version save aside (the newest copy of each version wins), so the menu no longer
## offers Continue and New Game cannot overwrite it.
func _backup_outdated_save(version: int) -> void:
	var target: String = get_outdated_backup_path(version)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	var error: Error = DirAccess.rename_absolute(get_save_path(), target)
	if error != OK:
		push_error("SaveManager: cannot keep the outdated save (%s)." % error_string(error))
	else:
		push_warning("SaveManager: save version %d is outdated, kept at %s." % [version, target])


func _game_version() -> String:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	return version if version != "" else GAME_VERSION_FALLBACK


func _on_autosave_requested() -> void:
	if autosave_enabled and SceneRouter.current_level_id == SceneRouter.TAVERN and not _autosave_waiting:
		_autosave_waiting = true
		_autosave.call_deferred()


## TECH-015: one payment asks for a save three or four times; one at the end of the frame holds them all.
func _autosave() -> void:
	_autosave_waiting = false
	if autosave_enabled and SceneRouter.current_level_id == SceneRouter.TAVERN:
		save_game()
