extends Node
## B1: the playtest bot's brain. Every frame it READS the game (GameState, the level, enemies, open
## panels) and decides; it ACTS only through BotInput (input actions, pointer, clicks), like a player.
## Plays from the main menu: New Game, the intro, then days of tavern + mine until the "End of the
## demo" screen. Paced like a person (reaction time, reading time, time per click) so the game's
## play-time counter reads as real minutes.
## Styles: good / normal / poor (reaction, dodging, charging, when to retreat, when to try the boss),
## and chaos (random keys, clicks, menus, language, save + load, mixed with normal play).

signal logged(kind: StringName, data: Dictionary)

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")

const STYLES: Dictionary = {
	&"good": {"react": 0.12, "dodge": 0.9, "charge": 0.6, "retreat_hp": 2, "aim_error": 3.0,
		"ui_delay": 0.45, "read_cps": 30.0, "boss_forge": 0, "boss_food": false, "mine_time": 240.0},
	&"normal": {"react": 0.28, "dodge": 0.6, "charge": 0.3, "retreat_hp": 2, "aim_error": 7.0,
		"ui_delay": 0.8, "read_cps": 20.0, "boss_forge": 1, "boss_food": false, "mine_time": 300.0},
	&"poor": {"react": 0.5, "dodge": 0.25, "charge": 0.0, "retreat_hp": 1, "aim_error": 12.0,
		"ui_delay": 1.2, "read_cps": 14.0, "boss_forge": 1, "boss_food": true, "mine_time": 360.0},
}
## Weapon preference when buying and carrying.
const WEAPON_ORDER: Array[StringName] = [&"smith_hammer", &"rusty_pickaxe", &"kitchen_cleaver"]
const ARRIVE: float = 7.0
const INTERACT_TIMEOUT: float = 14.0
const STUCK_TIME: float = 0.7
const UNSTICK_TIME: float = 0.4
const REPATH_TIME: float = 0.5
const ENGAGE_RANGE: float = 120.0

var style_name: StringName = &"normal"
var chaos: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var input: RefCounted = null
var main: Node = null
## Set when the demo end screen was reached (or the run gave up).
var finished: bool = false
var boss_attempts: int = 0

var _style: Dictionary = {}
var _wait: float = 0.0
var _time: float = 0.0
var _task: Dictionary = {}
var _goal: Dictionary = {}
var _goal_age: float = 99.0
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _path_age: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _still_time: float = 0.0
var _unstick_left: float = 0.0
var _unstick_dir: Vector2 = Vector2.ZERO
var _charge_held: float = -1.0
var _last_swing: float = -99.0
var _windups: Dictionary = {}
var _visited: Dictionary = {}
var _mine_time: float = 0.0
## Boss health share below which every style stays to finish the fight 🧪.
const BOSS_PUSH_RATIO: float = 0.3
var _in_arena: bool = false
## Entered the boss room on this trip (stepping out of it while dodging does not end the boss run).
var _boss_started: bool = false
## Decided on entering the mine: this run heads for the boss.
var _boss_run: bool = false
var _dialogue_line: int = -1
var _dialogue_id: StringName = &""
var _read_left: float = 0.0
var _chaos_left: float = 0.0
## Chaos alternates bursts of noise with stretches of normal play, so the game still moves on.
var _chaos_burst_left: float = 0.0
var _chaos_calm_left: float = 20.0
var _last_save_load: float = -999.0
var _level_id: StringName = &""
var _level_instance: int = 0


func setup(main_node: Node, style: StringName, seed_value: int, chaos_mode: bool) -> void:
	main = main_node
	style_name = style
	chaos = chaos_mode
	rng.seed = seed_value
	_style = STYLES.get(style, STYLES[&"normal"])
	input = BotInput.new(get_tree())
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if finished or main == null:
		return
	_time += delta
	input.tick()
	_wait = maxf(_wait - delta, 0.0)
	if chaos:
		if _chaos_burst_left > 0.0:
			_chaos_burst_left -= delta
			_chaos_left -= delta
			if _chaos_left <= 0.0:
				_chaos_step()
			if _chaos_burst_left <= 0.0:
				input.release_all()
				_chaos_calm_left = rng.randf_range(20.0, 60.0)
			return
		_chaos_calm_left -= delta
		if _chaos_calm_left <= 0.0:
			_chaos_burst_left = rng.randf_range(4.0, 15.0)
			logged.emit(&"chaos_burst", {"seconds": snappedf(_chaos_burst_left, 0.1)})
	if _wait > 0.0:
		return
	if _ui_step(delta):
		return
	var level: Node = SceneRouter.get_current_level()
	if level == null or SceneRouter.is_transitioning():
		input.release_all()
		return
	if level.get_instance_id() != _level_instance:
		_level_instance = level.get_instance_id()
		_on_level_entered(SceneRouter.current_level_id)
	if _level_id == SceneRouter.TAVERN:
		_tavern(delta, level)
	else:
		_mine(delta, level)


