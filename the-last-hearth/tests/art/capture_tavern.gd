extends SceneTree
## D7: the whole main hall in one picture, from a real save, to see who does what where.
##   xvfb-run -a godot --fixed-fps 60 --path . -s res://tests/art/capture_tavern.gd -- out=DIR
##     save=film_late [at=1,8,20] [film=FROM-TO] [every=3] [hearth=N] [look=x,y] [zoom=3] [serve=SEC] [staff=1]
## at: seconds after coming in, one picture each. film: every 3rd frame between two moments.
## perf=SEC: no pictures, the cost of a frame instead.
## look and zoom: a part of the hall instead of all of it. serve: from then on one guest is served every
## 2 s. staff: everybody hired. morning=1: the guests walk in. gone=1: every guest was served before she came in (evening).
## guests=A,B: these nodes and no other guests, whatever the save says. folk=0: nobody else about.

const FIXTURE: String = "res://tests/fixtures/saves/%s.json"

var args: Dictionary = {"out": "/tmp/tavern", "save": "film_late", "at": "2", "film": "", "every": "3", "hearth": "0", "look": "", "zoom": "3", "serve": "", "staff": "0", "gone": "0", "lang": "vi", "maren": "", "morning": "0", "cook": "0", "ui": "0", "perf": "0", "guests": "", "folk": "1"}

var _frame: int = 0
var _shots: Array[int] = []
var _from: int = -1
var _to: int = -1
var _hall: Node2D = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(args["out"])
	root.size = Vector2i(1536, 960)
	RenderingServer.render_loop_enabled = false  # needs --fixed-fps; remove if the game gets GPU particles
	var saves: Node = root.get_node("SaveManager")
	var dir: String = "user://capture_tavern/"
	DirAccess.make_dir_recursive_absolute(dir)
	saves.set(&"save_dir", dir)
	saves.set(&"settings_dir", dir)
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE % args["save"])) as Dictionary
	if int(args["hearth"]) > 0:
		save["game_state"]["hearth_level"] = int(args["hearth"])
	if int(args["staff"]) > 0:
		save["game_state"]["staff"] = {"hired": ["cook", "server", "porter"], "off_today": []}
	var file: FileAccess = FileAccess.open(saves.call(&"get_save_path"), FileAccess.WRITE)
	file.store_string(JSON.stringify(save))
	file.close()
	TranslationServer.set_locale(args["lang"])
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"continue_game")
	var router: Node = root.get_node("SceneRouter")
	while router.call(&"get_current_level") == null:
		await process_frame
	_hall = router.call(&"get_current_level") as Node2D
	var state: Node = root.get_node("GameState")
	for each: String in str(args["at"]).split(",", false):
		_shots.append(roundi(float(each) * 60.0))
	if not str(args["film"]).is_empty():
		var range: PackedStringArray = str(args["film"]).split("-")
		_from = roundi(float(range[0]) * 60.0)
		_to = roundi(float(range[1]) * 60.0)
	if int(args["ui"]) == 0:
		for layer: Node in main.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = false
	var camera: Camera2D = Camera2D.new()
	var look: PackedStringArray = str(args["look"]).split(",", false)
	camera.position = Vector2(384, 240) if look.is_empty() else Vector2(float(look[0]), float(look[1]))
	camera.zoom = Vector2.ONE * (root.get_visible_rect().size.x / 768.0) * (1.0 if look.is_empty() else float(args["zoom"]))
	_hall.add_child(camera)
	camera.make_current()
	if int(args["folk"]) == 0:
		var folk: Node = _hall.find_child("TavernFolk", true, false)
		for figure: Node in folk.call(&"get_folk"):
			figure.queue_free()
		folk.process_mode = Node.PROCESS_MODE_DISABLED
	if not str(args["guests"]).is_empty():
		for node: Node in _hall.get_node("Entities").get_children():
			if node.is_in_group(&"tavern_customers"):
				(node as Node2D).visible = str(args["guests"]).split(",").has(str(node.name))
		(_hall.get_node("Entities/Dorrin") as Node2D).visible = str(args["guests"]).contains("Maeve")
	if int(args["gone"]) > 0:
		for node: Node in get_nodes_in_group(&"tavern_customers"):
			if (node as Node2D).visible:
				state.call(&"mark_customer_served", node.call(&"get_visit_id"), true)
				node.call(&"_refresh")
	if int(args["morning"]) > 0:
		root.get_node("EventBus").emit_signal(&"day_changed", state.get(&"day"))
	if int(args["cook"]) > 0:
		var stove: Node = _hall.find_child("CookingStation", true, false)
		var recipe: Resource = (stove.call(&"get_offered_recipes") as Array)[0]
		for part: Resource in recipe.get(&"ingredients") as Array:
			(state.get(&"stash") as Object).call(&"add_ignoring_limit", part.get(&"item"), 9)
		print("COOK ", stove.call(&"cook", recipe))
	var maren: PackedStringArray = str(args["maren"]).split(",", false)
	if not maren.is_empty():
		(_hall.find_child("Player", true, false) as Node2D).global_position = Vector2(float(maren[0]), float(maren[1]))
	var last: int = maxi(_to, _shots.max() if not _shots.is_empty() else 0)
	var serve: int = roundi(float(args["serve"]) * 60.0) if not str(args["serve"]).is_empty() else -1
	if float(args["perf"]) > 0.0:
		await _measure(state, roundi(float(args["perf"]) * 60.0), serve)
		quit()
		return
	while _frame <= last:
		_frame += 1
		var wanted: bool = _shots.has(_frame) or (_from >= 0 and _frame >= _from and _frame <= _to and _frame % int(args["every"]) == 0)
		if serve >= 0 and _frame >= serve and (_frame - serve) % 120 == 0:
			_serve_one(state)
		RenderingServer.render_loop_enabled = wanted or _shots.has(_frame + 1) or _shots.has(_frame + 2)
		await process_frame
		if wanted:
			root.get_texture().get_image().save_png(str(args["out"]).path_join("%05d.png" % _frame))
	quit()


## perf=SECONDS: what a frame costs in the fullest hall, everything drawn (or headless: code alone).
func _measure(state: Node, frames: int, serve: int) -> void:
	RenderingServer.render_loop_enabled = true
	var costs: Array[float] = []
	for i: int in 30:
		await process_frame
	var before: int = Time.get_ticks_usec()
	for i: int in frames:
		if serve >= 0 and i >= serve and (i - serve) % 120 == 0:
			_serve_one(state)
		await process_frame
		var now: int = Time.get_ticks_usec()
		costs.append((now - before) / 1000.0)
		before = now
	costs.sort()
	print("TAVERN_PERF ", JSON.stringify({"frames": frames, "mean": costs.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / frames, "p50": costs[frames / 2], "p99": costs[int(frames * 0.99)], "worst": costs[-1], "over_16_7": costs.filter(func(c: float) -> bool: return c > 16.7).size(), "worst5": costs.slice(-5)}))


func _serve_one(state: Node) -> void:
	for node: Node in get_nodes_in_group(&"tavern_customers"):
		if (node as Node2D).visible:
			# Untyped on purpose: classes that use the autoloads cannot be named in a SceneTree script.
			(state.get(&"stash") as Object).call(&"add_ignoring_limit", (node.get(&"data") as Resource).get(&"wanted_item"), 1)
			node.call(&"serve")
			return
