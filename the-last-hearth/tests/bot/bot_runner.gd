extends SceneTree
## B1: runs the playtest bot on the real game, headless and as fast as the CPU allows.
## Usage (from the-last-hearth/):
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=7 style=normal minutes=40
## Arguments: seed (int), style (good | normal | poor), chaos (0 | 1), minutes (cap in game minutes),
## out (log file, default user://bot_runs/<style>_<seed>.jsonl), verbose (0 | 1).
## Boss tuning trial (B3): trial=boss skips the economy (on reaching the tavern: Hearth level 4, Smith
## Hammer forged once, a stew buff for the poor style) so the bot goes straight for the boss; the game
## ends at the first win or after 8 attempts. boss_hp / boss_slam / boss_charge / boss_minions (or
## boss.<any BossData field>) override the Hollow Foreman data for that run only (in memory).
## --fixed-fps 60 makes every frame 1/60 s of game time, so the game's play clock reads real minutes
## while the run itself takes a fraction of that. Exit code 0 = reached the demo end screen.
## trial=forest: skip the demo (typical demo-end state on reaching the tavern) and play forest=1.
## forest=1 (Lô Rừng Tro): keep playing after the demo end (Ash Forest, Hearth 6–7, inn) and stop at
## the first Ash Antler kill; exit code 0 = the Antler fell within the minutes cap.
## trial=ruins (C6.6): start at Hearth 7 with the Mine and the forest done, play the Vael Ruins until
## the Hollow Celebrant falls and Maren is back in the tavern.
## pad=1 (D6): a gamepad and nothing else (bot_pad.gd); a menu button out of its reach is logged as pad_lost.
## trial=story (D4): no shortcut at all: New Game to the credits and one more look at the tavern.
## trial=cellar: the same bot from the morning the Cellar opens.
## resume=1: go on from the save this style and seed left behind (to look at a late stage again).
## trial=staff (Lô Nhân Viên economy): start at Hearth 7 with the whole Mine and the forest done,
## play Mine runs and the tavern for `minutes`, hiring `staff` (0–3) applicants at the Hiring Board
## when affordable. Exit code 0 = the time cap was reached without problems; gold per day is logged.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"

var args: Dictionary = {"seed": "1", "style": "normal", "chaos": "0", "minutes": "45", "out": "", "verbose": "0", "trial": "", "forest": "0", "long": "0", "staff": "0", "resume": "0", "difficulty": "normal"}
var _trial_ready: bool = false
var bot: Node = null
var monitor: Node = null
var _log: FileAccess = null
## D2: tests/bot/bot_ledger.gd, loaded at run time because it names the autoloads.
var _ledger: RefCounted = null
var _frames: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _limit_frames: int = 0
var _done: bool = false
var _exit_code: int = 0
var _last_day: int = -1
## long=1 (economy check): keep playing after the Antler until Hearth 7 and one Bonfire Night.
var _bonfires: int = 0
## Autoloads (a -s script cannot name them directly).
var GameState: Node
var SaveManager: Node
var SceneRouter: Node
var EventBus: Node


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_start.call_deferred()