# --- UI: menus, dialogue, panels ---------------------------------------------------------------

## Handles any open menu or dialogue. Returns true when it took this frame.
func _ui_step(delta: float) -> bool:
	var menu: Control = _ui(&"MainMenu")
	if menu.visible:
		input.release_all()
		var yes: Button = _find(&"ConfirmYes") as Button
		if yes != null and yes.is_visible_in_tree():
			_click(yes)
		elif not menu.call(&"is_confirm_open"):
			var cont: Button = _find(&"ContinueButton") as Button
			_click(cont if cont.is_visible_in_tree() and _level_id != &"" else _find(&"NewGameButton") as Button)
		return true
	var demo_end: Control = _ui(&"DemoEndScreen")
	if demo_end.visible:
		input.release_all()
		logged.emit(&"demo_end", {})
		_wait = 3.0
		_click(_find(&"KeepPlayingButton") as Button)
		finished = not chaos
		return true
	var settings: Control = _ui(&"SettingsMenu")
	if settings.visible:
		_click(_find(&"BackButton") as Button)
		return true
	var pause: Control = _ui(&"PauseMenu")
	if pause.visible:
		_click(_find(&"ResumeButton") as Button)
		return true
	var box: Node = _ui(&"DialogueBox")
	if box.call(&"is_open"):
		input.release_all()
		_dialogue(box, delta)
		return true
	# A panel the bot did not open itself (chaos, or a stray key): close it like a player would.
	var using_panel: bool = not _task.is_empty() and _task["step"] in [&"use", &"open_inventory", &"eat_select", &"eat_press", &"close", &"wait_cook"]
	if not using_panel and _any_panel_open():
		input.release_all()
		_close_panels()
		_wait = float(_style["ui_delay"])
		return true
	return false


func _any_panel_open() -> bool:
	for panel_name: StringName in [&"WeaponPanel", &"HearthPanel", &"ForgePanel", &"CookPanel", &"InventoryPanel"]:
		if _ui(panel_name).call(&"is_open"):
			return true
	return false


func _dialogue(box: Node, delta: float) -> void:
	var id: StringName = box.call(&"get_dialogue_id")
	var line: int = box.call(&"get_line_index")
	if id != _dialogue_id or line != _dialogue_line:
		_dialogue_id = id
		_dialogue_line = line
		_read_left = 0.4 + String(box.call(&"get_text")).length() / float(_style["read_cps"])
	if box.call(&"is_typing"):
		return
	_read_left -= delta
	if _read_left > 0.0:
		return
	var count: int = box.call(&"get_choice_count")
	if count == 0:
		input.tap(&"interact")
		_wait = 0.15
		return
	var pick: int = _pick_choice(box, count)
	var buttons: Array = box.get(&"_buttons")
	_click(buttons[pick] as Button)
	_dialogue_line = -1


func _pick_choice(box: Node, count: int) -> int:
	var choices: Array = box.get(&"_choices")
	var enabled: Array[int] = []
	for i: int in count:
		if box.call(&"is_choice_enabled", i):
			enabled.append(i)
	for wanted: StringName in [&"quest_turn_in", &"quest_accept", &"serve", &"serve_other"]:
		for i: int in enabled:
			if (choices[i] as DialogueChoice).action == wanted:
				if wanted == &"serve_other" and not _should_serve_other():
					continue
				return i
	if _dialogue_id == &"intro":
		return 0
	if _dialogue_id.begins_with(&"customer_"):
		return enabled[enabled.size() - 1]
	return enabled[rng.randi_range(0, enabled.size() - 1)]


## Offer another dish only when it is not needed for someone who wants it.
func _should_serve_other() -> bool:
	return true


# --- tavern ------------------------------------------------------------------------------------

