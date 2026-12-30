extends SceneTree
## D6.1: opens a real save before the camera and hands it to film_director.gd, which stages one shot.
##   tools/film/film.sh S_fore staged_film 1920x1080 cue 1 shot=fore save=film_late


func _initialize() -> void:
	var args: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_start.call_deferred(args)


func _start(args: Dictionary) -> void:
	seed(int(args.get("seed", "1")))
	var manager: Node = root.get_node("SaveManager")
	var dir: String = "user://bot_saves/staged_%s/" % args["shot"]
	DirAccess.make_dir_recursive_absolute(dir)
	manager.set(&"save_dir", dir)
	manager.set(&"settings_dir", dir)
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	var film: GDScript = load("res://tests/bot/bot_film.gd") as GDScript
	film.call(&"prepare", self, args)
	film.call(&"open_save", self, main, dir, args)
	film.call(&"speak", args)
	var director: Node = (load("res://tests/bot/film_director.gd") as GDScript).new() as Node
	root.add_child(director)
	director.call(&"setup", args)
