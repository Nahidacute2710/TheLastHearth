extends RefCounted
## D4: the whole game in one go (trial=story): where a player goes next, from the first morning to the
## end, and what the bot knows about the Cellar (dishes for the ash of the regulars, the echo, the table
## laid for two) and about the ending (it reads, turns the page, quits once in the middle of a scene).
## Loaded at run time by bot_player.gd (never preloaded by a SceneTree script: it types game classes).

enum Stage { MINE, FOREST, RUINS, HEARTH, CELLAR, AFTER }

const PAGE_TIME: float = 2.2
const AFTER_TIME: float = 6.0
## The scene the game is left in (window closed, then Continue).
const QUIT_AT_STEP: int = 4
const FORGE_TRIPS: int = 2

var stage: Stage = Stage.MINE

var _bot: Node = null
var _page_left: float = PAGE_TIME
var _step: int = 0
var _quit_done: bool = false
var _after: float = 0.0
var _forge_trips: int = 0


func _init(bot: Node) -> void:
	_bot = bot


## Where the story is now; sets the bot's modes for the next trip.
func look() -> void:
	var now: Stage = Stage.CELLAR
	if Ending.is_done():
		now = Stage.AFTER
	elif not GameState.foreman_defeated:
		now = Stage.MINE
	elif not GameState.antler_defeated or not GameState.is_area_id_unlocked(GameState.RUINS_AREA):
		now = Stage.FOREST
	elif not GameState.world.has(GameState.CELEBRANT_FLAG) or not GameState.world.has(CellarCrack.SEEN_WALL):
		now = Stage.RUINS
	elif not Ending.is_cellar_open():
		now = Stage.HEARTH
	_bot.set(&"forest_mode", now != Stage.MINE)
	_bot.set(&"ruins_mode", now == Stage.RUINS)
	if now != Stage.MINE:
		_bot.set(&"staff_target", 2)
		var order: Array = _bot.get(&"weapon_order")
		if order[0] != &"rusty_pickaxe":  # the hammer is slow against wolves, and the Ruins wear iron
			order.erase(&"rusty_pickaxe")
			order.push_front(&"rusty_pickaxe")
	if now != stage:
		stage = now
		_bot.emit_signal(&"logged", &"stage", {"stage": String(Stage.keys()[now]).to_lower()})


## The next forge step of the weapon in hand can be paid but for its material: guests who want that
## moss or those wings have to wait a day.
func keeps_for_forge(recipe: RecipeData) -> bool:
	var weapon: WeaponData = GameState.equipped_weapon
	var next: WeaponUpgrade = GameState.get_next_upgrade(weapon)
	if next == null or next.material == null or GameState.hearth_level < next.min_hearth_level:
		return false
	return recipe.ingredients.any(func(part: RecipeIngredient) -> bool: return part.item == next.material)


## Everything for the next forge step is there but its material: the area that has it (a player goes
## back for three bat wings before the hardest fights), or &"". Not more than FORGE_TRIPS in a row.
func forge_trip() -> StringName:
	var weapon: WeaponData = GameState.equipped_weapon
	var next: WeaponUpgrade = GameState.get_next_upgrade(weapon)
	if stage == Stage.MINE or next == null or next.material == null or GameState.get_upgrade_block(weapon) != GameState.UPGRADE_NEED_MATERIAL:
		_forge_trips = 0
		return &""
	return SceneRouter.FOREST if next.material.id == &"tree_sap" else SceneRouter.DUNGEON


## Hearth 8 asks for the shard of the Celebrant: until then the gold is better in the forge.
func hearth_must_wait() -> bool:
	return GameState.hearth_level == 7 and not GameState.world.has(&"root_coal_shard")


func may_go_for_the_forge() -> bool:
	return forge_trip() != &"" and _forge_trips < FORGE_TRIPS


func note_trip() -> void:
	if forge_trip() == &"":
		return
	_forge_trips = _forge_trips + 1 if _forge_trips < FORGE_TRIPS + 1 else 0


## A dish to cook just for the lunch box (-1: the larder is needed for tomorrow).
func lunch_recipe(stove: Node) -> int:
	var recipes: Array = stove.call(&"get_offered_recipes")
	for i: int in recipes.size():
		var recipe: RecipeData = recipes[i]
		if not recipe.is_unlocked() or int(stove.call(&"get_batch_size", recipe)) <= 0 or keeps_for_forge(recipe) or not recipe.result.is_food():
			continue
		if recipe.ingredients.all(func(part: RecipeIngredient) -> bool: return GameState.stash.count_of(part.item) >= part.count * 3):
			return i
	return -1


## True while the closing scenes have the screen.
func ending_step(delta: float, screen: EndingStage, main: Node) -> bool:
	if not screen.is_open():
		return false
	if Ending.step() != _step:
		_step = Ending.step()
		_bot.emit_signal(&"logged", &"ending", {"step": _step})
	_page_left -= delta
	if _step == QUIT_AT_STEP and not _quit_done and _page_left < -4.0:
		_quit_done = true
		_page_left = PAGE_TIME
		_bot.emit_signal(&"logged", &"ending_quit", {"step": _step})
		main.set(&"quit_on_close", false)
		main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		main.call(&"return_to_menu")
		return true
	if _page_left <= 0.0 and (_quit_done or _step != QUIT_AT_STEP):
		_page_left = PAGE_TIME
		(_bot.get(&"input") as RefCounted).call(&"tap", &"interact")
	return true


## After the credits: a moment in the tavern as it is now, then the game is over for the bot.
func after(delta: float) -> bool:
	if not Ending.is_done():
		return false
	_after += delta
	if _after >= AFTER_TIME:
		_bot.emit_signal(&"logged", &"story_done", {"ysolde": _bot.get_tree().get_first_node_in_group(&"ysolde") != null, "saved": WorkerDb.saved_count()})
		_bot.set(&"finished", true)
	return true


# --- the Cellar ---------------------------------------------------------------------------------------

static func deepest() -> int:
	return MineTravel.CELLAR_FLOORS if GameState.world.has(SupperTable.TABLE_FLAG) else 1


## The goal on `node`, or {}.
static func goal_for(bot: Node, node: Node, player: Player) -> Dictionary:
	if node is AshGuest:
		var guest: AshGuest = node as AshGuest
		if guest.is_dead() or guest.angry:
			return {}
		if guest.dish_source() != &"":
			return bot.call(&"_use_goal_at", guest, guest.get(&"_talk"))
		return {"kind": &"fight", "node": guest, "at": guest.global_position}
	if node is EchoAltar and (node as EchoAltar).echoes_left() > 0 and player.get_health().current_health <= player.get_max_health() - 3:
		return bot.call(&"_use_goal_at", node, (node as EchoAltar).interactable)
	return {}


## The table, before the last door: whoever walks past it is hungry.
static func table_goal(bot: Node, level: HearthCellar) -> Dictionary:
	for table: Node in level.get_tree().get_nodes_in_group(&"supper_tables"):
		if not (table as SupperTable).used:
			return bot.call(&"_use_goal_at", table, (table as SupperTable).interactable)
	return {}