func _tavern(delta: float, level: Node) -> void:
	var player: Node2D = level.call(&"get_player")
	if _task.is_empty():
		_task = _next_task(level)
		if _task.is_empty():
			input.stop()
			return
		_task["age"] = 0.0
		_task["step"] = {&"eat": &"open_inventory", &"wait_cook": &"wait_cook"}.get(_task["kind"], &"walk")
		logged.emit(&"task", {"kind": _task["kind"]})
	_task["age"] = float(_task["age"]) + delta
	if float(_task["age"]) > INTERACT_TIMEOUT + 10.0:
		logged.emit(&"stuck", {"what": "tavern task %s step %s" % [_task["kind"], _task["step"]], "at": player.global_position})
		_close_panels()
		_task = {}
		return
	match _task["step"]:
		&"walk":
			var target_ref: Variant = _task["interactable"]
			if not is_instance_valid(target_ref) or not (target_ref as Interactable).enabled:
				_task = {}
				input.stop()
				return
			var target: Interactable = target_ref
			if _focused(player) == target:
				input.stop()
				input.tap(&"interact")
				_task["step"] = &"use"
				_wait = float(_style["ui_delay"])
				return
			if float(_task["age"]) > INTERACT_TIMEOUT:
				logged.emit(&"stuck", {"what": "cannot reach %s" % _task["kind"], "at": player.global_position})
				_task = {}
				input.stop()
				return
			_walk_direct(player, target.global_position + Vector2(_task.get("offset", Vector2.ZERO)), delta)
		&"use":
			_use_task(level)
		&"open_inventory":
			input.stop()
			if not _ui(&"InventoryPanel").call(&"is_open"):
				input.tap(&"inventory")
			_task["step"] = &"eat_select"
			_wait = float(_style["ui_delay"])
		&"eat_select":
			var item: ItemData = _task["item"]
			var stacks: Array[ItemStack] = GameState.stash.get_stacks()
			var grid: Node = _find(&"StashGrid")
			for i: int in stacks.size():
				if stacks[i].item == item:
					_click(grid.get_child(i) as Control)
					break
			_task["step"] = &"eat_press"
			_wait = float(_style["ui_delay"])
		&"eat_press":
			var eat: Button = _find(&"EatButton") as Button
			if eat.is_visible_in_tree() and not eat.disabled:
				_click(eat)
			_task["step"] = &"close"
			_wait = float(_style["ui_delay"])
		&"close":
			_close_panels()
			_task = {}
			_wait = 0.3
		&"wait_cook":
			if not _stove(level).call(&"is_cooking") or float(_task["age"]) > 15.0:
				_task = {}


func _use_task(level: Node) -> void:
	var kind: StringName = _task["kind"]
	var delay: float = float(_style["ui_delay"])
	match kind:
		&"rack", &"buy":
			var panel: Node = _ui(&"WeaponPanel")
			if panel.call(&"is_open"):
				var weapons: Array = panel.get(&"_weapons")
				var buttons: Array = panel.get(&"_buttons")
				var want: StringName = _task.get("weapon", &"")
				for i: int in weapons.size():
					var weapon: WeaponData = weapons[i]
					if (want != &"" and weapon.id == want) or (want == &"" and not (buttons[i] as Button).disabled):
						if not (buttons[i] as Button).disabled:
							_click(buttons[i] as Button)
						break
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"equip":
			var panel: Node = _ui(&"WeaponPanel")
			if panel.call(&"is_open"):
				var weapons: Array = panel.get(&"_weapons")
				var buttons: Array = panel.get(&"_buttons")
				for i: int in weapons.size():
					if (weapons[i] as WeaponData).id == _task["weapon"] and not (buttons[i] as Button).disabled:
						_click(buttons[i] as Button)
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"kindle":
			var button: Button = _find(&"KindleButton") as Button
			if _ui(&"HearthPanel").call(&"is_open") and not button.disabled:
				_click(button)
				logged.emit(&"kindle", {"level": GameState.hearth_level + 1})
			_task["step"] = &"close"
			_wait = delay + 1.5
		&"forge":
			var panel: Node = _ui(&"ForgePanel")
			if panel.call(&"is_open"):
				var weapons: Array = panel.get(&"_weapons")
				var buttons: Array = panel.get(&"_buttons")
				for i: int in weapons.size():
					if (weapons[i] as WeaponData).id == _task["weapon"] and not (buttons[i] as Button).disabled:
						_click(buttons[i] as Button)
						logged.emit(&"forge", {"weapon": _task["weapon"]})
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"cook":
			var panel: Node = _ui(&"CookPanel")
			if panel.call(&"is_open"):
				var buttons: Array = panel.get(&"_buttons")
				var index: int = _task["recipe_index"]
				if index < buttons.size() and not (buttons[index] as Button).disabled:
					_click(buttons[index] as Button)
					_task["step"] = &"wait_cook"
					_wait = delay
					return
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"eat":
			pass
		_:
			_task = {}


