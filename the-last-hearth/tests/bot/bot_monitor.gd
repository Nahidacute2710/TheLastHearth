extends Node
## B2: watches a bot game and reports problems and pace metrics as log events. It only reads the
## game, except the daily save check, which loads the save it just read (like Continue does) and
## checks nothing changed.
## Problems (event "problem", field "kind"): error, stuck_player, day_stalled, ui_open_too_long,
## in_wall, out_of_map, enemy_cannot_reach, negative_gold, bad_stack, hud_mismatch, items_lost,
## items_appeared, raw_key, save_mismatch, load_mismatch, slow_frame, boss_bar_hidden_in_arena, boss_fight_stalled.
## Metrics: hurt (damage + room), kill (enemy type + seconds), run (mine run summary).

signal logged(kind: StringName, data: Dictionary)

const BotLogger: GDScript = preload("res://tests/bot/bot_logger.gd")
const STUCK_PLAYER_TIME: float = 20.0
const DAY_STALLED_TIME: float = 600.0
## The Ruins and (D2) the four forest floors are walked in one long trip.
const DAY_STALLED_TIME_RUINS: float = 1200.0
const UI_OPEN_TIME: float = 90.0
const ENEMY_STUCK_TIME: float = 8.0
const SLOW_FRAME_MS: float = 50.0
const BOSS_STALLED_TIME: float = 300.0
const CHECK_EVERY: float = 0.25
const ENGAGED: Array[int] = [Enemy.State.CHASE, Enemy.State.WINDUP, Enemy.State.ATTACK, Enemy.State.RECOVER]
const PANELS: Array[StringName] = [&"WeaponPanel", &"HearthPanel", &"ForgePanel", &"CookPanel", &"InventoryPanel", &"DialogueBox"]

var main: Node = null
var bot: Node = null
var errors: Logger = null
## Counts per problem kind (also the totals in the finish line).
var problem_counts: Dictionary = {}
var worst_frame_ms: float = 0.0

var _time: float = 0.0
## Like _time but stops while the tree is paused (menus, panels): enemies do not move then (BUG-010).
var _game_time: float = 0.0
var _check_left: float = 0.0
var _last_usec: int = 0
var _skip_frames: int = 5
var _level_instance: int = 0
var _last_hit: String = "?"
var _last_move: String = ""
var _last_phase: int = 0
var _level_id: StringName = &""
var _player_anchor: Vector2 = Vector2.INF
var _player_anchor_time: float = 0.0
var _day: int = -1
var _last_play_time: float = 0.0
var _day_since: float = 0.0
var _ui_open_since: Dictionary = {}
var _reported: Dictionary = {}
var _enemies: Dictionary = {}
var _hp: int = -1
var _died_this_run: bool = false
var _run: Dictionary = {}
var _stash_at_departure: Dictionary = {}
var _bag_last: Dictionary = {}
var _staff_mornings: int = 0
var _pending_arrival_check: int = -1
## The main menu opened during this mine run (chaos: back to menu loses the run, then Continue).
var _menu_seen: bool = false
## D7: seconds until the memory is measured, a little after every arrival at home.
var _measure_in: float = 0.0
var _loaded_day: int = -1
var _raw_key: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9]+(_[A-Z0-9]+)+$")
var _boss_since: float = -1.0
var _boss_snapshot_left: float = 0.0


## Always at the same place and moment, so that numbers of different days can be compared (tools/memory_trend.py).
func _measure_memory() -> void:
	logged.emit(&"memory", {
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "folk": get_tree().get_nodes_in_group(&"hall_people").size()})


func setup(main_node: Node, bot_node: Node) -> void:
	main = main_node
	bot = bot_node
	process_mode = Node.PROCESS_MODE_ALWAYS
	errors = BotLogger.new() as Logger
	OS.add_logger(errors)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_died.connect(func() -> void: _died_this_run = true)
	# Connected after SaveManager, so this runs right after the autosave wrote the file.
	# The save itself is made at the end of the frame (TECH-015).
	EventBus.autosave_requested.connect(_check_save_round_trip, CONNECT_DEFERRED)
	EventBus.boss_fight_ended.connect(_on_boss_fight_ended)


func stop() -> void:
	if errors != null:
		OS.remove_logger(errors)
		_drain_errors()
		errors = null


