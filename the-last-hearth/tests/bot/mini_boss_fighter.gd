extends Node
## Mini-boss bot (C3 playtest, owner 2026-12-12): fights one mini-boss (Mine or, C5.2, Ash Forest)
## or the Ash Antler (target=antler) with simulated input
## (move / aim / attack / special / dodge), several tries, and reports wins, fight time and loop
## windows. Started by tests/bot/boss_bot.gd with `target=overseer|demolisher|brood|alpha|snuffer|elder|mother|antler|captain|bakers|scribe|librarian|torchbearer|celebrant|breath`. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=overseer style=normal seed=1 tries=3
## Setup shortcut per try (like Ctrl+F3 for the Foreman): enter the mini-boss's floor, stand in its
## room, other enemies of the floor removed. Loadout = what a player has by then (TARGETS).
## Policy: tests/bot/bot_mini_tactics.gd (shared with the playtest bot, C4).
## Prints one line "BOSS_BOT {json}" (same shape as the Foreman bot, phases = 1/2 of the mini-boss).

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
## floor, room, hearth level, forge level of the pickaxe.
const TARGETS: Dictionary = {
	"overseer": {"floor": 1, "room": &"1-10", "hearth": 1, "forge": 0},
	"demolisher": {"floor": 2, "room": &"2-11", "hearth": 2, "forge": 0},
	"brood": {"floor": 3, "room": &"3-06", "hearth": 3, "forge": 1},
	"foreman": {"floor": 3, "room": &"3-12", "hearth": 4, "forge": 1, "boss": true},
	# C5.2: the forest opens after the Foreman (hearth 4–5 by then).
	"alpha": {"forest": true, "floor": 1, "room": &"R1-10", "hearth": 4, "forge": 1},
	"snuffer": {"forest": true, "floor": 2, "room": &"R2-10", "hearth": 5, "forge": 1},
	"elder": {"forest": true, "floor": 3, "room": &"R3-10", "hearth": 5, "forge": 2},
	"mother": {"forest": true, "floor": 4, "room": &"R4-06", "hearth": 5, "forge": 2},
	"antler": {"forest": true, "floor": 4, "room": &"R4-12", "hearth": 5, "forge": 2, "boss": true},
	# C6, D3: the Ruins open after the Antler at hearth 7. By then she carries two weapons.
	"captain": {"ruins": true, "floor": 1, "room": &"V1-12", "hearth": 7, "forge": 3},
	"bakers": {"ruins": true, "floor": 2, "room": &"V2-12", "hearth": 7, "forge": 3},
	"scribe": {"ruins": true, "floor": 3, "room": &"V3-14", "hearth": 7, "forge": 3},
	"librarian": {"ruins": true, "floor": 4, "room": &"V4-12", "hearth": 7, "forge": 3},
	"torchbearer": {"ruins": true, "floor": 5, "room": &"V5-06", "hearth": 7, "forge": 3},
	"celebrant": {"ruins": true, "floor": 5, "room": &"V5-13", "hearth": 7, "forge": 3, "boss": true},
	# D4: the Cellar opens at hearth 8. saved=<0-12> sets how many people call from upstairs.
	"breath": {"cellar": true, "floor": 2, "room": &"H2-08", "hearth": 8, "forge": 3, "boss": true},
}

var args: Dictionary = {"seed": "1", "style": "normal", "tries": "3", "minutes": "20", "verbose": "0", "target": "overseer", "weapon": "rusty_pickaxe"}
var result: Dictionary = {}
var finished: bool = false
var exit_code: int = 0

