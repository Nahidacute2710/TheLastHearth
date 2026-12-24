extends Node
## Driven by tests/bot/boss_bot.gd (loaded at run time so autoloads exist when this compiles).
## Boss bot (C3.4): fights the Hollow Foreman through its loops with simulated input only, reading
## the game state to decide like a player would. Starts a new game, goes to the floor-3 boss door
## (Ctrl+F3), walks in and fights; on death it wakes in the tavern and goes back, up to `tries`.
## Per style (good / normal / poor) it measures fight length, deaths, phase reached and how often
## each phase's loop window succeeded. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- style=normal seed=1
## Exit code 1 on an engine/script error or when no try ever reached the boss.
## Fights with bot_mini_tactics.gd (whom to hit) and bot_reflex.gd (guard, dodge, lantern, skills).

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
var args: Dictionary = {"seed": "1", "style": "normal", "tries": "5", "minutes": "20", "verbose": "0", "weapon": "rusty_pickaxe", "forge": "1"}
var result: Dictionary = {}
var finished: bool = false
var exit_code: int = 0
var _input: RefCounted = null
var _errors: Object = null
var _error_lines: PackedStringArray = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _style: Dictionary = {}
var _style_name: StringName = &"normal"
var _frames: int = 0
var _time: float = 0.0
var _done: bool = false
var _going_at: float = -1.0
var _player_died: bool = false
var _boss_low: float = 1.0
var _stall_hp: int = -1
var _stall_since: float = 0.0
var _wait: float = 0.0
## Current try: -1 before the first.
var _try: int = -1
var _try_started: float = -1.0
var _fight_started: float = -1.0
var _phase_max: int = 0
var _tries_log: Array[Dictionary] = []
var _windows: Dictionary = {}  # phase -> [success, fail]
var _phase_times: Dictionary = {}  # phase -> seconds spent
var _phase_since: float = 0.0
var _last_phase: int = 0
var _loop_seen: BossLoop = null
var _damage_taken: int = 0
var _last_health: int = -1
var _won: bool = false
var _tactics: RefCounted = null
## Blow name -> health it cost (report).
var _hurt_by: Dictionary = {}
var _last_blow: String = "?"


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	_style_name = StringName(args["style"])
	var styles: Dictionary = _styles()
	_style = styles.get(_style_name, styles[&"normal"])
	_rng.seed = int(args["seed"]) * 7919 + hash(String(_style_name))
	process_mode = Node.PROCESS_MODE_ALWAYS  # a panel opened by mistake is closed again
	_input = BotInput.new(get_tree())
	_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(_input, _rng, _style, _style_name)
	EventBus.foreman_defeated.connect(func(_first: bool) -> void: _won = true)
	EventBus.player_died.connect(func() -> void: _player_died = true)
	# Setup shortcut (like trial=boss): what a player has by floor 3 (Hearth 4, the weapon forged once,
	# a stew for the poor style before each try).
	while GameState.hearth_level < 4 and GameState.kindle_hearth(true):
		pass
	var weapon: Resource = load("res://data/items/%s.tres" % args["weapon"])
	GameState.equip_weapon(weapon)
	if int(args["forge"]) > 0:
		GameState.upgrade_weapon(weapon, true)
	_wait = 0.5


## Same reaction / dodge / aim numbers as BotPlayer.STYLES.
func _styles() -> Dictionary:
	var script: GDScript = load("res://tests/bot/bot_player.gd")
	return script.get_script_constant_map()["STYLES"]


func _process(delta: float) -> void:
	if _input == null or _done:
		return
	_frames += 1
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
				_log("closes %s" % panel.name, {})
		_input.call(&"tap", &"ui_cancel")
		_wait = 0.4
		return
	var level: Node = SceneRouter.call(&"get_current_level")
	if level == null:
		return
	if not level is AbandonedMine:
		if _try >= 0 and _try_started >= 0.0 and _player_died:
			_end_try("died")
		if _going_at >= 0.0 and _time - _going_at < 6.0:
			return  # still fading into the mine
		if _won or (_going_at < 0.0 and _try + 1 >= int(args["tries"])):
			_finish()
			return
		if _going_at < 0.0:
			_begin_try()
		else:
			_key_ctrl(KEY_F3)
			_going_at = _time
		return
	_going_at = -1.0
	if _try_started < 0.0:
		_try_started = _time
	_play(level, delta)
	if _won:
		_end_try("won")
		_finish()


func _begin_try() -> void:
	_try += 1
	_log("begin_try", {"level": String(SceneRouter.current_level_id)})
	_player_died = false
	_boss_low = 1.0
	_try_started = -1.0
	_fight_started = -1.0
	_phase_max = 0
	_last_phase = 0
	_loop_seen = null
	_last_health = -1
	_input.call(&"release_all")
	if _style_name == &"poor":
		GameState.call(&"_set_food_buff", load("res://data/items/mushroom_stew.tres"))
	_key_ctrl(KEY_F3)
	_going_at = _time


func _end_try(how: String) -> void:
	if _try < 0 or _try_started < 0.0:
		return
	_close_phase_time()
	var fight: float = (_time - _fight_started) if _fight_started >= 0.0 else 0.0
	_tries_log.append({"try": _try + 1, "end": how, "fight_s": snappedf(fight, 0.1), "phase": _phase_max, "boss_left": snappedf(_boss_low, 0.01)})
	_log("try_end", _tries_log[-1])
	_try_started = -1.0


