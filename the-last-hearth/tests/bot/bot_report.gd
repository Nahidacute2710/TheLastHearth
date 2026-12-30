extends RefCounted
## B2: turns bot game logs (JSONL from bot_runner.gd) into docs/BOT_REPORT.md: pace and difficulty
## per style (converted to real minutes: --fixed-fps 60 makes game time equal real play time),
## and every problem with its seed and the command that replays it.

const STYLES: Array[String] = ["good", "normal", "poor"]
const STYLE_NAMES: Dictionary = {"good": "Giỏi", "normal": "Thường", "poor": "Kém"}
const PROBLEM_NAMES: Dictionary = {
	"error": "Lỗi engine / script", "stuck_player": "Người chơi đứng yên > 20 s (không mở UI)",
	"day_stalled": "Một ngày kéo dài > 10 phút", "ui_open_too_long": "Panel / hội thoại mở > 90 s",
	"in_wall": "Nằm trong tường", "out_of_map": "Ra ngoài bản đồ", "enemy_cannot_reach": "Quái đuổi mà đứng yên > 8 s",
	"negative_gold": "Vàng âm", "bad_stack": "Ô đồ số lượng ≤ 0", "hud_mismatch": "HUD khác dữ liệu",
	"items_lost": "Mất đồ khi về quán (không chết)", "items_appeared": "Đồ tự sinh khi về quán",
	"save_mismatch": "File save khác trạng thái lúc lưu", "load_mismatch": "Tải save ra trạng thái khác",
	"slow_frame": "Khung hình > 50 ms", "boss_bar_hidden_in_arena": "Thanh máu boss ẩn khi người chơi còn trong phòng boss",
	"boss_fight_stalled": "Trận boss kéo dài > 5 phút (kẹt)",
}
## Problems that are measurements, not bugs by themselves (listed, not counted as failures).
const StoryRows: GDScript = preload("res://tests/bot/bot_story_rows.gd")
const SOFT: Array[String] = ["slow_frame"]


