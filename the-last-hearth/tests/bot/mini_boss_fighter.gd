extends Node
## Mini-boss bot (C3 playtest, owner 2026-12-12): fights one Mine mini-boss with simulated input
## (move / aim / attack / special / dodge), several tries, and reports wins, fight time and loop
## windows. Started by tests/bot/boss_bot.gd with `target=overseer|demolisher|brood`. Run:
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=overseer style=normal seed=1 tries=3
## Setup shortcut per try (like Ctrl+F3 for the Foreman): enter the mini-boss's floor, stand in its
## room, other enemies of the floor removed. Loadout = what a player has by then (TARGETS).
## Policy:
##   - dodge a real attack about 0.15 s before it lands (after the glint, style's reaction and dodge
##     chance); feints fool the style FEINT_DODGE of the time; sidestep thrown rocks;
##   - loop windows (style's LOOP_PLAY chance): cut the snagged whip; cut the main fuse (else the
##     nearest side fuse, else walk out of the blast); Armor Break the flipped Brood Mother's belly;
##   - hit called miners / hatchlings / eggs that are close, else the mini-boss.
## Prints one line "BOSS_BOT {json}" (same shape as the Foreman bot, phases = 1/2 of the mini-boss).

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
const ARRIVE: float = 7.0
const REPATH_TIME: float = 0.4
const DODGE_BEFORE_HIT: float = 0.15
const ROCK_DODGE_AT: float = 0.2
const FEINT_DODGE: Dictionary = {&"good": 0.1, &"normal": 0.6, &"poor": 1.0}
const LOOP_PLAY: Dictionary = {&"good": 0.95, &"normal": 0.75, &"poor": 0.45}
## floor, room, hearth level, forge level of the pickaxe.
const TARGETS: Dictionary = {
	"overseer": {"floor": 1, "room": &"1-10", "hearth": 1, "forge": 0},
	"demolisher": {"floor": 2, "room": &"2-11", "hearth": 2, "forge": 0},
	"brood": {"floor": 3, "room": &"3-06", "hearth": 3, "forge": 1},
}

var args: Dictionary = {"seed": "1", "style": "normal", "tries": "3", "minutes": "20", "verbose": "0", "target": "overseer"}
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
var _boss_low: float = 1.0
var _phase_max: int = 1
var _tries_log: Array[Dictionary] = []
var _windows: Dictionary = {}  # phase -> [success, fail]
var _damage_taken: int = 0
var _last_health: int = -1
var _dodges: int = 0
var _feints_dodged: int = 0
var _rocks_seen: Dictionary = {}
var _seen_windup: Dictionary = {}
var _windup_serial: int = 0
var _was_winding: bool = false
var _last_swing: float = 0.0
var _plan_roll: float = 0.0
var _plan_roll_at: float = -99.0
var _hatch_dodged: Dictionary = {}
var _hurt_by: Dictionary = {}
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _path_age: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _still: float = 0.0
var _unstick: float = 0.0
var _unstick_dir: Vector2 = Vector2.ZERO
var _stall_hp: int = -1
var _stall_since: float = 0.0


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	_target = TARGETS.get(String(args["target"]), TARGETS["overseer"])
	_style_name = StringName(args["style"])
	var styles: Dictionary = (load("res://tests/bot/bot_player.gd") as GDScript).get_script_constant_map()["STYLES"]
	_style = styles.get(_style_name, styles[&"normal"])
	_rng.seed = int(args["seed"]) * 7919 + hash(String(_style_name)) + hash(String(args["target"]))
	seed(_rng.seed)
	_input = BotInput.new(get_tree())
	EventBus.player_died.connect(func() -> void: _player_died = true)
	while GameState.hearth_level < int(_target["hearth"]) and GameState.kindle_hearth(true):
		pass
	var weapon: Resource = load("res://data/items/rusty_pickaxe.tres")
	GameState.equip_weapon(weapon)
	for i: int in int(_target["forge"]):
		GameState.upgrade_weapon(weapon, true)


func _process(delta: float) -> void:
	if _input == null or _done:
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
	var level: Node = SceneRouter.call(&"get_current_level")
	if level == null:
		return
	if not level is AbandonedMine:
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
	MineTravel.next_floor = int(_target["floor"])
	SceneRouter.call(&"go_to", &"dungeon", &"entrance")
	_entering = _time