func _process(delta: float) -> void:
	_drain_errors()
	var now: int = Time.get_ticks_usec()
	if _last_usec > 0 and _skip_frames <= 0:
		var ms: float = (now - _last_usec) / 1000.0
		worst_frame_ms = maxf(worst_frame_ms, ms)
		if ms > SLOW_FRAME_MS:
			_problem(&"slow_frame", {"ms": snappedf(ms, 0.1), "level": _level_id, "enemies": get_tree().get_nodes_in_group(&"enemies").size()}, "")
	_skip_frames -= 1
	_last_usec = now
	_time += delta
	if not get_tree().paused:
		_game_time += delta
	if (main.find_child("MainMenu", true, false) as Control).visible:
		_menu_seen = true
	var level: Node = SceneRouter.get_current_level()
	if level == null or SceneRouter.is_transitioning():
		_skip_frames = 12  # building a level happens behind the fade; not a gameplay hitch
		return
	if level.get_instance_id() != _level_instance:
		_on_level_entered(level)
	_track_enemies(level)
	if _measure_in > 0.0:
		_measure_in -= delta
		if _measure_in <= 0.0 and _level_id == &"tavern":
			_measure_memory()
	if _pending_arrival_check >= 0:
		_pending_arrival_check -= 1
		if _pending_arrival_check < 0:
			_check_arrival()
	if SceneRouter.is_expedition(_level_id):
		_bag_last = _carried()
		if _level_id == SceneRouter.CELLAR:
			_stash_at_departure = _totals(GameState.stash)  # D7: a guest of ash is given a dish from the shelf
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_EVERY
	_check_stuck(level)
	_check_ui()
	_check_bounds(level)
	_check_invariants()
	_check_boss(level)
	_check_texts()


## D6.1: a text with no translation shows its key (the demo is exported without the later texts).
func _check_texts() -> void:
	for node: Node in main.find_children("*", "Label", true, false) + main.find_children("*", "Button", true, false):
		var item: Control = node as Control
		if not item.is_visible_in_tree():
			continue
		var shown: String = item.atr(String(item.get(&"text")))
		if _raw_key.search(shown) != null:
			_problem(&"raw_key", {"text": shown.left(60), "at": item.name}, "raw " + shown)


func _drain_errors() -> void:
	if errors == null:
		return
	for message: String in errors.call(&"take"):
		_problem(&"error", {"message": message}, message)


# --- levels and runs ---------------------------------------------------------------------------

func _on_level_entered(level: Node) -> void:
	var previous: StringName = _level_id
	_level_instance = level.get_instance_id()
	_level_id = SceneRouter.current_level_id
	_enemies.clear()
	_player_anchor = Vector2.INF
	_skip_frames = 5
	_last_hit = "?"
	var hurt_player: Node = level.call(&"get_player") if level.has_method(&"get_player") else null
	if hurt_player != null and hurt_player.has_node(^"%Hurtbox"):
		(hurt_player.get_node(^"%Hurtbox") as HurtboxComponent).hurt.connect(_on_player_hurt)
	if SceneRouter.is_expedition(previous) and not _run.is_empty():
		_end_run()
	if SceneRouter.is_expedition(_level_id):
		_died_this_run = false
		_menu_seen = false
		_stash_at_departure = _totals(GameState.stash)
		_bag_last = _carried()
		_staff_mornings = GameState.staff.mornings
		_run = {"start": _time, "damage": 0, "kills": 0, "rooms": {}, "hp_start": _player_hp(level), "area": String(_level_id)}
	elif _level_id == SceneRouter.TAVERN and SceneRouter.is_expedition(previous) and not _menu_seen:
		_pending_arrival_check = 2
		_measure_in = 3.0


func _end_run() -> void:
	logged.emit(&"run", {"seconds": snappedf(_time - float(_run["start"]), 0.1), "died": _died_this_run,
		"damage": _run["damage"], "kills": _run["kills"], "rooms": (_run["rooms"] as Dictionary).size(), "area": _run.get("area", "dungeon"),
		"home": _level_id == SceneRouter.TAVERN})
	_run = {}


