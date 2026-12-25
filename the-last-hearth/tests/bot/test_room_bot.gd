extends SceneTree
## C1.6: narrow-scope bot for the combat test room. Enters with ` (backtick) and plays only through input
## (keys, actions, pointer): every weapon against every enemy kind, with combos, specials and skills,
## then a round on the armoured dummy. Fails on any engine/script error or if nothing could be killed.
## Usage (from the-last-hearth/):
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot/test_room_bot.gd [-- seed=1 fight=20]
## Exit code 0 = no errors and every weapon killed at least one enemy.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
const BotLogger: GDScript = preload("res://tests/bot/bot_logger.gd")
const ENEMY_KINDS: int = 7
const WEAPONS: int = 4
const REACH: float = 26.0
const ATTACK_EVERY: float = 0.25
const SPECIAL_EVERY: float = 2.5
const SKILL_EVERY: float = 1.5
const DUMMY_TIME: float = 6.0
const SETUP_FRAMES: int = 30

var args: Dictionary = {"seed": "1", "fight": "20"}
var _main: Node = null
var _input: RefCounted = null
var _errors: Logger = null
var _error_lines: PackedStringArray = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Plan: list of steps {key, weapon, kind} run in order.
var _plan: Array[Dictionary] = []
var _step: int = -1
var _step_time: float = 0.0
var _attack_wait: float = 0.0
var _special_wait: float = 0.0
var _skill_wait: float = 0.0
var _frames: int = 0
var _kills_by_weapon: Dictionary[int, int] = {}
var _specials_used: int = 0
var _skills_used: int = 0
var _dummy_breaks: int = 0
var _done: bool = false
var _setup_wait: int = 0
var SceneRouter: Node
var GameState: Node
var EventBus: Node
var SaveManager: Node


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_errors = BotLogger.new() as Logger
	OS.add_logger(_errors)
	_start.call_deferred()


func _start() -> void:
	SceneRouter = root.get_node("SceneRouter")
	GameState = root.get_node("GameState")
	EventBus = root.get_node("EventBus")
	SaveManager = root.get_node("SaveManager")
	_rng.seed = int(args["seed"])
	root.size = Vector2i(1280, 720)
	var dir: String = "user://bot_saves/test_room/"
	DirAccess.make_dir_recursive_absolute(dir)
	SaveManager.save_dir = dir
	SaveManager.settings_dir = dir
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	_main.call(&"start_new_game", false)
	_input = BotInput.new(self)
	EventBus.skill_used.connect(func(_slot: int, _cooldown: float) -> void: _skills_used += 1)
	EventBus.enemy_died.connect(_on_enemy_died)
	for weapon: int in WEAPONS:
		for kind: int in ENEMY_KINDS:
			_plan.append({"weapon": weapon, "kind": kind})
		_plan.append({"weapon": weapon, "kind": -1})
	print("test room bot: %d steps" % _plan.size())


func _process(delta: float) -> bool:
	if _input == null or _done:
		return _done
	_frames += 1
	_input.call(&"tick")
	_error_lines.append_array((_errors as Object).call(&"take"))
	if _frames == 30:
		_key(KEY_QUOTELEFT)
		return false
	if _frames < 90:
		return false
	if SceneRouter.current_level_id != &"test_room":
		_error_lines.append("not in the test room (%s)" % SceneRouter.current_level_id)
		_finish()
		return false
	if _setup_wait > 0:
		_setup_wait -= 1
		if _setup_wait == 0:
			_set_up_step()
		return false
	_step_time += delta
	var step_over: bool = _step < 0 or _step_time >= _step_limit() or (_plan[_step]["kind"] >= 0 and _step_time > 1.0 and _target() == null)
	if step_over:
		_next_step()
		return false
	_fight(delta)
	return false


func _step_limit() -> float:
	return DUMMY_TIME if _plan[_step]["kind"] < 0 else float(args["fight"])


## Each step starts in a fresh room (`): a skill may have left Maren in an alcove.
func _next_step() -> void:
	_input.call(&"release_all")
	_step += 1
	_step_time = 0.0
	if _step >= _plan.size():
		_finish()
		return
	_key(KEY_QUOTELEFT)
	_setup_wait = SETUP_FRAMES


func _set_up_step() -> void:
	var step: Dictionary = _plan[_step]
	if _step == 0:
		print("test room bot: start weapon %s" % (GameState.equipped_weapon.resource_path if GameState.equipped_weapon != null else "none"))
	if (_step == 0 and not _holds_pickaxe()) or (_step > 0 and step["weapon"] != _plan[_step - 1]["weapon"]):
		_key(KEY_G)
	_key(KEY_T)
	if step["kind"] >= 0:
		_key(KEY_2 + step["kind"])


