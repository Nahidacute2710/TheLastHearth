extends Node
## B1: the playtest bot's brain. Every frame it READS the game (GameState, the level, enemies, open
## panels) and decides; it ACTS only through BotInput (input actions, pointer, clicks), like a player.
## Plays from the main menu: New Game, the intro, then days of tavern + mine until the "End of the
## demo" screen. Paced like a person (reaction time, reading time, time per click) so the game's
## play-time counter reads as real minutes.
## C4: on the fixed Mine floors it opens gates it holds the key for, opens chests, picks up story
## items, solves the lamp / valve / cart puzzles (it knows the answers), fights mini-bosses with the
## mini-boss bot's tactics (rested, bag nearly empty, a few runs of gathering between lost tries),
## switches lift stations on and takes the stairs down until the demo stairs of 2-13.
## Styles: good / normal / poor (reaction, dodging, charging, when to retreat, when to try the boss),
## and chaos (random keys, clicks, menus, language, save + load, mixed with normal play).

signal logged(kind: StringName, data: Dictionary)

const LOST_AFTER: int = 14
const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")

const STYLES: Dictionary = {
	&"good": {"react": 0.12, "dodge": 0.9, "charge": 0.6, "retreat_hp": 2, "aim_error": 3.0,
		"ui_delay": 0.45, "read_cps": 30.0, "boss_forge": 1, "boss_food": false, "mine_time": 240.0},
	&"normal": {"react": 0.28, "dodge": 0.6, "charge": 0.3, "retreat_hp": 2, "aim_error": 7.0,
		"ui_delay": 0.8, "read_cps": 20.0, "boss_forge": 1, "boss_food": false, "mine_time": 300.0},
	&"poor": {"react": 0.5, "dodge": 0.25, "charge": 0.0, "retreat_hp": 1, "aim_error": 12.0,
		"ui_delay": 1.2, "read_cps": 14.0, "boss_forge": 1, "boss_food": true, "mine_time": 360.0},
}
## Weapon preference when buying and carrying (the axe last: bought as a spare once gold allows).
const WEAPON_ORDER: Array[StringName] = [&"smith_hammer", &"rusty_pickaxe", &"kitchen_cleaver", &"woodcutter_axe"]
const EMBER_COAL: StringName = &"ember_coal"
const ASH_WOOD: StringName = &"ash_wood"
const ARRIVE: float = 7.0
## A goal this close past the end of the navigation path is walked to directly (a pickup off the mesh).
const SIGHT_STEPS: float = 24.0
const INTERACT_TIMEOUT: float = 14.0
const STUCK_TIME: float = 0.7
const UNSTICK_TIME: float = 0.4
const REPATH_TIME: float = 0.5
const ENGAGE_RANGE: float = 120.0

## Mushrooms (bag and store together) under which floor 1 is worth a walk.
const LARDER_LOW: int = 5
const LARDER_THIN: int = 12
## Ember Coal a forest trip brings home about (D2.1): short by less than this, the forest will do.
const FOREST_COAL: int = 10
const CAUTION_AFTER: int = 2

var style_name: StringName = &"normal"
var chaos: bool = false
## D7: chaos with every button of the game, short rests and a world that does not leave it alone.
var wild: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var input: RefCounted = null
var main: Node = null
## Set when the demo end screen was reached (or the run gave up).
var finished: bool = false
## Lô Rừng Tro: keep playing after the demo end (Ash Forest runs, Hearth 6–7, inn) until the Ash
## Antler falls.
var forest_mode: bool = false
## Forest runs so far: the Antler is tried only after a couple of runs to learn the forest.
var forest_runs: int = 0
## Lô Nhân Viên (trial=staff): how many staff to hire at the Hiring Board (in board order).
var staff_target: int = 0
## Gold kept after paying a hire cost (for the next day's wages and the forge).
const HIRE_RESERVE: int = 60
const BONFIRE_RESERVE: int = 200
const FOREST_RUNS_BEFORE_BOSS: int = 2
## Sides to stand on to reach a lantern or bush; one that does not give focus within USE_SIDE_TIME
## is given up for the next, then the thing is skipped for this run (it may stand against a wall).
const USE_SIDES: Array[Vector2] = [Vector2(0, 14), Vector2(0, -14), Vector2(14, 0), Vector2(-14, 0)]
const USE_SIDE_TIME: float = 1.5
## Instance id -> {"side": int, "near": float}; side == USE_SIDES.size() means skipped.
var _use_tries: Dictionary = {}
## The last expedition area entered (mine or forest).
var _last_expedition: StringName = &""
var boss_attempts: int = 0
## C6 (trial=ruins): keep going into the Vael Ruins until the Hollow Celebrant falls.
var ruins_mode: bool = false
var weapon_order: Array[StringName] = WEAPON_ORDER.duplicate()
var ruins_runs: int = 0
var _ruins: GDScript = null
## D4 (trial=story): the whole game, New Game to the credits (tests/bot/bot_story.gd); null otherwise.
var story: RefCounted = null
## The menu's Continue instead of New Game (bot_runner.gd resume=1).
## D6: play with a gamepad only (bot_pad.gd).
var with_pad: bool = false
var resume: bool = false
## D5: Difficulty.Level pressed in the menu (0 = Normal).
var difficulty: int = 0
var _story_script: GDScript = null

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
var _unstick_at: Vector2 = Vector2.INF
var _unstick_again: int = 0
var _unstick_dir: Vector2 = Vector2.ZERO
var _charge_held: float = -1.0
var _last_swing: float = -99.0
var _windups: Dictionary = {}
var _visited: Dictionary = {}
var _mine_time: float = 0.0
## Trips in a row that ended in death. After CAUTION_AFTER of them the bot stays on floor 1 for a
## trip and comes home alive with coal and food, as a player who keeps dying does.
var _death_streak: int = 0
var _dead_now: bool = false
## Boss health share below which every style stays to finish the fight 🧪.
const BOSS_PUSH_RATIO: float = 0.3
var _in_arena: bool = false
## Entered the boss room on this trip (stepping out of it while dodging does not end the boss run).
var _boss_started: bool = false
## Decided on entering the mine: this run heads for the boss.
var _boss_run: bool = false
## D3: the run of the last try at an area boss; after losing, a run or two go by before the next one
## (MINI_BOSS_RETRY_RUNS), as nobody walks back into the same fight straight away.
var _boss_tried_run: int = -99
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
## C4: mini-boss fights use the mini-boss bot's tactics (tests/bot/bot_mini_tactics.gd).
var _tactics: RefCounted = null
const MINI_BOSS_HEALTH: float = 0.75
## The forest's fight for 60–90 s: she goes in nearly whole (campfires and food mend her).
const MINI_BOSS_HEALTH_FOREST: float = 0.85
const MINI_BOSS_BAG_STACKS: int = 2
## Runs spent gathering after a lost first mini-boss fight before the next try, per style 🧪.
const MINI_BOSS_RETRY_RUNS: Dictionary = {&"good": 0, &"normal": 1, &"poor": 2}
var _expedition_runs: int = 0
var _mini_tried_run: Dictionary = {}
var _mini_watch: Dictionary = {}


func setup(main_node: Node, style: StringName, seed_value: int, chaos_mode: bool) -> void:
	main = main_node
	style_name = style
	chaos = chaos_mode
	if chaos:  # opened by a stray click, the watch screen waits for a person: half the game was spent there
		_ui(&"MainMenu").call(&"offer_watch", false)
	rng.seed = seed_value
	_style = STYLES.get(style, STYLES[&"normal"])
	input = BotInput.new(get_tree()) if not with_pad else (load("res://tests/bot/bot_pad.gd") as GDScript).new(get_tree())
	if with_pad:
		input.lost.connect(func(what: String) -> void: logged.emit(&"pad_lost", {"what": what}))
	_ruins = load("res://tests/bot/bot_ruins.gd") as GDScript
	_story_script = load("res://tests/bot/bot_story.gd") as GDScript
	process_mode = Node.PROCESS_MODE_ALWAYS


func play_story() -> void:
	story = _story_script.new(self)