## Setup shortcut: stand in the mini-boss's room, the rest of the floor emptied.
func _enter_fight(level: Node) -> void:
	_spawn = null
	for node: Node in level.find_children("*", "MiniBossSpawn", true, false):
		_spawn = node
	if _spawn == null or _spawn.get(&"enemy") == null:
		_error_lines.append("no mini-boss on floor %d" % int(_target["floor"]))
		_finish()
		return
	var boss: Enemy = _spawn.get(&"enemy")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy != boss:
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	var mine: AbandonedMine = level as AbandonedMine
	var room: Rect2 = mine.rooms[mine.room_index_of(_target["room"])]["rect"]
	var center: Vector2 = mine.to_global(room.get_center())
	var away: Vector2 = boss.global_position.direction_to(center)
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	var player: Player = level.call(&"get_player") as Player
	player.global_position = boss.global_position + away * 80.0
	player.reset_physics_interpolation()
	(_spawn as MiniBossSpawn).defeated.connect(func(_first: bool) -> void: _won = true, CONNECT_ONE_SHOT)
	boss.get_health().health_changed.connect(_on_boss_health)
	_connect_windows(boss)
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
		var phase: int = (boss.get(&"rage") as MiniBossRage).phase if boss.get(&"rage") != null else 1
		var pair: Array = _windows.get(phase, [0, 0])
		pair[0 if ok else 1] += 1
		_windows[phase] = pair
	if boss is ChainOverseer:
		(boss as ChainOverseer).snag_ended.connect(record)
	elif boss is HollowDemolisher:
		(boss as HollowDemolisher).fuse_ended.connect(record)
	elif boss is BroodMother:
		(boss as BroodMother).flip_ended.connect(record)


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
	var boss: Enemy = _spawn.get(&"enemy") if is_instance_valid(_spawn) else null
	if boss == null or not is_instance_valid(boss) or boss.is_dead():
		_input.call(&"stop")
		return
	if not player.get_hurtbox().hurt.is_connected(_on_player_hurt):
		player.get_hurtbox().hurt.connect(_on_player_hurt)
	var hp: int = player.get_health().current_health
	if _last_health >= 0 and hp < _last_health:
		_damage_taken += _last_health - hp
	_last_health = hp
	var rage: MiniBossRage = boss.get(&"rage")
	if rage != null:
		_phase_max = maxi(_phase_max, rage.phase)
	var boss_hp: int = boss.get_health().current_health
	if boss_hp != _stall_hp:
		_stall_hp = boss_hp
		_stall_since = _time
	elif _time - _stall_since > 45.0:
		_error_lines.append("mini-boss fight stalled 45 s without damage (state %s)" % Enemy.State.keys()[boss.state])
		_end_try("stalled")
		_finish()
		return
	if _dodge(player, boss) or _dodge_rock(player) or _dodge_hatchling(player):
		return
	if _follows_plan() and _loop_move(level, player, boss, delta):
		return
	var other: Node2D = _nearest_other(player, boss)
	if other != null and other.global_position.distance_to(player.global_position) < 60.0:
		_hit(level, player, other, delta, boss)
		return
	_hit(level, player, boss, delta, boss)


## Which attacker hurt Maren how often (report: what kills the bot).
func _on_player_hurt(damage: int, _knockback: Vector2, source: Node2D) -> void:
	var who: String = "?"
	if source != null and is_instance_valid(source):
		who = source.get_script().resource_path.get_file().get_basename() if source.get_script() != null else source.name
		var boss: Enemy = _spawn.get(&"enemy") if is_instance_valid(_spawn) else null
		if boss != null and source == boss:
			who = "boss:%s" % str(boss.get(&"move")) if boss is ChainOverseer else "boss"
	_hurt_by[who] = int(_hurt_by.get(who, 0)) + damage


func _follows_plan() -> bool:
	if _time - _plan_roll_at > 3.0:
		_plan_roll_at = _time
		_plan_roll = _rng.randf()
	return _plan_roll < float(LOOP_PLAY.get(_style_name, 0.75))


func _loop_move(level: Node, player: Player, boss: Enemy, delta: float) -> bool:
	if boss is ChainOverseer:
		var overseer: ChainOverseer = boss as ChainOverseer
		if overseer.is_snagged():
			_hit(level, player, overseer.snag, delta, boss)
			return true
	elif boss is HollowDemolisher:
		var demolisher: HollowDemolisher = boss as HollowDemolisher
		if demolisher.has_chain():
			var chain: FuseChain = demolisher.chain
			if chain.main != null and is_instance_valid(chain.main) and chain.main.visible:
				_hit(level, player, chain.main, delta, boss, chain.main.global_position + chain.main.direction * chain.main.length * 0.5)
				return true
			return _escape_barrels(level, player, chain.barrel_positions(), demolisher, delta)
		if demolisher.fuse != null and is_instance_valid(demolisher.fuse):
			var fuse: FuseLine = demolisher.fuse
			_hit(level, player, fuse, delta, boss, fuse.global_position + fuse.direction * fuse.length * 0.3)
			return true
	elif boss is BroodMother:
		var brood: BroodMother = boss as BroodMother
		if brood.flipped_over:
			_hit(level, player, brood, delta, boss)
			return true
		var egg: Node2D = _nearest(player, brood.get_eggs())
		if egg != null and egg.global_position.distance_to(player.global_position) < 70.0:
			_hit(level, player, egg, delta, boss)
			return true
	return false


