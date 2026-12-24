extends SceneTree
## Lô Art Thử Nghiệm: takes the in-game review shots, each scene twice ("Mới" then "Tạm").
## Needs a real renderer (not --headless), e.g. on Linux:
##   xvfb-run -s "-screen 0 1280x720x24" godot --fixed-fps 60 --path . -s res://tests/art/capture_art.gd -- out=/tmp/shots
## Writes <out>/<scene>_new.png and <scene>_placeholder.png at 2x (1280x720). Uses its own save folder.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"


func _initialize() -> void:
	_start.call_deferred()


var shot_set: String = "s1"


func _start() -> void:
	var out: String = "user://art_shots"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		if arg.begins_with("set="):
			shot_set = arg.trim_prefix("set=")
	var save_manager: Node = root.get_node("SaveManager")
	var dir: String = "user://art_capture_saves/"
	DirAccess.make_dir_recursive_absolute(dir)
	save_manager.set(&"save_dir", dir)
	save_manager.set(&"settings_dir", dir)
	root.size = Vector2i(1280, 720)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"start_new_game", false)
	var capturer: Node = (load(_capturer_script()) as GDScript).new()
	capturer.set(&"out_dir", out)
	capturer.set(&"shot_set", shot_set)
	root.add_child(capturer)


## Which driver takes the shots (capture_ruins.gd overrides).
func _capturer_script() -> String:
	return "res://tests/art/art_capturer.gd"