## Back from the mine: the bag went to the stash (or stayed in the bag when the stash was full).
## After a death only quest items survive.
func _check_arrival() -> void:
	var stash: Dictionary = _totals(GameState.stash)
	var bag: Dictionary = _carried()
	var ids: Dictionary = {}
	for source: Dictionary in [stash, bag, _stash_at_departure, _bag_last]:
		for id: Variant in source:
			ids[id] = true
	# Staff morning work (cook, porter) changed the stash overnight: count it as expected.
	var staff_delta: Dictionary = {}
	if GameState.staff.mornings != _staff_mornings:
		for id: StringName in GameState.staff.last_stash_delta:
			staff_delta[String(id)] = GameState.staff.last_stash_delta[id]
			ids[String(id)] = true
	for id: Variant in ids:
		var before: int = int(_stash_at_departure.get(id, 0)) + int(staff_delta.get(id, 0))
		var carried: int = int(_bag_last.get(id, 0))
		var now: int = int(stash.get(id, 0)) + int(bag.get(id, 0))
		var item: ItemData = ItemDB.get_item(StringName(id))
		var expected: int = before + carried
		if _died_this_run and item != null and not item.is_quest_item:
			expected = before
		# Hearth 7: the morning after a run, warm inn rooms burn 1 Ash Wood each from the stash.
		if item == GameState.HEARTH_TABLE.wood_item and GameState.HEARTH_TABLE.has_warm_rooms(GameState.hearth_level):
			expected = maxi(now, expected - GameState.inn.room_count()) if now < expected else expected
		# BUG-022: a free bowl may wait in the stash on a morning with nothing to cook.
		if item != null and item.id == ThinSoup.SOUP and now == expected + 1:
			expected = now
		if now < expected:
			_problem(&"items_lost", {"item": id, "expected": expected, "now": now, "died": _died_this_run}, "items_lost %s" % id)
		elif now > expected:
			_problem(&"items_appeared", {"item": id, "expected": expected, "now": now, "died": _died_this_run}, "items_appeared %s" % id)


# --- checks ------------------------------------------------------------------------------------

func _check_stuck(level: Node) -> void:
	# A load (Continue, CHAOS save/load round trip) rewinds the play clock to the save: the day
	# restarts there, so the stall timer restarts too (C3: long fixed-mine trips are often undone).
	var rewound: bool = GameState.play_time < _last_play_time - 1.0
	_last_play_time = GameState.play_time
	if GameState.day != _day or rewound:
		_day = GameState.day
		_day_since = _time
	elif _time - _day_since > (DAY_STALLED_TIME_RUINS if _level_id in ["ruins", "forest", "dungeon", "cellar"] else DAY_STALLED_TIME):
		_problem(&"day_stalled", {"day": _day, "seconds": int(_time - _day_since)}, "day_stalled %d" % _day)
	var player: Node2D = level.call(&"get_player")
	if player == null or get_tree().paused or _any_ui_open():
		_player_anchor = Vector2.INF
		return
	if _player_anchor == Vector2.INF or player.global_position.distance_to(_player_anchor) > 4.0:
		_player_anchor = player.global_position
		_player_anchor_time = _time
	elif _time - _player_anchor_time > STUCK_PLAYER_TIME and not (player as Player).is_dead():
		var goal: Dictionary = bot.get(&"_goal") if bot != null else {}
		var target: Variant = goal.get("node", goal.get("interactable", null))
		_problem(&"stuck_player", {"at": player.global_position, "level": _level_id, "seconds": int(_time - _player_anchor_time),
			"goal": String(goal.get("kind", "")), "target": String((target as Node).name) + " " + str((target as Node2D).global_position) if is_instance_valid(target) and target is Node2D else ""},
			"stuck_player %s %d" % [_level_id, int(player.global_position.x / 32.0) * 1000 + int(player.global_position.y / 32.0)])
		_player_anchor_time = _time


func _check_ui() -> void:
	for panel_name: StringName in PANELS:
		var panel: Node = main.find_child(String(panel_name), true, false)
		if panel != null and panel.call(&"is_open"):
			if not _ui_open_since.has(panel_name):
				_ui_open_since[panel_name] = _time
			elif _time - float(_ui_open_since[panel_name]) > UI_OPEN_TIME:
				_problem(&"ui_open_too_long", {"ui": panel_name}, "ui %s %d" % [panel_name, int(_ui_open_since[panel_name])])
		else:
			_ui_open_since.erase(panel_name)


func _any_ui_open() -> bool:
	return not _ui_open_since.is_empty()