func _next_task(level: Node) -> Dictionary:
	var stove: Node2D = _stove(level)
	if GameState.equipped_weapon == null:
		return _at(level.find_child("WeaponRack", true, false), &"rack", Vector2(0, 14))
	if GameState.get_kindle_block() == GameState.KINDLE_OK:
		return _at(level.find_child("HearthFlame", true, false), &"kindle", Vector2(0, 22))
	var customers: Array[Node2D] = _customers(level)
	for customer: Node2D in customers:
		var data: CustomerData = customer.get(&"data")
		if GameState.stash.count_of(data.wanted_item) > 0 or customer.call(&"has_new_dialogue"):
			return _at(customer, &"serve", Vector2(0, 12))
	if not stove.call(&"is_cooking"):
		var recipes: Array = stove.call(&"get_offered_recipes")
		for customer: Node2D in customers:
			var data: CustomerData = customer.get(&"data")
			var index: int = _recipe_for(recipes, data.wanted_item)
			if index >= 0 and stove.call(&"get_batch_size", recipes[index]) > 0:
				return _at(stove, &"cook", Vector2(0, 16), {"recipe_index": index})
	elif not customers.is_empty():
		return {"kind": &"wait_cook", "interactable": null}
	var weapon_task: Dictionary = _weapon_task(level)
	if not weapon_task.is_empty():
		return weapon_task
	if not GameState.has_food_buff():
		var food: ItemData = _spare_food(customers)
		if food != null:
			return {"kind": &"eat", "item": food, "interactable": null}
		if not stove.call(&"is_cooking"):
			var recipes: Array = stove.call(&"get_offered_recipes")
			for i: int in recipes.size():
				var recipe: RecipeData = recipes[i]
				if recipe.is_unlocked() and stove.call(&"get_batch_size", recipe) > 0:
					return _at(stove, &"cook", Vector2(0, 16), {"recipe_index": i})
		elif stove.call(&"is_cooking"):
			return {"kind": &"wait_cook", "interactable": null}
	return _at(level.find_child("CellarHatch", true, false), &"hatch", Vector2(0, -12))


## Buy, carry or forge a weapon, keeping gold for the next Hearth level.
func _weapon_task(level: Node) -> Dictionary:
	var rack: Node2D = level.find_child("WeaponRack", true, false)
	var reserve: int = 0
	var next: HearthLevelData = GameState.get_next_hearth_level()
	if next != null:
		reserve = next.gold_cost
	for id: StringName in WEAPON_ORDER:
		var weapon: WeaponData = ItemDB.get_item(id) as WeaponData
		if not GameState.owns_weapon(id) and GameState.can_buy_weapon(weapon) and GameState.gold >= weapon.price + reserve:
			return _at(rack, &"buy", Vector2(0, 14), {"weapon": id})
	var best: StringName = &""
	for id: StringName in WEAPON_ORDER:
		if GameState.owns_weapon(id):
			best = id
			break
	if best != &"" and GameState.equipped_weapon != null and GameState.equipped_weapon.id != best:
		return _at(rack, &"equip", Vector2(0, 14), {"weapon": best})
	if GameState.equipped_weapon != null and GameState.get_upgrade_block(GameState.equipped_weapon) == GameState.UPGRADE_OK:
		if GameState.gold >= GameState.get_upgrade_gold_cost(GameState.get_next_upgrade(GameState.equipped_weapon)) + reserve:
			return _at(level.find_child("Forge", true, false), &"forge", Vector2(0, 16), {"weapon": GameState.equipped_weapon.id})
	return {}


func _spare_food(customers: Array[Node2D]) -> ItemData:
	var needed: Dictionary = {}
	for customer: Node2D in customers:
		var wanted: ItemData = (customer.get(&"data") as CustomerData).wanted_item
		needed[wanted] = int(needed.get(wanted, 0)) + 1
	var totals: Dictionary[ItemData, int] = GameState.stash.get_totals()
	for item: ItemData in totals:
		if item.is_food() and GameState.can_eat(item) and totals[item] > int(needed.get(item, 0)):
			return item
	return null