## Reads one JSONL log.
static func read_events(path: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return events
	while not file.eof_reached():
		var line: String = file.get_line()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			events.append(parsed)
	return events


## One game's numbers. `job` = {style, seed, chaos, log}.
static func summarize(job: Dictionary) -> Dictionary:
	var events: Array[Dictionary] = read_events(job["log"])
	var game: Dictionary = {"style": job["style"], "seed": job["seed"], "chaos": job["chaos"], "crashed": true,
		"demo_end": -1.0, "minutes": 0.0, "days": 0, "hearth": {}, "runs": 0, "deaths": 0, "boss_attempts": 0,
		"boss_win_attempt": -1, "boss_fight": -1.0, "kills": {}, "room_damage": {}, "problems": [], "worst_frame": 0.0,
		"trial": job.get("trial", ""), "forest_runs": 0, "forest_deaths": 0, "antler_attempts": 0, "antler_win_attempt": -1,
		"antler_fight": -1.0, "antler_minute": -1.0, "antler_fights_lost": [], "bonfires": 0,
		"ruins_runs": 0, "ruins_deaths": 0, "ruins_minis": {}, "mini_tries": {}, "celebrant_tries": 0, "celebrant_minute": -1.0, "seen_wall": false,
		"story_end": -1.0, "breath_tries": 0, "breath_minute": -1.0, "saved": 0, "trips": 0, "trip_deaths": 0,
		"areas": {}, "stages": {}, "by_stage": {}, "endings_seen": 0}
	var run_boss_start: float = -1.0
	var run_had_boss: bool = false
	var antler_start: float = -1.0
	var celebrant_run: int = -1
	var stage: String = "mine"
	for e: Dictionary in events:
		var minute: float = float(e.get("play", 0.0)) / 60.0
		match String(e.get("ev", "")):
			"level":
				if e.get("to", "") == "dungeon":
					run_boss_start = -1.0
					run_had_boss = false
				elif e.get("to", "") == "forest":
					antler_start = -1.0
			"bonfire":
				game["bonfires"] += 1
			"hearth":
				game["hearth"][int(e["level"])] = {"day": int(e["day"]), "minute": minute}
			"run":
				game["runs"] += 1
				if e.get("died", false):
					game["deaths"] += 1
				# D3: a trip is tavern to tavern; a change of floor used to count as one too and
				# halved the death rate on paper.
				if not e.get("home", true):
					continue
				if e.get("area", "") == "forest":
					game["forest_runs"] += 1
					if e.get("died", false):
						game["forest_deaths"] += 1
				if e.get("area", "") == "ruins":
					game["ruins_runs"] += 1
					if e.get("died", false):
						game["ruins_deaths"] += 1
				var area: Dictionary = (game["areas"] as Dictionary).get_or_add(String(e.get("area", "?")), {"runs": 0, "deaths": 0, "minutes": 0.0})
				area["runs"] += 1
				area["minutes"] += float(e.get("seconds", 0.0)) / 60.0
				game["trips"] += 1
				if e.get("died", false):
					area["deaths"] += 1
					game["trip_deaths"] += 1
			"stage":
				stage = String(e["stage"])
				if not (game["stages"] as Dictionary).has(stage):
					game["stages"][stage] = minute
			"ledger":
				var book: Dictionary = (game["by_stage"] as Dictionary).get_or_add(stage, {"days": 0, "in": {}, "out": {}})
				book["days"] += 1
				for way: String in ["in", "out"]:
					for id: String in e.get(way, {}):
						book[way][id] = int(book[way].get(id, 0)) + int(e[way][id])
			"ending":
				game["endings_seen"] = maxi(game["endings_seen"], int(e["step"]))
				if game["breath_minute"] < 0.0:
					game["breath_minute"] = minute
			"story_done":
				game["story_end"] = minute
				game["saved"] = int(e.get("saved", 0))
			"mini_boss_try":
				game["mini_tries"][e["flag"]] = int(game["mini_tries"].get(e["flag"], 0)) + 1
			"mini_boss_down":
				if (String(e["flag"]).begins_with("miniboss_t") or String(e["flag"]).begins_with("miniboss_v")) and e.get("first", false):
					game["ruins_minis"][e["flag"]] = minute
			"celebrant_defeated":
				if game["celebrant_minute"] < 0.0:
					game["celebrant_minute"] = minute
			"boss_start":
				if String(e.get("boss", "")).contains("BREATH"):
					game["breath_tries"] += 1
				elif String(e.get("boss", "")).contains("CELEBRANT"):
					# One try per trip: a dodge through the arena door and back starts the bar again.
					if int(game["runs"]) != celebrant_run:
						celebrant_run = int(game["runs"])
						game["celebrant_tries"] += 1
				elif String(e.get("boss", "")).contains("ANTLER"):
					if antler_start < 0.0:
						antler_start = float(e["t"])
						game["antler_attempts"] += 1
				elif not run_had_boss:
					run_had_boss = true
					game["boss_attempts"] += 1
					run_boss_start = float(e["t"])
			"boss_defeated":
				if game["boss_win_attempt"] < 0:
					game["boss_win_attempt"] = game["boss_attempts"]
					if run_boss_start >= 0.0:
						game["boss_fight"] = float(e["t"]) - run_boss_start
			"boss_end":
				if antler_start >= 0.0 and not e.get("defeated", false):
					game["antler_fights_lost"].append(float(e["t"]) - antler_start)
			"antler_defeated":
				if game["antler_win_attempt"] < 0:
					game["antler_win_attempt"] = game["antler_attempts"]
					game["antler_minute"] = minute
					if antler_start >= 0.0:
						game["antler_fight"] = float(e["t"]) - antler_start
			"demo_end":
				if game["demo_end"] < 0.0:
					game["demo_end"] = minute
			"kill":
				var kills: Dictionary = game["kills"]
				if not kills.has(e["enemy"]):
					kills[e["enemy"]] = []
				kills[e["enemy"]].append(float(e["seconds"]))
			"hurt":
				var rooms: Dictionary = game["room_damage"]
				rooms[e["room"]] = int(rooms.get(e["room"], 0)) + int(e["amount"])
			"problem":
				game["problems"].append(e)
			"finish":
				game["crashed"] = false
				game["minutes"] = minute
				game["days"] = int(e["day"])
				game["worst_frame"] = float(e.get("worst_frame_ms", 0.0))
	if game["crashed"] and not events.is_empty():
		game["minutes"] = float(events[-1].get("play", 0.0)) / 60.0
	return game


static func is_failure(problem: Dictionary) -> bool:
	return not SOFT.has(String(problem.get("kind", "")))


## Writes the Markdown report and returns it.
static func write(games: Array[Dictionary], path: String, command: String) -> String:
	var lines: PackedStringArray = []
	lines.append("# NAMES IN THE ASH — Báo cáo bot chơi thử")
	lines.append("")
	lines.append("> Tạo tự động bởi `tests/bot/run_bots.gd` lúc %s. Lệnh: `%s`." % [Time.get_datetime_string_from_system(), command])
	lines.append("> Bot chơi bằng input giả lập từ menu chính (kể cả cảnh mở đầu). Thời gian là **phút chơi thật** (`--fixed-fps 60`, bot thao tác và đọc chữ với tốc độ người). Người chơi thật lần đầu thường chậm hơn bot (đọc kỹ, dò đường, thử đồ), nên coi số phút là **mức sàn**.")
	lines.append("")
	lines.append("## 1. Nhịp và độ khó theo kiểu chơi")
	lines.append("")
	lines.append("| Chỉ số | " + " | ".join(STYLES.map(func(s: String) -> String: return STYLE_NAMES[s])) + " |")
	lines.append("|---|" + "---|".repeat(STYLES.size()))
	var rows: Array = [
		["Số ván", func(g: Array) -> String: return str(g.size())],
		["Tới màn hết demo", func(g: Array) -> String: return "%d/%d" % [g.filter(func(x: Dictionary) -> bool: return x["demo_end"] >= 0.0).size(), g.size()]],
		["Phút tới hết demo (trung vị, min–max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["demo_end"] >= 0.0).map(func(x: Dictionary) -> float: return x["demo_end"]))],
		["Phút mỗi ngày (trung vị)", func(g: Array) -> String: return _fmt(_median(g.filter(func(x: Dictionary) -> bool: return x["days"] > 1).map(func(x: Dictionary) -> float: return x["minutes"] / float(x["days"] - 1))))],
		["Lửa cấp 2: ngày / phút", func(g: Array) -> String: return _hearth(g, 2)],
		["Lửa cấp 3: ngày / phút", func(g: Array) -> String: return _hearth(g, 3)],
		["Lửa cấp 4: ngày / phút", func(g: Array) -> String: return _hearth(g, 4)],
		["Lửa cấp 5: ngày / phút", func(g: Array) -> String: return _hearth(g, 5)],
		["Chuyến xuống mỏ (tổng)", func(g: Array) -> String: return str(_sum(g, "runs"))],
		["Chết mỗi chuyến", func(g: Array) -> String: return _pct(_sum(g, "deaths"), _sum(g, "runs"))],
		["Lần đánh boss tới khi thắng (trung vị, max)", func(g: Array) -> String: return _attempts(g)],
		["Trận boss thắng dài (giây, trung vị, min–max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["boss_fight"] >= 0.0).map(func(x: Dictionary) -> float: return x["boss_fight"]))],
	]
	if games.any(func(x: Dictionary) -> bool: return x["forest_runs"] > 0):
		rows.append_array([
			["Rừng Tro: chuyến (tổng)", func(g: Array) -> String: return str(_sum(g, "forest_runs"))],
			["Rừng Tro: chết mỗi chuyến (mục tiêu < 25 %)", func(g: Array) -> String: return _pct(_sum(g, "forest_deaths"), _sum(g, "forest_runs"))],
			["Hạ Lão Gạc Tro", func(g: Array) -> String: return "%d/%d" % [g.filter(func(x: Dictionary) -> bool: return x["antler_win_attempt"] > 0).size(), g.size()]],
			["Lần đánh Lão Gạc tới khi thắng (trung vị, max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["antler_win_attempt"] > 0).map(func(x: Dictionary) -> float: return float(x["antler_win_attempt"])))],
			["Trận Lão Gạc thắng dài (giây; mục tiêu Thường 60–120)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["antler_fight"] >= 0.0).map(func(x: Dictionary) -> float: return x["antler_fight"]))],
			["Phút tới khi hạ Lão Gạc (trung vị, min–max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["antler_minute"] >= 0.0).map(func(x: Dictionary) -> float: return x["antler_minute"]))],
			["Lửa cấp 6: ngày / phút", func(g: Array) -> String: return _hearth(g, 6)],
			["Lửa cấp 7: ngày / phút", func(g: Array) -> String: return _hearth(g, 7)],
			["Đêm Lửa Lớn (lần, tổng)", func(g: Array) -> String: return str(_sum(g, "bonfires"))],
		])
	if games.any(func(x: Dictionary) -> bool: return x["ruins_runs"] > 0):
		rows.append_array([
			["Tàn Tích: chuyến (tổng)", func(g: Array) -> String: return str(_sum(g, "ruins_runs"))],
			["Tàn Tích: chết mỗi chuyến", func(g: Array) -> String: return _pct(_sum(g, "ruins_deaths"), _sum(g, "ruins_runs"))],
			["Hạ Đội Trưởng: ván / lần thử (trung vị, max) / phút", func(g: Array) -> String: return _ruins_mini(g, "miniboss_t1_12")],
			["Hạ Vợ Chồng Thợ Bánh: ván / lần thử / phút", func(g: Array) -> String: return _ruins_mini(g, "miniboss_v2_12")],
			["Hạ Kẻ Chép Tên: ván / lần thử / phút", func(g: Array) -> String: return _ruins_mini(g, "miniboss_t2_12")],
			["Hạ Thủ Thư Mù: ván / lần thử / phút", func(g: Array) -> String: return _ruins_mini(g, "miniboss_v4_12")],
			["Hạ Người Rước Đuốc: ván / lần thử / phút", func(g: Array) -> String: return _ruins_mini(g, "miniboss_t3_06")],
			["Hạ Chủ Lễ Rỗng", func(g: Array) -> String: return "%d/%d" % [g.filter(func(x: Dictionary) -> bool: return x["celebrant_minute"] >= 0.0).size(), g.size()]],
			["Lần đánh Chủ Lễ tới khi thắng (trung vị, max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["celebrant_minute"] >= 0.0).map(func(x: Dictionary) -> float: return float(x["celebrant_tries"])))],
			["Phút tới khi hạ Chủ Lễ (trung vị, min–max)", func(g: Array) -> String: return _spread(g.filter(func(x: Dictionary) -> bool: return x["celebrant_minute"] >= 0.0).map(func(x: Dictionary) -> float: return x["celebrant_minute"]))],
		])
	if games.any(func(x: Dictionary) -> bool: return x["trial"] == "story"):
		rows.append_array(StoryRows.rows())
	var by_style: Dictionary = {}
	for style: String in STYLES:
		by_style[style] = games.filter(func(x: Dictionary) -> bool: return x["style"] == style and not x["chaos"])
	for row: Array in rows:
		var cells: PackedStringArray = []
		for style: String in STYLES:
			cells.append((row[1] as Callable).call(by_style[style]) if not (by_style[style] as Array).is_empty() else "–")
		lines.append("| %s | %s |" % [row[0], " | ".join(cells)])
	lines.append("")
	lines.append("## 2. Giết quái (giây từ lúc quái bắt đầu đánh tới lúc chết, trung vị)")
	lines.append("")
	lines.append("| Quái | " + " | ".join(STYLES.map(func(s: String) -> String: return STYLE_NAMES[s])) + " |")
	lines.append("|---|" + "---|".repeat(STYLES.size()))
	for enemy: String in _keys(games, "kills"):
		var cells: PackedStringArray = []
		for style: String in STYLES:
			var times: Array = []
			for g: Dictionary in by_style[style]:
				times.append_array(g["kills"].get(enemy, []))
			cells.append("%s (%d)" % [_fmt(_median(times)), times.size()] if not times.is_empty() else "–")
		lines.append("| %s | %s |" % [enemy, " | ".join(cells)])
	lines.append("")
	lines.append("## 3. Máu mất theo phòng (tổng mọi ván, kiểu Thường)")
	lines.append("")
	lines.append("| Phòng | Máu mất | Mỗi ván |")
	lines.append("|---|---|---|")
	var normal: Array = by_style.get("normal", [])
	for room: String in _keys(normal, "room_damage"):
		var total: int = 0
		for g: Dictionary in normal:
			total += int(g["room_damage"].get(room, 0))
		lines.append("| %s | %d | %s |" % [room if room != "?" else "hành lang / cửa", total, _fmt(total / maxf(normal.size(), 1.0))])
	lines.append("")
	lines.append("## 4. Lỗi và vấn đề")
	lines.append("")
	var any: bool = false
	var by_kind: Dictionary = {}
	for g: Dictionary in games:
		if g["crashed"]:
			any = true
			lines.append("- **Ván dừng giữa chừng** (không có dòng kết thúc): kiểu %s seed %d%s, ở phút %s. Lặp lại: `%s`." % [g["style"], g["seed"], " chaos" if g["chaos"] else "", _fmt(g["minutes"]), repro(g)])
		for p: Dictionary in g["problems"]:
			var kind: String = p.get("kind", "?")
			if not by_kind.has(kind):
				by_kind[kind] = []
			by_kind[kind].append({"game": g, "problem": p})
	for kind: String in by_kind:
		any = true
		var hits: Array = by_kind[kind]
		var seeds: Dictionary = {}
		for hit: Dictionary in hits:
			seeds["%s %d%s" % [hit["game"]["style"], hit["game"]["seed"], " chaos" if hit["game"]["chaos"] else ""]] = true
		lines.append("### %s — %d lần, %d ván%s" % [PROBLEM_NAMES.get(kind, kind), hits.size(), seeds.size(), " (số đo, không tính là lỗi)" if SOFT.has(kind) else ""])
		lines.append("")
		var shown: Dictionary = {}
		for hit: Dictionary in hits:
			var detail: String = _detail(hit["problem"])
			if shown.has(detail) or shown.size() >= 5:
				continue
			shown[detail] = true
			var g: Dictionary = hit["game"]
			lines.append("- %s seed %d%s, ngày %d, phút %s: %s. Lặp lại: `%s`" % [g["style"], g["seed"], " chaos" if g["chaos"] else "",
				int(hit["problem"].get("day", 0)), _fmt(float(hit["problem"].get("play", 0.0)) / 60.0), detail, repro(g)])
		lines.append("")
	if not any:
		lines.append("Không có lỗi nào.")
		lines.append("")
	lines.append("## 5. Từng ván")
	lines.append("")
	lines.append("| Kiểu | Seed | Hết demo (phút) | Phút chơi | Ngày | Chuyến | Chết | Đánh boss | Khung chậm nhất (ms) | Vấn đề |")
	lines.append("|---|---|---|---|---|---|---|---|---|---|")
	for g: Dictionary in games:
		lines.append("| %s | %d | %s | %s | %d | %d | %d | %d | %.0f | %d |" % [String(g["style"]) + (" chaos" if g["chaos"] else ""), g["seed"],
			_fmt(g["demo_end"]) if g["demo_end"] >= 0.0 else ("dừng" if g["crashed"] else "chưa"), _fmt(g["minutes"]), g["days"], g["runs"], g["deaths"],
			g["boss_attempts"], g["worst_frame"], (g["problems"] as Array).filter(is_failure).size()])
	lines.append("")
	if games.any(func(x: Dictionary) -> bool: return x["trial"] == "story"):
		lines.append_array(StoryRows.resources(by_style))
	var text: String = "\n".join(lines)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	return text


static func repro(g: Dictionary) -> String:
	var extra: String = " trial=%s" % g["trial"] if String(g.get("trial", "")) != "" else ""
	return "godot --headless --fixed-fps 60 --path . -s res://tests/bot/bot_runner.gd -- seed=%d style=%s chaos=%d%s verbose=1" % [g["seed"], g["style"], 1 if g["chaos"] else 0, extra]


static func _detail(p: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in p:
		if key in ["ev", "kind", "t", "play", "day", "gold", "hearth"]:
			continue
		parts.append("%s %s" % [key, str(p[key])])
	return ", ".join(parts)


static func _hearth(games: Array, level: int) -> String:
	var days: Array = []
	var minutes: Array = []
	for g: Dictionary in games:
		if g["hearth"].has(level):
			days.append(float(g["hearth"][level]["day"]))
			minutes.append(float(g["hearth"][level]["minute"]))
	if days.is_empty():
		return "chưa tới"
	var reached: String = "" if days.size() == games.size() else " (%d/%d ván)" % [days.size(), games.size()]
	return "%s / %s%s" % [_fmt(_median(days)), _fmt(_median(minutes)), reached]


static func _attempts(games: Array) -> String:
	var won: Array = games.filter(func(x: Dictionary) -> bool: return x["boss_win_attempt"] > 0).map(func(x: Dictionary) -> float: return float(x["boss_win_attempt"]))
	var lost: int = games.filter(func(x: Dictionary) -> bool: return x["boss_win_attempt"] <= 0 and x["boss_attempts"] > 0).size()
	if won.is_empty():
		return "chưa thắng (%d ván có đánh)" % lost if lost > 0 else "–"
	var text: String = "%s (max %d)" % [_fmt(_median(won)), int(won.max())]
	if lost > 0:
		text += "; %d ván chưa thắng" % lost
	return text


static func _keys(games: Array, field: String) -> Array:
	var keys: Dictionary = {}
	for g: Dictionary in games:
		for key: Variant in g[field]:
			keys[key] = true
	var sorted: Array = keys.keys()
	sorted.sort()
	return sorted


static func _sum(games: Array, field: String) -> int:
	var total: int = 0
	for g: Dictionary in games:
		total += int(g[field])
	return total


static func _pct(part: int, whole: int) -> String:
	return "–" if whole == 0 else "%d%% (%d/%d)" % [roundi(100.0 * part / whole), part, whole]


static func _median(values: Array) -> float:
	if values.is_empty():
		return -1.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	var mid: int = sorted.size() / 2
	return float(sorted[mid]) if sorted.size() % 2 == 1 else (float(sorted[mid - 1]) + float(sorted[mid])) / 2.0


static func _spread(values: Array) -> String:
	if values.is_empty():
		return "–"
	return "%s (%s–%s)" % [_fmt(_median(values)), _fmt(values.min()), _fmt(values.max())]


static func _fmt(value: float) -> String:
	if value < 0.0:
		return "–"
	return ("%.1f" % value).replace(".", ",")


static func _ruins_mini(games: Array, flag: String) -> String:
	var won: Array = games.filter(func(x: Dictionary) -> bool: return (x["ruins_minis"] as Dictionary).has(flag))
	if won.is_empty():
		return "0/%d" % games.size()
	return "%d/%d · %s · %s" % [won.size(), games.size(), _spread(won.map(func(x: Dictionary) -> float: return float((x["mini_tries"] as Dictionary).get(flag, 1)))),
		_spread(won.map(func(x: Dictionary) -> float: return float(x["ruins_minis"][flag])))]