var _input: RefCounted = null
var _errors: Object = null
var _error_lines: PackedStringArray = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _style: Dictionary = {}
var _style_name: StringName = &"normal"
var _target: Dictionary = {}
var _time: float = 0.0
var _done: bool = false
var _wait: float = 0.5
var _try: int = -1
var _entering: float = -1.0
var _in_fight: bool = false
var _fight_started: float = -1.0
var _player_died: bool = false
var _won: bool = false
var _spawn: Node = null
var _boss: Enemy = null
var _boss_low: float = 1.0
var _phase_max: int = 1
var _tries_log: Array[Dictionary] = []
var _windows: Dictionary = {}  # phase -> [success, fail]
var _damage_taken: int = 0
## D2: phase -> times the crack broke, and seconds each phase lasted.
var _shatters: Dictionary = {}
var _phase_time: Dictionary = {}
var _last_health: int = -1
var _hurt_by: Dictionary = {}
var _tactics: RefCounted = null
var _stall_hp: int = -1
var _stall_since: float = 0.0
var _antler_loop_watch: bool = false
var _antler_loop: Object = null


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	_target = TARGETS.get(String(args["target"]), TARGETS["overseer"])
	_style_name = StringName(args["style"])
	var styles: Dictionary = (load("res://tests/bot/bot_player.gd") as GDScript).get_script_constant_map()["STYLES"]
	_style = styles.get(_style_name, styles[&"normal"])
	_rng.seed = int(args["seed"]) * 7919 + hash(String(_style_name)) + hash(String(args["target"]))
	seed(_rng.seed)
	process_mode = Node.PROCESS_MODE_ALWAYS  # a panel opened by mistake is closed again
	_input = BotInput.new(get_tree())
	_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(_input, _rng, _style, _style_name)
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.player_died.connect(func() -> void: _player_died = true)
	if int(_target["hearth"]) > 7:
		GameState.unlock_area(GameState.FOREST_AREA, false)
		GameState.unlock_area(GameState.RUINS_AREA, false)
		GameState.world.set_flag(&"root_coal_shard")
	while GameState.hearth_level < int(_target["hearth"]) and GameState.kindle_hearth(true):
		pass
	var weapon: Resource = load("res://data/items/%s.tres" % args["weapon"])
	GameState.equip_weapon(weapon)
	for i: int in int(args.get("forge", str(_target["forge"]))):
		GameState.upgrade_weapon(weapon, true)
	if _target.get("ruins", false):
		var other: WeaponData = load("res://data/items/%s.tres" % ("kitchen_cleaver" if args["weapon"] != "kitchen_cleaver" else "rusty_pickaxe"))
		if not GameState.owned_weapons.has(other.id):
			GameState.owned_weapons.append(other.id)
		GameState.second_weapon = other


func _process(delta: float) -> void:
	if _input == null or _done:
		return
	if get_tree().paused:
		# C5.3: a first kill that gives a Memory Fragment opens the Memory Book (game paused): close it.
		var book: Node = get_tree().root.find_child("MemoryBookPanel", true, false)
		if book != null and book.has_method(&"is_open") and bool(book.call(&"is_open")):
			_input.call(&"tap", &"ui_cancel")
			_input.call(&"tick")
		return
	_time += delta
	_input.call(&"tick")
	_error_lines.append_array(_errors.call(&"take"))
	if _time > float(args["minutes"]) * 60.0:
		_end_try("timeout")
		_finish()
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if get_tree().paused and SceneRouter.get(&"current_level_id") != &"":
		for panel: Node in get_tree().root.find_children("*", "Control", true, false):
			if panel.process_mode == Node.PROCESS_MODE_WHEN_PAUSED and (panel as Control).is_visible_in_tree():
				_log("closes %s" % panel.name)
		_input.call(&"tap", &"ui_cancel")
		_wait = 0.4
		return
	var level: Node = SceneRouter.call(&"get_current_level")
	if level == null:
		return
	if not _is_target_level(level):
		if _in_fight:
			_end_try("died" if _player_died else "left")
			_wait = 2.0  # back in the tavern: let the scene settle
			return
		if _entering >= 0.0:
			if _time - _entering > 12.0:
				_error_lines.append("could not enter floor %d" % int(_target["floor"]))
				_finish()
			return  # on the way down
		if _won or _try + 1 >= int(args["tries"]):
			_finish()
			return
		_begin_try()
		return
	if not _in_fight:
		if _entering < 0.0 or _time - _entering < 1.0:
			return
		_enter_fight(level)
		return
	_play(level, delta)


func _begin_try() -> void:
	_try += 1
	_log("begin_try %d" % (_try + 1))
	_player_died = false
	_input.call(&"release_all")
	if _style_name == &"poor":
		GameState.call(&"_set_food_buff", load("res://data/items/mushroom_stew.tres"))
	# D2: what a player carries down by then.
	GameState.lunchbox = [load("res://data/items/mushroom_stew.tres"), load("res://data/items/mushroom_stew.tres")] as Array[ItemData]
	if bool(_target.get("ruins", false)):
		GameState.unlock_area(GameState.RUINS_AREA, false)
		MineTravel.next_ruins_floor = int(_target["floor"])
		(load("res://scenes/dungeon/ruins.gd") as GDScript).set(&"start_at_boss_gate", bool(_target.get("boss", false)))
		SceneRouter.call(&"go_to", &"ruins", &"entrance")
	elif bool(_target.get("cellar", false)):
		for i: int in int(args.get("saved", "6")):
			GameState.world.set_flag(StringName("worker_%s" % WorkerDb.IDS[i]))
		MineTravel.next_cellar_floor = int(_target["floor"])
		(load("res://scenes/dungeon/hearth_cellar.gd") as GDScript).set(&"start_at_boss_gate", true)
		SceneRouter.call(&"go_to", &"cellar", &"entrance")
	elif bool(_target.get("forest", false)):
		GameState.unlock_area(GameState.FOREST_AREA, false)
		MineTravel.next_forest_floor = int(_target["floor"])
		(load("res://scenes/dungeon/ash_forest.gd") as GDScript).set(&"start_at_boss_gate", bool(_target.get("boss", false)))
		SceneRouter.call(&"go_to", &"forest", &"entrance")
	else:
		MineTravel.next_floor = int(_target["floor"])
		(load("res://scenes/dungeon/abandoned_mine.gd") as GDScript).set(&"start_at_boss_gate", bool(_target.get("boss", false)))
		SceneRouter.call(&"go_to", &"dungeon", &"entrance")
	_entering = _time