func _process(delta: float) -> void:
	if finished or main == null:
		return
	_time += delta
	input.tick()
	if with_pad and bool(input.call(&"busy")):
		return
	_wait = maxf(_wait - delta, 0.0)
	if chaos:
		if _chaos_burst_left > 0.0:
			_chaos_burst_left -= delta
			_chaos_left -= delta
			if _chaos_left <= 0.0:
				_chaos_step()
			if _chaos_burst_left <= 0.0:
				input.release_all()
				_chaos_calm_left = rng.randf_range(4.0, 20.0) if wild else rng.randf_range(20.0, 60.0)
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
	if story != null and bool(story.call(&"ending_step", delta, _ui(&"EndingStage"), main)):
		return true
	var menu: Control = _ui(&"MainMenu")
	if menu.visible:
		input.release_all()
		var yes: Button = _find(&"ConfirmYes") as Button
		if bool(menu.call(&"is_choosing_difficulty")):
			_click(_find(StringName("Level%d" % difficulty)) as Button)
		elif yes != null and yes.is_visible_in_tree():
			_click(yes)
		elif not menu.call(&"is_confirm_open"):
			var cont: Button = _find(&"ContinueButton") as Button
			_click(cont if cont.is_visible_in_tree() and (_level_id != &"" or resume) else _find(&"NewGameButton") as Button)
		return true
	var demo_end: Control = _ui(&"DemoEndScreen")
	if demo_end.visible:
		input.release_all()
		logged.emit(&"demo_end", {})
		_wait = 3.0
		_click(_find(&"KeepPlayingButton") as Button)
		finished = not chaos and not forest_mode and not ruins_mode and story == null
		return true
	var settings: Control = _ui(&"SettingsMenu")
	if settings.visible:
		_click(_find(&"BackButton") as Button)
		return true
	var achievements: Control = _ui(&"AchievementsPanel")
	if achievements.visible:
		input.release_all()
		input.tap(&"ui_cancel")
		_wait = float(_style["ui_delay"])
		return true
	var pause: Control = _ui(&"PauseMenu")
	if pause.visible:
		_click(_find(&"ResumeButton") as Button)
		return true
	var whispers: Node = _ui(&"BlessingPanel")
	if whispers.call(&"is_open"):
		# C4.2: take the first card (the panel draws them weighted toward the loadout already).
		input.release_all()
		var ids: Array = whispers.call(&"get_choice_ids")
		logged.emit(&"blessing", {"id": ids[0] if not ids.is_empty() else &""})
		whispers.call(&"choose", 0)
		_wait = float(_style["ui_delay"])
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
	for panel_name: StringName in [&"WeaponPanel", &"HearthPanel", &"ForgePanel", &"CookPanel", &"InventoryPanel", &"MapPanel", &"InnPanel", &"MemoryBookPanel", &"SkillAltarPanel", &"StaffPanel", &"CellarPanel"]:
		var panel: Node = _ui(panel_name)
		if panel != null and bool(panel.call(&"is_open")):  # the demo has fewer panels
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
	if story != null and bool(story.call(&"after", delta)):
		input.stop()
		return
	if _task.is_empty():
		_task = _next_task(level)
		if _task.is_empty():
			input.stop()
			return
		_task["age"] = 0.0
		_task["step"] = {&"eat": &"open_inventory", &"pack": &"open_inventory", &"wait_cook": &"wait_cook"}.get(_task["kind"], &"walk")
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
			var eat: Button = _find(&"PackButton" if _task["kind"] == &"pack" else &"EatButton") as Button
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
							if not _scrolled_into_view(buttons[i] as Button):
								_wait = 0.2
								return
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
						if not _scrolled_into_view(buttons[i] as Button):
							_wait = 0.2
							return
						_click(buttons[i] as Button)
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"kindle":
			var button: Button = _find(&"KindleButton") as Button
			if _ui(&"HearthPanel").call(&"is_open") and button.is_visible_in_tree() and not button.disabled:
				_click(button)
				logged.emit(&"kindle", {"level": GameState.hearth_level + 1})
			elif _ui(&"HearthPanel").call(&"is_open") and _ui(&"HearthPanel").call(&"is_bonfire_enabled"):
				_click(_find(&"BonfireButton") as Button)
				logged.emit(&"bonfire", {"gold": GameState.gold})
			_task["step"] = &"close"
			_wait = delay + 1.5
		&"forge":
			var panel: Node = _ui(&"ForgePanel")
			if panel.call(&"is_open"):
				var weapons: Array = panel.get(&"_weapons")
				var buttons: Array = panel.get(&"_buttons")
				for i: int in weapons.size():
					if (weapons[i] as WeaponData).id != _task["weapon"]:
						continue
					# D4: a fully forged weapon asks which way it goes (the first choice is free).
					var button: Button = buttons[i] as Button
					if _task.has("branch"):
						button = ((panel.get(&"_branch_buttons") as Array)[i] as Array)[0] as Button
					if not button.disabled:
						if not _scrolled_into_view(button):
							_wait = delay
							return
						_click(button)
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
					if not _scrolled_into_view(buttons[index] as Button):
						_wait = 0.2
						return
					_click(buttons[index] as Button)
					_task["step"] = &"wait_cook"
					_wait = delay
					return
				logged.emit(&"cook_blocked", {"index": index, "buttons": buttons.size(),
					"text": (buttons[index] as Button).text if index < buttons.size() else ""})
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"eat", &"pack":
			pass
		&"map":
			var panel: Node = _ui(&"MapPanel")
			if panel.call(&"is_open"):
				var areas: Array = panel.get(&"_areas")
				var buttons: Array = panel.get(&"_buttons")
				for i: int in areas.size():
					if (areas[i] as AreaData).id == _task["area"] and not (buttons[i] as Button).disabled:
						_click(buttons[i] as Button)
						_task = {}
						_wait = delay
						return
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"cellar":
			var panel: Node = _ui(&"CellarPanel")
			if panel.call(&"is_open"):
				var table: Button = panel.get(&"_table_button")
				_click(table if table.visible else panel.get(&"_down_button") as Button)
				_task = {}
				_wait = delay
			else:
				_task = {}
		&"hire":
			var panel: Node = _ui(&"StaffPanel")
			if panel.call(&"is_open"):
				for i: int in panel.call(&"get_row_count"):
					if panel.call(&"is_button_enabled", i) and not GameState.staff.is_hired(panel.call(&"get_staff_id", i)):
						logged.emit(&"hire", {"staff": String(panel.call(&"get_staff_id", i)), "gold": GameState.gold})
						panel.call(&"press_button", i)
						break
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		&"breakfast":
			var panel: Node = _ui(&"InnPanel")
			if panel.call(&"is_open"):
				var buttons: Array = panel.get(&"_buttons")
				for i: int in buttons.size():
					if not (buttons[i] as Button).disabled:
						_click(buttons[i] as Button)
						logged.emit(&"breakfast", {"room": i})
						_wait = delay
						return
				_task["step"] = &"close"
				_wait = delay
			else:
				_task = {}
		_:
			_task = {}


## Bonfire Night only with gold to spare after the weapon plans (BONFIRE_RESERVE).
func _wants_bonfire() -> bool:
	return GameState.get_bonfire_block() == GameState.BONFIRE_OK and GameState.gold >= BONFIRE_RESERVE and GameState.get_bonfire_shortfall() < 0