func _play(level: Node, delta: float) -> void:
	var player: Player = level.call(&"get_player") as Player
	if player == null:
		return
	var boss: BossEnemy = _boss(level)
	if boss == null or boss.is_dead():
		_input.call(&"stop")
		return
	_track(player, boss)
	if args["verbose"] == "1" and _frames % 300 == 0:
		var o: Node2D = _tactics.call(&"nearest_other", player, boss)
		_log("pos", {"p": player.global_position, "boss": boss.global_position, "engaged": boss.is_engaged(), "other": o.name if o else "", "od": int(o.global_position.distance_to(player.global_position)) if o else -1, "ostate": Enemy.State.keys()[(o as Enemy).state] if o else ""})
	if not boss.is_engaged() and _fight_started < 0.0:
		_tactics.call(&"walk", level, player, boss.global_position, delta)
		return
	if _fight_started < 0.0:
		_fight_started = _time
		_phase_since = _time
		_log("fight_start", {"try": _try + 1})
	var boss_hp: int = boss.get_health().current_health
	if boss_hp != _stall_hp:
		_stall_hp = boss_hp
		_stall_since = _time
	elif _time - _stall_since > 45.0:
		var snap: Dictionary = {"boss_state": Enemy.State.keys()[boss.state], "attack": BossEnemy.Attack.keys()[boss.current_attack],
			"phase": boss.phase, "transition": boss.is_transitioning(), "boss": boss.global_position, "p": player.global_position,
			"loop_waiting": boss.loop.is_waiting() if boss.loop else false, "loop_open": boss.loop.is_window_open() if boss.loop else false,
			"stunned": boss.is_stunned(), "move": String(boss.get_move()) if boss is HollowForeman else ""}
		print("BOSS_STALL %s" % JSON.stringify(snap))
		_error_lines.append("boss fight stalled 45 s without damage: %s" % JSON.stringify(snap))
		_stall_since = _time
		_finish()
		return
	_tactics.call(&"step", level, player, boss, delta)


## Reads loop results, phase times, and damage taken.
func _track(player: Player, boss: BossEnemy) -> void:
	var hp: int = player.get_health().current_health
	if not player.get_hurtbox().hurt.is_connected(_on_player_hurt):
		player.get_hurtbox().hurt.connect(_on_player_hurt)
	if _last_health >= 0 and hp < _last_health:
		_damage_taken += _last_health - hp
		_hurt_by[_last_blow] = int(_hurt_by.get(_last_blow, 0)) + _last_health - hp
		var hazards: int = (boss as HollowForeman).get_hazards().size() if boss is HollowForeman else 0
		_log("hurt", {"hp": hp, "attack": _last_blow, "state": Enemy.State.keys()[boss.state],
			"d": int(boss.global_position.distance_to(player.global_position)), "minions": boss.get_alive_minions(), "hazards": hazards, "engaged": boss.is_engaged()})
	var ratio: float = float(boss.get_health().current_health) / float(boss.get_health().max_health)
	_boss_low = minf(_boss_low, ratio)
	_last_health = hp
	if boss.phase != _last_phase:
		_close_phase_time()
		_last_phase = boss.phase
		_phase_max = maxi(_phase_max, boss.phase)
	if boss.loop != null and boss.loop != _loop_seen:
		_loop_seen = boss.loop
		var phase_now: int = boss.phase
		boss.loop.window_closed.connect(func(ok: bool) -> void:
			var pair: Array = _windows.get(phase_now, [0, 0])
			pair[0 if ok else 1] += 1
			_windows[phase_now] = pair
			_log("window", {"phase": phase_now, "ok": ok}))


## Which blow hurt Maren (report: what kills the bot).
func _on_player_hurt(_damage: int, _knockback: Vector2, source: Node2D) -> void:
	_last_blow = "?"
	if source is HollowForeman:
		_last_blow = String((source as HollowForeman).get_move())
	elif source != null and is_instance_valid(source) and source.get_script() != null:
		_last_blow = (source.get_script() as Script).resource_path.get_file().get_basename()


func _close_phase_time() -> void:
	if _last_phase > 0 and _fight_started >= 0.0:
		_phase_times[_last_phase] = float(_phase_times.get(_last_phase, 0.0)) + (_time - _phase_since)
	_phase_since = _time


func _boss(level: Node) -> BossEnemy:
	var boss: Variant = level.get(&"boss")
	return boss as BossEnemy if boss != null and is_instance_valid(boss) else null


func _key_ctrl(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.ctrl_pressed = true
		event.pressed = pressed
		Input.parse_input_event(event)


func _log(event: String, data: Dictionary) -> void:
	if args["verbose"] == "1":
		print("[%.1f] %s %s" % [_time, event, JSON.stringify(data)])


func _finish() -> void:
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
	var times: Dictionary = {}
	for p: int in _phase_times:
		times[p] = snappedf(_phase_times[p], 0.1)
	result = {"style": String(_style_name), "seed": int(args["seed"]), "won": _won, "tries": _tries_log.size(),
		"deaths": deaths, "win_fight_s": win_fight, "phase_s": times, "windows": _windows, "damage_taken": _damage_taken,
		"hurt_by": _hurt_by, "hands": (_tactics.get(&"reflex") as RefCounted).get(&"counts"), "errors": _error_lines.size()}
	var reached: bool = false
	for t: Dictionary in _tries_log:
		reached = reached or t["fight_s"] > 0.0
	for line: String in _error_lines:
		print("FAIL: %s" % line)
	print("BOSS_BOT %s" % JSON.stringify(result))
	print("boss bot tries: %s" % JSON.stringify(_tries_log))
	exit_code = 0 if _error_lines.is_empty() and reached else 1
	finished = true
