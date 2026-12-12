extends SceneTree
## Boss bot (C3.4) runner: starts a new game and hands it to tests/bot/boss_fighter.gd, which fights
## the Hollow Foreman through its loops with simulated input. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- style=normal seed=1 tries=5
## Prints one line "BOSS_BOT {json}". Exit code 1 on an engine/script error or when the boss was never reached.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const BotLogger: GDScript = preload("res://tests/bot/bot_logger.gd")

var _fighter: Node = null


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
	var dir: String = "user://bot_saves/boss_bot/"
	DirAccess.make_dir_recursive_absolute(dir)
	save_manager.set(&"save_dir", dir)
	save_manager.set(&"settings_dir", dir)
	root.size = Vector2i(1280, 720)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"start_new_game", false)
	_fighter = (load("res://tests/bot/boss_fighter.gd") as GDScript).new()
	_fighter.name = &"BossFighter"
	root.add_child(_fighter)
	_fighter.call(&"setup", given, errors)


func _process(_delta: float) -> bool:
	if _fighter != null and bool(_fighter.get(&"finished")):
		quit(int(_fighter.get(&"exit_code")))
		return true
	return false