func _start() -> void:
	GameState = root.get_node("GameState")
	SaveManager = root.get_node("SaveManager")
	SceneRouter = root.get_node("SceneRouter")
	EventBus = root.get_node("EventBus")
	var seed_value: int = int(args["seed"])
	var style: StringName = StringName(args["style"])
	var chaos: bool = args["chaos"] == "1"
	seed(seed_value)
	_rng.seed = seed_value * 7919 + 13
	_limit_frames = int(float(args["minutes"]) * 60.0 * 60.0)
	root.size = Vector2i(1280, 720)
	# With the trial in the name: two games of one seed may run side by side.
	var dir: String = "user://bot_saves/%s%s_%d%s/" % [args["trial"], style, seed_value, "_chaos" if chaos else ""]
	DirAccess.make_dir_recursive_absolute(dir)
	for file_name: String in DirAccess.get_files_at(dir):
		if args["resume"] != "1":
			DirAccess.remove_absolute(dir.path_join(file_name))
	var film: GDScript = load("res://tests/bot/bot_film.gd") as GDScript
	film.call(&"prepare", self, args)
	if args.has("save"):
		film.call(&"put_save", dir, args)
		args["resume"] = "1"
	SaveManager.save_dir = dir
	SaveManager.settings_dir = dir
	var out: String = args["out"]
	if out == "":
		DirAccess.make_dir_recursive_absolute("user://bot_runs")
		out = "user://bot_runs/%s_%d%s.jsonl" % [style, seed_value, "_chaos" if chaos else ""]
	_log = FileAccess.open(out, FileAccess.WRITE)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	film.call(&"speak", args)
	bot = (load("res://tests/bot/bot_player.gd") as GDScript).new()
	bot.name = &"BotPlayer"
	bot.set(&"with_pad", args.get("pad", "0") == "1")
	root.add_child(bot)
	bot.set(&"wild", args.get("wild", "0") == "1")
	bot.call(&"setup", main, style, seed_value, chaos)
	bot.set(&"forest_mode", args["forest"] == "1")
	bot.connect(&"logged", _on_logged)
	bot.set(&"resume", args["resume"] == "1")
	# By number (Difficulty.Level): this script is compiled before the autoloads that class needs.
	bot.set(&"difficulty", {"normal": 0, "story": 1, "hard": 2}.get(args["difficulty"], 0))
	if args["trial"] == "story":
		bot.call(&"play_story")
	monitor = (load("res://tests/bot/bot_monitor.gd") as GDScript).new()
	monitor.name = &"BotMonitor"
	root.add_child(monitor)
	monitor.call(&"setup", main, bot)
	monitor.connect(&"logged", _on_logged)
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.day_changed.connect(_on_day_changed)
	EventBus.hearth_kindled.connect(func(level: int) -> void: _on_logged(&"hearth", {"level": level}))
	EventBus.player_died.connect(func() -> void: _on_logged(&"death", {}))
	EventBus.foreman_defeated.connect(func(first: bool) -> void: _on_logged(&"boss_defeated", {"first": first}))
	EventBus.antler_defeated.connect(func(first: bool) -> void: _on_logged(&"antler_defeated", {"first": first}))
	EventBus.celebrant_defeated.connect(func(first: bool) -> void: _on_logged(&"celebrant_defeated", {"first": first}))
	EventBus.boss_fight_started.connect(func(boss_name: StringName, current: int, maximum: int) -> void: _on_logged(&"boss_start", {"hp": current, "max": maximum, "boss": String(boss_name)}))
	EventBus.boss_fight_ended.connect(func(defeated: bool) -> void: _on_logged(&"boss_end", {"defeated": defeated}))
	_on_logged(&"start", {"seed": seed_value, "style": style, "chaos": chaos})
	print("bot: seed %d style %s%s -> %s" % [seed_value, style, " chaos" if chaos else "", ProjectSettings.globalize_path(out)])


func _process(_delta: float) -> bool:
	if bot == null:
		return false
	_frames += 1
	if _done:
		return true
	if _ledger != null:
		_ledger.call(&"tick")
	if args["trial"] == "boss" and (GameState.foreman_defeated or int(bot.get(&"boss_attempts")) >= 8) and SceneRouter.current_level_id == &"tavern":
		_finish(GameState.foreman_defeated)
	elif args["forest"] == "1" and args["long"] != "1" and GameState.antler_defeated and SceneRouter.current_level_id == &"tavern":
		_finish(true)
	elif args["long"] == "1" and _bonfires > 0 and SceneRouter.current_level_id == &"tavern":
		_finish(true)
	elif args["trial"] == "ruins" and GameState.world.has(GameState.CELEBRANT_FLAG) and SceneRouter.current_level_id == &"tavern":
		_finish(true)
	elif args["trial"] == "staff" and _frames >= _limit_frames:
		_finish(true)
	elif bot.get(&"finished") or _frames >= _limit_frames:
		_finish(bot.get(&"finished"))
	return false


## Loading a save (the monitor's daily check, chaos Continue) re-announces the same day: log it once.
func _on_day_changed(day: int) -> void:
	if day != _last_day:
		if _ledger == null:
			_ledger = (load("res://tests/bot/bot_ledger.gd") as GDScript).new()
			_ledger.call(&"start")
		elif _last_day > 0:
			_ledger.call(&"tick")
			var closed: Dictionary = _ledger.call(&"close_day")
			closed["closed"] = _last_day
			_on_logged(&"ledger", closed)
		_last_day = day
		_on_logged(&"day", {"day": day})


## The next mine run uses a seed drawn from the run seed, so a run can be replayed.
func _on_level_changed(level_id: StringName) -> void:
	if level_id == &"tavern" and args["trial"] == "boss" and not _trial_ready:
		_setup_boss_trial()
	elif level_id == &"tavern" and args["trial"] == "forest" and not _trial_ready:
		_setup_forest_trial()
	elif level_id == &"tavern" and args["trial"] == "staff" and not _trial_ready:
		_setup_staff_trial()
	elif level_id == &"tavern" and args["trial"] == "ruins" and not _trial_ready:
		_setup_ruins_trial()
	elif level_id == &"tavern" and args["trial"] == "cellar" and not _trial_ready:
		_trial_ready = true
		(load("res://tests/bot/bot_trials.gd") as GDScript).call(&"cellar", bot)
		_on_logged(&"trial", {"cellar": true})
	if level_id == &"tavern" or level_id == &"":
		load("res://scenes/dungeon/abandoned_mine.gd").set("next_seed", _rng.randi_range(1, 2147483646))
		load("res://scenes/dungeon/ash_forest.gd").set("next_seed", _rng.randi_range(1, 2147483646))
		load("res://scenes/dungeon/ruins.gd").set("next_seed", _rng.randi_range(1, 2147483646))
		load("res://scenes/dungeon/hearth_cellar.gd").set("next_seed", _rng.randi_range(1, 2147483646))
	elif level_id == &"dungeon" or level_id == &"forest":
		var level: Node = SceneRouter.get_current_level()
		_on_logged(&"mine_seed" if level_id == &"dungeon" else &"forest_seed", {"seed": level.get(&"layout").get(&"seed_value") if level.get(&"layout") != null else 0})


