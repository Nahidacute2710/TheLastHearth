class_name EconomySim
extends RefCounted
## Expected-value simulation of the day loop, used to check the Hearth Flame pacing (VS-E1, L5).
## Reads the real data: Hearth levels, the customers (dish, payment, from which Hearth level), the
## stove recipes, the mine room templates averaged over many random layouts (mushrooms, moss,
## enemies, veins), enemy loot, vein loot and weapon prices. Only the player behaviour is assumed
## (a profile). Numbers are averages (fractions of a dish are allowed), not a random playthrough.
## Report: godot --headless --path . -s res://tests/economy_report.gd   (docs/ECONOMY_BALANCING.md)

const MINE_SCRIPT: String = "res://scenes/dungeon/abandoned_mine.gd"
const MINE_SCENE: String = "res://scenes/dungeon/abandoned_mine.tscn"
const STOVE_SCENE: String = "res://scenes/interactions/cooking_station.tscn"
const CUSTOMER_PATHS: Array[String] = [
	"res://data/customers/weary_traveler.tres",
	"res://data/customers/old_miner.tres",
	"res://data/customers/ash_courier.tres",
]
const VEIN_SCENE: String = "res://scenes/dungeon/ore_vein.tscn"
const MUSHROOM_PATH: String = "res://data/items/cave_mushroom.tres"
const COAL_PATH: String = "res://data/items/ember_coal.tres"
const WING_PATH: String = "res://data/items/bat_wing.tres"
const MOSS_PATH: String = "res://data/items/glow_moss.tres"
const STEW_PATH: String = "res://data/items/mushroom_stew.tres"
## Mine layouts averaged (seeds 1..N) for the expected content of a run.
const LAYOUT_SAMPLES: int = 400

## Player behaviour per run.
## kill_rate: share of the enemies killed. vein_rate: share of the veins broken. pick_rate: share
## of the mushrooms/moss on the floor picked up. death_rate: chance a run ends in death (bag lost).
## eat: eats one dish before each run when ingredients are left after serving (stew first).
## weapons: weapon ids bought, in order, once the Hearth Flame is at `weapon_level` or higher and the
## player saves for it before the next level (the same for every profile, so the pacing compares fairly).
const PROFILES: Dictionary[StringName, Dictionary] = {
	&"normal": {"kill_rate": 0.6, "vein_rate": 1.0, "pick_rate": 0.9, "death_rate": 0.1, "eat": true,
			"weapons": [&"smith_hammer"], "weapon_level": 3},
	&"slow": {"kill_rate": 0.4, "vein_rate": 0.8, "pick_rate": 0.7, "death_rate": 0.25, "eat": true,
			"weapons": [&"smith_hammer"], "weapon_level": 3},
	&"skilled": {"kill_rate": 0.9, "vein_rate": 1.0, "pick_rate": 1.0, "death_rate": 0.0, "eat": true,
			"weapons": [&"smith_hammer"], "weapon_level": 3},
}

var table: HearthTable = load("res://data/hearth/hearth_levels.tres") as HearthTable
var customers: Array[CustomerData] = []
## Wanted dish -> recipe that cooks it.
var recipes: Dictionary[ItemData, RecipeData] = {}
## Averages over LAYOUT_SAMPLES random mine layouts.
var preplaced: Dictionary[ItemData, float] = {}
var avg_veins: float = 0.0
## Enemy data -> average count per run.
var enemies: Dictionary[EnemyData, float] = {}
var avg_coal_per_vein: float = 0.0

var mushroom: ItemData = load(MUSHROOM_PATH) as ItemData
var coal: ItemData = load(COAL_PATH) as ItemData
var wing: ItemData = load(WING_PATH) as ItemData
var moss: ItemData = load(MOSS_PATH) as ItemData
var _stew: ItemData = load(STEW_PATH) as ItemData


func _init() -> void:
	for path: String in CUSTOMER_PATHS:
		customers.append(load(path) as CustomerData)
	# Highest payment first: that is who the player serves first when ingredients are short.
	customers.sort_custom(func(a: CustomerData, b: CustomerData) -> bool: return a.payment > b.payment)
	var stove: Node = (load(STOVE_SCENE) as PackedScene).instantiate()
	for recipe: RecipeData in stove.get(&"recipes"):
		recipes[recipe.result] = recipe
	stove.free()
	var vein: OreVein = (load(VEIN_SCENE) as PackedScene).instantiate() as OreVein
	avg_coal_per_vein = vein.loot.expected_count()
	vein.free()
	_average_layouts()


