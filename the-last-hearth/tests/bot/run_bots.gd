extends SceneTree
## B1: runs many bot games in parallel, one Godot process per game (bot_runner.gd), and prints a
## summary. Usage (from the-last-hearth/):
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- preset=quick
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- preset=full
##   godot --headless --path . -s res://tests/bot/run_bots.gd -- styles=normal,poor seeds=1-6 chaos=2 jobs=4
## Presets: quick = normal seeds 1-2 + 1 chaos game (about a minute); demo = good/normal/poor seeds
## 1-4 up to 100 min, from New Game to the demo end on floor 2 (report docs/BOT_REPORT_DEMO.md); full = good/normal/poor seeds
## 1-8 + 4 chaos games (several minutes); forest = good/normal/poor seeds 1-6 from the demo end to the
## first Ash Antler kill (trial=forest, report docs/BOT_REPORT_FOREST.md). Logs go to user://bot_runs/<style>_<seed>[_chaos].jsonl.
## Report: preset=full writes docs/BOT_REPORT.md, anything else user://bot_runs/BOT_REPORT_quick.md
## (or report=<path>). Exit code 1 when a game stopped early or found a problem (bot_monitor.gd).

const RUNNER: String = "res://tests/bot/bot_runner.gd"
const RUN_DIR: String = "user://bot_runs/"
const REPORT_FULL: String = "res://docs/BOT_REPORT.md"
const REPORT_DEMO: String = "res://docs/BOT_REPORT_DEMO.md"
const REPORT_FOREST: String = "res://docs/BOT_REPORT_FOREST.md"
const REPORT_RUINS: String = "res://docs/BOT_REPORT_RUINS.md"
const REPORT_STORY: String = "res://docs/BOT_REPORT_STORY.md"
const REPORT_FOREST_ECON: String = "res://docs/BOT_REPORT_FOREST_ECON.md"
const BotReport: GDScript = preload("res://tests/bot/bot_report.gd")
const PRESETS: Dictionary = {
	"quick": {"styles": "normal", "seeds": "1-2", "chaos": "1", "minutes": "45", "jobs": "3"},
	"full": {"styles": "good,normal,poor", "seeds": "1-8", "chaos": "4", "minutes": "60", "jobs": "4"},
	# C4: the new demo from New Game to the demo end at the stairs of 2-13 (target 45–70 min).
	"demo": {"styles": "good,normal,poor", "seeds": "1-4", "chaos": "0", "minutes": "100", "jobs": "6"},
	# Lô Rừng Tro: from a typical demo-end state, play the Ash Forest until the first Antler kill.
	"forest": {"styles": "good,normal,poor", "seeds": "1-6", "chaos": "0", "minutes": "60", "jobs": "4", "trial": "forest"},
	# C6.6: from Hearth 7 through the three floors of the Vael Ruins to the Hollow Celebrant.
	"ruins": {"styles": "good,normal,poor", "seeds": "1-4", "chaos": "0", "minutes": "90", "jobs": "4", "trial": "ruins"},
	# Forest economy: keep playing after the Antler until Hearth 7 and one Bonfire Night.
	"forest_econ": {"styles": "good,normal,poor", "seeds": "1-3", "chaos": "0", "minutes": "120", "jobs": "4", "trial": "forest", "long": "1"},
	# D4: the whole game without a single shortcut, New Game to the tavern after the ending. Long: about
	# 20 real minutes a game.
	# D7: keys, clicks, Alt+Tab, window sizes and a lost pad at random, four games in each part of the game.
	"wild": {"styles": "", "seeds": "1", "chaos": "0", "wild": "4", "chaos_minutes": "30", "jobs": "4"},
	"story": {"styles": "good,normal,poor", "seeds": "1-2", "chaos": "0", "minutes": "600", "jobs": "4", "trial": "story"},
}

## "" = the Mine from New Game; staff = the full inn at Hearth 7.
const WILD_AREAS: Array[String] = ["", "forest", "ruins", "cellar", "staff"]