func _next_task(level: Node) -> Dictionary:
	var stove: Node2D = _stove(level)
	if GameState.equipped_weapon == null:
		return _at(level.find_child("WeaponRack", true, false), &"rack", Vector2(0, 14))
	if GameState.get_kindle_block() == GameState.KINDLE_OK:
		return _at(level.find_child("HearthFlame", true, false), &"kindle", Vector2(0, 22))
	if _wants_bonfire():
		return _at(level.find_child("HearthFlame", true, false), &"kindle", Vector2(0, 22))
	if _wants_hire():
		return _at(level.find_child("HiringBoard", true, false), &"hire", Vector2(0, -14))
	var folk: TavernFolk = level.find_child("TavernFolk", true, false) as TavernFolk
	for figure: FolkFigure in folk.get_folk() if folk != null else []:
		if figure.get_advice() != null and figure.get_advice().enabled and not figure.is_walking():
			return _at(figure, &"serve", Vector2(0, 14))
	var customers: Array[Node2D] = _customers(level)
	for customer: Node2D in customers:
		var data: CustomerData = customer.get(&"data")
		if GameState.stash.count_of(data.wanted_item) > 0 or customer.call(&"has_new_dialogue"):
			return _at(customer, &"serve", Vector2(0, 12))
	if _breakfast_ready():
		return _at(level.find_child("InnLedger", true, false), &"breakfast", Vector2(0, 14))
	if not stove.call(&"is_cooking"):
		var recipes: Array = stove.call(&"get_offered_recipes")
		for customer: Node2D in customers:
			var data: CustomerData = customer.get(&"data")
			var index: int = _recipe_for(recipes, data.wanted_item)
			if index >= 0 and stove.call(&"get_batch_size", recipes[index]) > 0 and not (story != null and bool(story.call(&"keeps_for_forge", recipes[index]))):
				return _at(stove, &"cook", Vector2(0, 16), {"recipe_index": index})
	elif not customers.is_empty():
		return {"kind": &"wait_cook", "interactable": null}
	var weapon_task: Dictionary = _weapon_task(level)
	if not weapon_task.is_empty():
		return weapon_task
	# D1: a dish nobody is waiting for goes in the lunch box once Maren has eaten.
	if GameState.has_food_buff() and GameState.lunchbox.size() < GameState.LUNCH_SLOTS:
		var packed: ItemData = _spare_food(customers, true)
		if packed != null:
			return {"kind": &"pack", "item": packed, "interactable": null}
		if story != null and not stove.call(&"is_cooking"):
			var extra: int = int(story.call(&"lunch_recipe", stove))
			if extra >= 0:
				return _at(stove, &"cook", Vector2(0, 16), {"recipe_index": extra})
		elif story != null:
			return {"kind": &"wait_cook", "interactable": null}
	if not GameState.has_food_buff():
		var food: ItemData = _spare_food(customers)
		if food != null:
			return {"kind": &"eat", "item": food, "interactable": null}
		if not stove.call(&"is_cooking"):
			var recipes: Array = stove.call(&"get_offered_recipes")
			var best: int = -1
			for i: int in recipes.size():
				var recipe: RecipeData = recipes[i]
				if not recipe.is_unlocked() or stove.call(&"get_batch_size", recipe) <= 0:
					continue
				# D2.1: with few mushrooms left she cooks her own meal from something else.
				if best < 0 or _larder_low(LARDER_THIN) and not _needs_mushrooms(recipe) and _needs_mushrooms(recipes[best]):
					best = i
			if best >= 0:
				return _at(stove, &"cook", Vector2(0, 16), {"recipe_index": best})
		elif stove.call(&"is_cooking"):
			return {"kind": &"wait_cook", "interactable": null}
	if story != null:
		story.call(&"look")
		if Ending.is_cellar_open() and Ending.step() == 0:
			return _at(level.find_child("CellarCrack", true, false), &"cellar", Vector2(0, 14))
	var errand: StringName = story.call(&"forge_trip") if story != null and bool(story.call(&"may_go_for_the_forge")) else &""
	if errand == SceneRouter.DUNGEON:
		return _at(level.find_child("CellarHatch", true, false), &"hatch", Vector2(0, -12))
	if errand != SceneRouter.FOREST and ruins_mode and _wants_ruins():
		return _at(level.find_child("MapBoard", true, false), &"map", Vector2(0, -14), {"area": GameState.RUINS_AREA})
	if forest_mode and _wants_forest():
		return _at(level.find_child("MapBoard", true, false), &"map", Vector2(0, -14), {"area": GameState.FOREST_AREA})
	return _at(level.find_child("CellarHatch", true, false), &"hatch", Vector2(0, -12))


## Lô Nhân Viên: the next applicant (board order) while fewer than staff_target are hired and the
## hire cost leaves HIRE_RESERVE gold.
func _wants_hire() -> bool:
	if staff_target <= GameState.staff.hired.size() or not GameState.is_staff_unlocked():
		return false
	for data: StaffData in GameState.STAFF_TABLE.staff:
		if not GameState.staff.is_hired(data.id):
			return GameState.gold >= data.hire_cost + HIRE_RESERVE
	return false


## After the demo: the forest feeds itself (D2.1), the Mine only when the larder or the coal runs dry.
func _wants_forest() -> bool:
	if _larder_low() and _last_expedition == SceneRouter.FOREST:
		return false  # the forest's few mushrooms were not enough: the Mine grows more
	if not GameState.is_area_id_unlocked(GameState.FOREST_AREA):
		return false
	var next: HearthLevelData = GameState.get_next_hearth_level()
	return next == null or _last_expedition != SceneRouter.FOREST \
			or GameState.stash.count_of(ItemDB.get_item(EMBER_COAL)) >= next.ember_cost - FOREST_COAL \
			or GameState.stash.count_of(ItemDB.get_item(ASH_WOOD)) < next.wood_cost


## C6: the Ruins, but back to the Mine for mushrooms when there is no meal before the boss.
func _wants_ruins() -> bool:
	if not GameState.is_area_id_unlocked(GameState.RUINS_AREA):
		return false
	return not (_last_expedition == SceneRouter.RUINS and GameState.world.has(&"key_temple") and not GameState.has_food_buff())


## A lodger waits for a breakfast that is in the stash.
func _breakfast_ready() -> bool:
	var inn: InnBook = GameState.inn
	for i: int in inn.room_count():
		if inn.get_state(i) == InnBook.RoomState.BREAKFAST:
			var guest: CustomerData = CustomerDB.get_customer(inn.get_guest(i))
			if guest != null and GameState.stash.count_of(guest.breakfast_item) > 0:
				return true
	return false


## Craft, carry or upgrade a weapon, keeping gold for the next Hearth level.
func _weapon_task(level: Node) -> Dictionary:
	var rack: Node2D = level.find_child("WeaponRack", true, false)
	var reserve: int = 0
	var next: HearthLevelData = GameState.get_next_hearth_level()
	if next != null and not (story != null and bool(story.call(&"hearth_must_wait"))):
		reserve = next.gold_cost
	var forge: Node2D = level.find_child("Forge", true, false)
	for id: StringName in weapon_order:
		var weapon: WeaponData = ItemDB.get_item(id) as WeaponData
		if weapon == null or not GameState.is_area_id_unlocked(weapon.requires_area):
			continue  # not offered yet
		# C4.1: new weapons are forged from a found blueprint, never bought.
		if forge != null and Unlocks.is_forge_open() and GameState.get_craft_block(weapon) == GameState.CRAFT_OK \
				and GameState.gold >= weapon.craft_gold + reserve:
			return _at(forge, &"forge", Vector2(0, 16), {"weapon": id})
	var best: StringName = &""
	for id: StringName in weapon_order:
		if GameState.owns_weapon(id):
			best = id
			break
	if best != &"" and GameState.equipped_weapon != null and GameState.equipped_weapon.id != best:
		return _at(rack, &"equip", Vector2(0, 14), {"weapon": best})
	if GameState.equipped_weapon != null and GameState.get_upgrade_block(GameState.equipped_weapon) == GameState.UPGRADE_OK:
		if GameState.gold >= GameState.get_upgrade_gold_cost(GameState.get_next_upgrade(GameState.equipped_weapon)) + reserve:
			return _at(level.find_child("Forge", true, false), &"forge", Vector2(0, 16), {"weapon": GameState.equipped_weapon.id})
	var carried: WeaponData = GameState.equipped_weapon
	if carried != null and GameState.get_weapon_branch(carried) == &"" and not carried.branches.is_empty() \
			and GameState.can_choose_forge_branch(carried, carried.branches[0]):
		return _at(level.find_child("Forge", true, false), &"forge", Vector2(0, 16), {"weapon": carried.id, "branch": true})
	return {}


func _spare_food(customers: Array[Node2D], to_pack: bool = false) -> ItemData:
	var needed: Dictionary = {}
	for customer: Node2D in customers:
		var wanted: ItemData = (customer.get(&"data") as CustomerData).wanted_item
		needed[wanted] = int(needed.get(wanted, 0)) + 1
	var totals: Dictionary[ItemData, int] = GameState.stash.get_totals()
	for item: ItemData in totals:
		if item.is_food() and (GameState.can_pack_lunch(item) if to_pack else GameState.can_eat(item)) and totals[item] > int(needed.get(item, 0)):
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
	for panel_name: StringName in [&"WeaponPanel", &"HearthPanel", &"ForgePanel", &"CookPanel", &"MapPanel", &"InnPanel", &"MemoryBookPanel", &"SkillAltarPanel", &"StaffPanel", &"CellarPanel"]:
		var panel: Node = _ui(panel_name)
		if panel != null and bool(panel.call(&"is_open")):  # the demo has fewer panels
			input.tap(&"pause")
			return
	if _ui(&"InventoryPanel").call(&"is_open"):
		input.tap(&"inventory")


func _on_level_entered(level_id: StringName) -> void:
	var previous: StringName = _level_id
	_level_id = level_id
	_tactics = null
	_mini_watch.clear()
	_task = {}
	_goal = {}
	_path = PackedVector2Array()
	_charge_held = -1.0
	input.release_all()
	_use_tries.clear()
	if level_id == SceneRouter.FOREST:
		forest_runs += 1
	if level_id == SceneRouter.RUINS and previous != SceneRouter.RUINS:
		ruins_runs += 1
	if SceneRouter.is_expedition(level_id):
		_last_expedition = level_id
	if SceneRouter.is_expedition(level_id) and not SceneRouter.is_expedition(previous):
		_expedition_runs += 1
		if story != null:
			story.call(&"note_trip")
	if level_id == SceneRouter.TAVERN and SceneRouter.is_expedition(previous) and not _dead_now:
		_death_streak = 0
	if SceneRouter.is_expedition(level_id):
		_visited.clear()
		_boss_started = false
		_mine_time = 0.0
		_in_arena = false
		_boss_run = false
	logged.emit(&"level", {"from": previous, "to": level_id})


