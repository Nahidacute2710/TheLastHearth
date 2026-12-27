extends SceneTree
## Boss bot (C3.4) runner: starts a new game and hands it to tests/bot/boss_fighter.gd, which fights
## the Hollow Foreman through its loops with simulated input. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- style=normal seed=1 tries=5
## Mini-bosses (C3 playtest): add target=overseer|demolisher|brood (tests/bot/mini_boss_fighter.gd).
## D2: target=bench weapon=<id> measures one weapon against every kind of enemy (weapon_bench.gd).
## D4: target=rooms area=mine floor=2 room=2-09 measures what a room costs (room_bench.gd).
## D5: record=<path> (without --fixed-fps) writes what is heard, by bus (mix_recorder.gd).
## Prints one line "BOSS_BOT {json}". Exit code 1 on an engine/script error or when the boss was never reached.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const BotLogger: GDScript = preload("res://tests/bot/bot_logger.gd")

var _fighter: Node = null
var _recorder: RefCounted = null


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var given: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			given[parts[0]] = parts[1]
	var errors: Logger = BotLogger.new() as Logger
	OS.add_logger(errors)
	var save_manager: Node = root.get_node("SaveManager")
	# One save folder per run so parallel runs never write the same file.
	var dir: String = "user://bot_saves/boss_bot_%s_%s_%s/" % [given.get("target", "foreman"), given.get("style", "normal"), given.get("seed", "1")]
	DirAccess.make_dir_recursive_absolute(dir)
	save_manager.set(&"save_dir", dir)
	save_manager.set(&"settings_dir", dir)
	root.size = Vector2i(1280, 720)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	var film: GDScript = load("res://tests/bot/bot_film.gd") as GDScript
	film.call(&"prepare", self, given)
	if given.has("save"):
		film.call(&"open_save", self, main, dir, given)
	else:
		main.call(&"start_new_game", false)
	film.call(&"speak", given)
	root.get_node("GameState").set(&"difficulty", {"normal": 0, "story": 1, "hard": 2}.get(given.get("difficulty", "normal"), 0))
	var fighter_path: String = "res://tests/bot/mini_boss_fighter.gd" if given.has("target") else "res://tests/bot/boss_fighter.gd"
	if given.get("target", "") == "bench":
		fighter_path = "res://tests/bot/weapon_bench.gd"
	elif given.get("target", "") == "rooms":
		fighter_path = "res://tests/bot/room_bench.gd"
	_fighter = (load(fighter_path) as GDScript).new()
	_fighter.name = &"BossFighter"
	root.add_child(_fighter)
	_fighter.call(&"setup", given, errors)
	if given.has("record"):
		_recorder = (load("res://tests/bot/mix_recorder.gd") as GDScript).new()
		_recorder.call(&"start", given["record"])


func _process(_delta: float) -> bool:
	if _fighter != null and bool(_fighter.get(&"finished")):
		if _recorder != null:
			_recorder.call(&"stop")
			_recorder = null
		quit(int(_fighter.get(&"exit_code")))
		return true
	return false
