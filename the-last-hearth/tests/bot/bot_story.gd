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

var stage: Stage = Stage.MINE

var _bot: Node = null
var _page_left: float = PAGE_TIME
var _step: int = 0
var _quit_done: bool = false
var _after: float = 0.0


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