func _is_target_level(level: Node) -> bool:
	if bool(_target.get("ruins", false)):
		return level is VaelRuins
	if bool(_target.get("cellar", false)):
		return level is HearthCellar and not _player_died
	return level is AshForest if bool(_target.get("forest", false)) else level is AbandonedMine


## Setup shortcut: stand in the mini-boss's room, the rest of the floor emptied.
func _enter_fight(level: Node) -> void:
	_spawn = null
	_boss = null
	if bool(_target.get("boss", false)):
		_boss = level.get(&"boss") as Enemy
	else:
		for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
			_spawn = node
		if _spawn != null:
			_boss = _spawn.get(&"enemy")
	if _boss == null:
		_error_lines.append("no %s on floor %d" % [args["target"], int(_target["floor"])])
		_finish()
		return
	var boss: Enemy = _boss
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy != boss and not (enemy is BakerMaeve or enemy is RiteKeeper):  # they are part of the fight
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	var mine: FixedDungeon = level as FixedDungeon
	var room: Rect2 = mine.rooms[mine.room_index_of(_target["room"])]["rect"]
	var center: Vector2 = mine.to_global(room.get_center())
	var away: Vector2 = boss.global_position.direction_to(center)
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	var player: Player = level.call(&"get_player") as Player
	player.global_position = boss.global_position + away * 80.0
	player.reset_physics_interpolation()
	if _spawn != null:
		(_spawn as MiniBossSpawn).defeated.connect(func(_first: bool) -> void: _won = true, CONNECT_ONE_SHOT)
	else:
		var won: Signal = EventBus.antler_defeated
		if boss is HollowCelebrant:
			won = EventBus.celebrant_defeated
		elif boss is HollowForeman:
			won = EventBus.foreman_defeated
		if boss is TheBreath:
			(boss as TheBreath).shared_out.connect(func() -> void: _won = true, CONNECT_ONE_SHOT)
		won.connect(func(_first: bool) -> void: _won = true, CONNECT_ONE_SHOT)
	boss.get_health().health_changed.connect(_on_boss_health)
	_connect_windows(boss)
	_shatters.clear()
	_phase_time.clear()
	if boss.crack != null:
		boss.crack.shattered.connect(func() -> void: _shatters[_phase_max] = int(_shatters.get(_phase_max, 0)) + 1)
	_in_fight = true
	_entering = -1.0
	_fight_started = _time
	_boss_low = 1.0
	_phase_max = 1
	_last_health = -1
	_stall_hp = -1
	_stall_since = _time


func _connect_windows(boss: Enemy) -> void:
	var record: Callable = func(ok: bool) -> void:
		var phase: int = (boss.get(&"rage") as MiniBossRage).phase if boss.get(&"rage") != null else int(boss.get(&"phase"))
		var pair: Array = _windows.get(phase, [0, 0])
		pair[0 if ok else 1] += 1
		_windows[phase] = pair
	if boss is ChainOverseer:
		(boss as ChainOverseer).bound.connect(func(_s: float) -> void: record.call(true))
	elif boss is HollowDemolisher:
		(boss as HollowDemolisher).blasted.connect(func(worth: float) -> void: record.call(worth >= 0.3))
	elif boss is BroodMother:
		(boss as BroodMother).flip_ended.connect(record)
	elif boss is AshAlpha:
		(boss as AshAlpha).ring_ended.connect(record)
	elif boss is ElderRoot:
		(boss as ElderRoot).heart_ended.connect(record)
	elif boss is MotherWisp:
		(boss as MotherWisp).child_home.connect(func(_count: int) -> void: record.call(true))
	elif boss is LampSnuffer:
		(boss as LampSnuffer).exposed.connect(func() -> void: record.call(true))
	elif boss is AshAntler:
		(boss as AshAntler).faltered.connect(func(worth: float) -> void: record.call(worth >= 0.3))
	elif boss is HollowCelebrant:
		(boss as HollowCelebrant).broken.connect(func(worth: float) -> void: record.call(worth >= 0.3))


## A boss's loops change with its phase: follow the current BossLoop's results.
func _watch_boss_loop(boss: BossEnemy) -> void:
	if boss.loop == null or boss.loop == _antler_loop:
		return
	_antler_loop = boss.loop
	boss.loop.window_closed.connect(func(ok: bool) -> void:
		var pair: Array = _windows.get(boss.phase, [0, 0])
		pair[0 if ok else 1] += 1
		_windows[boss.phase] = pair)


