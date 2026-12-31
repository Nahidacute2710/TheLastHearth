class_name ErrorLog
extends CanvasLayer
## D7: when the game runs into an error it writes down what and where in user://logs/error_log.txt, says
## so once, and plays on. A game that was not closed properly is noticed at the next start. The file
## stays on this computer: nothing is ever sent, and names of folders with the player's name are cut.

const FOLDER: String = "user://logs/"
const FILE: String = "error_log.txt"
const OLDER: String = "error_log_older.txt"
## There from start to a proper end.
const RUNNING: String = "running.txt"
const LARGEST: int = 300_000
## The same error this often, then it is only counted.
const TIMES: int = 3
const TRAIL: int = 14
const LAYER: int = 71
const TOLD_FOR: float = 16.0

## Changeable so tests write elsewhere.
var folder: String = FOLDER
var _listener: Listener = null
var _notice: TopNotice = TopNotice.new()
var _told: bool = false
var _closed_badly: bool = false


func _init() -> void:
	name = "ErrorLog"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	add_child(_notice)
	DirAccess.make_dir_recursive_absolute(folder)
	_closed_badly = FileAccess.file_exists(folder.path_join(RUNNING))
	_listener = Listener.new(folder)
	if _closed_badly:
		_listener.write_note("The game before this one was not closed properly. It had begun:\n" + FileAccess.get_file_as_string(folder.path_join(RUNNING)))
	_write_running()
	OS.add_logger(_listener)
	EventBus.level_changed.connect(func(id: StringName) -> void: _listener.follow("level %s, day %d" % [id, GameState.day]))
	EventBus.toast_requested.connect(func(text: String) -> void: _listener.follow("toast: " + text))
	EventBus.save_failed.connect(func(error: Error) -> void: _listener.write_note("The game could not be saved: %s" % error_string(error)))


func _exit_tree() -> void:
	OS.remove_logger(_listener)
	DirAccess.remove_absolute(folder.path_join(RUNNING))


## The game before this one ended without closing (a crash, the power, the task manager).
func was_closed_badly() -> bool:
	return _closed_badly


func get_path_for_player() -> String:
	return ProjectSettings.globalize_path(folder.path_join(FILE))


func get_notice() -> TopNotice:
	return _notice


## The errors come from any thread and in the middle of anything: told here, in the open.
func _process(_delta: float) -> void:
	if not _told and _listener.has_written():
		_told = true
		_notice.say(tr(&"ERROR_LOG_TOLD") % get_path_for_player(), TOLD_FOR)


func _write_running() -> void:
	var file: FileAccess = FileAccess.open(folder.path_join(RUNNING), FileAccess.WRITE)
	if file != null:
		file.store_string(Listener.describe_computer())


class Listener extends Logger:
	var _folder: String = ""
	var _lock: Mutex = Mutex.new()
	var _seen: Dictionary[String, int] = {}
	var _trail: PackedStringArray = []
	var _written: bool = false
	var _busy: bool = false
	var _begun: bool = false
	var _about: String = ""
	var _private: Dictionary[String, String] = {}


	func _init(folder: String) -> void:
		_folder = folder
		_about = describe_computer()
		for variable: String in ["USERPROFILE", "HOME"]:
			var home: String = OS.get_environment(variable)
			if home.length() > 3:
				_private[home] = "~"
				_private[home.replace("\\", "/")] = "~"


	static func describe_computer() -> String:
		var size: Vector2i = DisplayServer.window_get_size()
		var build: String = "demo" if OS.has_feature("demo") else "full"
		if OS.is_debug_build():
			build += "_debug"
		return "%s, %s (%s), %s %s, %s, window %dx%d, %s\n" % [
			Time.get_datetime_string_from_system(false, true), ProjectSettings.get_setting("application/config/name", ""), build,
			OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), size.x, size.y, TranslationServer.get_locale()]


	func has_written() -> bool:
		return _written


	## What happened lately, for whoever reads the file.
	func follow(what: String) -> void:
		_lock.lock()
		_trail.append("%s %s" % [Time.get_time_string_from_system(), what])
		if _trail.size() > TRAIL:
			_trail.remove_at(0)
		_lock.unlock()


	func write_note(text: String) -> void:
		_lock.lock()
		_busy = true
		_append(text)
		_busy = false
		_lock.unlock()


	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if _busy:
			return  # writing this very file failed: nothing more can be done
		var what: String = rationale if rationale != "" else code
		if error_type == ERROR_TYPE_WARNING:
			follow("warning: " + what)
			return
		_lock.lock()
		_busy = true
		var id: String = "%s:%d %s" % [file, line, what.left(80)]
		_seen[id] = _seen.get(id, 0) + 1
		if _seen[id] <= TIMES:
			var text: String = "%s\n  at %s (%s:%d)\n" % [what, function, file, line]
			for trace: ScriptBacktrace in script_backtraces:
				if not trace.is_empty():
					text += trace.format(4) + "\n"
			if _seen[id] == 1:
				text += "  before that:\n    " + "\n    ".join(_trail) + "\n"
			elif _seen[id] == TIMES:
				text += "  (from now on this one is not written any more)\n"
			_append(text)
			_written = true
		_busy = false
		_lock.unlock()


	func _append(text: String) -> void:
		var path: String = _folder.path_join(FILE)
		if FileAccess.file_exists(path) and FileAccess.open(path, FileAccess.READ).get_length() > LARGEST:
			DirAccess.rename_absolute(path, _folder.path_join(OLDER))
		var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		if file == null:
			return
		file.seek_end()
		if not _begun:
			_begun = true
			file.store_string("\n=== " + _about)
		for home: String in _private:
			text = text.replace(home, _private[home])
		file.store_string("\n[%s] %s" % [Time.get_time_string_from_system(), text])
		file.close()
