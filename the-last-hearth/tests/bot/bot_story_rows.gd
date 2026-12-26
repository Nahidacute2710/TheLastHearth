extends RefCounted
## D4: what bot_report.gd says about games that went from New Game to the ending (trial=story).

const AREAS: Dictionary = {"dungeon": "Mỏ", "forest": "Rừng Tro", "ruins": "Tàn Tích", "cellar": "Tầng Hầm"}
const STAGES: Dictionary = {"mine": "Mỏ", "forest": "Rừng Tro", "ruins": "Tàn Tích", "hearth": "Gom cho lửa cấp 8", "cellar": "Tầng Hầm", "after": "Sau kết"}
const RESOURCES: Dictionary = {"gold": "vàng", "ember_coal": "than", "ash_wood": "gỗ", "cave_mushroom": "nấm"}


static func rows() -> Array:
	var out: Array = [
		["Chơi hết game (tới quán sau kết)", func(g: Array) -> String: return "%d/%d" % [_ended(g).size(), g.size()]],
		["Phút từ Chơi mới tới hết (trung vị, min–max)", func(g: Array) -> String: return _spread(_ended(g), "story_end")],
		["Lần vào trận Hơi Thở (trung vị, min–max)", func(g: Array) -> String: return _spread(_ended(g), "breath_tries")],
		["Người đã cứu khi hết (trung vị, min–max)", func(g: Array) -> String: return _spread(_ended(g), "saved")],
	]
	for area: String in AREAS:
		out.append(["%s: chuyến · chết · phút dưới đó" % AREAS[area], func(g: Array) -> String: return _area(g, area)])
	for stage: String in STAGES:
		out.append(["Bắt đầu chặng %s (phút, trung vị)" % STAGES[stage], func(g: Array) -> String:
			return _median_text(g.filter(func(x: Dictionary) -> bool: return x["stages"].has(stage)).map(func(x: Dictionary) -> float: return x["stages"][stage]))])
	return out


## What a day brings in and takes, stage by stage, for every style.
static func resources(by_style: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = ["## 6. Tài nguyên mỗi ngày theo chặng (vào / ra, trung bình)", "", "| Kiểu | Chặng | Ngày | " + " | ".join(RESOURCES.values()) + " |",
		"|---|---|---|" + "---|".repeat(RESOURCES.size())]
	for style: String in by_style:
		for stage: String in STAGES:
			var days: int = 0
			var flow: Dictionary = {"in": {}, "out": {}}
			for game: Dictionary in by_style[style]:
				var book: Dictionary = (game["by_stage"] as Dictionary).get(stage, {})
				days += int(book.get("days", 0))
				for way: String in flow:
					for id: String in book.get(way, {}):
						flow[way][id] = int(flow[way].get(id, 0)) + int(book[way][id])
			if days == 0:
				continue
			var cells: PackedStringArray = []
			for id: String in RESOURCES:
				cells.append("%.1f / %.1f" % [float(flow["in"].get(id, 0)) / days, float(flow["out"].get(id, 0)) / days])
			lines.append("| %s | %s | %d | %s |" % [style, STAGES[stage], days, " | ".join(cells)])
	lines.append("")
	return lines


static func _ended(games: Array) -> Array:
	return games.filter(func(x: Dictionary) -> bool: return x["story_end"] >= 0.0)


static func _area(games: Array, area: String) -> String:
	var runs: int = 0
	var deaths: int = 0
	var minutes: float = 0.0
	for game: Dictionary in games:
		var seen: Dictionary = (game["areas"] as Dictionary).get(area, {})
		runs += int(seen.get("runs", 0))
		deaths += int(seen.get("deaths", 0))
		minutes += float(seen.get("minutes", 0.0))
	return "–" if runs == 0 else "%d · %d%% (%d) · %.0f" % [runs, roundi(100.0 * deaths / runs), deaths, minutes / games.size()]


static func _spread(games: Array, field: String) -> String:
	var values: Array = games.map(func(x: Dictionary) -> float: return float(x[field]))
	return "–" if values.is_empty() else "%s (%.0f–%.0f)" % [_median_text(values), values.min(), values.max()]


static func _median_text(values: Array) -> String:
	if values.is_empty():
		return "–"
	var sorted: Array = values.duplicate()
	sorted.sort()
	return "%.0f" % float(sorted[sorted.size() / 2])