func _on_boss_health(current: int, maximum: int) -> void:
	_boss_low = minf(_boss_low, float(current) / float(maxi(maximum, 1)))


func _end_try(how: String) -> void:
	_log("end_try %s (in fight %s)" % [how, _in_fight])
	if not _in_fight:
		return
	_in_fight = false
	_tries_log.append({"try": _try + 1, "end": how, "fight_s": snappedf(_time - _fight_started, 0.1), "phase": _phase_max, "boss_left": snappedf(_boss_low, 0.01)})


func _play(level: Node, delta: float) -> void:
	var player: Player = level.call(&"get_player") as Player
	if player == null:
		return
	if _won:
		_end_try("won")
		_finish()
		return
	var boss: Enemy = _boss if is_instance_valid(_boss) else null
	if boss == null or boss.is_dead():
		_input.call(&"stop")
		return
	if _antler_loop_watch and boss is BossEnemy:
		_watch_boss_loop(boss as BossEnemy)
	if not player.get_hurtbox().hurt.is_connected(_on_player_hurt):
		player.get_hurtbox().hurt.connect(_on_player_hurt)
	var hp: int = player.get_health().current_health
	if _last_health >= 0 and hp < _last_health:
		_damage_taken += _last_health - hp
	_last_health = hp
	if not boss.kneeling:
		_phase_time[_phase_max] = snappedf(float(_phase_time.get(_phase_max, 0.0)) + delta, 0.01)
	var rage: MiniBossRage = boss.get(&"rage")
	if rage != null:
		_phase_max = maxi(_phase_max, rage.phase)
	elif boss is BossEnemy:
		_phase_max = maxi(_phase_max, (boss as BossEnemy).phase)
	var boss_hp: int = boss.get_health().current_health
	if boss_hp != _stall_hp:
		_stall_hp = boss_hp
		_stall_since = _time
	elif not boss.kneeling and _time - _stall_since > 45.0:
		_error_lines.append("mini-boss fight stalled without damage (state %s, boss at %s, Maren at %s)" % [Enemy.State.keys()[boss.state], boss.global_position.round(), player.global_position.round()])
		_end_try("stalled")
		_finish()
		return
	_tactics.call(&"step", level, player, boss, delta)


## Which attacker hurt Maren how often (report: what kills the bot).
func _on_player_hurt(damage: int, _knockback: Vector2, source: Node2D) -> void:
	var who: String = "?"
	if source != null and is_instance_valid(source):
		who = source.get_script().resource_path.get_file().get_basename() if source.get_script() != null else source.name
		var boss: Enemy = _boss if is_instance_valid(_boss) else null
		if source is Enemy and source != boss and (source as Enemy).moves != null and (source as Enemy).moves.current != null:
			who += ":%s" % (source as Enemy).moves.current.id
		if boss != null and source == boss:
			who = "boss:%s" % (boss.moves.current.id if boss.moves != null and boss.moves.current != null else &"?")
			if boss is RuinsMiniBoss:
				who = "boss:%s" % (boss as RuinsMiniBoss).get_move()
			if boss is BossEnemy and boss.moves == null:
				who = "boss:%s" % BossEnemy.Attack.keys()[(boss as BossEnemy).current_attack]
	who = "p%d %s" % [_phase_max, who]
	_hurt_by[who] = int(_hurt_by.get(who, 0)) + damage


func _log(line: String) -> void:
	if args["verbose"] == "1":
		print("[%.1f] %s" % [_time, line])


func _finish() -> void:
	_log("finish")
	_done = true
	_input.call(&"release_all")
	_error_lines.append_array(_errors.call(&"take"))
	var deaths: int = 0
	var win_fight: float = -1.0
	for t: Dictionary in _tries_log:
		if t["end"] == "died":
			deaths += 1
		elif t["end"] == "won":
			win_fight = t["fight_s"]
	result = {"target": String(args["target"]), "style": String(_style_name), "seed": int(args["seed"]), "won": _won,
		"tries": _tries_log.size(), "deaths": deaths, "win_fight_s": win_fight, "windows": _windows, "shatters": _shatters, "phase_s": _phase_time,
		"damage_taken": _damage_taken, "hurt_by": _hurt_by, "dodges": _tactics.get(&"dodges"), "hands": (_tactics.get(&"reflex") as RefCounted).get(&"counts"), "errors": _error_lines.size()}
	for line: String in _error_lines:
		print("FAIL: %s" % line)
	print("BOSS_BOT %s" % JSON.stringify(result))
	print("boss bot tries: %s" % JSON.stringify(_tries_log))
	exit_code = 0 if _error_lines.is_empty() and not _tries_log.is_empty() else 1
	finished = true
