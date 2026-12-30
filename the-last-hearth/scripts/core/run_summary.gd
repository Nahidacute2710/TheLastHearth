class_name RunSummary
extends RefCounted
## D6: a few lines about this game for a playtester to paste into a message: how long, how many falls
## and in which rooms, the difficulty, what it was played on. Only ever put on the clipboard, by the
## player's own hand; no names, no paths, nothing is sent.


static func text() -> String:
	var lines: PackedStringArray = [
		"%s %s" % [_tr(&"GAME_TITLE"), ProjectSettings.get_setting("application/config/version", SaveManager.GAME_VERSION_FALLBACK)],
		_line(&"RUN_TIME", {"time": GameState.format_play_time(GameState.play_time), "days": GameState.day}),
		_line(&"RUN_DIFFICULTY", {"level": _tr(Difficulty.NAME_KEYS[GameState.difficulty])}),
		_line(&"RUN_FALLS", {"falls": falls_text()}),
		_line(&"RUN_HEARTH", {"level": GameState.hearth_level, "names": WorkerDb.saved_count()}),
		_line(&"RUN_CONTROLS", {"device": _tr(&"RUN_GAMEPAD" if InputGlyphs.using_gamepad else &"RUN_KEYBOARD")}),
		_line(&"RUN_MACHINE", {"machine": machine()}),
	]
	return "\n".join(lines)


## "3 (2-09 ×2, 2-11 ×1)", most falls first.
static func falls_text() -> String:
	var rooms: Dictionary[StringName, int] = RoadAdvice.falls_by_room()
	var total: int = 0
	var order: Array[StringName] = rooms.keys()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return rooms[a] > rooms[b] or (rooms[a] == rooms[b] and String(a) < String(b)))
	var parts: PackedStringArray = []
	for room: StringName in order:
		total += rooms[room]
		parts.append("%s ×%d" % [room, rooms[room]])
	return str(total) if parts.is_empty() else "%d (%s)" % [total, ", ".join(parts)]


static func machine() -> String:
	var window: Vector2i = DisplayServer.window_get_size()
	return "%s, %s, %d×%d, %d FPS" % [OS.get_name(), RenderingServer.get_video_adapter_name(), window.x, window.y, int(Engine.get_frames_per_second())]


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)


static func _line(key: StringName, values: Dictionary) -> String:
	return _tr(key).format(values)
