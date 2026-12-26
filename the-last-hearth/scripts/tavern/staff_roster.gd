class_name StaffRoster
extends RefCounted
## Hired tavern staff (Lô Nhân Viên). Pure logic, no nodes: GameState owns one, saves it, and calls
## the morning steps (wages, the cook's dishes, the porter's delivery). A hired member whose wage
## could not be paid this morning takes the day off (`is_working` false) and stays hired.

signal changed

var hired: Array[StringName] = []
## Hired but unpaid this morning: no work today.
var off_today: Array[StringName] = []
## This morning's work, for the tavern props (not saved: a loaded game shows a generic pile).
var last_cooked: Dictionary[ItemData, int] = {}
var last_delivery: Dictionary[ItemData, int] = {}
## Net stash change of the last morning's work (item id -> count) and a counter of working
## mornings, so checks that compare the stash across a night can account for the staff. Kept by
## `clear()`: a save/load round trip right after the morning must not hide that morning's work.
var last_stash_delta: Dictionary[StringName, int] = {}
var mornings: int = 0


func is_hired(id: StringName) -> bool:
	return hired.has(id)


func is_working(id: StringName) -> bool:
	return hired.has(id) and not off_today.has(id)


func hire(id: StringName) -> bool:
	if id == &"" or hired.has(id):
		return false
	hired.append(id)
	changed.emit()
	return true


func dismiss(id: StringName) -> bool:
	if not hired.has(id):
		return false
	hired.erase(id)
	off_today.erase(id)
	changed.emit()
	return true


## Sum of the wages of everyone hired (what a morning costs when all are paid).
func total_wage(table: StaffTable) -> int:
	var total: int = 0
	for id: StringName in hired:
		var data: StaffData = table.get_staff(id)
		if data != null:
			total += data.wage
	return total


## Morning wages, in board order, while `gold` lasts. Returns {"paid": int, "off": Array[StringName]};
## the unpaid ones are off today.
func pay_wages(table: StaffTable, gold: int) -> Dictionary:
	off_today.clear()
	var paid: int = 0
	var off: Array[StringName] = []
	for data: StaffData in table.staff:
		if not hired.has(data.id):
			continue
		if gold - paid >= data.wage:
			paid += data.wage
		else:
			off.append(data.id)
	off_today = off.duplicate()
	changed.emit()
	return {"paid": paid, "off": off}


## The cook's morning: up to `cook_per_day` dishes from the stash, the `wanted` dishes first (in that
## order, one each round), then any known dish. `keep` (item -> count) stays in the stash. Returns what
## was cooked (dish -> count).
static func cook_morning(data: StaffData, stash: Inventory, wanted: Array[ItemData], keep: Dictionary[ItemData, int] = {}) -> Dictionary[ItemData, int]:
	var made: Dictionary[ItemData, int] = {}
	var known: Array[RecipeData] = []
	for recipe: RecipeData in data.recipes:
		if recipe != null and recipe.is_offered():
			known.append(recipe)
	var left: int = data.cook_per_day
	var queue: Array[ItemData] = wanted.duplicate()
	while left > 0:
		var recipe: RecipeData = _pick_recipe(known.filter(func(r: RecipeData) -> bool: return _leaves(r, stash, keep)), stash, queue)
		if recipe == null or not stash.can_add(recipe.result, recipe.result_count):
			break
		recipe.take_ingredients(stash)
		stash.add(recipe.result, recipe.result_count)
		made[recipe.result] = made.get(recipe.result, 0) + recipe.result_count
		queue.erase(recipe.result)
		left -= 1
	return made


static func _leaves(recipe: RecipeData, stash: Inventory, keep: Dictionary[ItemData, int]) -> bool:
	return recipe.ingredients.all(func(part: RecipeIngredient) -> bool:
		return not keep.has(part.item) or stash.count_of(part.item) - part.count >= keep[part.item])


static func _pick_recipe(known: Array[RecipeData], stash: Inventory, queue: Array[ItemData]) -> RecipeData:
	for dish: ItemData in queue:
		for recipe: RecipeData in known:
			if recipe.result == dish and recipe.can_cook(stash):
				return recipe
	for recipe: RecipeData in known:
		if recipe.can_cook(stash):
			return recipe
	return null


## The porter's morning delivery into the stash (forest goods once the forest is open). Returns what
## was stored (item -> count); what does not fit is left behind.
static func deliver(data: StaffData, stash: Inventory, forest_open: bool) -> Dictionary[ItemData, int]:
	var stored: Dictionary[ItemData, int] = {}
	var lines: Array[RecipeIngredient] = data.deliveries.duplicate()
	if forest_open:
		lines.append_array(data.forest_deliveries)
	for line: RecipeIngredient in lines:
		if line == null or line.item == null or line.count <= 0:
			continue
		var kept: int = line.count - stash.add(line.item, line.count)
		if kept > 0:
			stored[line.item] = stored.get(line.item, 0) + kept
	return stored


func clear() -> void:
	hired.clear()
	off_today.clear()
	last_cooked.clear()
	last_delivery.clear()
	changed.emit()


func to_save() -> Dictionary:
	return {
		"hired": hired.map(func(id: StringName) -> String: return String(id)),
		"off_today": off_today.map(func(id: StringName) -> String: return String(id)),
	}


## Restores from to_save() data; unknown ids (not in `table`) are dropped. Returns false (and keeps
## nothing) when the data is malformed.
func from_save(data: Variant, table: StaffTable) -> bool:
	hired.clear()
	off_today.clear()
	if data == null:
		changed.emit()
		return true
	if not data is Dictionary or not (data as Dictionary).get("hired", []) is Array \
			or not (data as Dictionary).get("off_today", []) is Array:
		changed.emit()
		return false
	for id: Variant in (data as Dictionary).get("hired", []) as Array:
		var key: StringName = StringName(str(id))
		if table.get_staff(key) != null and not hired.has(key):
			hired.append(key)
	for id: Variant in (data as Dictionary).get("off_today", []) as Array:
		var key: StringName = StringName(str(id))
		if hired.has(key) and not off_today.has(key):
			off_today.append(key)
	changed.emit()
	return true


## Item id -> count over every stack of `inventory`.
static func count_items(inventory: Inventory) -> Dictionary[StringName, int]:
	var totals: Dictionary[StringName, int] = {}
	for stack: ItemStack in inventory.get_stacks():
		totals[stack.item.id] = totals.get(stack.item.id, 0) + stack.count
	return totals