func _setup_boss_trial() -> void:
	_trial_ready = true
	var boss_data: Resource = load("res://data/enemies/hollow_foreman.tres")
	for pair: Array in [["boss_hp", "max_health"], ["boss_slam", "slam_damage"], ["boss_charge", "attack_damage"], ["boss_minions", "summon_count"]]:
		if args.has(pair[0]):
			boss_data.set(pair[1], int(args[pair[0]]))
	for key: String in args:
		if key.begins_with("boss."):  # any other BossData field, e.g. boss.attack_recover_time=1.4
			var field: String = key.trim_prefix("boss.")
			boss_data.set(field, float(args[key]) if boss_data.get(field) is float else int(args[key]))
	while GameState.hearth_level < 4 and GameState.kindle_hearth(true):
		pass
	var hammer: Resource = load("res://data/items/smith_hammer.tres")
	if not GameState.owned_weapons.has(&"smith_hammer"):
		GameState.owned_weapons.append(&"smith_hammer")
	GameState.equip_weapon(hammer)
	GameState.upgrade_weapon(hammer, true)
	if args["style"] == "poor":
		GameState.call(&"_set_food_buff", load("res://data/items/mushroom_stew.tres"))
	_on_logged(&"trial", {"boss_hp": boss_data.get("max_health"), "slam": boss_data.get("slam_damage"), "charge": boss_data.get("attack_damage")})


## The start states live in bot_trials.gd (the watch mode uses the same ones).
func _setup_forest_trial() -> void:
	_trial_ready = true
	(load("res://tests/bot/bot_trials.gd") as GDScript).call(&"forest", bot)
	args["forest"] = "1"
	_on_logged(&"trial", {"forest": true})


func _setup_staff_trial() -> void:
	_trial_ready = true
	(load("res://tests/bot/bot_trials.gd") as GDScript).call(&"staff", bot, int(args["staff"]))
	_on_logged(&"trial", {"staff": int(args["staff"])})


func _setup_ruins_trial() -> void:
	_trial_ready = true
	(load("res://tests/bot/bot_trials.gd") as GDScript).call(&"ruins", bot)
	_on_logged(&"trial", {"ruins": GameState.is_area_id_unlocked(GameState.RUINS_AREA)})


func _on_logged(kind: StringName, data: Dictionary) -> void:
	if kind == &"bonfire":
		_bonfires += 1
	if _ledger != null and kind == &"run" and not data["died"] and data["seconds"] > 60.0:
		_ledger.set(&"trips", int(_ledger.get(&"trips")) + 1)
	elif _ledger != null and kind == &"hearth":
		data["trips"] = _ledger.get(&"trips")
		_ledger.set(&"trips", 0)
	var entry: Dictionary = {"t": snappedf(_frames / 60.0, 0.01), "play": snappedf(GameState.play_time, 0.1),
		"day": GameState.day, "gold": GameState.gold, "hearth": GameState.hearth_level, "ev": kind}
	for key: Variant in data:
		var value: Variant = data[key]
		entry[key] = value if value is int or value is float or value is bool or value is String or value is Dictionary else str(value)
	if _log != null:
		_log.store_line(JSON.stringify(entry))
	if args["verbose"] == "1":
		print("[%6.1fs play %5.1f] %s %s" % [_frames / 60.0, GameState.play_time / 60.0, kind, JSON.stringify(data)])


func _finish(reached: bool) -> void:
	_done = true
	monitor.call(&"stop")
	_on_logged(&"finish", {"reached_demo_end": reached, "frames": _frames, "boss_attempts": bot.get(&"boss_attempts"),
		"problems": monitor.get(&"problem_counts"), "worst_frame_ms": snappedf(monitor.get(&"worst_frame_ms"), 0.1)})
	if _log != null:
		_log.close()
	print("bot: %s after %.1f game min (play clock %.1f min), day %d, hearth %d" % [
		"DEMO END" if reached else "STOPPED", _frames / 3600.0, GameState.play_time / 60.0, GameState.day, GameState.hearth_level])
	_exit_code = 0 if reached else 2
	_quit_cleanly.call_deferred()


## Frees the game before quitting so the log ends without leak reports.
func _quit_cleanly() -> void:
	bot.queue_free()
	monitor.queue_free()
	current_scene.queue_free()
	for frame: int in 3:
		await process_frame
	quit(_exit_code)
