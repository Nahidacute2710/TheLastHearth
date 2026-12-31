extends SceneTree
## D7: films Maren doing one thing after the other in the test room, cropped around her, for the
## before/after GIFs (docs/ART_BIBLE.md §10.16). Needs a renderer (xvfb-run), --fixed-fps 60:
##   -s res://tests/art/capture_moves.gd -- out=DIR weapon=rusty_pickaxe level=0 branch=0 acts=combo,f3,roll dir=1,0
## acts: idle run runup rundown combo f1 f2 f3 roll guard hold parry hurt eat charge special cast die relight
## enemy=<scene name> films a creature instead: acts are its own moves (or walk, hurt, crack, relight).

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const STEP: int = 3
const VIEW: Vector2 = Vector2(150, 112)

var args: Dictionary = {"out": "/tmp/moves", "weapon": "rusty_pickaxe", "level": "0", "branch": "0", "acts": "idle,run,combo", "dir": "1,0", "enemy": "", "far": "70", "tall": "0"}
var _router: Node
var _state: Node
var _player: Node2D
var _subject: Node2D
var _dir: String = ""
var _frame: int = 0
var _aim: Vector2 = Vector2.RIGHT
var _at: Vector2 = Vector2.ZERO


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_run.call_deferred()


func _run() -> void:
	_router = root.get_node("SceneRouter")
	_state = root.get_node("GameState")
	var saves: Node = root.get_node("SaveManager")
	DirAccess.make_dir_recursive_absolute("user://art_capture_saves/")
	saves.set(&"save_dir", "user://art_capture_saves/")
	saves.set(&"settings_dir", "user://art_capture_saves/")
	root.size = Vector2i(1280, 720)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	main.call(&"start_new_game", false)
	await _wait(0.5)
	saves.call(&"set_show_hints", false)
	var weapon: Resource = load("res://data/items/%s.tres" % args["weapon"])
	_state.call(&"own_weapon", weapon.get(&"id")) if _state.has_method(&"own_weapon") else null
	var level: int = int(args["level"])
	(_state.get(&"weapon_levels") as Dictionary)[weapon.get(&"id")] = level
	if level >= 3 and int(args["branch"]) > 0:
		(_state.get(&"weapon_branches") as Dictionary)[weapon.get(&"id")] = (weapon.get(&"branches") as Array)[int(args["branch"]) - 1]
	_state.call(&"equip_weapon", weapon)
	_router.call(&"go_to", &"test_room")
	await _wait(1.2)
	var room: Node2D = _router.call(&"get_current_level") as Node2D
	_player = room.find_child("Player", true, false) as Node2D
	_player.call(&"set_god_mode", true)
	var parts: PackedStringArray = str(args["dir"]).split(",")
	_aim = Vector2(float(parts[0]), float(parts[1]))
	_subject = _player if str(args["enemy"]).is_empty() else _creature(room)
	await _wait(0.8 if _subject != _player else 0.0)
	process_frame.connect(_shoot)
	for act: String in str(args["acts"]).split(","):
		_dir = str(args["out"]).path_join(act)
		DirAccess.make_dir_recursive_absolute(_dir)
		_frame = 0
		_look(_aim)
		await _do(act)
		_dir = ""
		for name_of: StringName in [&"movement_left", &"movement_right", &"movement_up", &"movement_down"]:
			Input.action_release(name_of)
		await _wait(0.5)
	quit(0)


## Puts the creature `far` px from Maren; it starts nothing on its own until an act asks for it.
func _creature(room: Node2D) -> Node2D:
	for folder: String in ["", "minibosses/", "ruins/", "cellar/", "celebrant/", "antler/", "foreman/"]:
		var path: String = "res://scenes/enemies/%s%s.tscn" % [folder, args["enemy"]]
		if ResourceLoader.exists(path):
			var enemy: Node2D = (load(path) as PackedScene).instantiate() as Node2D
			room.call(&"add_enemy", enemy, _player.global_position + _aim.normalized() * float(args["far"]))
			return enemy
	push_error("no creature %s" % args["enemy"])
	return null


func _do_creature(act: String) -> void:
	var runner: RefCounted = _subject.get(&"moves") as RefCounted
	if runner != null:
		runner.call(&"rest", 60.0)
	match act:
		"walk":
			_subject.global_position += _aim.normalized() * 50.0
			_subject.call(&"reset_physics_interpolation")
			await _wait(1.6)
		"hurt":
			for i: int in 2:
				(_subject.call(&"get_hurtbox") as Node).call(&"receive_hit", 1, _aim * 60.0, _player)
				await _wait(0.5)
		"crack", "relight":
			(_subject.get(&"crack") as Object).call(&"add", 9999.0)
			await _wait(1.2)
			if act == "relight":
				_subject.call(&"relit", _player)
				await _wait(1.6)
		_:
			for i: int in 120:
				if int(_subject.get(&"state")) <= 1:
					break
				await physics_frame
			runner.set(&"_wait", 0.0)
			runner.call(&"queue", StringName(act))
			for i: int in 40:
				if int(_subject.get(&"state")) == 2:
					break
				await physics_frame
			for i: int in 420:
				if not is_instance_valid(_subject) or int(_subject.get(&"state")) <= 1:
					break
				await physics_frame


