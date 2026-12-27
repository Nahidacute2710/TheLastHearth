extends SceneTree
## D6 stills. godot --fixed-fps 60 --path . -s res://tests/art/capture_d6.gd -- out=DIR only=<name,...> size=1280x720 lang=en
## menu, menu_after (story finished), difficulty, settings, achievements: over the main menu.

var _args: Dictionary = {"out": "/tmp/d6", "only": "menu", "size": "1280x720", "lang": "vi", "wait": "2.0"}
var _main: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=")
		_args[parts[0]] = parts[1]
	DirAccess.make_dir_recursive_absolute(_args["out"])
	var size: PackedStringArray = String(_args["size"]).split("x")
	root.size = Vector2i(int(size[0]), int(size[1]))
	RenderingServer.render_loop_enabled = false
	var folder: String = "user://capture_d6_%s_%s/" % [_args["size"], String(_args["only"]).md5_text().left(6)]
	var saves: Node = root.get_node("SaveManager")
	saves.set(&"save_dir", folder)
	saves.set(&"settings_dir", folder)
	DirAccess.make_dir_recursive_absolute(folder)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	TranslationServer.set_locale(_args["lang"])
	for shot: String in String(_args["only"]).split(","):
		await call("_" + shot)
	print("done")
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _keep(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(String(_args["out"]).path_join("%s_%s.png" % [name, _args["size"]]))
	RenderingServer.render_loop_enabled = false


func _menu_node() -> Control:
	return _main.find_child("MainMenu", true, false) as Control


func _menu() -> void:
	await _wait(float(_args["wait"]))
	await _keep("menu")


func _menu_after() -> void:
	(_menu_node().find_child("Backdrop", true, false) as Control).set(&"far_fires", true)
	await _wait(1.0)
	await _keep("menu_after")


func _difficulty() -> void:
	_menu_node().call(&"_ask_difficulty")
	await _wait(0.2)
	await _keep("difficulty")
	_menu_node().call(&"_on_choice_cancelled")


func _settings() -> void:
	_menu_node().emit_signal(&"settings_requested")
	await _wait(0.2)
	await _keep("settings")
