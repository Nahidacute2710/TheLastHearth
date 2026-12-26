extends Node
## D4: what each fight room costs. The boss bots' hands walk into a room through a door, alone with
## what lives there, and fight until it is quiet. For each room: median seconds, mean health lost,
## how often the loss was a whole health bar, and what did it.
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=rooms area=mine floor=2 room=2-09 style=normal reps=6 seed=1
## room=all goes through every room of the floor with enemies (no bosses). Prints "ROOM {json}" lines.

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
## area: [level id, hearth level, forge level] a player has by then.
const AREAS: Dictionary = {
	"mine": [&"dungeon", 3, 0],
	"forest": [&"forest", 5, 2],
	"ruins": [&"ruins", 7, 3],
	"cellar": [&"cellar", 8, 3],
}
const LIMIT: float = 75.0

var args: Dictionary = {"seed": "1", "style": "normal", "reps": "4", "area": "mine", "floor": "1", "room": "all", "weapon": "rusty_pickaxe", "verbose": "0"}
var finished: bool = false
var exit_code: int = 0

var _input: RefCounted = null
var _errors: Object = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _tactics: RefCounted = null
var _time: float = 0.0
var _wait: float = 0.0
var _list: Array[StringName] = []
var _at: int = 0
var _rep: int = 0
var _state: StringName = &"travel"
var _started: float = 0.0
var _lost: int = 0
var _last_health: int = -1
var _by: Dictionary = {}
var _times: Array[float] = []
var _losses: Array[int] = []
var _bar: int = 6
var _stuck: int = 0
var _error_lines: PackedStringArray = []


func setup(given: Dictionary, errors: Object) -> void:
	args.merge(given, true)
	_errors = errors
	var style_name: StringName = StringName(args["style"])
	var styles: Dictionary = (load("res://tests/bot/bot_player.gd") as GDScript).get_script_constant_map()["STYLES"]
	_rng.seed = int(args["seed"]) * 7919 + hash(String(args["area"]))
	seed(_rng.seed)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_input = BotInput.new(get_tree())
	_tactics = (load("res://tests/bot/bot_mini_tactics.gd") as GDScript).new(_input, _rng, styles.get(style_name, styles[&"normal"]), style_name)
	var kit: Array = AREAS[args["area"]]
	if int(kit[1]) > 7:
		GameState.unlock_area(GameState.FOREST_AREA, false)
		GameState.unlock_area(GameState.RUINS_AREA, false)
		GameState.world.set_flag(&"root_coal_shard")
	while GameState.hearth_level < int(kit[1]) and GameState.kindle_hearth(true):
		pass
	var weapon: WeaponData = load("res://data/items/%s.tres" % args["weapon"])
	GameState.equip_weapon(weapon)
	for i: int in int(kit[2]):
		GameState.upgrade_weapon(weapon, true)
	GameState.pay_owed_skills(false)
	if args["room"] != "all":
		for id: String in String(args["room"]).split(","):
			_list.append(StringName(id))
	_travel()


func _travel() -> void:
	_state = &"travel"
	_input.call(&"release_all")
	FixedDungeon._memory_day = ""
	var floor_number: int = int(args["floor"])
	match args["area"]:
		"forest":
			GameState.unlock_area(GameState.FOREST_AREA, false)
			MineTravel.next_forest_floor = floor_number
		"ruins":
			GameState.unlock_area(GameState.RUINS_AREA, false)
			MineTravel.next_ruins_floor = floor_number
		"cellar":
			MineTravel.next_cellar_floor = floor_number
		_:
			MineTravel.next_floor = floor_number
	SceneRouter.go_to.call_deferred(AREAS[args["area"]][0], &"entrance")
	_wait = 1.2


func _process(delta: float) -> void:
	if _input == null or finished:
		return
	_time += delta
	_input.call(&"tick")
	_error_lines.append_array(_errors.call(&"take"))
	if get_tree().paused:
		_input.call(&"tap", &"ui_cancel")
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var level: FixedDungeon = SceneRouter.get_current_level() as FixedDungeon
	if level == null or level.get_player() == null:
		return
	if _state == &"travel":
		if _list.is_empty():
			_list_rooms(level)
		_enter(level)
		return
	_play(level, delta)


