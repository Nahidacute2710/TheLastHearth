extends SceneTree
## D5 stills. godot --fixed-fps 60 --path . -s res://tests/art/capture_d5.gd -- out=DIR only=<name,...>
## day, night: the tavern before and after the last guest. pause, difficulty: the menus. cellar, sound:
## the two new pages of the test room.

var _args: Dictionary = {"out": "/tmp/d5", "only": "day,night,pause,difficulty,cellar,sound"}
var _main: Node = null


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
	saves.set(&"save_dir", "user://capture_d5/")
	saves.set(&"settings_dir", "user://capture_d5/")
	DirAccess.make_dir_recursive_absolute("user://capture_d5/")
	TranslationServer.set_locale("vi")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	TranslationServer.set_locale("vi")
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
	root.get_texture().get_image().save_png(String(_args["out"]).path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false


func _tavern() -> void:
	_main.call(&"start_new_game", false)
	TranslationServer.set_locale("vi")
	var state: Node = root.get_node("GameState")
	for i: int in 5:
		state.call(&"kindle_hearth", true)
	await _wait(0.5)
	_place(Vector2(340, 130))
	await _wait(9.0)


func _place(at: Vector2) -> void:
	var maren: Node2D = root.get_node("SceneRouter").call(&"get_current_level").call(&"get_player")
	maren.global_position = at
	maren.reset_physics_interpolation()


func _day() -> void:
	await _tavern()
	await _keep("tavern_day")


func _night() -> void:
	await _tavern()
	for guest: Node in get_nodes_in_group(&"tavern_customers"):
		if bool(guest.call(&"is_present")):
			root.get_node("GameState").call(&"mark_customer_served", guest.call(&"get_visit_id"))
			guest.call(&"_refresh")
	await _wait(7.0)
	await _keep("tavern_night")


func _pause() -> void:
	await _tavern()
	(_main.find_child("PauseMenu", true, false) as Control).call(&"open")
	await _keep("pause")
	(_main.find_child("PauseMenu", true, false) as Control).call(&"close")


func _difficulty() -> void:
	_main.call(&"return_to_menu")
	await _wait(0.3)
	(_main.find_child("MainMenu", true, false) as Control).call(&"_ask_difficulty")
	await _wait(0.2)
	await _keep("difficulty")


func _room(page: int, keys: Array[int], seconds: float) -> void:
	_main.call(&"start_new_game", false)
	await _wait(0.3)
	root.get_node("SceneRouter").call(&"go_to", &"test_room")
	await _wait(1.0)
	var room: Node = root.get_node("SceneRouter").call(&"get_current_level")
	room.set(&"page", page)
	room.call(&"_show_help")
	for key: int in keys:
		room.call(&"handle_key", key)
		await _wait(0.3)
	await _wait(seconds)


func _cellar() -> void:
	await _room(4, [KEY_7], 2.5)
	await _keep("room_cellar")


func _sound() -> void:
	await _room(5, [KEY_2, KEY_2, KEY_2, KEY_2, KEY_4, KEY_5, KEY_6], 1.0)
	await _keep("room_sound")