# --- fixed Mine floors (C4: the bot walks all floors) -----------------------------------------

## Room indices Maren can walk into right now: gates she has not opened yet (even with the key
## in hand), closed one-way doors and skill obstacles still standing count as walls.
func _walkable_rooms(level: FixedDungeon) -> Dictionary:
	var data: FloorData = level.floor_data
	var gate_keys: Array[StringName] = []
	var blocked: Array[FloorLink] = []
	for link: FloorLink in data.links:
		if link.kind == FloorLink.Kind.KEY_GATE:
			gate_keys.append(link.key)
		elif link.kind == FloorLink.Kind.ONE_WAY and not GameState.world.has(link.open_flag()):
			blocked.append(link)
	if level.variant_link != null:
		blocked.append(level.variant_link)
	# D3: nobody hurt walks through a waiting mini-boss's room to see what lies behind it.
	var shunned: int = _shunned_room(level)
	var beyond: Array[int] = [level.room_index_of(&"V1-14"), level.room_index_of(&"V1-15")]
	if shunned >= 0 and level is VaelRuins and level.floor_number == 1 and beyond.has(level.room_index_at(level.get_player().global_position)):
		return {beyond[0]: true, beyond[1]: true}  # carried past the Captain by the lamp: the way is on
	if shunned >= 0:
		for link: FloorLink in data.links:
			if shunned in [level.room_index_of(link.a), level.room_index_of(link.b)]:
				blocked.append(link)
	var has: Callable = func(flag: StringName) -> bool: return GameState.world.has(flag) and not gate_keys.has(flag)
	var no_skills: Array[StringName] = []
	var open: Dictionary = {}
	for id: StringName in FloorGraph.reachable(data, has, no_skills, blocked, false):
		open[level.room_index_of(id)] = true
	return open


## The room of a mini-boss waiting for its first fight while Maren is too hurt for it, or of one
## there is no more reason to pass (-1: none).
func _shunned_room(level: FixedDungeon) -> int:
	var player: Player = level.get_player() as Player
	if player == null:
		return -1
	# Past the Captain by the second lamp: a day's rematch with him for a chest behind him is no bargain.
	var past_captain: bool = level is VaelRuins and level.floor_number == 1 and not ProcessionLamp.deepest_lit().is_empty()
	if _rested(player) and not past_captain:
		return -1
	for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
		var spawn: MiniBossSpawn = node as MiniBossSpawn
		if (spawn.is_first_fight() or past_captain) and spawn.enemy != null and is_instance_valid(spawn.enemy) and not spawn.enemy.is_dead():
			var room: int = level.room_index_at(spawn.global_position)
			return -1 if room == level.room_index_at(player.global_position) else room
	return -1


## The next thing worth doing on a fixed floor, in a room Maren can walk into: switch on the lift
## station, open a gate she has the key for (or a one-way door from its bolt side), open chests,
## pick up story items, solve the puzzles (the bot knows the answers: it reads the clues), wake
## a mini-boss that waits for its first fight once Maren is rested.
func _world_goal(level: FixedDungeon, player: Player) -> Dictionary:
	var open: Dictionary = _walkable_rooms(level)
	if level is VaelRuins and _gate_lamp_helps(level, player):
		var ride: Dictionary = _onward_goal(level, player, open)
		if not ride.is_empty():
			return ride  # D3: past the Captain's yard, who stands there again every day
	if level.floor_number == 1 and _deepest_shortcut(level) > 1 and _floor_cleared(level):
		var lift: Dictionary = _onward_goal(level, player, open)
		if not lift.is_empty():
			return lift  # floor 1 holds nothing new: straight down to the deepest station
	var best: Dictionary = {}
	var best_d: float = INF
	for node: Node in level.find_children("*", "", true, false):
		var goal: Dictionary = {}
		if node is LiftStation and (node as LiftStation).floor_number > 1 and not (node as LiftStation).is_done():
			goal = _use_goal_at(node as Node2D, (node as LiftStation).interactable)
		elif node is CampfireStation and (node as CampfireStation).floor_number > 1 and not (node as CampfireStation).is_done():
			goal = _use_goal_at(node as Node2D, (node as CampfireStation).interactable)
		elif node is SapFlowPuzzle:
			goal = _sap_goal(node as SapFlowPuzzle)
		elif node is MoonlightPuzzle:
			goal = _moon_goal(node as MoonlightPuzzle)
		elif node is FloorGate:
			goal = _gate_goal(level, node as FloorGate, open)
		elif node is Chest and not (node as Chest).is_done() and not (node as Chest).is_locked():
			goal = _use_goal_at(node as Node2D, (node as Chest).interactable)
		elif node is StoryNote and not (node as StoryNote).is_done():
			goal = _use_goal_at(node as Node2D, (node as StoryNote).interactable)
		elif node is SilentAltar and ((node as SilentAltar).can_offer() or ((node as SilentAltar).can_rest() and player.get_health().current_health < player.get_max_health() - 1)):
			goal = _use_goal_at(node as Node2D, (node as SilentAltar).interactable)
		elif node is SequencePuzzle:
			goal = _lamp_goal(node as SequencePuzzle)
		elif node is ValvePuzzle:
			goal = _valve_goal(node as ValvePuzzle)
		elif node is CartPuzzle:
			goal = _cart_goal(node as CartPuzzle)
		elif level is VaelRuins and not (node is MiniBossSpawn):
			goal = _ruins.call(&"goal_for", self, node)
		elif level is HearthCellar and not (node is MiniBossSpawn):
			goal = _story_script.call(&"goal_for", self, node, player)
		elif node is MiniBossSpawn and _ready_for_mini_boss(player):
			var spawn: MiniBossSpawn = node as MiniBossSpawn
			if spawn.is_first_fight() and spawn.enemy != null and is_instance_valid(spawn.enemy) and not spawn.enemy.is_dead():
				goal = {"kind": &"fight", "node": spawn.enemy, "at": spawn.enemy.global_position}
		if goal.is_empty():
			continue
		var at: Vector2 = goal["at"] if goal.has("at") else (goal["node"] as Node2D).global_position
		if not open.has(int(level.call(&"room_index_at", at))):
			continue
		var d: float = at.distance_to(player.global_position)
		if goal.get("interactable") != null and goal.get("interactable") == _goal.get("interactable"):
			d *= 0.6  # stay with what it set out for: two goals as far apart pulled it to and fro
		if d < best_d:
			best_d = d
			best = goal
	return best


## Deepest floor the area's shortcut reaches (Mine lift stations, forest campfires).
## The next Hearth level only lacks Ash Wood: a calm trip on floor 1 for it, as a player would make.
func _wood_trip() -> bool:
	var next: HearthLevelData = GameState.get_next_hearth_level()
	return next != null and next.wood_cost > 0 and GameState.gold >= next.gold_cost \
			and GameState.stash.count_of(ItemDB.get_item(EMBER_COAL)) >= next.ember_cost \
			and GameState.stash.count_of(ItemDB.get_item(ASH_WOOD)) + GameState.bag.count_of(ItemDB.get_item(ASH_WOOD)) < next.wood_cost


## D3: the gate lamp of the Ruins carries her further in: to a floor below, or past the first
## mini-boss when she still stands at the gate.
func _gate_lamp_helps(level: FixedDungeon, player: Player) -> bool:
	if not level is VaelRuins or level.floor_number != 1 or ProcessionLamp.deepest_lit().is_empty():
		return false
	if _deepest_shortcut(level) > 1:
		return true
	return _visited.size() <= 1 and level.get_room_id(level.room_index_at(player.global_position)) == &"V1-01"  # fresh in, not strolling back


func _deepest_shortcut(level: Node) -> int:
	if level is VaelRuins:
		var lamp: Array = ProcessionLamp.deepest_lit()
		return int(lamp[1]) if not lamp.is_empty() else 1
	if level is HearthCellar:
		return int(_story_script.call(&"deepest"))
	return CampfireStation.deepest_camp() if level is AshForest else LiftStation.deepest_station()


## Key for "mini-boss tried on this floor this run": the forest's floors count apart from the Mine's.
func _floor_key(level: Node) -> int:
	if not level is FixedDungeon:
		return 0
	return (level as FixedDungeon).floor_number + (10 if level is AshForest else (20 if level is VaelRuins else (30 if level is HearthCellar else 0)))


