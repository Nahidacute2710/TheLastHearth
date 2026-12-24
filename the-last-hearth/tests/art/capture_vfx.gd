extends SceneTree
## Lô Hiệu Ứng: records short frame sequences of the review scenes, each twice ("Tạm" = before,
## "Mới" = after). Needs a real renderer (not --headless), e.g. on Linux:
##   xvfb-run -s "-screen 0 1280x720x24" godot --fixed-fps 60 --path . -s res://tests/art/capture_vfx.gd -- out=/tmp/vfx scene=combo
## Writes <out>/<scene>_<tam|moi>/<frame>.png at 640x360, one frame every 2 physics frames (30 fps).
## scene = combo | coal_blast | fire_parry | foreman_phase | miniboss_death | all. Own save folder.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var out: String = "user://vfx_shots"
	var scene: String = "all"
	var styles: PackedStringArray = ["tam", "moi"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("scene="):
			scene = arg.trim_prefix("scene=")
		elif arg.begins_with("styles="):
			styles = arg.trim_prefix("styles=").split(",")
	var save_manager: Node = root.get_node("SaveManager")
	var dir: String = "user://vfx_capture_saves/"
	DirAccess.make_dir_recursive_absolute(dir)
	save_manager.set(&"save_dir", dir)
	save_manager.set(&"settings_dir", dir)
	root.size = Vector2i(640, 360)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"start_new_game", false)
	var capturer: Node = (load("res://tests/art/vfx_capturer.gd") as GDScript).new()
	capturer.set(&"out_dir", out)
	capturer.set(&"only", scene)
	capturer.set(&"styles", styles)
	root.add_child(capturer)
