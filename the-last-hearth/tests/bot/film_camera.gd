extends Node
## D6: keeps the frames of a bot's game between given seconds as pictures (tools/film/). Drawing is
## switched off outside them, so a scene minutes into a fight costs only its own seconds. The sound
## comes from the engine's own --write-movie of the same run.
## nomusic=1 leaves the music out of it: the trailer has its own (tools/film/make_trailer.py).
## shoot=<from>-<to>[,<from>-<to>...] seconds since the start, every=<n>th frame, frames=<folder>.

var _parts: Array[Vector2i] = []
var _every: int = 1
var _folder: String = ""
var _frame: int = 0
var _music_off: bool = false
## shoot=cue (staged_film.gd): the director says when; pictures are then numbered from the cue.
var _rolling: bool = false
var _taken: int = 0
## close=<whole number>: that much nearer than the game's own camera; bars=0 hides every bar.
var _close: float = 0.0
var _bars_off: bool = false


func setup(args: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	for part: String in ([] if args["shoot"] == "cue" else String(args["shoot"]).split(",")):
		var ends: PackedStringArray = part.split("-")
		_parts.append(Vector2i(int(float(ends[0]) * 60.0), int(float(ends[1]) * 60.0)))
	_every = int(args.get("every", "1"))
	_folder = args["frames"]
	_close = float(args.get("close", "0"))
	_bars_off = args.get("bars", "1") == "0"
	_music_off = args.get("nomusic", "0") == "1"
	DirAccess.make_dir_recursive_absolute(_folder)
	RenderingServer.render_loop_enabled = false
	RenderingServer.frame_post_draw.connect(_keep)


func _process(_delta: float) -> void:
	_frame += 1
	RenderingServer.render_loop_enabled = _wanted(_frame)
	if _close > 0.0:
		var player: Node = get_tree().get_first_node_in_group(&"player_body")
		var camera: Camera2D = player.get_node_or_null(^"Camera") as Camera2D if player != null else null
		if camera != null:
			camera.zoom = Vector2(_close, _close)
	if _bars_off:
		for id: String in ["HUD", "DayGoldDisplay", "InteractionPrompt", "BossBar", "Toast", "HintBanner", "ThoughtBand"]:
			var bar: CanvasItem = get_tree().root.find_child(id, true, false) as CanvasItem
			if bar != null:
				bar.modulate.a = 0.0
	if _music_off:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	if not _parts.is_empty() and _frame > _parts[-1].y + 30:
		get_tree().quit()


func roll() -> void:
	_rolling = true
	print("ROLL %d" % _frame)


func cut() -> void:
	_rolling = false


func _wanted(frame: int) -> bool:
	if _parts.is_empty():
		return _rolling
	return _parts.any(func(part: Vector2i) -> bool: return frame >= part.x - 2 and frame < part.y) and (_every == 1 or frame % _every >= _every - 2 or frame % _every == 0)


func _keep() -> void:
	if _rolling and RenderingServer.render_loop_enabled:
		if _taken % _every == 0:
			get_tree().root.get_texture().get_image().save_jpg(_folder.path_join("f%06d.jpg" % _taken), 0.95)
		_taken += 1
		return
	if RenderingServer.render_loop_enabled and _frame % _every == 0 and _parts.any(func(part: Vector2i) -> bool: return _frame >= part.x and _frame < part.y):
		get_tree().root.get_texture().get_image().save_jpg(_folder.path_join("f%06d.jpg" % _frame), 0.95)