## Sap flow: the root to turn next on the shortest way to "sap fills the mould only".
func _sap_goal(puzzle: SapFlowPuzzle) -> Dictionary:
	if puzzle.is_solved() or SapFlowPuzzle.fills(puzzle.open):
		return {}
	var queue: Array = [[puzzle.open, -1]]
	var seen: Dictionary = {str(puzzle.open): true}
	var root: int = -1
	while not queue.is_empty() and root < 0:
		var entry: Array = queue.pop_front()
		for r: int in SapFlowPuzzle.FLIPS.size():
			var next: Array[bool] = SapFlowPuzzle.flipped(entry[0], r)
			if seen.has(str(next)):
				continue
			var first: int = r if int(entry[1]) < 0 else int(entry[1])
			if SapFlowPuzzle.fills(next):
				root = first
				break
			seen[str(next)] = true
			queue.append([next, first])
	return _part_goal(puzzle, root)


## Moonlight: cut the next branch whose beam lands on a rune stone.
func _moon_goal(puzzle: MoonlightPuzzle) -> Dictionary:
	if puzzle.is_solved():
		return {}
	for i: int in puzzle.cut.size():
		if not puzzle.cut[i] and MoonlightPuzzle.stone_of(i) >= 0:
			return _part_goal(puzzle, i)
	return {}


## A "use" goal on the `index`-th Interactable child of a puzzle.
func _part_goal(puzzle: Node2D, index: int) -> Dictionary:
	var parts: Array[Interactable] = []
	for child: Node in puzzle.get_children():
		if child is Interactable:
			parts.append(child)
	return _use_goal_at(puzzle, parts[index]) if index >= 0 and index < parts.size() else {}


## The floor's first mini-boss fight is won (what floor 1 still had to give on the way down).
func _floor_cleared(level: FixedDungeon) -> bool:
	for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
		if (node as MiniBossSpawn).is_first_fight():
			return false
	return true


## A "use" goal on `thing` from the side that has not failed yet (null when every side failed).
func _use_goal_at(node: Node2D, thing: Interactable) -> Dictionary:
	if thing == null or not thing.enabled:
		return {}
	var side: int = _use_side(thing)
	if side < 0:
		return {}
	return {"kind": &"use", "interactable": thing, "at": thing.global_position + USE_SIDES[side]}


func _gate_goal(level: FixedDungeon, gate: FloorGate, open: Dictionary) -> Dictionary:
	if gate.is_open() or not gate.interactable.enabled or _use_side(gate.interactable) < 0:
		return {}
	var link: FloorLink = null
	for candidate: FloorLink in level.doorway_nodes:
		if level.doorway_nodes[candidate] == gate:
			link = candidate
	if link == null:
		return {}
	var a_open: bool = open.has(level.room_index_of(link.a))
	match gate.kind:
		FloorGate.Kind.KEY_GATE:
			if not GameState.world.has(gate.key):
				return {}
		FloorGate.Kind.ONE_WAY:
			if not a_open:
				return {}
		_:
			return {}
	# +x of the gate points from room a into room b; stand just clear of its body.
	return {"kind": &"use", "interactable": gate.interactable, "at": gate.to_global(Vector2(-19.0 if a_open else 19.0, 0.0)), "lean": true}


func _lamp_goal(puzzle: SequencePuzzle) -> Dictionary:
	if puzzle.is_solved() or puzzle.mode == SequencePuzzle.Mode.PLATES or puzzle.progress >= puzzle.solution.size():
		return {}
	var parts: Array[Interactable] = []
	for child: Node in puzzle.get_children():
		if child is Interactable:
			parts.append(child)
	var lit: Array = puzzle.get(&"_lit")
	for i: int in mini(parts.size(), puzzle.part_symbols.size()):
		if puzzle.part_symbols[i] == puzzle.solution[puzzle.progress] and not bool(lit[i]):
			return _use_goal_at(puzzle, parts[i])
	return {}


func _valve_goal(puzzle: ValvePuzzle) -> Dictionary:
	if puzzle.is_solved() or puzzle.is_venting():
		return {}
	var valve: int = _next_valve(puzzle.gauges)
	var parts: Array[Interactable] = []
	for child: Node in puzzle.get_children():
		if child is Interactable:
			parts.append(child)
	return _use_goal_at(puzzle, parts[valve]) if valve >= 0 and valve < parts.size() else {}


## First valve of the shortest way to all-green that never vents (breadth-first over the gauges).
static func _next_valve(start: Array[int]) -> int:
	var queue: Array = [[start, -1]]
	var seen: Dictionary = {str(start): true}
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		for valve: int in 3:
			var next: Array[int] = ValvePuzzle.apply_turn(entry[0], valve)
			if ValvePuzzle.is_out_of_range(next) or seen.has(str(next)):
				continue
			var first: int = valve if int(entry[1]) < 0 else int(entry[1])
			if ValvePuzzle.is_green(next):
				return first
			seen[str(next)] = true
			queue.append([next, first])
	return -1


func _cart_goal(puzzle: CartPuzzle) -> Dictionary:
	if puzzle.is_solved() or puzzle.is_rolling():
		return {}
	var cart: Node2D = puzzle.get_node_or_null(^"Cart") as Node2D
	if cart == null or cart.position != Vector2.ZERO:
		return {}
	var parts: Array[Interactable] = []
	for child: Node in puzzle.get_children():
		if child is Interactable:
			parts.append(child)
	for i: int in mini(parts.size(), puzzle.solution.size()):
		if puzzle.levers[i] != puzzle.solution[i]:
			return _use_goal_at(puzzle, parts[i])
	return {"kind": &"fight", "node": cart, "at": cart.global_position}


## When the floor is done: down the stairs (the demo stairs only with the Iron Key, until the demo
## end), or from floor 1 the cage lift to the deepest station switched on.
func _onward_goal(level: FixedDungeon, player: Player, open: Dictionary) -> Dictionary:
	if level.floor_number == 1 and (_death_streak >= CAUTION_AFTER or (_larder_low() and level is AbandonedMine) or (_wood_trip() and level is AshForest)):
		return {}
	for node: Node in level.find_children("*", "", true, false):
		if node is LiftStation and (node as LiftStation).floor_number == 1 and LiftStation.deepest_station() > 1:
			return _use_goal_at(node as Node2D, (node as LiftStation).interactable)
		if node is ProcessionLamp and (node as ProcessionLamp).order == 1 and _gate_lamp_helps(level, player):
			return _use_goal_at(node as Node2D, (node as ProcessionLamp).interactable)
		if node is CampfireStation and (node as CampfireStation).floor_number == 1 and CampfireStation.deepest_camp() > 1:
			return _use_goal_at(node as Node2D, (node as CampfireStation).interactable)
	for node: Node in level.find_children("*", "MineStairs", true, false):
		var stairs: MineStairs = node as MineStairs
		if not stairs.going_down or stairs.is_cold() or not open.has(int(level.call(&"room_index_at", stairs.global_position))):
			continue
		if stairs.level_id != SceneRouter.DUNGEON:
			pass  # the forest has no demo rules
		elif stairs.ends_demo():
			if (GameState.has_flag(GameState.DEMO_GOAL_FLAG) and story == null) or not GameState.world.has(GameState.DEMO_KEY_FLAG):
				continue
		elif stairs.target_floor > GameState.DEMO_LAST_FLOOR + 1:
			continue
		var goal: Dictionary = _use_goal_at(stairs, stairs.interactable)
		if not goal.is_empty():
			goal["at"] = stairs.global_position + Vector2(0, 4)
			return goal
	return {}


## D2: nothing left to cook with. Mushrooms grow on floor 1: pick those first, like anyone would.
func _larder_low(limit: int = LARDER_LOW) -> bool:
	var mushroom: ItemData = load("res://data/items/cave_mushroom.tres")
	return GameState.bag.count_of(mushroom) + GameState.stash.count_of(mushroom) < limit


func _needs_mushrooms(recipe: RecipeData) -> bool:
	return recipe.ingredients.any(func(part: RecipeIngredient) -> bool: return part.item.id == &"cave_mushroom")


## A mini-boss fighting Maren close by (its room's spawn reports the fight).
func _engaged_mini_boss(level: Node, player: Player) -> Enemy:
	if not level is FixedDungeon:
		return null
	for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
		var spawn: MiniBossSpawn = node as MiniBossSpawn
		if not _mini_watch.has(spawn.get_instance_id()):
			_mini_watch[spawn.get_instance_id()] = true
			spawn.defeated.connect(func(first: bool) -> void: logged.emit(&"mini_boss_down", {"flag": String(spawn.flag_id), "first": first}))
		var enemy: Enemy = spawn.enemy
		if enemy == null or not is_instance_valid(enemy) or enemy.is_dead() or not spawn.is_engaged():
			continue
		if enemy.global_position.distance_to(player.global_position) < 220.0:
			enemy.set_meta(&"first_fight", spawn.is_first_fight())
			if spawn.is_first_fight() and int(_mini_tried_run.get(_floor_key(level), -1)) != _expedition_runs:
				_mini_tried_run[_floor_key(level)] = _expedition_runs
				logged.emit(&"mini_boss_try", {"flag": String(spawn.flag_id)})
			return enemy
	return null


