extends SceneTree
## D4: stills of the ending. godot --fixed-fps 60 --path . -s res://tests/art/capture_ending.gd -- out=DIR step=<1-6> at=<sec,sec,...> [saved=<n>] [lang=vi]
## step=0: the tavern afterwards (at = seconds after coming in). step=7|8|9: phase 1|2|3 of the Breath. film=1 keeps every 4th frame instead.

var _args: Dictionary = {"out": "/tmp/ending", "step": "1", "at": "3", "saved": "12", "lang": "vi", "film": "0", "day": "3"}

## Held here: nothing else keeps it while it waits.
var _capturer: RefCounted = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=")
		_args[parts[0]] = parts[1]
	DirAccess.make_dir_recursive_absolute(_args["out"])
	root.size = Vector2i(1280, 720)
	RenderingServer.render_loop_enabled = false
	var saves: Node = root.get_node("SaveManager")
	saves.set(&"save_dir", "user://capture_ending/")
	saves.set(&"settings_dir", "user://capture_ending/")
	DirAccess.make_dir_recursive_absolute("user://capture_ending/")
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"start_new_game", false)
	await create_timer(1.0).timeout
	_capturer = (load("res://tests/art/ending_capturer.gd") as GDScript).new()
	_capturer.call(&"run", self, main, _args)
