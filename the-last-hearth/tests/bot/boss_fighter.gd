extends Node
## Driven by tests/bot/boss_bot.gd (loaded at run time so autoloads exist when this compiles).
## Boss bot (C3.4): fights the Hollow Foreman through its loops with simulated input only, reading
## the game state to decide like a player would. Starts a new game, goes to the floor-3 boss door
## (Ctrl+F3), walks in and fights; on death it wakes in the tavern and goes back, up to `tries`.
## Per style (good / normal / poor) it measures fight length, deaths, phase reached and how often
## each phase's loop window succeeded. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- style=normal seed=1
## Exit code 1 on an engine/script error or when no try ever reached the boss.
## Policy (what a player who has read the boss does):
##   - dodge real attacks after the style's reaction time; good players skip feints (no glint);
##   - phase 1: kill coal carriers, smash the furnace while it is loading (Armor Break when ready);
##   - phase 2: kill the called miners, or hit the boss's back while it stands on the podium;
##   - phase 3: stand on a falling-rock shadow so the charge runs through it, dodge at the last moment;
##   - otherwise hit the boss in its recovery / stun, Armor Break while its armour is up.

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
const ARRIVE: float = 7.0
const REPATH_TIME: float = 0.4
## Seconds before a real hit lands that the bot rolls.
const DODGE_BEFORE_HIT: float = 0.15
## Roll this long before a thrown rock would reach Maren.
const ROCK_DODGE_AT: float = 0.2
## Feints a style still dodges (it cannot tell them apart yet).
const FEINT_DODGE: Dictionary = {&"good": 0.1, &"normal": 0.6, &"poor": 1.0}
## How often the style follows the loop plan instead of just hitting the boss.
const LOOP_PLAY: Dictionary = {&"good": 0.95, &"normal": 0.75, &"poor": 0.45}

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
var _dodges: int = 0
var _feints_dodged: int = 0
## Thrown rock id -> still going to dodge it.
var _rocks_seen: Dictionary = {}
var _seen_windup: Dictionary = {}  # attack serial -> {"at", "will", "done"}
var _windup_serial: int = 0
var _was_winding: bool = false
var _last_swing: float = 0.0
var _plan_roll: float = 0.0
var _plan_roll_at: float = -99.0
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _path_age: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _still: float = 0.0
var _unstick: float = 0.0
var _unstick_dir: Vector2 = Vector2.ZERO


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	_style_name = StringName(args["style"])
	var styles: Dictionary = _styles()
	_style = styles.get(_style_name, styles[&"normal"])
	_rng.seed = int(args["seed"]) * 7919 + hash(String(_style_name))
	_input = BotInput.new(get_tree())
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
		var o: Node2D = _nearest_other(player, boss)
		_log("pos", {"p": player.global_position, "boss": boss.global_position, "engaged": boss.is_engaged(), "other": o.name if o else "", "od": int(o.global_position.distance_to(player.global_position)) if o else -1, "ostate": Enemy.State.keys()[(o as Enemy).state] if o else ""})
	var other: Node2D = _nearest_other(player, boss)
	if other != null and other.global_position.distance_to(player.global_position) < 70.0 and not (boss.is_engaged() and boss.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]):
		_hit(level, player, other, delta, boss)  # floor enemies and called miners first when they are on top of Maren
		return
	if not boss.is_engaged() and _fight_started < 0.0:
		_walk(level, player, boss.global_position, delta)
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
			"stunned": boss.is_stunned(), "on_podium": (boss as HollowForeman).is_on_podium() if boss is HollowForeman else false,
			"returning": (boss as HollowForeman).is_returning_to_furnace() if boss is HollowForeman else false, "queued": (boss as HollowForeman).queued_moves() if boss is HollowForeman else 0}
		print("BOSS_STALL %s" % JSON.stringify(snap))
		_error_lines.append("boss fight stalled 45 s without damage: %s" % JSON.stringify(snap))
		_stall_since = _time
		_finish()
		return
	if _dodge(player, boss):
		return
	if _dodge_rock(player):
		return
	if _keep_clear(player, boss):
		return
	var foreman: HollowForeman = boss as HollowForeman
	if foreman != null and _follows_plan() and _loop_move(level, player, foreman, delta):
		return
	_hit(level, player, boss, delta, boss)