func _check_bounds(level: Node) -> void:
	var walls: TileMapLayer = level.find_child("Walls", true, false) as TileMapLayer
	var floor_layer: TileMapLayer = level.find_child("Floor", true, false) as TileMapLayer
	if walls == null or floor_layer == null:
		return
	var bodies: Array[Node2D] = []
	var player: Node2D = level.call(&"get_player")
	if player != null:
		bodies.append(player)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		# D2: the Alpha runs in and out of the trees on purpose.
		if node is AshAlpha and (node as AshAlpha).is_away():
			continue
		if node is Enemy and not (node as Enemy).is_dead():
			bodies.append(node as Node2D)
	var used: Rect2i = floor_layer.get_used_rect()
	for body: Node2D in bodies:
		var who: String = "player" if body is Player else String((body as Enemy).data.id)
		var cell: Vector2i = floor_layer.local_to_map(floor_layer.to_local(body.global_position))
		if not used.grow(1).has_point(cell):
			_problem(&"out_of_map", {"who": who, "at": body.global_position, "level": _level_id}, "oom %d" % body.get_instance_id())
			continue
		# The body's own collision shape sits a few px above its feet; a body flush against a wall
		# below has its feet on the wall row but its shape on the floor.
		var centre: Vector2 = _body_shape_centre(body)
		var wall_cell: Vector2i = walls.local_to_map(walls.to_local(centre))
		if walls.get_cell_source_id(wall_cell) != -1:
			_problem(&"in_wall", {"who": who, "at": body.global_position, "level": _level_id}, "wall %d" % body.get_instance_id())


## Centre of the body's own collision shape (the direct CollisionShape2D child, whatever its name:
## the player's is "CollisionShape2D", enemies' are "BodyShape"); the feet if it has none (BUG-009).
static func _body_shape_centre(body: Node2D) -> Vector2:
	for child: Node in body.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).global_position
	return body.global_position


## A boss fight that goes on for minutes (nobody can hurt anybody) is a soft lock. Every 5 s of a
## fight, a snapshot of both positions goes to the log for the repro.
func _check_boss(level: Node) -> void:
	var boss: Variant = level.get(&"boss")
	if boss == null or not is_instance_valid(boss) or (boss as Enemy).is_dead() or not (boss as BossEnemy).is_engaged():
		_boss_since = -1.0
		return
	var foreman: BossEnemy = boss
	var player: Node2D = level.call(&"get_player")
	if _boss_since < 0.0:
		_boss_since = _time
		_boss_snapshot_left = 0.0
	_boss_snapshot_left -= CHECK_EVERY
	if _boss_snapshot_left <= 0.0 and player != null:
		_boss_snapshot_left = 5.0
		logged.emit(&"boss_snapshot", {"boss": foreman.global_position, "state": Enemy.State.keys()[foreman.state],
			"boss_hp": foreman.get_health().current_health, "player": player.global_position})
	if _time - _boss_since > BOSS_STALLED_TIME:
		_problem(&"boss_fight_stalled", {"boss": foreman.global_position, "state": Enemy.State.keys()[foreman.state],
			"boss_hp": foreman.get_health().current_health, "player": player.global_position if player != null else Vector2.ZERO}, "boss_stalled %d" % _level_instance)


func _check_invariants() -> void:
	if GameState.gold < 0:
		_problem(&"negative_gold", {"gold": GameState.gold}, "negative_gold")
	for inventory_name: String in ["bag", "stash"]:
		for stack: ItemStack in (GameState.get(inventory_name) as Inventory).get_stacks():
			if stack.count <= 0 or stack.item == null:
				_problem(&"bad_stack", {"where": inventory_name, "count": stack.count}, "bad_stack " + inventory_name)
	var display: Node = main.find_child("DayGoldDisplay", true, false)
	if display != null and display.is_visible_in_tree():
		if display.call(&"get_gold_text") != tr(&"HUD_GOLD") % GameState.gold:
			_problem(&"hud_mismatch", {"what": "gold", "hud": display.call(&"get_gold_text"), "gold": GameState.gold}, "hud gold %d" % GameState.gold)
		if display.call(&"get_day_text") != tr(&"HUD_DAY") % GameState.day:
			_problem(&"hud_mismatch", {"what": "day", "hud": display.call(&"get_day_text"), "day": GameState.day}, "hud day %d" % GameState.day)


