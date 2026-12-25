extends SceneTree
## D3 (A): pictures of the bot watch mode. xvfb-run -a $G --fixed-fps 60 --path . -s res://tests/art/capture_watch.gd -- out=DIR

var _out: String = "/tmp"


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var saves: Node = root.get_node("SaveManager")
	saves.set("save_dir", "user://capture_saves/")
	saves.set("settings_dir", "user://capture_saves/")
	root.size = Vector2i(1280, 720)
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(0.5)
	await _shot("menu")
	var watch: Node = main.call("watch_bot")
	await _wait(0.3)
	await _shot("choose")
	watch.call("start", &"good", "boss:overseer", &"rusty_pickaxe", 1)
	for i: int in 2:
		await _wait(3.0)
		await _shot("boss%d" % i)
	watch.call("stop")
	watch.call("start", &"good", "forest", &"rusty_pickaxe", 1)
	for i: int in 2:
		await _wait(8.0)
		await _shot("forest%d" % i)
	watch.call("leave")
	quit()


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