func _fight(delta: float) -> void:
	var player: Node2D = _player()
	var target: Node2D = _target()
	if player == null or target == null:
		_input.call(&"stop")
		return
	var to: Vector2 = target.global_position - player.global_position
	_input.call(&"point_world", target.global_position)
	if to.length() > REACH:
		_input.call(&"move", to)
	else:
		_input.call(&"stop")
	_attack_wait -= delta
	_special_wait -= delta
	_skill_wait -= delta
	# Like a player: stop swinging when the special is due and press it once the swing ends.
	# D2: right-click inside a combo is a finisher, so no swings here either.
	# The pickaxe on the dummy: press the special only in reach and skip skills, so the armour
	# check does not depend on a dash or a parry stance eating the press (it did, randomly).
	var armour_round: bool = _plan[_step]["kind"] < 0 and _plan[_step]["weapon"] == 0
	var special_range: float = REACH * 1.6 if armour_round else 90.0
	var special_due: bool = to.length() <= special_range and _special_wait <= 0.0
	var swinging: bool = player.call(&"get_attack").call(&"is_swinging")
	if special_due and not swinging:
		_input.call(&"tap", &"special")
		_specials_used += 1
		_special_wait = SPECIAL_EVERY
	elif _special_wait < SPECIAL_EVERY - 0.45 and _special_wait > SPECIAL_EVERY - 1.2 and player.call(&"get_attack").call(&"get_special").call(&"takes_every_press"):
		_input.call(&"tap", &"special")  # D2: fly to the thrown pickaxe
	elif not armour_round and not special_due and to.length() <= REACH * 1.6 and _attack_wait <= 0.0 \
			and not player.call(&"get_attack").call(&"get_special").call(&"takes_every_press"):  # a swing would call the pickaxe home
		_input.call(&"tap", &"attack")
		_attack_wait = ATTACK_EVERY
	if _skill_wait <= 0.0 and not armour_round:
		_input.call(&"tap", [&"skill_3", &"skill_1", &"skill_2"][_rng.randi_range(0, 2)])
		_skill_wait = SKILL_EVERY
	if armour_round and target.has_method(&"is_armor_broken") and target.call(&"is_armor_broken"):
		_dummy_breaks += 1


## Nearest living enemy; the dummy only on dummy steps.
func _target() -> Node2D:
	var player: Node2D = _player()
	if player == null:
		return null
	var dummy_step: bool = _plan[_step]["kind"] < 0
	var room: Node = SceneRouter.call(&"get_current_level")
	var dummy: Node = room.get(&"dummy") if room != null else null
	if dummy_step:
		return dummy as Node2D if dummy != null and is_instance_valid(dummy) else null
	var best: Node2D = null
	for node: Node in get_nodes_in_group(&"enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or enemy == dummy or enemy.is_queued_for_deletion():
			continue
		if best == null or enemy.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = enemy
	return best


func _holds_pickaxe() -> bool:
	return GameState.equipped_weapon != null and GameState.equipped_weapon.resource_path.ends_with("rusty_pickaxe.tres")


func _player() -> Node2D:
	var room: Node = SceneRouter.call(&"get_current_level")
	return room.call(&"get_player") as Node2D if room != null else null


func _on_enemy_died(enemy_data: EnemyData, _at: Vector2) -> void:
	if enemy_data != null and enemy_data.id == &"training_dummy":
		return
	if _step >= 0 and _step < _plan.size():
		var weapon: int = _plan[_step]["weapon"]
		_kills_by_weapon[weapon] = _kills_by_weapon.get(weapon, 0) + 1


func _key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)


func _finish() -> void:
	_done = true
	_input.call(&"release_all")
	_error_lines.append_array((_errors as Object).call(&"take"))
	var ok: bool = _error_lines.is_empty()
	for weapon: int in WEAPONS:
		if _kills_by_weapon.get(weapon, 0) == 0:
			ok = false
			print("FAIL: weapon %d killed nothing" % weapon)
	if _dummy_breaks == 0:
		ok = false
		print("FAIL: the pickaxe special never broke the dummy's armour")
	for line: String in _error_lines:
		print("FAIL: %s" % line)
	print("test room bot: %d s game time, kills per weapon %s, specials %d, skills used %d, armour-broken frames %d, errors %d" % [
		int(_frames / 60.0), str(_kills_by_weapon), _specials_used, _skills_used, _dummy_breaks, _error_lines.size()])
	print("test room bot: %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