## Health enough to start a mini-boss fight (MINI_BOSS_HEALTH of the maximum) 🧪.
## D1: the stairs are open and lead somewhere new (a floor without its lift yet, or the end of the
## demo with the Iron Key in hand): a player goes down instead of combing every room again.
func _wants_down(level: Node, player: Player) -> bool:
	var mine: FixedDungeon = level as FixedDungeon
	if mine == null or _death_streak >= CAUTION_AFTER or (_wood_trip() and level is AshForest):
		return false
	if player.get_health().current_health <= int(_style["retreat_hp"]) + 1:
		return false
	return _deepest_shortcut(level) <= mine.floor_number


func _rested(player: Player) -> bool:
	return player.get_health().current_health >= ceili(player.get_max_health() * (MINI_BOSS_HEALTH_FOREST if SceneRouter.get_current_level() is AshForest else MINI_BOSS_HEALTH))


## A first mini-boss fight is tried rested and with little in the bag (a death empties it): early
## in a run, before the gathering, like a player who banks the loot first.
func _ready_for_mini_boss(player: Player) -> bool:
	var level: Node = SceneRouter.get_current_level()
	var floor_key: int = _floor_key(level)
	if _mini_tried_run.has(floor_key) and _expedition_runs - int(_mini_tried_run[floor_key]) <= int(MINI_BOSS_RETRY_RUNS.get(style_name, 1)):
		return false
	return _rested(player) and GameState.bag.get_stacks().size() <= MINI_BOSS_BAG_STACKS


## Room of a mini-boss still waiting for its first fight, while Maren is not at full health (-1 =
## none): the bot goes in rested, like a careful player.
func _waiting_mini_boss_room(level: Node, player: Player) -> int:
	# On a careful trip (gathering on floor 1 after deaths) nobody walks in for a rematch.
	var careful: bool = level is FixedDungeon and (level as FixedDungeon).floor_number == 1 and (_death_streak >= CAUTION_AFTER or (_larder_low() and level is AbandonedMine) or (_wood_trip() and level is AshForest))
	if not level is FixedDungeon:
		return -1
	var rested: bool = _ready_for_mini_boss(player) and not careful
	# D4: with the whole game ahead a player walks around a mini-boss already beaten.
	if rested and story == null:
		return -1
	for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
		var spawn: MiniBossSpawn = node as MiniBossSpawn
		if (careful or (not rested if spawn.is_first_fight() else story != null)) and spawn.enemy != null and is_instance_valid(spawn.enemy) and not spawn.enemy.is_dead():
			return int(level.call(&"room_index_at", spawn.global_position))
	return -1


# --- mine --------------------------------------------------------------------------------------

func _mine(delta: float, level: Node) -> void:
	var player: Player = level.call(&"get_player") as Player
	if player == null or player.is_dead():
		if player != null and not _dead_now:
			_dead_now = true
			_death_streak += 1
		input.release_all()
		return
	_dead_now = false
	if _mine_time == 0.0:
		_boss_run = _boss_ready(player)
		if _boss_run:
			logged.emit(&"boss_run", {"forge": GameState.get_weapon_level(GameState.equipped_weapon.id), "food": GameState.has_food_buff()})
	_mine_time += delta
	_goal_age += delta
	var room: int = level.call(&"room_index_at", player.global_position)
	if room >= 0:
		if not _visited.has(room) and level is FixedDungeon:
			logged.emit(&"room", {"id": String((level as FixedDungeon).get_room_id(room))})
		_visited[room] = true
	var boss_room: int = (level.get(&"layout") as MineLayout).boss_room
	var arena: bool = room == boss_room and room >= 0
	if arena and not _in_arena:
		_boss_started = _boss_started or _boss_run
		boss_attempts += 1
		_boss_tried_run = _expedition_runs
		logged.emit(&"boss_enter", {"attempt": boss_attempts})
	elif not arena and _in_arena:
		logged.emit(&"boss_leave", {})
	_in_arena = arena
	var antler: Variant = level.get(&"boss")
	if arena and antler != null and is_instance_valid(antler) and not (antler as Enemy).is_dead():
		# Bosses are fought like the boss bot does.
		if _tactics == null:
			_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(input, rng, _style, style_name)
		_tactics.call(&"step", level, player, antler, delta)
		return
	var mini: Enemy = _engaged_mini_boss(level, player)
	# A first fight is fought to the end (the key is behind it); a rematch is left like any fight.
	if mini != null and (bool(mini.get_meta(&"first_fight", false)) or player.get_health().current_health > int(_style["retreat_hp"])):
		if _tactics == null:
			_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(input, rng, _style, style_name)
		_tactics.call(&"step", level, player, mini, delta)
		return
	if level is VaelRuins:
		if _tactics == null:
			_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(input, rng, _style, style_name)
		_tactics.set(&"time", float(_tactics.get(&"time")) + delta)
		if bool(_tactics.call(&"leave_marked_ground", player)):
			return
	_weapons().call(&"keep", player, delta)
	if _charge_held < 0.0 and bool(_hands().call(&"think", player, func(to: Vector2) -> void: _walk_nav(level, player, to, delta), delta)):
		return
	if _try_dodge(level, player):
		return
	if _goal_age > 0.3 or _goal.is_empty() or not _goal_valid():
		var before: Variant = _goal.get("interactable", null)
		_goal = _choose_goal(level, player, boss_room)
		_goal_age = 0.0
		var thing: Variant = _goal.get("interactable", null)
		if thing != null and thing != before and is_instance_valid(thing) and _goal.get("kind", &"") == &"use":
			logged.emit(&"goal", {"what": String((thing as Node).get_parent().name)})
	match _goal.get("kind", &""):
		&"fight", &"mine":
			_fight(level, player, _goal["node"], delta)
		&"walk":
			_release_charge(player, _goal["at"])
			_walk_nav(level, player, _goal["at"], delta)
		&"use":
			_release_charge(player, _goal["at"])
			var thing: Interactable = _goal["interactable"]
			var tries: Dictionary = _use_tries.get(thing.get_instance_id(), {"side": 0, "near": 0.0})
			_use_tries[thing.get_instance_id()] = tries
			if _focused(player) != thing and player.global_position.distance_to(_goal["at"]) < ARRIVE * 2.0:
				tries["near"] = float(tries["near"]) + delta
				if float(tries["near"]) > USE_SIDE_TIME:
					tries["near"] = 0.0
					tries["side"] = int(tries["side"]) + 1
					_goal = {}
					return
				if _goal.has("lean"):  # C4: a gate's body stops Maren short; lean into it
					input.move(thing.global_position - player.global_position)
					return
			if _focused(player) == thing:
				input.stop()
				input.tap(&"interact")
				logged.emit(&"use", {"what": String(thing.get_parent().name)})
				_wait = float(_style["ui_delay"])
				_goal = {}
				return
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
	if _goal.has("interactable") and _goal.get("kind", &"") == &"use":
		var thing: Variant = _goal["interactable"]
		return is_instance_valid(thing) and (thing as Interactable).enabled
	if not _goal.has("node"):
		return true
	var node: Variant = _goal["node"]
	if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return false
	return not (node is Enemy and (node as Enemy).is_dead())


