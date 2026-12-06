extends Logger
## B2: hands every engine and script error (not warnings) of a bot game to the monitor.
## Logger callbacks can come from any thread, so errors queue under a mutex and are drained per frame.

var _mutex: Mutex = Mutex.new()
var _queue: PackedStringArray = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var where: String = "%s:%d %s" % [file.get_file(), line, function]
	if not script_backtraces.is_empty() and script_backtraces[0].get_frame_count() > 0:
		where = "%s:%d %s" % [script_backtraces[0].get_frame_file(0).get_file(), script_backtraces[0].get_frame_line(0), script_backtraces[0].get_frame_function(0)]
	var kind: String = "SCRIPT ERROR" if error_type == ERROR_TYPE_SCRIPT else "ERROR"
	_mutex.lock()
	_queue.append("%s: %s (%s)" % [kind, rationale if rationale != "" else code, where])
	_mutex.unlock()


func take() -> PackedStringArray:
	_mutex.lock()
	var errors: PackedStringArray = _queue
	_queue = []
	_mutex.unlock()
	return errors