func _recipe_for(recipes: Array, dish: ItemData) -> int:
	for i: int in recipes.size():
		if (recipes[i] as RecipeData).result == dish and (recipes[i] as RecipeData).is_unlocked():
			return i
	return -1


func _customers(level: Node) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in level.find_children("*", "Node2D", true, false):
		if node.has_method(&"is_present") and node.get(&"data") is CustomerData and node.call(&"is_present"):
			found.append(node as Node2D)
	return found


func _stove(level: Node) -> Node2D:
	return level.find_child("CookingStation", true, false) as Node2D


func _at(node: Node, kind: StringName, offset: Vector2, extra: Dictionary = {}) -> Dictionary:
	if node == null:
		return {}
	var interactable: Interactable = node.find_child("Interactable", true, false) as Interactable
	var task: Dictionary = {"kind": kind, "interactable": interactable, "offset": offset}
	task.merge(extra)
	return task


func _focused(player: Node) -> Interactable:
	var interactor: Node = player.find_child("Interactor", true, false)
	return interactor.call(&"get_focused") if interactor != null else null


func _close_panels() -> void:
	for panel_name: StringName in [&"WeaponPanel", &"HearthPanel", &"ForgePanel", &"CookPanel"]:
		if _ui(panel_name).call(&"is_open"):
			input.tap(&"pause")
			return
	if _ui(&"InventoryPanel").call(&"is_open"):
		input.tap(&"inventory")


func _on_level_entered(level_id: StringName) -> void:
	var previous: StringName = _level_id
	_level_id = level_id
	_task = {}
	_goal = {}
	_path = PackedVector2Array()
	_charge_held = -1.0
	input.release_all()
	if level_id == SceneRouter.DUNGEON:
		_visited.clear()
		_boss_started = false
		_mine_time = 0.0
		_in_arena = false
		_boss_run = false
	logged.emit(&"level", {"from": previous, "to": level_id})


# --- mine --------------------------------------------------------------------------------------

func _mine(delta: float, level: Node) -> void:
	var player: Player = level.call(&"get_player") as Player
	if player == null or player.is_dead():
		input.release_all()
		return
	if _mine_time == 0.0:
		_boss_run = _boss_ready(player)
		if _boss_run:
			logged.emit(&"boss_run", {"forge": GameState.get_weapon_level(GameState.equipped_weapon.id), "food": GameState.has_food_buff()})
	_mine_time += delta
	_goal_age += delta
	var room: int = level.call(&"room_index_at", player.global_position)
	if room >= 0:
		_visited[room] = true
	var boss_room: int = (level.get(&"layout") as MineLayout).boss_room
	var arena: bool = room == boss_room and room >= 0
	if arena and not _in_arena:
		_boss_started = _boss_started or _boss_run
		boss_attempts += 1
		logged.emit(&"boss_enter", {"attempt": boss_attempts})
	elif not arena and _in_arena:
		logged.emit(&"boss_leave", {})
	_in_arena = arena
	if _try_dodge(level, player) or _keep_out_of_slam(player):
		return
	if _goal_age > 0.3 or _goal.is_empty() or not _goal_valid():
		_goal = _choose_goal(level, player, boss_room)
		_goal_age = 0.0
	match _goal.get("kind", &""):
		&"fight", &"mine":
			_fight(level, player, _goal["node"], delta)
		&"walk":
			_release_charge(player, _goal["at"])
			_walk_nav(level, player, _goal["at"], delta)
		&"exit":
			_release_charge(player, _goal["at"])
			var ladder: Interactable = _goal["interactable"]
			if _focused(player) == ladder:
				input.stop()
				input.tap(&"interact")
				logged.emit(&"exit", {"hp": player.get_health().current_health})
				_wait = 0.5
				return
			_walk_nav(level, player, ladder.global_position + Vector2(0, 10), delta)
		_:
			input.stop()


func _goal_valid() -> bool:
	if not _goal.has("node"):
		return true
	var node: Variant = _goal["node"]
	if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return false
	return not (node is Enemy and (node as Enemy).is_dead())