## Re-rolls every few seconds whether this player follows the loop plan right now.
func _follows_plan() -> bool:
	if _time - _plan_roll_at > 3.0:
		_plan_roll_at = _time
		_plan_roll = _rng.randf()
	return _plan_roll < float(LOOP_PLAY.get(_style_name, 0.75))


func _loop_move(level: Node, player: Player, boss: HollowForeman, delta: float) -> bool:
	match boss.phase:
		1:
			var carrier: Node2D = _nearest(player, boss.get_carriers())
			if carrier != null and carrier.global_position.distance_to(player.global_position) < 140.0:
				_hit(level, player, carrier, delta, boss)
				return true
			if boss.furnace != null and is_instance_valid(boss.furnace) and boss.furnace.loading:
				_hit(level, player, boss.furnace, delta, boss)
				return true
		2:
			var miner: Node2D = _nearest(player, boss.get_shift_miners())
			if boss.is_on_podium():
				var back: Vector2 = boss.global_position - HollowForeman.PODIUM_FACING * 20.0
				if miner != null and miner.global_position.distance_to(player.global_position) < 40.0:
					_hit(level, player, miner, delta, boss)
					return true
				if player.global_position.distance_to(back) > 10.0:
					_walk(level, player, back, delta)
				else:
					_swing_at(player, boss.global_position, boss)
				return true
			if miner != null:
				_hit(level, player, miner, delta, boss)
				return true
		3:
			# From the wall bash's wind-up on: get on the line boss -> a cracked beam, past the beam, so
			# the charge (aimed at Maren when its wind-up starts) runs under it.
			var bashing: bool = boss.current_attack == BossEnemy.Attack.BASH and boss.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]
			var rocks: Array[Node2D] = boss.get_hazards().filter(func(h: Node2D) -> bool: return h is FallingRock and is_instance_valid(h))
			var charge_coming: bool = not rocks.is_empty() and not boss.is_charging() and not (boss.current_attack == BossEnemy.Attack.CHARGE and boss.state == Enemy.State.WINDUP)
			if bashing or charge_coming:
				var best: Vector2 = Vector2.INF
				for beam: Vector2 in boss.beams:
					var dir: Vector2 = boss.global_position.direction_to(beam)
					var past: float = boss.global_position.distance_to(beam) + 12.0
					var along: float = maxf((player.global_position - boss.global_position).dot(dir), past)
					var spot: Vector2 = boss.global_position + dir * minf(along, past + 40.0)
					if best == Vector2.INF or player.global_position.distance_to(spot) < player.global_position.distance_to(best):
						best = spot
				if best != Vector2.INF:
					if player.global_position.distance_to(best) > 5.0:
						_walk(level, player, best, delta)
					else:
						_input.call(&"stop")
						_input.call(&"point_world", boss.global_position)
					return true
	return false


## Walks into reach of `target` and swings; Armor Break on armoured targets when it is ready.
func _hit(level: Node, player: Player, target: Node2D, delta: float, boss: BossEnemy) -> void:
	var reach: float = GameState.get_active_weapon().get_reach() * 0.85
	var d: float = player.global_position.distance_to(target.global_position)
	if target == boss and boss.state == Enemy.State.WINDUP and d < 70.0:
		_input.call(&"move", player.global_position - boss.global_position)  # back off a telegraph
		return
	if d > reach:
		_walk(level, player, target.global_position, delta)
		return
	_input.call(&"stop")
	_swing_at(player, target.global_position, target)


func _swing_at(player: Player, at: Vector2, target: Node2D) -> void:
	var aim: Vector2 = at + Vector2(0, -6) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * float(_style["aim_error"])
	_input.call(&"point_world", aim)
	var weapon: WeaponData = GameState.get_active_weapon()
	var special: WeaponSpecial = player.get_attack().get_special()
	var wants_break: bool = (target is ForemanFurnace) or (target is Enemy and ((target as Enemy).has_active_armor() or target is BossEnemy))
	if wants_break and special != null and weapon.special_id == &"armor_break" and special.cooldown_left <= 0.0 and not special.is_busy():
		_input.call(&"tap", &"special")
		_last_swing = _time + 0.4
		return
	if _time - _last_swing >= weapon.get_first_step_time() + 0.02:
		_input.call(&"tap", &"attack")
		_last_swing = _time


