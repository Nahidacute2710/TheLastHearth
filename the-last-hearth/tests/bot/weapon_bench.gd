extends Node
## D2 (COMBAT_V2.md §8.8): one weapon against every kind of enemy in the test room, played by the same
## hands as the boss bots, no skills. For each kind: median seconds to clear and mean health lost.
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=bench weapon=smith_hammer style=normal reps=4
## forge=3 branch=<id> measures a branch. Prints one line "BENCH {json}".

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
const E: String = "res://scenes/enemies/"
## What stands there each time: [scene, how many].
const CASES: Dictionary = {
	"miners": [["hollow_miner", 2]],
	"bats": [["ash_bat_flock", 1]],
	"throwers": [["hollow_thrower", 2]],
	"beetle": [["coal_beetle", 1]],
	"wolves": [["ash_wolf_pack", 1]],
	"root": [["hollow_root", 1]],
	"wisps": [["ash_wisp", 3]],
	"burners": [["hollow_burner", 2]],
	"mixed": [["hollow_miner", 2], ["hollow_thrower", 1], ["coal_beetle", 1]],
}
const LIMIT: float = 60.0

var args: Dictionary = {"seed": "1", "style": "normal", "reps": "4", "weapon": "rusty_pickaxe", "forge": "0", "branch": "", "verbose": "0"}
var finished: bool = false
var exit_code: int = 0

var _input: RefCounted = null
var _errors: Object = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _tactics: RefCounted = null
var _time: float = 0.0
var _wait: float = 0.6
var _case: int = 0
var _rep: int = -1
var _started: float = -1.0
var _lost: int = 0
var _last_health: int = -1
var _times: Dictionary = {}
var _losses: Dictionary = {}
var _error_lines: PackedStringArray = []


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	var style_name: StringName = StringName(args["style"])
	var styles: Dictionary = (load("res://tests/bot/bot_player.gd") as GDScript).get_script_constant_map()["STYLES"]
	_rng.seed = int(args["seed"]) * 7919 + hash(String(args["weapon"]))
	seed(_rng.seed)
	_input = BotInput.new(get_tree())
	_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(_input, _rng, styles.get(style_name, styles[&"normal"]), style_name)
	var weapon: WeaponData = load("res://data/items/%s.tres" % args["weapon"])
	GameState.equip_weapon(weapon)
	for i: int in int(args["forge"]):
		GameState.upgrade_weapon(weapon, true)
	if args["branch"] != "":
		GameState.choose_forge_branch(weapon, StringName(args["branch"]))
	SceneRouter.go_to.call_deferred(&"test_room", &"entrance")


func _process(delta: float) -> void:
	if _input == null or finished:
		return
	_time += delta
	_input.call(&"tick")
	_error_lines.append_array(_errors.call(&"take"))
	if _wait > 0.0:
		_wait -= delta
		return
	var room: TestRoom = SceneRouter.get_current_level() as TestRoom
	if room == null:
		return
	var player: Player = room.get_player()
	if _started < 0.0:
		_begin(room, player)
		return
	var health: int = player.get_health().current_health
	if health < _last_health:
		_lost += _last_health - health
	_last_health = health
	if health <= 3:
		player.get_health().heal(20)
		_last_health = player.get_health().current_health
	var target: Enemy = _nearest(player)
	if target == null or _time - _started > LIMIT:
		_end(room)
		return
	_tactics.call(&"step", room, player, target, delta)


func _begin(room: TestRoom, player: Player) -> void:
	_rep += 1
	if _rep >= int(args["reps"]):
		_rep = 0
		_case += 1
		if _case >= CASES.size():
			_finish()
			return
	if room.dummy != null and is_instance_valid(room.dummy):
		room.dummy.remove_from_group(&"enemies")
		room.dummy.queue_free()
	player.global_position = room.to_global(Vector2(100, 200))
	player.reset_physics_interpolation()
	player.get_health().heal(20)
	_last_health = player.get_health().current_health
	_lost = 0
	var angle: float = _rng.randf_range(-0.5, 0.5)
	for part: Array in CASES.values()[_case]:
		for i: int in int(part[1]):
			var enemy: Node2D = (load(E + String(part[0]) + ".tscn") as PackedScene).instantiate() as Node2D
			room.add_enemy(enemy, player.global_position + Vector2(95, 0).rotated(angle))
			angle += 0.45
	_started = _time
	_wait = 0.1


func _end(room: TestRoom) -> void:
	var name_now: String = CASES.keys()[_case]
	(_times.get_or_add(name_now, []) as Array).append(snappedf(_time - _started, 0.1))
	(_losses.get_or_add(name_now, []) as Array).append(_lost)
	_input.call(&"release_all")
	(_tactics.get(&"weapons") as RefCounted).call(&"release")
	room.clear_enemies()
	_started = -1.0
	_wait = 1.2


func _nearest(player: Player) -> Enemy:
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.is_queued_for_deletion():
			continue
		if best == null or enemy.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = enemy
	return best


func _finish() -> void:
	finished = true
	var out: Dictionary = {}
	for key: String in _times:
		var sorted: Array = (_times[key] as Array).duplicate()
		sorted.sort()
		var sum: int = 0
		for lost: int in _losses[key]:
			sum += lost
		out[key] = [sorted[sorted.size() / 2], snappedf(float(sum) / (_losses[key] as Array).size(), 0.1)]
	print("BENCH " + JSON.stringify({"weapon": args["weapon"], "forge": args["forge"], "branch": args["branch"], "seconds_and_health": out,
		"used": (_tactics.get(&"weapons") as RefCounted).get(&"counts"), "errors": _error_lines.size()}))
	for line: String in _error_lines.slice(0, 5):
		print("FAIL: " + line)
	exit_code = 1 if not _error_lines.is_empty() else 0