func _choose_goal(level: Node, player: Player, boss_room: int) -> Dictionary:
	var hp: int = player.get_health().current_health
	var exit_node: Node = level.find_child("ExitLadder", true, false)
	if exit_node == null:
		exit_node = level.find_child("ExitPath", true, false)
	var ladder: Interactable = exit_node.find_child("Interactable", true, false) as Interactable
	var exit_goal: Dictionary = {"kind": &"exit", "interactable": ladder, "at": ladder.global_position}
	if _boss_run and not _in_arena and not _boss_started and not level is HearthCellar and hp <= player.get_max_health() / 2:
		_boss_run = false  # badly hurt on the way: not worth entering the boss room like this
		logged.emit(&"boss_run_abort", {"hp": hp})
	var boss_ready: bool = _boss_run and not _area_boss_defeated(level)
	if boss_ready and level is FixedDungeon and boss_room >= 0 and not _open_rooms(level).has(boss_room):
		boss_ready = false  # the boss door is still shut: its key first
	var shut_in: Node2D = _shut_in_with(level, player)
	if shut_in != null:
		return {"kind": &"fight", "node": shut_in}
	# Staying in at low health is for the fight only: once the area boss is down everybody goes home to heal.
	if hp <= int(_style["retreat_hp"]) and (not _in_arena or (_area_boss_defeated(level) and not level is HearthCellar) or not (style_name == &"poor" or _boss_nearly_dead(level))):
		# C4: stairs down close by and no lift switched on below yet: go down, switch the station on
		# in the next floor's entrance and ride it home (what a player who knows the lift does).
		if level is FixedDungeon and _deepest_shortcut(level) <= (level as FixedDungeon).floor_number:
			var mine: FixedDungeon = level as FixedDungeon
			var open: Dictionary = _walkable_rooms(mine)
			var down: Dictionary = _onward_goal(mine, player, open)
			if not down.is_empty() and (down["at"] as Vector2).distance_to(player.global_position) < (1100.0 if _visited.has(int(level.call(&"room_index_at", down["at"]))) or GameState.world.has(GameState.DEMO_KEY_FLAG) else 200.0):
				return down
			# The gate to the stairs right here (the key just won from the mini-boss): open it first.
			for link: FloorLink in mine.doorway_nodes:
				var gate: FloorGate = mine.doorway_nodes[link] as FloorGate
				if gate == null or gate.kind != FloorGate.Kind.KEY_GATE or link.b != mine.floor_data.stairs_down:
					continue
				var through: Dictionary = _gate_goal(mine, gate, open)
				if not through.is_empty() and (through["at"] as Vector2).distance_to(player.global_position) < 330.0:
					return through
		return exit_goal
	if (level as Level).in_ending():  # D2.1: she watches; what he leaves comes after it
		return {"kind": &"walk", "at": player.global_position}
	var enemy: Node2D = _nearest_enemy(level, player, boss_room, boss_ready)
	if enemy != null and (not boss_ready or _in_arena or enemy.global_position.distance_to(player.global_position) < 70.0):
		return {"kind": &"fight", "node": enemy}
	var rooms: Array = level.get(&"rooms")
	if boss_ready and boss_room >= 0 and level is HearthCellar:
		var table: Dictionary = _story_script.call(&"table_goal", self, level)
		if not table.is_empty():
			return table
	if boss_ready and boss_room >= 0:
		var arena_rect: Rect2 = rooms[boss_room]["rect"]
		return {"kind": &"walk", "at": (level as Node2D).to_global(arena_rect.get_center())}
	if level is VaelRuins:
		var wall: Dictionary = _ruins.call(&"wall_goal", self, level)
		if not wall.is_empty():
			return wall
	if _mine_time > float(_style["mine_time"]):
		return exit_goal
	var use_goal: Dictionary = _forest_use_goal(level, player, boss_room)
	if use_goal.is_empty() and level is FixedDungeon:
		use_goal = _world_goal(level as FixedDungeon, player)
	if not use_goal.is_empty():
		return use_goal
	var best: Node2D = null
	var best_d: float = INF
	var open_rooms: Dictionary = _open_rooms(level)
	for node: Node in level.find_children("*", "", true, false):
		if not (node is Pickup or node is OreVein) or node.is_queued_for_deletion() or node.has_meta(&"bot_gave_up"):
			continue
		var at: Vector2 = (node as Node2D).global_position
		if _in_room(level, at, boss_room):
			continue
		var at_room: int = level.call(&"room_index_at", at)
		if at_room >= 0 and not open_rooms.is_empty() and not open_rooms.has(at_room):
			continue  # behind a gate or a skill obstacle Maren cannot pass yet
		var d: float = at.distance_to(player.global_position)
		if node is Pickup and GameState.bag.can_add((node as Pickup).item, 1) == false:
			continue
		if d < best_d:
			best_d = d
			best = node as Node2D
	if best == null or int(level.call(&"room_index_at", best.global_position)) != int(level.call(&"room_index_at", player.global_position)):
		if _wants_down(level, player):
			var down: Dictionary = _onward_goal(level as FixedDungeon, player, open_rooms)
			if not down.is_empty():
				return down
	if best != null:
		return {"kind": &"mine", "node": best} if best is OreVein else {"kind": &"walk", "at": best.global_position, "node": best}
	var waiting_mini: int = _waiting_mini_boss_room(level, player)
	for i: int in rooms.size():
		if i == boss_room or i == waiting_mini or _visited.has(i) or not (open_rooms.has(i) if not open_rooms.is_empty() else bool(level.call(&"is_room_reachable", i))):
			continue
		if level.has_method(&"is_secret_room") and bool(level.call(&"is_secret_room", i)):
			continue
		var rect: Rect2 = rooms[i]["rect"]
		return {"kind": &"walk", "at": (level as Node2D).to_global(rect.get_center())}
	if level is FixedDungeon:
		var onward: Dictionary = _onward_goal(level as FixedDungeon, player, open_rooms)
		if not onward.is_empty():
			return onward
	return exit_goal