func _list_rooms(level: FixedDungeon) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.has_meta(&"mini_boss") or enemy == level.boss:
			continue
		var id: StringName = level.get_room_id(level.room_index_at(enemy.global_position))
		if id != &"" and not _list.has(id):
			_list.append(id)
	for spawn: Node in level.find_children("*", "MiniBossSpawn", true, false):
		_list.erase(level.get_room_id(level.room_index_at((spawn as Node2D).global_position)))
	_list.sort()


func _enter(level: FixedDungeon) -> void:
	var index: int = level.room_index_of(_list[_at])
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if level.room_index_at((node as Node2D).global_position) != index:
			node.remove_from_group(&"enemies")
			node.queue_free()
	var player: Player = level.get_player()
	# Doors in turn: every way in is tried.
	var links: Array[FloorLink] = []
	for link: FloorLink in level.floor_data.links:
		if link.joins(_list[_at]):
			links.append(link)
	var link: FloorLink = links[_rep % links.size()]
	var other: StringName = link.b if link.a == _list[_at] else link.a
	var door: Array = level.door_between(index, level.room_index_of(other))
	player.global_position = level.to_global((door[0] as Vector2) - Vector2(door[1] as Vector2i) * 56.0)
	player.reset_physics_interpolation()
	player.get_health().heal(20)
	GameState.lunchbox = [] as Array[ItemData]
	_bar = player.get_health().max_health
	_last_health = player.get_health().current_health
	if not player.get_hurtbox().hurt.is_connected(_on_hurt):
		player.get_hurtbox().hurt.connect(_on_hurt)
	_lost = 0
	_started = _time
	_state = &"fight"
	_wait = 0.1


func _on_hurt(damage: int, _knockback: Vector2, source: Node2D) -> void:
	var who: String = "?"
	if source != null and is_instance_valid(source):
		who = String((source.get_script() as Script).resource_path.get_file().get_basename()) if source.get_script() != null else String(source.name)
		if source is Enemy and (source as Enemy).moves != null and (source as Enemy).moves.current != null:
			who += ":%s" % (source as Enemy).moves.current.id
	_by[who] = int(_by.get(who, 0)) + damage


func _play(level: FixedDungeon, delta: float) -> void:
	var player: Player = level.get_player()
	var health: int = player.get_health().current_health
	if health < _last_health:
		_lost += _last_health - health
	_last_health = health
	if health <= 3:
		player.get_health().heal(20)
		_last_health = player.get_health().current_health
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and not enemy.is_queued_for_deletion() and (best == null
				or enemy.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = enemy
	if best == null or _time - _started > LIMIT:
		if best != null:
			_stuck += 1
		_end()
		return
	_tactics.call(&"step", level, player, best, delta)


func _end() -> void:
	_times.append(snappedf(_time - _started, 0.1))
	_losses.append(_lost)
	(_tactics.get(&"weapons") as RefCounted).call(&"release")
	_rep += 1
	if _rep >= int(args["reps"]):
		_report()
		_rep = 0
		_at += 1
		if _at >= _list.size():
			_input.call(&"release_all")
			for line: String in _error_lines.slice(0, 5):
				print("FAIL: " + line)
			exit_code = 0 if _error_lines.is_empty() else 1
			finished = true
			return
	_travel()


func _report() -> void:
	var sorted: Array[float] = _times.duplicate()
	sorted.sort()
	var sum: int = 0
	var bars: int = 0
	for lost: int in _losses:
		sum += lost
		bars += 1 if lost >= _bar else 0
	print("ROOM " + JSON.stringify({"room": _list[_at], "s": sorted[sorted.size() / 2], "lost": snappedf(float(sum) / _losses.size(), 0.1),
		"bar": _bar, "whole_bar": "%d/%d" % [bars, _losses.size()], "not_cleared": _stuck, "by": _by}))
	_times.clear()
	_losses.clear()
	_by.clear()
	_stuck = 0
