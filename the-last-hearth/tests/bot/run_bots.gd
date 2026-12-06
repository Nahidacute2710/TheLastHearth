extends SceneTree
## B1: runs many bot games in parallel, one Godot process per game (bot_runner.gd), and prints a
## summary. Usage (from the-last-hearth/):
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- preset=quick
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- preset=full
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- styles=normal,poor seeds=1-6 chaos=2 jobs=4
## Presets: quick = normal seeds 1-2 + 1 chaos game (about a minute); full = good/normal/poor seeds
## 1-8 + 4 chaos games (several minutes). Logs go to user://bot_runs/<style>_<seed>[_chaos].jsonl.
## Exit code 1 when a game hit an error (a SCRIPT ERROR or engine ERROR) or a runner crashed.

const RUNNER: String = "res://tests/bot/bot_runner.gd"
const RUN_DIR: String = "user://bot_runs/"
const PRESETS: Dictionary = {
	"quick": {"styles": "normal", "seeds": "1-2", "chaos": "1", "minutes": "45", "jobs": "3"},
	"full": {"styles": "good,normal,poor", "seeds": "1-8", "chaos": "4", "minutes": "60", "jobs": "4"},
}

var args: Dictionary = {"styles": "normal", "seeds": "1-2", "chaos": "0", "minutes": "45", "jobs": "4", "chaos_minutes": "30"}
var _queue: Array[Dictionary] = []
var _running: Array[Dictionary] = []
var _finished: Array[Dictionary] = []


func _initialize() -> void:
	var given: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			given[parts[0]] = parts[1]
	if given.has("preset"):
		args.merge(PRESETS.get(given["preset"], {}), true)
	args.merge(given, true)
	var seeds: Array[int] = _parse_seeds(args["seeds"])
	for style: String in String(args["styles"]).split(",", false):
		for seed_value: int in seeds:
			_queue.append({"style": style, "seed": seed_value, "chaos": false, "minutes": args["minutes"]})
	for i: int in int(args["chaos"]):
		_queue.append({"style": "normal", "seed": 101 + i, "chaos": true, "minutes": args["chaos_minutes"]})
	DirAccess.make_dir_recursive_absolute(RUN_DIR)
	print("run_bots: %d games, %s jobs" % [_queue.size(), args["jobs"]])


func _process(_delta: float) -> bool:
	for job: Dictionary in _running.duplicate():
		if not OS.is_process_running(job["pid"]):
			job["exit"] = OS.get_process_exit_code(job["pid"])
			_running.erase(job)
			_finished.append(job)
			print("  done %s seed %d%s: %s" % [job["style"], job["seed"], " chaos" if job["chaos"] else "", _describe(job)])
	while not _queue.is_empty() and _running.size() < int(args["jobs"]):
		_launch(_queue.pop_front())
	if _queue.is_empty() and _running.is_empty():
		_summary()
		return true
	OS.delay_msec(100)
	return false


func _launch(job: Dictionary) -> void:
	job["log"] = RUN_DIR + "%s_%d%s.jsonl" % [job["style"], job["seed"], "_chaos" if job["chaos"] else ""]
	var run_args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
		"-s", RUNNER, "--", "seed=%d" % job["seed"], "style=" + job["style"], "chaos=" + ("1" if job["chaos"] else "0"),
		"minutes=" + str(job["minutes"]), "out=" + job["log"]]
	job["pid"] = OS.create_process(OS.get_executable_path(), run_args)
	_running.append(job)


## The last line of a game's log (the "finish" entry), or {} when the runner died early.
static func read_events(path: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return events
	while not file.eof_reached():
		var line: String = file.get_line()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			events.append(parsed)
	return events


func _describe(job: Dictionary) -> String:
	var events: Array[Dictionary] = read_events(job["log"])
	if events.is_empty() or events[-1].get("ev", "") != "finish":
		return "CRASHED (exit %d)" % job["exit"]
	var last: Dictionary = events[-1]
	var errors: int = events.filter(func(e: Dictionary) -> bool: return e.get("ev", "") == "error").size()
	return "%s at %.1f min, day %d, hearth %d, errors %d" % ["demo end" if last.get("reached_demo_end", false) else "no demo end",
		float(last.get("play", 0.0)) / 60.0, int(last.get("day", 0)), int(last.get("hearth", 0)), errors]


func _summary() -> void:
	var failed: bool = false
	for job: Dictionary in _finished:
		var events: Array[Dictionary] = read_events(job["log"])
		if events.is_empty() or events[-1].get("ev", "") != "finish" or events.any(func(e: Dictionary) -> bool: return e.get("ev", "") == "error"):
			failed = true
	print("run_bots: %d games, %s" % [_finished.size(), "PROBLEMS FOUND" if failed else "no errors"])
	quit(1 if failed else 0)


static func _parse_seeds(text: String) -> Array[int]:
	var seeds: Array[int] = []
	for part: String in text.split(",", false):
		if part.contains("-"):
			var ends: PackedStringArray = part.split("-")
			for s: int in range(int(ends[0]), int(ends[1]) + 1):
				seeds.append(s)
		else:
			seeds.append(int(part))
	return seeds