func _choose_goal(level: Node, player: Player, boss_room: int) -> Dictionary:
	var hp: int = player.get_health().current_health
	var ladder: Interactable = level.find_child("ExitLadder", true, false).find_child("Interactable", true, false) as Interactable
	var exit_goal: Dictionary = {"kind": &"exit", "interactable": ladder, "at": ladder.global_position}
	if _boss_run and not _in_arena and not _boss_started and hp <= player.get_max_health() / 2:
		_boss_run = false  # badly hurt on the way: not worth entering the boss room like this
		logged.emit(&"boss_run_abort", {"hp": hp})
	var boss_ready: bool = _boss_run and not GameState.foreman_defeated
	if hp <= int(_style["retreat_hp"]) and not (_in_arena and (style_name == &"poor" or _boss_nearly_dead(level))):
		return exit_goal
	var enemy: Node2D = _nearest_enemy(level, player, boss_room, boss_ready)
	if enemy != null and (not boss_ready or _in_arena or enemy.global_position.distance_to(player.global_position) < 70.0):
		return {"kind": &"fight", "node": enemy}
	var rooms: Array = level.get(&"rooms")
	if boss_ready and boss_room >= 0:
		var arena_rect: Rect2 = rooms[boss_room]["rect"]
		return {"kind": &"walk", "at": (level as Node2D).to_global(arena_rect.get_center())}
	if _mine_time > float(_style["mine_time"]):
		return exit_goal
	var best: Node2D = null
	var best_d: float = INF
	for node: Node in level.find_children("*", "", true, false):
		if not (node is Pickup or node is OreVein) or node.is_queued_for_deletion():
			continue
		var at: Vector2 = (node as Node2D).global_position
		if _in_room(level, at, boss_room):
			continue
		var d: float = at.distance_to(player.global_position)
		if node is Pickup and GameState.bag.can_add((node as Pickup).item, 1) == false:
			continue
		if d < best_d:
			best_d = d
			best = node as Node2D
	if best != null:
		return {"kind": &"mine", "node": best} if best is OreVein else {"kind": &"walk", "at": best.global_position, "node": best}
	for i: int in rooms.size():
		if i == boss_room or _visited.has(i):
			continue
		var rect: Rect2 = rooms[i]["rect"]
		return {"kind": &"walk", "at": (level as Node2D).to_global(rect.get_center())}
	return exit_goal


func _boss_ready(player: Player) -> bool:
	if GameState.hearth_level < GameState.DEMO_END_HEARTH_LEVEL or GameState.foreman_defeated:
		return false
	if player.get_health().current_health < player.get_max_health():
		return false
	var weapon: WeaponData = GameState.equipped_weapon
	if weapon == null or GameState.get_weapon_level(weapon.id) < int(_style["boss_forge"]):
		return false
	return GameState.has_food_buff() or not bool(_style["boss_food"])


## A player low on health still finishes a boss that is almost down instead of walking away.
func _boss_nearly_dead(level: Node) -> bool:
	var boss: Variant = level.get(&"boss")
	if boss == null or not is_instance_valid(boss):
		return false
	var health: HealthComponent = (boss as HollowForeman).get_health()
	return health.current_health <= ceili(health.max_health * BOSS_PUSH_RATIO)


func _in_room(level: Node, at: Vector2, index: int) -> bool:
	return index >= 0 and int(level.call(&"room_index_at", at)) == index


func _nearest_enemy(level: Node, player: Player, boss_room: int, boss_ready: bool) -> Node2D:
	var best: Node2D = null
	var best_d: float = ENGAGE_RANGE
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		if not boss_ready and _in_room(level, enemy.global_position, boss_room):
			continue
		var d: float = enemy.global_position.distance_to(player.global_position)
		if enemy is HollowForeman and _in_arena:
			d = minf(d, ENGAGE_RANGE - 1.0)  # in the boss room the boss is always the target
		if d < best_d:
			best_d = d
			best = enemy
	return best