## Kept for the report and tests: mushrooms on the floor of an average mine.
var preplaced_mushrooms: float:
	get:
		return preplaced.get(mushroom, 0.0)


## Average number of enemies of every kind per run (all kinds together).
func total_enemies() -> float:
	var total: float = 0.0
	for data: EnemyData in enemies:
		total += enemies[data]
	return total


## Expected drops of `item` from all the enemies of a run, if `kill_rate` of them are killed.
func enemy_drops(item: ItemData, kill_rate: float) -> float:
	var total: float = 0.0
	for data: EnemyData in enemies:
		for entry: LootEntry in data.loot:
			if entry.item == item:
				total += enemies[data] * kill_rate * entry.expected_count()
	return total


func _average_layouts() -> void:
	var mine_script: GDScript = load(MINE_SCRIPT) as GDScript
	var mine: Node = (load(MINE_SCENE) as PackedScene).instantiate()
	var settings: Dictionary = {}
	for key: String in ["min_rooms", "max_rooms", "min_veins", "max_veins", "coal_rich_veins"]:
		settings[key] = int(mine.get(key))
	mine.free()
	var start: Dictionary = _room_content(mine_script.get("START_ROOM") as PackedScene)
	var pool: Array[Dictionary] = []
	for scene: PackedScene in mine_script.get("ROOM_POOL"):
		pool.append(_room_content(scene))
	for sample: int in range(1, LAYOUT_SAMPLES + 1):
		var layout: MineLayout = MineLayout.generate(sample, pool.size(), settings["min_rooms"], settings["max_rooms"])
		var normal_with_veins: int = 0
		for i: int in layout.room_count():
			if layout.templates[i] == MineLayout.BOSS_TEMPLATE:
				continue
			var room: Dictionary = start if i == 0 else pool[layout.templates[i]]
			for item: ItemData in room["pickups"]:
				preplaced[item] = preplaced.get(item, 0.0) + room["pickups"][item]
			for data: EnemyData in room["enemies"]:
				enemies[data] = enemies.get(data, 0.0) + room["enemies"][data]
			if room["coal_rich"]:
				avg_veins += mini(settings["coal_rich_veins"], room["veins"])
			elif room["veins"] > 0:
				normal_with_veins += 1
		avg_veins += mini(settings["min_veins"], normal_with_veins) * 0.5 + mini(settings["max_veins"], normal_with_veins) * 0.5
	avg_veins /= LAYOUT_SAMPLES
	for item: ItemData in preplaced:
		preplaced[item] /= LAYOUT_SAMPLES
	for data: EnemyData in enemies:
		enemies[data] /= LAYOUT_SAMPLES


func _room_content(scene: PackedScene) -> Dictionary:
	var room: MineRoom = scene.instantiate() as MineRoom
	var content: Dictionary = {"pickups": {}, "veins": 0, "coal_rich": room.coal_rich, "enemies": {}}
	for child: Node in room.get_entities().get_children():
		if child is Pickup:
			var pickup: Pickup = child as Pickup
			content["pickups"][pickup.item] = content["pickups"].get(pickup.item, 0) + pickup.count
		elif child is OreVein:
			content["veins"] += 1
		elif child.get("data") is EnemyData:
			var data: EnemyData = child.get("data") as EnemyData
			var group_size: float = float(child.call("expected_count")) if child.has_method("expected_count") else 1.0
			content["enemies"][data] = content["enemies"].get(data, 0.0) + group_size
	room.free()
	return content


## Items brought back per run on average (deaths included): {ItemData: amount}, plus the keys
## "mushrooms" and "coal" (floats) for the report.
func run_yield(profile: Dictionary) -> Dictionary:
	var kept: float = 1.0 - float(profile["death_rate"])
	var kill: float = float(profile["kill_rate"])
	var pick: float = float(profile["pick_rate"])
	var items: Dictionary = {}
	items[mushroom] = (preplaced.get(mushroom, 0.0) * pick + enemy_drops(mushroom, kill)) * kept
	items[moss] = (preplaced.get(moss, 0.0) * pick + enemy_drops(moss, kill)) * kept
	items[wing] = enemy_drops(wing, kill) * kept
	items[coal] = (avg_veins * float(profile["vein_rate"]) * avg_coal_per_vein + enemy_drops(coal, kill)) * kept
	items["mushrooms"] = items[mushroom]
	items["coal"] = items[coal]
	return items


