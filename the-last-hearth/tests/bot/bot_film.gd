extends RefCounted
## D6: the bots before a camera (tools/film/): start from a real save instead of a New Game, in the
## language and at the size asked for, so that the HUD shows a game somebody has played.
## Arguments of boss_bot.gd and bot_runner.gd: save=<file in tests/fixtures/saves/ without .json>
## lang=en size=1920x1080 glow=off. With --write-movie the engine records picture and sound.


static func prepare(tree: SceneTree, args: Dictionary) -> void:
	if args.has("size"):
		var size: PackedStringArray = String(args["size"]).split("x")
		tree.root.size = Vector2i(int(size[0]), int(size[1]))
	if args.has("perf"):
		var probe: Node = (load("res://tests/bot/perf_probe.gd") as GDScript).new() as Node
		probe.name = &"PerfProbe"
		tree.root.add_child(probe)
		probe.call(&"setup", args)
	if args.has("shoot"):
		var camera: Node = (load("res://tests/bot/film_camera.gd") as GDScript).new() as Node
		camera.name = &"FilmCamera"
		tree.root.add_child(camera)
		camera.call(&"setup", args)


static func put_save(dir: String, args: Dictionary) -> void:
	var words: String = FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % args["save"])
	if args.has("hearth"):  # the same day with a smaller or a bigger fire
		var save: Dictionary = JSON.parse_string(words)
		save["game_state"]["hearth_level"] = int(args["hearth"])
		words = JSON.stringify(save)
	var file: FileAccess = FileAccess.open(dir.path_join("slot_1.json"), FileAccess.WRITE)
	file.store_string(words)
	file.close()


## Opens the save; whoever is to be fought is there again.
static func open_save(tree: SceneTree, main: Node, dir: String, args: Dictionary) -> void:
	put_save(dir, args)
	main.call(&"continue_game")
	var state: Node = tree.root.get_node("GameState")
	var world: WorldFlags = state.get(&"world") as WorldFlags
	for id: StringName in world.ids():
		if String(id).begins_with("miniboss_"):
			world.set_flag(id, 0)
	state.set(&"foreman_defeated", false)
	state.set(&"antler_defeated", false)
	world.set_flag(&"celebrant_down", 0)


static func speak(args: Dictionary) -> void:
	if args.get("glow", "") == "off":  # what a weak graphics card saves (perf=)
		GameSettings.glow_on = false
	if args.has("lang"):
		TranslationServer.set_locale(args["lang"])
	if args.has("shoot"):  # first-time hints would lie over the picture
		((Engine.get_main_loop() as SceneTree).root.get_node("SaveManager").get(&"settings") as GameSettings).show_hints = false