func _fight(level: Node, player: Player, target: Node2D, delta: float) -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null:
		return
	var aim: Vector2 = target.global_position + Vector2(0, -6 if target is Enemy else -5)
	aim += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * float(_style["aim_error"])
	var reach: float = weapon.reach + weapon.hit_radius * 0.8
	var d: float = player.global_position.distance_to(target.global_position)
	if d > reach:
		if _charge_held < 0.0:
			_walk_nav(level, player, target.global_position, delta)
		else:
			input.move(target.global_position - player.global_position)
	else:
		input.stop()
	input.point_world(aim)
	if _charge_held >= 0.0:
		_charge_held += delta
		if _charge_held >= weapon.charge_time + 0.05 and d <= reach * 1.2:
			_release_charge(player, aim)
		elif _charge_held > weapon.charge_time + 1.5:
			_release_charge(player, aim)
		return
	if d <= reach * 1.1 and _time - _last_swing >= weapon.attack_cooldown + 0.02:
		var calm: bool = not (target is Enemy) or (target as Enemy).state in [Enemy.State.RECOVER, Enemy.State.STUNNED, Enemy.State.HURT, Enemy.State.IDLE]
		if target is Enemy and calm and rng.randf() < float(_style["charge"]):
			input.press(&"attack")
			_charge_held = 0.0
		else:
			input.tap(&"attack")
			_last_swing = _time
			logged.emit(&"swing", {})


func _release_charge(_player: Player, aim: Vector2) -> void:
	if _charge_held < 0.0:
		return
	input.point_world(aim)
	input.release(&"attack")
	_charge_held = -1.0
	_last_swing = _time
	logged.emit(&"swing", {"charged": true})


## Dodges a telegraphed attack (enemy in WINDUP close enough, or a rock flying at the player), after
## the style's reaction time and only as often as the style manages.
func _try_dodge(level: Node, player: Player) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead():
			continue
		var key: int = enemy.get_instance_id()
		if enemy.state != Enemy.State.WINDUP:
			_windups.erase(key)
			continue
		var danger: float = enemy.data.attack_range + 28.0
		if enemy.data.dash_speed > 0.0:
			danger = enemy.data.dash_speed * enemy.data.dash_time + 30.0
		if enemy is HollowForeman:
			danger = 90.0 if (enemy as HollowForeman).current_attack == HollowForeman.Attack.SLAM else 240.0
		var d: float = enemy.global_position.distance_to(player.global_position)
		if d > danger:
			continue
		if not _windups.has(key):
			_windups[key] = {"seen": _time, "will": rng.randf() < float(_style["dodge"]), "done": false}
		var w: Dictionary = _windups[key]
		if w["done"] or not w["will"] or _time - float(w["seen"]) < float(_style["react"]):
			continue
		w["done"] = true
		_dodge(player, enemy.global_position)
		return true
	for node: Node in level.find_children("*", "Area2D", true, false):
		var rock: ThrownRock = node as ThrownRock
		if rock == null:
			continue
		var to_player: Vector2 = player.global_position - rock.global_position
		if to_player.length() > 70.0 or rock.direction.dot(to_player.normalized()) < 0.8:
			continue
		var key: int = rock.get_instance_id()
		if not _windups.has(key):
			_windups[key] = {"seen": _time, "will": rng.randf() < float(_style["dodge"]), "done": false}
		var w: Dictionary = _windups[key]
		if w["done"] or not w["will"] or _time - float(w["seen"]) < float(_style["react"]) * 0.5:
			continue
		w["done"] = true
		_dodge(player, rock.global_position)
		return true
	return false


## After dodging the boss's slam, stay outside its ground marker until the slam has landed (the
## marker shows where it hits; walking back in during the wind-up is what a player would not do).
func _keep_out_of_slam(player: Player) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var boss: HollowForeman = node as HollowForeman
		if boss == null or boss.is_dead() or boss.current_attack != HollowForeman.Attack.SLAM:
			continue
		if not boss.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
			continue
		var w: Dictionary = _windups.get(boss.get_instance_id(), {})
		if not w.get("done", false):
			continue
		var away: Vector2 = player.global_position - boss.global_position
		if away.length() > (boss.data as BossData).slam_radius + 14.0:
			input.stop()
		else:
			input.move(away.normalized())
		return true
	return false


func _dodge(player: Player, from: Vector2) -> void:
	var away: Vector2 = (player.global_position - from).normalized()
	var side: Vector2 = away.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
	if _charge_held >= 0.0:
		input.release(&"attack")
		_charge_held = -1.0
	input.move((side + away * 0.6).normalized())
	input.tap(&"dodge")
	logged.emit(&"dodge", {})


# --- walking -----------------------------------------------------------------------------------

func _walk_nav(level: Node, player: Node2D, to: Vector2, delta: float) -> void:
	_path_age += delta
	if _path.is_empty() or _path_goal.distance_to(to) > 10.0 or _path_age > REPATH_TIME:
		var map: RID = (level as Node2D).get_world_2d().navigation_map
		_path = NavigationServer2D.map_get_path(map, player.global_position, to, true)
		_path_goal = to
		_path_age = 0.0
	while _path.size() > 1 and player.global_position.distance_to(_path[0]) < ARRIVE:
		_path.remove_at(0)
	var next: Vector2 = _path[0] if not _path.is_empty() else to
	if player.global_position.distance_to(to) < ARRIVE:
		input.stop()
		return
	_steer(player, next, delta)