## Customers in the tavern at `level` (one entry per open seat).
func customers_at(level: int) -> Array[CustomerData]:
	var present: Array[CustomerData] = []
	for customer: CustomerData in customers:
		if level < customer.min_hearth_level:
			continue
		var seats: int = table.customer_slots(level) if customer.id == &"weary_traveler" else 1
		for seat: int in seats:
			present.append(customer)
	return present


## Day loop: day 1 starts in the tavern with nothing; each later day starts after a run.
## In the tavern: serve every customer present (highest payment first) by cooking their dish when
## the stash has the ingredients (a fraction of a dish when short), eat one dish for the next run,
## buy the profile's weapon / kindle (see `_spend`), and trade
## gold for coal when only coal is missing. Returns {"level_day", "weapon_day", "days"}.
func simulate(profile: Dictionary, max_days: int = 30) -> Dictionary:
	var per_run: Dictionary = run_yield(profile)
	var stock: Dictionary[ItemData, float] = {mushroom: 0.0, moss: 0.0, wing: 0.0, coal: 0.0}
	var gold: float = 0.0
	var level: int = 1
	var level_day: Dictionary[int, int] = {1: 1}
	var weapon_day: Dictionary[StringName, int] = {}
	var to_buy: Array = (profile.get("weapons", []) as Array).duplicate()
	var rows: Array[Dictionary] = []
	for day: int in range(1, max_days + 1):
		if day > 1:
			for item: ItemData in stock:
				stock[item] += float(per_run[item])
		var earned: float = 0.0
		var served: Dictionary[StringName, float] = {}
		for customer: CustomerData in customers_at(level):
			var portion: float = _cook(recipes[customer.wanted_item], stock, 1.0)
			earned += portion * customer.payment
			served[customer.id] = served.get(customer.id, 0.0) + portion
		gold += earned
		var ate: float = 0.0
		if bool(profile["eat"]):
			ate = _cook(recipes[_stew], stock, 1.0)
		var wallet: Array[float] = [gold, stock[coal]]
		level = _spend(level, day, level_day, wallet, to_buy, weapon_day, int(profile.get("weapon_level", 1)))
		var trades: int = 0
		var next: HearthLevelData = table.get_level(level + 1)
		while next != null and trades < table.trade_max_per_day and wallet[1] < next.ember_cost \
				and wallet[0] - table.trade_gold_per_ember >= next.gold_cost:
			wallet[0] -= table.trade_gold_per_ember
			wallet[1] += 1.0
			trades += 1
		level = _spend(level, day, level_day, wallet, to_buy, weapon_day, int(profile.get("weapon_level", 1)))
		gold = wallet[0]
		stock[coal] = wallet[1]
		rows.append({"day": day, "earned": earned, "gold": gold, "coal": stock[coal], "level": level,
				"trades": trades, "served": served, "ate": ate})
		if level >= table.max_level() and to_buy.is_empty():
			break
	return {"level_day": level_day, "weapon_day": weapon_day, "days": rows}


## Cooks up to `amount` of `recipe` from `stock` (fractions allowed). Returns the amount cooked.
func _cook(recipe: RecipeData, stock: Dictionary[ItemData, float], amount: float) -> float:
	var portion: float = amount
	for ingredient: RecipeIngredient in recipe.ingredients:
		portion = minf(portion, stock.get(ingredient.item, 0.0) / ingredient.count)
	portion = maxf(portion, 0.0)
	for ingredient: RecipeIngredient in recipe.ingredients:
		stock[ingredient.item] -= portion * ingredient.count
	return portion


## Spends `wallet` ([gold, coal]) today: from `weapon_level` on, the next weapon in `to_buy` comes
## first (the player saves for it); otherwise kindles every level it can pay for. Returns the level.
func _spend(level: int, day: int, level_day: Dictionary[int, int], wallet: Array[float], to_buy: Array,
		weapon_day: Dictionary[StringName, int], weapon_level: int) -> int:
	while true:
		if not to_buy.is_empty() and level >= weapon_level:
			var price: int = (ItemDB.get_item(to_buy[0]) as WeaponData).price
			if wallet[0] < price:
				return level
			wallet[0] -= price
			weapon_day[to_buy.pop_front()] = day
			continue
		var next: HearthLevelData = table.get_level(level + 1)
		if next == null or wallet[0] < next.gold_cost or wallet[1] < next.ember_cost:
			return level
		wallet[0] -= next.gold_cost
		wallet[1] -= next.ember_cost
		level = next.level
		level_day[level] = day
	return level