## Dodges a real attack once its wind-up is close to landing (after the style's reaction time).
func _dodge(player: Player, boss: BossEnemy) -> bool:
	var winding: bool = boss.state == Enemy.State.WINDUP and not boss.is_transitioning()
	if winding and not _was_winding:
		_windup_serial += 1
		var feint: bool = (boss as HollowForeman).is_feinting() if boss is HollowForeman else false
		var will: bool = _rng.randf() < float(_style["dodge"])
		if feint:
			will = will and _rng.randf() < float(FEINT_DODGE.get(_style_name, 0.6))
		_seen_windup[_windup_serial] = {"at": _time, "will": will, "done": false, "feint": feint}
	_was_winding = winding
	if not winding:
		return false
	var w: Dictionary = _seen_windup.get(_windup_serial, {})
	if w.is_empty() or w["done"] or not w["will"]:
		return false
	var danger: float = 90.0 if boss.current_attack in [BossEnemy.Attack.SLAM, BossEnemy.Attack.SWEEP] else 240.0
	if boss.global_position.distance_to(player.global_position) > danger:
		return false
	# A player waits for the glint (or the end of the wind-up) before rolling, never before reacting.
	# The glint comes AttackGlint.LEAD before the hit: roll about 0.15 s before it lands, as a player
	# timing the dodge on the glint would (rolling at the glint itself ends the dodge too early).
	var glint_seen: bool = boss.glint != null and boss.glint.is_showing()
	if glint_seen and not w.has("glint_at"):
		w["glint_at"] = _time
	var glint_due: bool = w.has("glint_at") and _time - float(w["glint_at"]) >= AttackGlint.LEAD - DODGE_BEFORE_HIT
	if _time - float(w["at"]) < float(_style["react"]) or not (glint_due or bool(w["feint"]) and _time - float(w["at"]) > 0.5):
		return false
	w["done"] = true
	_dodges += 1
	if w["feint"]:
		_feints_dodged += 1
	var away: Vector2 = (player.global_position - boss.global_position).normalized()
	var to_player: Vector2 = player.global_position - boss.global_position
	var side: Vector2 = to_player.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var dir: Vector2 = side if boss.current_attack in [BossEnemy.Attack.CHARGE, BossEnemy.Attack.BASH] else (side + away).normalized()
	_input.call(&"move", dir)
	_input.call(&"tap", &"dodge")
	return true


## C3 playtest: thrown rocks now fly at Maren. A player sees a rock coming and sidesteps or rolls
## (style's dodge chance, decided once per rock) about ROCK_DODGE_AT seconds before it arrives.
func _dodge_rock(player: Player) -> bool:
	for rock: Node in get_tree().get_nodes_in_group(&"enemy_projectile"):
		var id: int = rock.get_instance_id()
		if _rocks_seen.has(id) and not bool(_rocks_seen[id]):
			continue
		var at: Vector2 = (rock as Node2D).global_position
		var dir: Vector2 = rock.get("direction")
		var speed: float = rock.get("speed")
		var to_player: Vector2 = player.global_position + Vector2(0, -6) - at
		var along: float = to_player.dot(dir)
		if along <= 0.0 or speed <= 0.0 or absf(to_player.dot(dir.orthogonal())) > 12.0:
			continue
		if not _rocks_seen.has(id):
			_rocks_seen[id] = _rng.randf() < float(_style["dodge"])
			if not bool(_rocks_seen[id]):
				continue
		if along / speed > ROCK_DODGE_AT:
			continue
		_rocks_seen[id] = false
		_input.call(&"move", dir.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0))
		_input.call(&"tap", &"dodge")
		_dodges += 1
		return true
	return false