func _walk_direct(player: Node2D, to: Vector2, delta: float) -> void:
	if player.global_position.distance_to(to) < ARRIVE * 0.5:
		input.stop()
		return
	_steer(player, to, delta)


## Moves toward a point; when the body does not move for a while, side-steps for a moment.
func _steer(player: Node2D, to: Vector2, delta: float) -> void:
	if _unstick_left > 0.0:
		_unstick_left -= delta
		input.move(_unstick_dir)
		return
	var moved: float = player.global_position.distance_to(_last_pos) if _last_pos != Vector2.INF else 99.0
	_last_pos = player.global_position
	_still_time = _still_time + delta if moved < 0.3 else 0.0
	if _still_time > STUCK_TIME:
		_still_time = 0.0
		var toward: Vector2 = (to - player.global_position).normalized()
		_unstick_dir = toward.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0) - toward * 0.3
		_unstick_left = UNSTICK_TIME
		_path = PackedVector2Array()
		logged.emit(&"unstick", {"at": player.global_position})
		return
	input.move(to - player.global_position)


# --- chaos -------------------------------------------------------------------------------------

const CHAOS_ACTIONS: Array[StringName] = [&"movement_left", &"movement_right", &"movement_up", &"movement_down",
	&"interact", &"attack", &"dodge", &"inventory", &"pause", &"ui_accept", &"ui_cancel", &"ui_up", &"ui_down"]


## Buttons chaos leaves alone: they end the run or throw the progress away (chaos is for errors, not
## for losing the save on purpose).
const CHAOS_SKIP_BUTTONS: Array[StringName] = [&"QuitButton", &"NewGameButton", &"ConfirmYes"]


## Random keys, clicks, menus, language and save + load, then a short stretch of normal play.
func _chaos_step() -> void:
	_chaos_left = rng.randf_range(0.05, 0.4)
	if rng.randf() < 0.55:
		return
	var roll: float = rng.randf()
	if roll < 0.45:
		var action: StringName = CHAOS_ACTIONS[rng.randi_range(0, CHAOS_ACTIONS.size() - 1)]
		if _ui(&"MainMenu").visible and action.begins_with("ui_"):
			return  # keyboard focus could land on Quit, which would end the run
		if rng.randf() < 0.5:
			input.tap(action)
		elif input.is_held(action):
			input.release(action)
		else:
			input.press(action)
	elif roll < 0.75 and not _ui(&"MainMenu").visible:
		var size: Vector2 = get_tree().root.get_visible_rect().size * get_tree().root.get_final_transform().get_scale()
		input.click_at(Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, size.y)))
	elif roll < 0.85:
		var buttons: Array[Node] = main.find_children("*", "BaseButton", true, false).filter(
			func(b: Node) -> bool: return (b as Control).is_visible_in_tree() and not b.name in CHAOS_SKIP_BUTTONS)
		if not buttons.is_empty():
			input.click(buttons[rng.randi_range(0, buttons.size() - 1)] as Control)
	elif roll < 0.9 and _time - _last_save_load > 120.0:
		_last_save_load = _time
		logged.emit(&"chaos_save_load", {})
		input.tap(&"pause")
		_wait = 0.3
		_task = {}
		_goal = {}
		_queue_menu_round_trip.call_deferred()
	else:
		_chaos_left = rng.randf_range(0.5, 2.0)


## Pause, Back to main menu, Continue (a save and load round trip) through the menus.
func _queue_menu_round_trip() -> void:
	await get_tree().create_timer(0.3, true).timeout
	var pause: Control = _ui(&"PauseMenu")
	if pause.visible:
		_click(_find(&"MainMenuButton") as Button)


# --- helpers -----------------------------------------------------------------------------------

func _ui(node_name: StringName) -> Control:
	return main.find_child(String(node_name), true, false) as Control


func _find(node_name: StringName) -> Node:
	return main.find_child(String(node_name), true, false)


func _click(control: Control) -> void:
	if control == null:
		return
	input.click(control)
	_wait = maxf(_wait, float(_style["ui_delay"]))