func _look(toward: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = root.get_canvas_transform() * (_player.global_position + Vector2(0, -8) + toward.normalized() * 70.0) * (Vector2(root.size) / root.get_visible_rect().size)
	event.global_position = event.position
	root.push_input(event)


func _attack() -> Node2D:
	return _player.call(&"get_attack") as Node2D


func _do(act: String) -> void:
	if _subject != _player:
		await _do_creature(act)
		return
	var attack: Node2D = _attack()
	match act:
		"idle":
			await _wait(1.2)
		"run", "runup", "rundown":
			Input.action_press({"run": &"movement_right", "runup": &"movement_up", "rundown": &"movement_down"}[act])
			await _wait(0.9)
		"combo":
			var blows: int = (_state.call(&"get_active_weapon").get(&"combo") as Array).size()
			for i: int in blows:
				attack.call(&"press_attack", _aim)
				attack.set(&"_attack_held", false)
				if attack.call(&"is_charging"):
					attack.call(&"release_attack", _aim)
				await _until_idle(attack, 0.02)
			await _wait(0.35)
		"f1", "f2", "f3":
			for i: int in int(act.right(1)):
				attack.call(&"press_attack", _aim)
				attack.set(&"_attack_held", false)
				if attack.call(&"is_charging"):
					attack.call(&"release_attack", _aim)
				if i < int(act.right(1)) - 1:
					await _until_idle(attack, 0.02)
			await _until_active(attack)
			attack.call(&"press_special", _aim)
			await _wait(1.3)
		"roll":
			_player.call(&"dodge", _aim)
			await _wait(0.6)
		"guard":
			(_player.call(&"get_guard") as Node).call(&"press")
			await _wait(1.0)
			(_player.call(&"get_guard") as Node).call(&"release")
		"parry":
			var guard: Node = _player.call(&"get_guard") as Node
			guard.call(&"press")
			await _wait(0.3)
			guard.set(&"parries", int(guard.get(&"parries")) + 1)
			await _wait(0.4)
			guard.call(&"release")
		"hurt":
			_player.set(&"state", 2)
			_player.set(&"_state_time_left", 0.25)
			_player.set(&"velocity", -_aim * 90.0)
			await _wait(0.7)
		"charge":
			attack.call(&"begin_charge")
			await _wait(1.8)
			attack.call(&"release_attack", _aim)
			await _wait(0.9)
		"special":
			attack.call(&"press_special", _aim)
			await _wait(0.9)
			attack.call(&"release_special")
			await _wait(0.9)
		"die":
			(_player.call(&"get_health") as Node).emit_signal(&"died")
			await _wait(1.0)
		_:
			await _wait(1.0)


func _until_idle(attack: Node2D, more: float) -> void:
	for i: int in 200:
		if int(attack.call(&"get_phase")) == 0:
			break
		await physics_frame
	await _wait(more)


func _until_active(attack: Node2D) -> void:
	for i: int in 200:
		if int(attack.call(&"get_phase")) >= 2:
			break
		await physics_frame


func _wait(seconds: float) -> void:
	for i: int in ceili(seconds * 60.0):
		await physics_frame


func _shoot() -> void:
	# Only the frames that are kept are drawn (needs --fixed-fps; take out if the game gets GPU particles).
	RenderingServer.render_loop_enabled = not _dir.is_empty() and (_frame + 2) % STEP == 0
	if _dir.is_empty():
		return
	if is_instance_valid(_subject):  # a relit one is gone: its soul stands where it stood
		_at = _subject.global_position
	_frame += 1
	if _frame % STEP != 0:
		return
	var image: Image = root.get_texture().get_image()
	var scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	var middle: Vector2 = root.get_canvas_transform() * (_at + Vector2(0, -16 - float(args["tall"]) * 0.5)) * scale
	var size: Vector2 = (VIEW + Vector2(0, float(args["tall"]))) * scale * root.get_canvas_transform().get_scale()
	var rect: Rect2i = Rect2i(Vector2i(middle - size * 0.5), Vector2i(size)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.get_region(rect).save_png(_dir.path_join("%03d.png" % (_frame / STEP)))