var args: Dictionary = {"styles": "normal", "seeds": "1-2", "chaos": "0", "minutes": "45", "jobs": "4", "chaos_minutes": "30", "trial": "", "long": "0", "difficulty": "normal"}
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
		args["preset"] = given["preset"]
		args.merge(PRESETS.get(given["preset"], {}), true)
	args.merge(given, true)
	var seeds: Array[int] = _parse_seeds(args["seeds"])
	for style: String in String(args["styles"]).split(",", false):
		for seed_value: int in seeds:
			_queue.append({"style": style, "seed": seed_value, "chaos": false, "minutes": args["minutes"], "trial": args["trial"], "long": args["long"]})
	for i: int in int(args["chaos"]):
		_queue.append({"style": "normal", "seed": 101 + i, "chaos": true, "minutes": args["chaos_minutes"]})
	for i: int in int(args.get("wild", "0")):
		for area: String in WILD_AREAS:
			_queue.append({"style": "normal", "seed": 201 + i, "chaos": true, "wild": true, "minutes": args["chaos_minutes"], "trial": area})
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
	job["log"] = RUN_DIR + "%s%s_%d%s.jsonl" % [("forest_econ_" if job.get("long", "0") == "1" else "forest_") if job.get("trial", "") == "forest" else ("" if job.get("trial", "") == "" else String(job["trial"]) + "_"), job["style"], job["seed"], ("_chaos" if job["chaos"] else "") + ("" if args["difficulty"] == "normal" else "_" + String(args["difficulty"]))]
	var run_args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
		"-s", RUNNER, "--", "difficulty=" + String(args["difficulty"]), "seed=%d" % job["seed"], "style=" + job["style"], "chaos=" + ("1" if job["chaos"] else "0"),
		"minutes=" + str(job["minutes"]), "wild=" + ("1" if job.get("wild", false) else "0"), "staff=3", "out=" + job["log"], "trial=" + String(job.get("trial", "")), "long=" + String(job.get("long", "0"))]
	job["pid"] = OS.create_process(OS.get_executable_path(), run_args)
	_running.append(job)


func _describe(job: Dictionary) -> String:
	var game: Dictionary = BotReport.summarize(job)
	if game["crashed"]:
		return "CRASHED (exit %d)" % job["exit"]
	var goal: String = "demo end at %.1f min" % game["demo_end"] if game["demo_end"] >= 0.0 else "no demo end"
	if game["trial"] == "forest":
		goal = "Antler down at %.1f min (fight %.0f s, try %d), forest runs %d, deaths %d" % [game["antler_minute"], game["antler_fight"],
			game["antler_win_attempt"], game["forest_runs"], game["forest_deaths"]] if game["antler_minute"] >= 0.0 else "no Antler kill"
	if game["trial"] == "ruins":
		goal = "Celebrant down at %.1f min (try %d), ruins runs %d, deaths %d" % [game["celebrant_minute"], game["celebrant_tries"], game["ruins_runs"], game["ruins_deaths"]] \
				if game["celebrant_minute"] >= 0.0 else "no Celebrant kill (tries %d, runs %d, deaths %d, mini-bosses %s)" % [game["celebrant_tries"], game["ruins_runs"], game["ruins_deaths"], ", ".join((game["ruins_minis"] as Dictionary).keys())]
	if game["trial"] == "story":
		goal = "the end at %.1f min (Breath try %d), trips %d, deaths %d" % [game["story_end"], game["breath_tries"], game["trips"], game["trip_deaths"]] \
				if game["story_end"] >= 0.0 else "never reached the end (trips %d, deaths %d)" % [game["trips"], game["trip_deaths"]]
	return "%s, %.1f min, day %d, problems %d" % [goal,
		game["minutes"], game["days"], (game["problems"] as Array).filter(BotReport.is_failure).size()]


func _summary() -> void:
	var games: Array[Dictionary] = []
	var failed: int = 0
	for job: Dictionary in _finished:
		var game: Dictionary = BotReport.summarize(job)
		games.append(game)
		if game["crashed"] or (game["problems"] as Array).any(BotReport.is_failure):
			failed += 1
	var path: String = args.get("report", "")
	if path == "":
		path = {"full": REPORT_FULL, "demo": REPORT_DEMO, "forest": REPORT_FOREST, "ruins": REPORT_RUINS, "forest_econ": REPORT_FOREST_ECON, "story": REPORT_STORY}.get(args.get("preset", ""), RUN_DIR + "BOT_REPORT_quick.md")
	var command: String = "run_bots.gd -- " + " ".join(OS.get_cmdline_user_args())
	BotReport.write(games, path, command)
	print("run_bots: %d games, %d with problems. Report: %s" % [games.size(), failed, ProjectSettings.globalize_path(path)])
	quit(1 if failed > 0 else 0)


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