## D1: the doors are down: nothing else to do than fight whoever is in here.
func _shut_in_with(level: Node, player: Player) -> Node2D:
	var mine: FixedDungeon = level as FixedDungeon
	if mine == null or mine.room_lock == null or not mine.room_lock.is_locked():
		return null
	var best: Enemy = null
	for enemy: Enemy in mine.room_lock.foes_in(mine.room_lock.locked_room):
		if enemy.visible and (best == null or enemy.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = enemy
	return best


func _area_boss_defeated(level: Node) -> bool:
	if level is HearthCellar:
		return Ending.step() > 0
	if level is VaelRuins:
		return GameState.world.has(GameState.CELEBRANT_FLAG)
	return GameState.antler_defeated if level is AshForest else GameState.foreman_defeated


## Forest: light the lantern of the room Maren is in (coal in the bag), pick a berry bush close by.
func _forest_use_goal(level: Node, player: Player, boss_room: int) -> Dictionary:
	if not level is AshForest:
		return {}
	var room: int = level.call(&"room_index_at", player.global_position)
	if room >= 0 and GameState.bag.count_of(ItemDB.get_item(EMBER_COAL)) > 0:
		for lantern: Lantern in (level as AshForest).get_lanterns():
			if not lantern.is_lit and int(level.call(&"room_index_at", lantern.global_position)) == room:
				var side: int = _use_side(lantern.get_node(^"Interactable"))
				if side >= 0:
					return {"kind": &"use", "interactable": lantern.get_node(^"Interactable"), "at": lantern.global_position + USE_SIDES[side]}
	for node: Node in level.find_children("*", "", true, false):
		var bush: BerryBush = node as BerryBush
		if bush == null or bush.is_picked or _in_room(level, bush.global_position, boss_room):
			continue
		var side: int = _use_side(bush.get_node(^"Interactable"))
		if side >= 0 and bush.global_position.distance_to(player.global_position) < 140.0:
			return {"kind": &"use", "interactable": bush.get_node(^"Interactable"), "at": bush.global_position + USE_SIDES[side]}
	return {}


## The side to try next for `thing`, or -1 when every side failed this run.
func _use_side(thing: Node) -> int:
	var side: int = int((_use_tries.get(thing.get_instance_id(), {}) as Dictionary).get("side", 0))
	return side if side < USE_SIDES.size() else -1


func _boss_ready(player: Player) -> bool:
	var level: Node = SceneRouter.get_current_level()
	if level is HearthCellar:
		return (level as HearthCellar).floor_number == MineTravel.CELLAR_FLOORS and Ending.step() == 0
	if story != null and _death_streak >= CAUTION_AFTER:
		return false  # a gathering trip on floor 1 first
	if level is VaelRuins:
		if not bool(_ruins.call(&"boss_room_ready", level, ruins_runs)):
			return false
	elif level is AshForest:
		if GameState.antler_defeated or forest_runs <= FOREST_RUNS_BEFORE_BOSS:
			return false
	elif GameState.hearth_level < GameState.DEMO_END_HEARTH_LEVEL or GameState.foreman_defeated:
		return false
	if player.get_health().current_health < player.get_max_health():
		return false
	if level is AshForest and _expedition_runs - _boss_tried_run <= int(MINI_BOSS_RETRY_RUNS.get(style_name, 1)):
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
	var health: HealthComponent = (boss as Enemy).get_health()
	return health.current_health <= ceili(health.max_health * BOSS_PUSH_RATIO)


## Fixed Mine: indices of rooms Maren can walk into now. Empty means "no limit" (forest, test room).
func _open_rooms(level: Node) -> Dictionary:
	var open: Dictionary = {}
	if level is FixedDungeon:
		return _walkable_rooms(level as FixedDungeon)
	if not level.has_method(&"is_room_reachable"):
		return open
	var rooms: Array = level.get(&"rooms")
	for i: int in rooms.size():
		if bool(level.call(&"is_room_reachable", i)):
			open[i] = true
	return open


func _in_room(level: Node, at: Vector2, index: int) -> bool:
	return index >= 0 and int(level.call(&"room_index_at", at)) == index


func _nearest_enemy(level: Node, player: Player, boss_room: int, boss_ready: bool) -> Node2D:
	var best: Node2D = null
	var best_d: float = ENGAGE_RANGE
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree() or not enemy.visible:
			continue  # hidden in the Ash Fog: a player cannot see it either
		if not boss_ready and _in_room(level, enemy.global_position, boss_room):
			continue
		if enemy.has_meta(&"mini_boss") and enemy.state == Enemy.State.IDLE and not _ready_for_mini_boss(player):
			continue  # C4: a sleeping mini-boss is left alone until Maren is at full health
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
	if level is VaelRuins and bool(_ruins.call(&"handle", self, level, player, target, delta)):
		return
	var aim: Vector2 = target.global_position + Vector2(0, -6 if target is Enemy else -5)
	aim += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * float(_style["aim_error"])
	var reach: float = weapon.get_reach() * 0.85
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
		var wanted: float = weapon.charge_levels[mini(1, weapon.charge_levels.size() - 1)] + 0.05 if weapon.can_charge() else 0.0
		if _charge_held >= wanted and d <= reach * 1.2:
			_release_charge(player, aim)
		elif _charge_held > wanted + 1.0:
			_release_charge(player, aim)
		return
	# D2: finishers and specials (bot_weapons.gd).
	if target is Enemy and bool(_weapons().call(&"think", player, target)):
		return
	if d <= reach * 1.1 and _time - _last_swing >= weapon.get_first_step_time() + 0.02:
		var calm: bool = not (target is Enemy) or (target as Enemy).state in [Enemy.State.RECOVER, Enemy.State.STUNNED, Enemy.State.HURT, Enemy.State.IDLE]
		if weapon.can_charge() and target is Enemy and calm and rng.randf() < float(_style["charge"]):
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
		if enemy.moves != null:
			continue  # bot_reflex.gd answers those
		var key: int = enemy.get_instance_id()
		if enemy.state != Enemy.State.WINDUP:
			_windups.erase(key)
			continue
		var danger: float = enemy.data.attack_range + 28.0
		if enemy.data.dash_speed > 0.0:
			danger = enemy.data.dash_speed * enemy.data.dash_time + 30.0
		var from: Vector2 = enemy.global_position
		var d: float = from.distance_to(player.global_position)
		if enemy is HollowRoot:
			# C5: the root bursts in its marked circle under Maren, not at the root: roll out of the circle.
			from = (enemy as HollowRoot).get_eruption_position()
			d = from.distance_to(player.global_position)
			danger = (enemy as HollowRoot).eruption_radius + 8.0
		if d > danger:
			continue
		if not _windups.has(key):
			_windups[key] = {"seen": _time, "will": rng.randf() < float(_style["dodge"]), "done": false}
		var w: Dictionary = _windups[key]
		if w["done"] or not w["will"] or _time - float(w["seen"]) < float(_style["react"]):
			continue
		w["done"] = true
		_dodge(player, from if from != player.global_position else enemy.global_position)
		return true
	return false


## The tactics' reflexes (guard, parry, lantern, skills), shared with the boss bots.
func _hands() -> RefCounted:
	if _tactics == null:
		_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(input, rng, _style, style_name)
	return _tactics.get(&"reflex") as RefCounted


## Finishers and specials (bot_weapons.gd).
func _weapons() -> RefCounted:
	_hands()
	return _tactics.get(&"weapons") as RefCounted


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
	if _path.size() <= 1 and player.global_position.distance_to(next) < ARRIVE and player.global_position.distance_to(to) < SIGHT_STEPS:
		next = to  # the path ends just short of the goal (off the navigation mesh): the last steps by sight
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
		# Caught on the same corner again and again: walk further off, any way.
		_unstick_again = _unstick_again + 1 if player.global_position.distance_to(_unstick_at) < 12.0 else 0
		_unstick_at = player.global_position
		_unstick_left = UNSTICK_TIME
		if _unstick_again > 3:
			_unstick_left = rng.randf_range(0.4, 1.2)
			_unstick_dir = Vector2.from_angle(rng.randf() * TAU)
		_path = PackedVector2Array()
		var after: Variant = _goal.get("node", _goal.get("interactable"))
		var toward_what: String = "%s %s %s" % [_goal.get("kind", ""), (after as Node).name if is_instance_valid(after) else "", to]
		logged.emit(&"unstick", {"at": player.global_position, "goal": toward_what})
		if _unstick_again == LOST_AFTER:  # walks off and comes back to the same corner: something is out of reach
			logged.emit(&"problem", {"kind": "lost_player", "at": player.global_position, "goal": toward_what, "why": _what_holds(player)})
			if is_instance_valid(after):
				(after as Node).set_meta(&"bot_gave_up", true)
		return
	input.move(to - player.global_position)




## What could be keeping Maren in place (goes into the lost_player report).
func _what_holds(player: Node2D) -> String:
	var skills: Node = player.get_node("%Skills")
	var keys: Array[StringName] = []
	for action: StringName in CHAOS_ACTIONS:
		if Input.is_action_pressed(action):
			keys.append(action)
	if not player.can_process():
		var off: PackedStringArray = ["paused %s" % get_tree().paused]
		var node: Node = player
		while node != null:
			if node.process_mode != Node.PROCESS_MODE_INHERIT:
				off.append("%s %d" % [node.name, node.process_mode])
			node = node.get_parent()
		var open: Array = main.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return (c as Control).visible and c.get_parent() is CanvasLayer)
		return "stopped: %s, open %s" % [", ".join(off), open.map(func(c: Node) -> String: return String(c.name))]
	return "can %s, state %s, physics %s, input %s, speed %s, keys %s, busy %s" % [player.can_process(), player.get(&"state"), player.is_physics_processing(), player.is_processing_unhandled_input(),
		player.get(&"velocity"), keys, skills.call(&"is_busy") if skills != null and skills.has_method(&"is_busy") else "?"]


# --- chaos -------------------------------------------------------------------------------------

const CHAOS_ACTIONS: Array[StringName] = [&"movement_left", &"movement_right", &"movement_up", &"movement_down",
	&"interact", &"attack", &"dodge", &"inventory", &"pause", &"ui_accept", &"ui_cancel", &"ui_up", &"ui_down"]
## D7: and everything the later parts brought.
const WILD_ACTIONS: Array[StringName] = [&"special", &"guard", &"skill_1", &"skill_2", &"skill_3", &"lunch", &"swap_weapon",
	&"attack", &"attack", &"interact", &"interact", &"dodge", &"ui_left", &"ui_right"]
const WILD_WINDOWS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(800, 600), Vector2i(640, 360), Vector2i(3440, 1440), Vector2i(1280, 720)]


## Buttons chaos leaves alone: they end the run or throw the progress away (chaos is for errors, not
## for losing the save on purpose).
const CHAOS_SKIP_BUTTONS: Array[StringName] = [&"QuitButton", &"NewGameButton", &"ConfirmYes"]


## Random keys, clicks, menus, language and save + load, then a short stretch of normal play.
func _chaos_step() -> void:
	_chaos_left = rng.randf_range(0.05, 0.4)
	if rng.randf() < 0.55:
		return
	if wild and rng.randf() < 0.06:
		_disturb()
		return
	var roll: float = rng.randf()
	if roll < 0.45:
		var known: Array[StringName] = CHAOS_ACTIONS + _wild_actions() if wild else CHAOS_ACTIONS
		var action: StringName = known[rng.randi_range(0, known.size() - 1)]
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


func _wild_actions() -> Array[StringName]:
	return WILD_ACTIONS.filter(func(action: StringName) -> bool: return InputMap.has_action(action))


## D7: what happens around the game: Alt+Tab, another window size, another language, a pad that goes.
func _disturb() -> void:
	var kind: int = rng.randi_range(0, 3)
	logged.emit(&"chaos_disturb", {"kind": ["focus", "window", "language", "pad"][kind]})
	match kind:
		0:
			main.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			if rng.randf() < 0.5:
				main.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		1:
			get_tree().root.size = WILD_WINDOWS[rng.randi_range(0, WILD_WINDOWS.size() - 1)]
		2:
			SaveManager.set_locale("vi" if SaveManager.settings.locale == "en" else "en")
		3:
			InputGlyphs.using_gamepad = true
			Input.joy_connection_changed.emit(0, false)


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


## A button in a scrolled list that is out of view: scroll to it (as with the mouse wheel) and
## return false; the click comes on a later frame, once the list has moved.
func _scrolled_into_view(control: Control) -> bool:
	if with_pad:  # the list follows the focus by itself
		return true
	var parent: Node = control.get_parent()
	while parent != null and not parent is ScrollContainer:
		parent = parent.get_parent()
	if parent == null:
		return true
	# The middle is what gets clicked; the list may be cut well inside the window.
	if (parent as ScrollContainer).get_global_rect().has_point(control.get_global_rect().get_center()):
		return true
	(parent as ScrollContainer).ensure_control_visible(control)
	return false


func _click(control: Control) -> void:
	if control == null:
		return
	input.click(control)
	_wait = maxf(_wait, float(_style["ui_delay"]))