## Stays out of an attack that is already under way: off the charge line, outside the slam / sweep.
func _keep_clear(player: Player, boss: BossEnemy) -> bool:
	if not boss.state in [Enemy.State.WINDUP, Enemy.State.ATTACK] or boss.is_transitioning():
		return false
	var to_player: Vector2 = player.global_position - boss.global_position
	if boss.current_attack in [BossEnemy.Attack.CHARGE, BossEnemy.Attack.BASH]:
		var facing: Vector2 = boss.get_facing()
		var along: float = to_player.dot(facing)
		var off: float = absf(to_player.dot(facing.orthogonal()))
		if along > -10.0 and off < 26.0:
			var side: float = signf(to_player.dot(facing.orthogonal()))
			_input.call(&"move", facing.orthogonal() * (side if side != 0.0 else 1.0))
			return true
		return false
	if boss.current_attack in [BossEnemy.Attack.SLAM, BossEnemy.Attack.SWEEP] and to_player.length() < 62.0:
		_input.call(&"move", to_player)
		return true
	return false


func _nearest_other(player: Node2D, boss: BossEnemy) -> Node2D:
	var list: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if node != boss and e != null and not e.is_dead() and e.state in [Enemy.State.CHASE, Enemy.State.WINDUP, Enemy.State.ATTACK, Enemy.State.RECOVER, Enemy.State.HURT]:
			list.append(node as Node2D)
	return _nearest(player, list)


## Reads loop results, phase times, and damage taken.
func _track(player: Player, boss: BossEnemy) -> void:
	var hp: int = player.get_health().current_health
	if _last_health >= 0 and hp < _last_health:
		_damage_taken += _last_health - hp
		var hazards: int = (boss as HollowForeman).get_hazards().size() if boss is HollowForeman else 0
		_log("hurt", {"hp": hp, "attack": BossEnemy.Attack.keys()[boss.current_attack], "state": Enemy.State.keys()[boss.state],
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


func _close_phase_time() -> void:
	if _last_phase > 0 and _fight_started >= 0.0:
		_phase_times[_last_phase] = float(_phase_times.get(_last_phase, 0.0)) + (_time - _phase_since)
	_phase_since = _time


func _boss(level: Node) -> BossEnemy:
	var boss: Variant = level.get(&"boss")
	return boss as BossEnemy if boss != null and is_instance_valid(boss) else null


func _nearest(player: Node2D, list: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	for node: Node2D in list:
		if node == null or not is_instance_valid(node) or (node is Enemy and (node as Enemy).is_dead()):
			continue
		if best == null or node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = node
	return best


func _walk(level: Node, player: Node2D, to: Vector2, delta: float) -> void:
	_path_age += delta
	if _path.is_empty() or _path_goal.distance_to(to) > 10.0 or _path_age > REPATH_TIME:
		_path = NavigationServer2D.map_get_path((level as Node2D).get_world_2d().navigation_map, player.global_position, to, true)
		_path_goal = to
		_path_age = 0.0
	while _path.size() > 1 and player.global_position.distance_to(_path[0]) < ARRIVE:
		_path.remove_at(0)
	var next: Vector2 = _path[0] if _path.size() > 1 else to
	if player.global_position.distance_to(to) < ARRIVE * 0.6:
		_input.call(&"stop")
		return
	if _unstick > 0.0:
		_unstick -= delta
		_input.call(&"move", _unstick_dir)
		return
	var moved: float = player.global_position.distance_to(_last_pos) if _last_pos != Vector2.INF else 99.0
	_last_pos = player.global_position
	_still = _still + delta if moved < 0.3 else 0.0
	if _still > 0.7:
		_still = 0.0
		var toward: Vector2 = (next - player.global_position).normalized()
		_unstick_dir = toward.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0) - toward * 0.3
		_unstick = 0.4
		_path = PackedVector2Array()
	_input.call(&"move", next - player.global_position)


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
		"dodges": _dodges, "feints_dodged": _feints_dodged, "errors": _error_lines.size()}
	var reached: bool = false
	for t: Dictionary in _tries_log:
		reached = reached or t["fight_s"] > 0.0
	for line: String in _error_lines:
		print("FAIL: %s" % line)
	print("BOSS_BOT %s" % JSON.stringify(result))
	print("boss bot tries: %s" % JSON.stringify(_tries_log))
	exit_code = 0 if _error_lines.is_empty() and reached else 1
	finished = true