## After every autosave the file must hold exactly the live state. Once a day (at the end of the
## frame, outside the code that saved) the save is also loaded back and must give the same state.
func _check_save_round_trip() -> void:
	if SceneRouter.current_level_id != SceneRouter.TAVERN or not SaveManager.has_save_file():
		return
	if _compare_save_with_live() and GameState.day != _loaded_day:
		_loaded_day = GameState.day
		_load_round_trip.call_deferred()


## True when the save file holds exactly the live state; otherwise logs the difference when `report`.
func _compare_save_with_live(report: bool = true) -> bool:
	var live: Variant = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	var read: Dictionary = SaveManager.read_save()
	if int(read["result"]) != SaveManager.LoadResult.OK:
		if not report:
			return false
		_problem(&"save_mismatch", {"day": GameState.day, "result": read["result"]}, "save_unreadable %d" % GameState.day)
		return false
	var saved: Variant = JSON.parse_string(JSON.stringify(read["data"]["game_state"]))
	var diff: String = _first_difference(saved, live, "")
	if diff != "":
		if report:
			_problem(&"save_mismatch", {"day": GameState.day, "diff": diff}, "save_mismatch %s" % diff.get_slice(":", 0))
		return false
	return true


func _load_round_trip() -> void:
	if SceneRouter.current_level_id != SceneRouter.TAVERN or not _compare_save_with_live(false):
		return
	var live: Variant = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	GameState.from_dict(SaveManager.read_save()["data"]["game_state"] as Dictionary)
	var reloaded: Variant = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	var diff: String = _first_difference(reloaded, live, "")
	if diff != "":
		_problem(&"load_mismatch", {"day": GameState.day, "diff": diff}, "load_mismatch %d" % GameState.day)
	else:
		logged.emit(&"save_ok", {})


static func _first_difference(a: Variant, b: Variant, path: String) -> String:
	if a is Dictionary and b is Dictionary:
		for key: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			if not (a as Dictionary).has(key) or not (b as Dictionary).has(key):
				return "%s/%s missing" % [path, key]
			var inner: String = _first_difference(a[key], b[key], "%s/%s" % [path, key])
			if inner != "":
				return inner
		return ""
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return "%s size %d vs %d" % [path, (a as Array).size(), (b as Array).size()]
		for i: int in (a as Array).size():
			var inner: String = _first_difference(a[i], b[i], "%s[%d]" % [path, i])
			if inner != "":
				return inner
		return ""
	if path == "/play_time" and (a is float or a is int) and (b is float or b is int) and absf(float(a) - float(b)) < 5.0:
		return ""  # the clock keeps running for the few frames between the autosave and this check
	if a != b:
		return "%s: %s vs %s" % [path, str(a), str(b)]
	return ""


## The boss bar hides while the player is still inside the boss room (the boss lost sight for a moment).
func _on_boss_fight_ended(defeated: bool) -> void:
	var level: Node = SceneRouter.get_current_level()
	if defeated or level == null or not level.has_method(&"room_index_at"):
		return
	var player: Node2D = level.call(&"get_player")
	if player == null or (player as Player).is_dead():
		return
	# The boss's own arena (the room's floor; the doorway is outside it, so walking out ends the fight).
	var boss: Variant = level.get(&"boss")
	if boss != null and is_instance_valid(boss) and (boss as BossEnemy).arena.has_point(player.global_position):
		_problem(&"boss_bar_hidden_in_arena", {"at": player.global_position}, "boss_bar %d" % _level_instance)


# --- metrics -----------------------------------------------------------------------------------

## What hit the player last (enemy id, and the boss's attack), for the damage-by-source metric.
func _on_player_hurt(_damage: int, _knockback: Vector2, source: Node2D) -> void:
	_last_hit = "?"
	_last_move = ""
	_last_phase = 0
	if source == null or not is_instance_valid(source):
		return
	_last_hit = String(source.name)
	if _last_hit.begins_with("@") and source.get_script() != null:
		_last_hit = (source.get_script() as Script).resource_path.get_file().get_basename()
	if source is HollowForeman:
		_last_hit = "boss_" + String((source as HollowForeman).get_move())
	elif source.get(&"data") is EnemyData:
		_last_hit = String((source.get(&"data") as EnemyData).id)
	# D5: which move and which phase of a boss hurt her.
	var striker: Node = source.get(&"attacker") as Node if source.get(&"attacker") != null else source
	if striker is Enemy:
		var enemy: Enemy = striker as Enemy
		if enemy.moves != null and enemy.moves.current != null:
			_last_move = String(enemy.moves.current.id)
		var rage: MiniBossRage = enemy.get(&"rage") as MiniBossRage
		_last_phase = rage.phase if rage != null else 0


