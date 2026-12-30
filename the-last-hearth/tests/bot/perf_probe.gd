extends Node
## D6: how long a frame takes, room by room, while a bot fights there. Added by bot_film.gd to any bot
## run with perf=<seconds>. In a window without vsync the numbers are real frames per second; headless
## they are the cost of the game's own code alone. Prints "PERF {json}" and writes the table to
## <perf_out> (default user://perf.txt).

const SKIP_FRAMES: int = 45  # a level is built behind the fade

var _seconds: float = 0.0
var _out: String = "user://perf.txt"
var _last: int = 0
var _skip: int = SKIP_FRAMES
var _spent: float = 0.0
var _rooms: Dictionary[String, Dictionary] = {}
var _room: String = ""


func setup(args: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	_seconds = float(args["perf"])
	_out = args.get("perf_out", _out)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = (now - _last) / 1000.0
	_last = now
	var level: Node = get_tree().root.get_node("SceneRouter").call(&"get_current_level")
	if level == null or get_tree().root.get_node("SceneRouter").call(&"is_transitioning"):
		_skip = SKIP_FRAMES
		return
	var player: Node2D = get_tree().get_first_node_in_group(&"player_body") as Node2D
	var room: String = "tavern"
	if player != null and level.has_method(&"room_index_at"):
		var index: int = int(level.call(&"room_index_at", player.global_position))
		room = String(level.call(&"get_room_id", index)) if level.has_method(&"get_room_id") else str(index)
	if room != _room:
		_room = room
		_skip = maxi(_skip, 10)
	_skip -= 1
	if _skip > 0:
		return
	_spent += ms / 1000.0
	var row: Dictionary = _rooms.get_or_add(room, {"ms": [], "enemies": 0, "nodes": 0, "draws": 0})
	(row["ms"] as Array).append(ms)
	row["enemies"] = maxi(row["enemies"], get_tree().get_nodes_in_group(&"enemies").size())
	row["nodes"] = maxi(row["nodes"], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	row["draws"] = maxi(row["draws"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if _spent >= _seconds:
		report()
		get_tree().quit()


func _exit_tree() -> void:
	if _seconds > 0.0:
		report()


func report() -> void:
	_seconds = 0.0
	var lines: PackedStringArray = [
		"Names in the Ash %s, %s" % [Engine.get_version_info()["string"], OS.get_name() + " " + OS.get_version()],
		"CPU: %s (%d)" % [OS.get_processor_name(), OS.get_processor_count()],
		"GPU: %s" % RenderingServer.get_video_adapter_name(),
		"RAM: %d MB" % roundi(float(OS.get_memory_info().get("physical", 0)) / 1048576.0),
		"window: %s, renderer: %s" % [get_tree().root.size, DisplayServer.get_name()], "",
		"room        frames  FPS avg  FPS 1% low  worst ms  enemies  nodes  draw calls",
	]
	for room: String in _rooms:
		var sorted: Array = _rooms[room]["ms"]
		if sorted.size() < 60:
			continue
		sorted.sort()
		var sum: float = sorted.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
		var slow: float = sorted[int(sorted.size() * 0.99)]
		var row: Dictionary = {"room": room, "frames": sorted.size(), "fps": snappedf(1000.0 * sorted.size() / sum, 0.1), "low": snappedf(1000.0 / slow, 0.1), "worst_ms": snappedf(sorted[-1], 0.1), "enemies": _rooms[room]["enemies"], "nodes": _rooms[room]["nodes"], "draws": _rooms[room]["draws"]}
		lines.append("%-10s %7d %8.1f %11.1f %9.1f %8d %6d %11d" % row.values())
		print("PERF " + JSON.stringify(row))
	lines.append("")
	lines.append("memory: %.0f MB (peak %.0f MB), pictures: %.0f MB" % [OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	print(lines[-1])
	var file: FileAccess = FileAccess.open(_out, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
