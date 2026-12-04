class_name EconomySim
extends RefCounted
## Expected-value simulation of the day loop, used to check the Hearth Flame pacing (VS-E1).
## Reads the real data: Hearth levels, Weary Traveler payment, the stew recipe, the mine room
## templates averaged over many random layouts (mushrooms, enemies, veins), enemy loot and vein loot. Only the player behaviour
## is assumed (a profile). Numbers are averages, not a random playthrough.
## Report: godot --headless --path . -s res://tests/economy_report.gd   (docs/ECONOMY_BALANCING.md)

const MINE_SCRIPT: String = "res://scenes/dungeon/abandoned_mine.gd"
const MINE_SCENE: String = "res://scenes/dungeon/abandoned_mine.tscn"
const CUSTOMER_PATH: String = "res://data/customers/weary_traveler.tres"
const RECIPE_PATH: String = "res://data/recipes/mushroom_stew.tres"
const VEIN_SCENE: String = "res://scenes/dungeon/ore_vein.tscn"
const COAL_PATH: String = "res://data/items/ember_coal.tres"
## Mine layouts averaged (seeds 1..N) for the expected content of a run.
const LAYOUT_SAMPLES: int = 400

## Player behaviour per run.
## kill_rate: share of the enemies killed. vein_rate: share of the veins broken.
## death_rate: chance a run ends in death (the bag is lost). eat_stew: eats one spare stew per run.
const PROFILES: Dictionary[StringName, Dictionary] = {
	&"normal": {"kill_rate": 0.6, "vein_rate": 1.0, "death_rate": 0.1, "eat_stew": true},
	&"slow": {"kill_rate": 0.4, "vein_rate": 0.8, "death_rate": 0.25, "eat_stew": true},
	&"skilled": {"kill_rate": 0.9, "vein_rate": 1.0, "death_rate": 0.0, "eat_stew": true},
}

var table: HearthTable = load("res://data/hearth/hearth_levels.tres") as HearthTable
var payment: int = 0
var mushrooms_per_stew: int = 0
## Averages over LAYOUT_SAMPLES random mine layouts.
var preplaced_mushrooms: float = 0.0
var avg_veins: float = 0.0
## Enemy data -> average count per run.
var enemies: Dictionary[EnemyData, float] = {}
var avg_coal_per_vein: float = 0.0

var _mushroom: ItemData = null
var _coal: ItemData = null


func _init() -> void:
	payment = (load(CUSTOMER_PATH) as CustomerData).payment
	var recipe: RecipeData = load(RECIPE_PATH) as RecipeData
	mushrooms_per_stew = recipe.ingredients[0].count / recipe.result_count
	_mushroom = recipe.ingredients[0].item
	_coal = load(COAL_PATH) as ItemData
	var vein: OreVein = (load(VEIN_SCENE) as PackedScene).instantiate() as OreVein
	avg_coal_per_vein = vein.loot.expected_count()
	vein.free()
	_average_layouts()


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
			preplaced_mushrooms += room["mushrooms"]
			for data: EnemyData in room["enemies"]:
				enemies[data] = enemies.get(data, 0.0) + room["enemies"][data]
			if room["coal_rich"]:
				avg_veins += mini(settings["coal_rich_veins"], room["veins"])
			elif room["veins"] > 0:
				normal_with_veins += 1
		avg_veins += mini(settings["min_veins"], normal_with_veins) * 0.5 + mini(settings["max_veins"], normal_with_veins) * 0.5
	preplaced_mushrooms /= LAYOUT_SAMPLES
	avg_veins /= LAYOUT_SAMPLES
	for data: EnemyData in enemies:
		enemies[data] /= LAYOUT_SAMPLES


func _room_content(scene: PackedScene) -> Dictionary:
	var room: MineRoom = scene.instantiate() as MineRoom
	var content: Dictionary = {"mushrooms": 0, "veins": 0, "coal_rich": room.coal_rich, "enemies": {}}
	for child: Node in room.get_entities().get_children():
		if child is Pickup and (child as Pickup).item == _mushroom:
			content["mushrooms"] += (child as Pickup).count
		elif child is OreVein:
			content["veins"] += 1
		elif child.get("data") is EnemyData:
			var data: EnemyData = child.get("data") as EnemyData
			var group_size: float = float(child.call("expected_count")) if child.has_method("expected_count") else 1.0
			content["enemies"][data] = content["enemies"].get(data, 0.0) + group_size
	room.free()
	return content


## Mushrooms and coal brought back per run on average (deaths included).
func run_yield(profile: Dictionary) -> Dictionary:
	var kept: float = 1.0 - float(profile["death_rate"])
	var kill: float = float(profile["kill_rate"])
	var mushrooms: float = (preplaced_mushrooms + enemy_drops(_mushroom, kill)) * kept
	var coal: float = (avg_veins * float(profile["vein_rate"]) * avg_coal_per_vein + enemy_drops(_coal, kill)) * kept
	return {"mushrooms": mushrooms, "coal": coal}


## Day loop: day 1 starts in the tavern with nothing; each later day starts after a run.
## In the tavern: cook every stew possible, serve each open seat, eat one spare stew, kindle when
## both costs are met. When only coal is missing and gold is left over, trade gold for coal at the
## hearth (up to the daily limit). Returns {"level_day": {level: day}, "days": [per-day rows]}.
func simulate(profile: Dictionary, max_days: int = 30) -> Dictionary:
	var per_run: Dictionary = run_yield(profile)
	var gold: float = 0.0
	var coal: float = 0.0
	var stews: float = 0.0
	var level: int = 1
	var level_day: Dictionary[int, int] = {1: 1}
	var rows: Array[Dictionary] = []
	for day: int in range(1, max_days + 1):
		if day > 1:
			stews += float(per_run["mushrooms"]) / mushrooms_per_stew
			coal += float(per_run["coal"])
		var served: float = minf(table.customer_slots(level), stews)
		stews -= served
		var earned: float = served * payment
		gold += earned
		if bool(profile["eat_stew"]) and stews >= 1.0 and day > 1:
			stews -= 1.0
		var wallet: Array[float] = [gold, coal]
		level = _kindle_all(level, day, level_day, wallet)
		var trades: int = 0
		var next: HearthLevelData = table.get_level(level + 1)
		while next != null and trades < table.trade_max_per_day and wallet[1] < next.ember_cost \
				and wallet[0] - table.trade_gold_per_ember >= next.gold_cost:
			wallet[0] -= table.trade_gold_per_ember
			wallet[1] += 1.0
			trades += 1
		level = _kindle_all(level, day, level_day, wallet)
		gold = wallet[0]
		coal = wallet[1]
		rows.append({"day": day, "earned": earned, "gold": gold, "coal": coal, "level": level, "trades": trades})
		if level >= table.max_level():
			break
	return {"level_day": level_day, "days": rows}


## Kindles every level that `wallet` ([gold, coal]) can pay for, today. Returns the new level.
func _kindle_all(level: int, day: int, level_day: Dictionary[int, int], wallet: Array[float]) -> int:
	var next: HearthLevelData = table.get_level(level + 1)
	while next != null and wallet[0] >= next.gold_cost and wallet[1] >= next.ember_cost:
		wallet[0] -= next.gold_cost
		wallet[1] -= next.ember_cost
		level = next.level
		level_day[level] = day
		next = table.get_level(level + 1)
	return level
