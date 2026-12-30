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
	(_main.find_child("SettingsMenu", true, false) as Control).call(&"close")


func _achievements() -> void:
	_menu_node().emit_signal(&"achievements_requested")
	await _wait(0.2)
	await _keep("achievements")
	(_main.find_child("AchievementsPanel", true, false) as Control).call(&"close")


## A finished D5 game in the tavern, HUD and every panel.
func _panels() -> void:
	await _continue("d5_finished")
	await _keep("hud_tavern")
	var level: Node = _level()
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	for pair: PackedStringArray in [["CookingStation", "CookPanel"], ["WeaponRack", "WeaponPanel"], ["Forge", "ForgePanel"], ["HearthFlame", "HearthPanel"],
			["MapBoard", "MapPanel"], ["InnLedger", "InnPanel"], ["HiringBoard", "StaffPanel"], ["MemoryBook", "MemoryBookPanel"], ["NameWall", "NameWallPanel"]]:
		(level.find_child(pair[0], true, false).find_child("Interactable", true, false) as Node).emit_signal(&"interacted", player)
		await _panel_shot(pair[1])
	var bus: Node = root.get_node("EventBus")
	bus.emit_signal(&"cellar_panel_requested")
	await _panel_shot("CellarPanel")
	bus.emit_signal(&"skill_altar_requested")
	await _panel_shot("SkillAltarPanel")
	bus.emit_signal(&"blessing_altar_requested", "x", root.get_node("GameState").get(&"blessings").call(&"draw", RandomNumberGenerator.new()))
	await _panel_shot("BlessingPanel")
	(_main.find_child("InventoryPanel", true, false) as Node).call(&"open")
	await _panel_shot("InventoryPanel")
	(_main.find_child("PauseMenu", true, false) as Node).call(&"open")
	await _panel_shot("PauseMenu")
	(_main.find_child("DemoEndScreen", true, false) as Node).call(&"open")
	await _panel_shot("DemoEndScreen")


func _panel_shot(panel_name: String) -> void:
	await _wait(0.15)
	await _keep(panel_name)
	(_main.find_child(panel_name, true, false) as Node).call(&"close")
	await _wait(0.05)


func _level() -> Node:
	return root.get_node("SceneRouter").call(&"get_current_level") as Node


func _continue(fixture: String) -> void:
	var saves: Node = root.get_node("SaveManager")
	var file: FileAccess = FileAccess.open(String(saves.call(&"get_save_path")), FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % fixture))
	file.close()
	_main.call(&"continue_game")
	await _wait(1.2)
	TranslationServer.set_locale(_args["lang"])


## The danger zones with "Attack warnings: Clearer".
func _warnings() -> void:
	await _continue("d5_midgame")
	root.get_node("SaveManager").call(&"set_clearer_warnings", true)
	root.get_node("SceneRouter").call(&"go_to", &"test_room", &"entrance")
	await _wait(1.0)
	var level: Node = _level()
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	player.call(&"set_god_mode", true)
	var at: int = 0
	for scene: String in ["hollow_miner", "minibosses/chain_overseer", "foreman/foreman"]:
		var path: String = "res://scenes/enemies/%s.tscn" % scene
		if not ResourceLoader.exists(path):
			continue
		var enemy: Node2D = (load(path) as PackedScene).instantiate() as Node2D
		level.get_node("%Entities").add_child(enemy)
		enemy.global_position = player.global_position + Vector2(-110 + at * 110, -60)
		at += 1
		enemy.call(&"set_target", player)
	for i: int in 6:
		await _wait(0.6)
		await _keep("warnings_%d" % i)


func _hud() -> void:
	await _continue("d5_finished")
	await _keep("hud_tavern")
	(_main.find_child("PauseMenu", true, false) as Node).call(&"open")
	await _panel_shot("PauseMenu")
	root.get_node("SceneRouter").call(&"go_to", &"dungeon", &"entrance")
	await _wait(1.5)
	await _keep("hud_mine")


## D6.1: rooms of every area as a screen of this size shows them. floors=<level id>:<room index>,...
func _rooms() -> void:
	await _continue("d5_finished")
	for pair: String in String(_args.get("rooms", "dungeon:0")).split("+"):
		var part: PackedStringArray = pair.split(":")
		root.get_node("SceneRouter").call(&"go_to", StringName(part[0]), &"entrance")
		await _wait(1.6)
		var level: Node = _level()
		var player: Node2D = level.find_child("Player", true, false) as Node2D
		player.call(&"set_god_mode", true)
		var rect: Rect2 = level.call(&"get_room_rect_global", int(part[1]))
		player.global_position = rect.get_center()
		await _wait(0.8)
		await _keep("room_%s_%s" % [part[0], part[1]])