## Lit side fuses: cut the one nearest Maren if it is close, else walk out of the blasts.
func _escape_barrels(level: Node, player: Player, spots: Array[Vector2], boss: HollowDemolisher, delta: float) -> bool:
	var radius: float = (boss.data as MiniBossData).blast_radius + 10.0
	var threat: Vector2 = Vector2.INF
	for spot: Vector2 in spots:
		if spot.distance_to(player.global_position) < radius:
			threat = spot
	if threat == Vector2.INF:
		return false
	var side: FuseLine = null
	for fuse: FuseLine in boss.chain.get_sides():
		if fuse.barrel_positions()[0] == threat:
			side = fuse
	if side != null and player.global_position.distance_to(side.global_position + side.direction * side.length * 0.5) < 26.0:
		_hit(level, player, side, delta, boss, side.global_position + side.direction * side.length * 0.5)
		return true
	_input.call(&"move", player.global_position - threat)
	return true


## Walks into reach of `target` (or `at`) and swings; Armor Break on armoured targets when ready.
func _hit(level: Node, player: Player, target: Node2D, delta: float, boss: Enemy, at: Vector2 = Vector2.INF) -> void:
	var spot: Vector2 = target.global_position if at == Vector2.INF else at
	var reach: float = GameState.get_active_weapon().get_reach() * 0.85
	var d: float = player.global_position.distance_to(spot)
	if target == boss and boss.state == Enemy.State.WINDUP and d < 70.0:
		_input.call(&"move", player.global_position - boss.global_position)
		return
	if d > reach:
		_walk(level, player, spot, delta)
		return
	_input.call(&"stop")
	_swing_at(player, spot, target, boss)


func _swing_at(player: Player, at: Vector2, target: Node2D, boss: Enemy) -> void:
	var aim: Vector2 = at + Vector2(0, -6) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * float(_style["aim_error"])
	_input.call(&"point_world", aim)
	var weapon: WeaponData = GameState.get_active_weapon()
	var special: WeaponSpecial = player.get_attack().get_special()
	var wants_break: bool = target == boss or target is WhipSnag or (target is Enemy and (target as Enemy).has_active_armor())
	if wants_break and special != null and weapon.special_id == &"armor_break" and special.cooldown_left <= 0.0 and not special.is_busy():
		_input.call(&"tap", &"special")
		_last_swing = _time + 0.4
		return
	if _time - _last_swing >= weapon.get_first_step_time() + 0.02:
		_input.call(&"tap", &"attack")
		_last_swing = _time


func _dodge(player: Player, boss: Enemy) -> bool:
	# The Demolisher's throws are dodged as rocks; only its kick is dodged here.
	var winding: bool = boss.state == Enemy.State.WINDUP and (not boss is HollowDemolisher or bool(boss.get(&"_kicking")))
	if winding and not _was_winding:
		_windup_serial += 1
		var feint: bool = bool(boss.call(&"is_feinting"))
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
	var danger: float = 200.0 if boss is BroodMother else 120.0
	if boss.global_position.distance_to(player.global_position) > danger:
		return false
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
	var to_player: Vector2 = player.global_position - boss.global_position
	var side: Vector2 = to_player.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var dir: Vector2 = side if boss is BroodMother else (side + to_player.normalized()).normalized()
	_input.call(&"move", dir)
	_input.call(&"tap", &"dodge")
	return true


func _dodge_rock(player: Player) -> bool:
	for rock: Node in get_tree().get_nodes_in_group(&"enemy_projectile"):
		var id: int = rock.get_instance_id()
		if _rocks_seen.has(id) and not bool(_rocks_seen[id]):
			continue
		var dir: Vector2 = rock.get("direction")
		var speed: float = rock.get("speed")
		var to_player: Vector2 = player.global_position + Vector2(0, -6) - (rock as Node2D).global_position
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


## A swelling hatchling next to Maren: roll away after the glint (style's dodge chance).
func _dodge_hatchling(player: Player) -> bool:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy is CoalHatchling or (enemy as Enemy).state != Enemy.State.WINDUP:
			continue
		var id: int = enemy.get_instance_id()
		if not _hatch_dodged.has(id):
			_hatch_dodged[id] = _rng.randf() < float(_style["dodge"])
		var young: Enemy = enemy as Enemy
		if not bool(_hatch_dodged[id]) or not young.glint.is_showing() or young.global_position.distance_to(player.global_position) > 40.0:
			continue
		_hatch_dodged[id] = false
		_input.call(&"move", player.global_position - young.global_position)
		_input.call(&"tap", &"dodge")
		_dodges += 1
		return true
	return false


func _nearest_other(player: Node2D, boss: Enemy) -> Node2D:
	var list: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node != boss and node is Enemy and not (node as Enemy).is_dead() and not (node as Enemy).is_rising():
			list.append(node as Node2D)
	return _nearest(player, list)


func _nearest(player: Node2D, list: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	for node: Node2D in list:
		if not is_instance_valid(node):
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
		"tries": _tries_log.size(), "deaths": deaths, "win_fight_s": win_fight, "windows": _windows,
		"damage_taken": _damage_taken, "hurt_by": _hurt_by, "dodges": _dodges, "feints_dodged": _feints_dodged, "errors": _error_lines.size()}
	for line: String in _error_lines:
		print("FAIL: %s" % line)
	print("BOSS_BOT %s" % JSON.stringify(result))
	print("boss bot tries: %s" % JSON.stringify(_tries_log))
	exit_code = 0 if _error_lines.is_empty() and not _tries_log.is_empty() else 1
	finished = true