func _on_health_changed(current: int, _maximum: int) -> void:
	if _hp >= 0 and current < _hp and SceneRouter.is_expedition(_level_id) and not _run.is_empty():
		var level: Node = SceneRouter.get_current_level()
		var player: Node2D = level.call(&"get_player") if level != null else null
		var room: String = "?"
		if player != null and level.has_method(&"room_index_at"):
			var index: int = level.call(&"room_index_at", player.global_position)
			if index >= 0:
				room = String((level.get(&"rooms") as Array)[index]["id"])
		_run["damage"] = int(_run["damage"]) + _hp - current
		(_run["rooms"] as Dictionary)[room] = true
		logged.emit(&"hurt", {"amount": _hp - current, "room": room, "by": _last_hit, "left": current, "move": _last_move, "phase": _last_phase})
		_last_hit = "?"
	_hp = current


func _player_hp(level: Node) -> int:
	var player: Node = level.call(&"get_player")
	return (player as Player).get_health().current_health if player != null else -1


## Kill time: from the first frame an enemy fights (chase, wind-up, attack) to its death.
## The boss is measured as a whole fight from its log events instead.
func _track_enemies(level: Node) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null:
			continue
		var key: int = enemy.get_instance_id()
		if not _enemies.has(key):
			_enemies[key] = {"node": enemy, "type": String(enemy.data.id), "engaged": -1.0, "anchor": enemy.global_position, "anchor_time": _game_time}
		var info: Dictionary = _enemies[key]
		if float(info["engaged"]) < 0.0 and int(enemy.state) in ENGAGED:
			info["engaged"] = _game_time
		if enemy.state == Enemy.State.CHASE and not (enemy is HollowThrower or enemy is LesserScribe or enemy is DriftLantern or enemy is WatchingStatue or enemy is NameScribe):  # they keep their distance or stand still
			var player: Node2D = level.call(&"get_player")
			if enemy.global_position.distance_to(info["anchor"]) > 4.0 or player == null:
				info["anchor"] = enemy.global_position
				info["anchor_time"] = _game_time
			elif _game_time - float(info["anchor_time"]) > ENEMY_STUCK_TIME and enemy.global_position.distance_to(player.global_position) > enemy.data.attack_range + 12.0:
				_problem(&"enemy_cannot_reach", {"who": info["type"], "at": enemy.global_position, "player": player.global_position}, "reach %d" % key)
				info["anchor_time"] = _game_time
		else:
			info["anchor"] = enemy.global_position
			info["anchor_time"] = _game_time
	for key: int in _enemies.keys():
		var info: Dictionary = _enemies[key]
		var alive: bool = is_instance_valid(info["node"]) and not (info["node"] as Enemy).is_dead()
		if alive:
			continue
		if float(info["engaged"]) >= 0.0 and not info["type"] in ["hollow_foreman", "ash_antler", "hollow_celebrant"]:
			logged.emit(&"kill", {"enemy": info["type"], "seconds": snappedf(_game_time - float(info["engaged"]), 0.01)})
			if not _run.is_empty():
				_run["kills"] = int(_run["kills"]) + 1
		_enemies.erase(key)


# --- helpers -----------------------------------------------------------------------------------

## Logs a problem once per `key` ("" = always).
func _problem(kind: StringName, data: Dictionary, key: String) -> void:
	problem_counts[kind] = int(problem_counts.get(kind, 0)) + 1
	if key != "":
		if _reported.has(key):
			return
		_reported[key] = true
	var entry: Dictionary = data.duplicate()
	entry["kind"] = kind
	logged.emit(&"problem", entry)


## D1: the bag and the lunch box (dishes not eaten come home too).
func _carried() -> Dictionary:
	var totals: Dictionary = _totals(GameState.bag)
	for dish: ItemData in GameState.lunchbox:
		totals[String(dish.id)] = int(totals.get(String(dish.id), 0)) + 1
	return totals


static func _totals(inventory: Inventory) -> Dictionary:
	var totals: Dictionary = {}
	for stack: ItemStack in inventory.get_stacks():
		totals[String(stack.item.id)] = int(totals.get(String(stack.item.id), 0)) + stack.count
	return totals
