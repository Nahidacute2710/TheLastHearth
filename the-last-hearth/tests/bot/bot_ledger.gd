extends RefCounted
## D2 (ECONOMY_V2.md §3): what one bot game earns, spends and keeps of every resource. Once a frame
## it compares everything Maren owns (bag + stash) and her gold with the frame before: more = earned,
## less = spent. `close_day()` returns the finished day for the log and starts the next one.

var _last: Dictionary[StringName, int] = {}
var _earned: Dictionary[StringName, int] = {}
var _spent: Dictionary[StringName, int] = {}
## Safe returns with loot since the last hearth level.
var trips: int = 0


func start() -> void:
	_last = _owned()
	_earned.clear()
	_spent.clear()


func tick() -> void:
	var now: Dictionary[StringName, int] = _owned()
	if now == _last:
		return
	for id: StringName in now:
		_book(id, now[id] - _last.get(id, 0))
	for id: StringName in _last:
		if not now.has(id):
			_book(id, -_last[id])
	_last = now


func close_day() -> Dictionary:
	var day: Dictionary = {"in": _named(_earned), "out": _named(_spent), "stock": _named(_last), "next": _named(next_price()), "trips": trips}
	_earned.clear()
	_spent.clear()
	return day


## What the next hearth level asks, by item id ("gold" for gold).
static func next_price() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var table: HearthTable = GameState.HEARTH_TABLE
	var level: HearthLevelData = table.get_level(GameState.hearth_level + 1)
	if level != null:
		out[&"gold"] = level.gold_cost
		out[table.cost_item.id] = level.ember_cost
		if level.wood_cost > 0:
			out[table.wood_item.id] = level.wood_cost
	return out


func _book(id: StringName, change: int) -> void:
	if change > 0:
		_earned[id] = _earned.get(id, 0) + change
	elif change < 0:
		_spent[id] = _spent.get(id, 0) - change


func _owned() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {&"gold": GameState.gold}
	for inventory: Inventory in [GameState.bag, GameState.stash]:
		var totals: Dictionary[ItemData, int] = inventory.get_totals()
		for item: ItemData in totals:
			if not item is WeaponData:
				out[item.id] = out.get(item.id, 0) + totals[item]
	return out


static func _named(values: Dictionary[StringName, int]) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in values:
		out[String(id)] = values[id]
	return out
