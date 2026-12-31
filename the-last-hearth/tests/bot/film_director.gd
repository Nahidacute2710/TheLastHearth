extends Node
## D6.1: staged shots for the trailer and the Steam pictures (tools/film/film.sh, script staged_film).
## The game, its rooms, creatures, blows and effects are the real ones; only who stands where, which
## move the boss starts with and where the camera looks is decided here, so nobody hides anybody.
##   tools/film/film.sh S_fore staged_film 1920x1080 cue 1 shot=fore save=film_late

## Started by staged_film.gd.

const FIGHTER: GDScript = preload("res://tests/bot/mini_boss_fighter.gd")
const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")

const BARS: Array[String] = ["HUD", "DayGoldDisplay", "InteractionPrompt", "BossBar", "Toast", "HintBanner", "ThoughtBand", "HurtVignette"]

const HALF_VIEW: Vector2 = Vector2(320, 180)
const HALL: Vector2 = Vector2(768, 480)

var _bars_off: bool = false
var _args: Dictionary = {}
var _main: Node = null
var _input: RefCounted = null
var _camera: Camera2D = null
var _film: Node = null
var _boss: Enemy = null
var _maren: Player = null
var _level: FixedDungeon = null
var _centre: Vector2 = Vector2.ZERO
var _guide: Callable = Callable()


func setup(args: Dictionary) -> void:
	_args = args
	process_priority = 900
	process_mode = Node.PROCESS_MODE_ALWAYS  # panels stop the game, not the director
	name = &"FilmDirector"
	_start()


func _process(_delta: float) -> void:
	if _bars_off:
		_hide_bars(BARS)
	elif _args.has("still"):
		_hide_bars(["HintBanner", "ThoughtBand"])
		if not _args.has("toast"):
			_hide_bars(["Toast"])
		if _args["shot"] in ["crowd", "worker"]:  # the boss of the room was sent away
			_hide_bars(["BossBar"])
	if _input != null:
		_input.call(&"tick")


func _physics_process(_delta: float) -> void:
	if _guide.is_valid():
		_guide.call()


func _start() -> void:
	_main = get_tree().current_scene
	_film = get_tree().root.get_node("FilmCamera")
	_input = BotInput.new(get_tree())
	_unsaid([&"ANTLER_LANTERN_PROMPT", &"ALPHA_RING_PROMPT"])
	await _wait(0.8)
	await call(StringName("_shot_%s" % _args["shot"]))
	_film.call(&"cut")
	await _wait(0.1)
	get_tree().quit()


# --- What a director says -----------------------------------------------------------------------

func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await get_tree().physics_frame


## Down to the room of a boss, everyone else sent away; Maren `apart` pixels from him.
func _go(target: String, boss_at: Vector2, maren_at: Vector2, weapon: String = "rusty_pickaxe") -> void:
	var fighter: Node = FIGHTER.new() as Node
	get_tree().root.add_child(fighter)
	fighter.call(&"setup", {"target": target, "weapon": weapon, "verbose": "0"}, self)
	fighter.set_process(false)  # it only opens the door; the director plays
	fighter.call(&"_begin_try")
	await _wait(1.6)
	_level = SceneRouter.call(&"get_current_level") as FixedDungeon
	fighter.call(&"_enter_fight", _level)
	_boss = fighter.get(&"_boss") as Enemy
	_maren = _level.call(&"get_player") as Player
	_maren.get_health().max_health = 9
	_maren.get_health().heal(9)
	_boss.get_health().max_health *= 10  # the cuts are short: he stays in the phase he is in
	_boss.get_health().heal(9999)
	if _args.has("still"):
		_boss.get_health().take_damage(int(_boss.get_health().max_health * 0.2))
	var room: Rect2 = _level.rooms[_level.room_index_of(FIGHTER.TARGETS[target]["room"])]["rect"]
	var middle: Vector2 = _level.to_global(room.get_center())
	_centre = middle
	_put(_boss, middle + boss_at)
	_put(_maren, middle + maren_at)
	await _wait(0.4)
	_put(_boss, middle + boss_at)
	_put(_maren, middle + maren_at)
	_look(middle + (boss_at + maren_at) * 0.5 + Vector2(0, -16))


func take() -> PackedStringArray:  # what the fighter asks its error log for
	return []


func _put(who: Node2D, at: Vector2) -> void:
	who.global_position = at
	who.set(&"velocity", Vector2.ZERO)
	who.reset_physics_interpolation()


## Whole pixels only: twice as close is still pixel art.
## still=1: a store picture: the whole room as the player sees it, with every bar. In the hall the
## picture stays inside the walls, like the game's own camera.
func _look(at: Vector2, zoom: float = 2.0) -> void:
	if _args.has("still"):
		zoom = 1.0
		if _level == null:
			at = (at + _at("shift")).clamp(HALF_VIEW, HALL - HALF_VIEW)
		else:
			at = _centre + _at("shift")
	if _camera == null or not is_instance_valid(_camera):
		_camera = Camera2D.new()
		_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		_level_node().add_child(_camera)
	_camera.zoom = Vector2(zoom, zoom)
	_camera.global_position = at.round()
	_camera.make_current()
	_camera.reset_physics_interpolation()


## D7: the camera goes along with a roll, so nobody ends up on the edge of the picture.
func _pan(way: Vector2, seconds: float) -> void:
	if _args.has("still"):
		return
	var glide: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	glide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glide.tween_property(_camera, "global_position", _camera.global_position + way, seconds)


func _level_node() -> Node:
	return SceneRouter.call(&"get_current_level")


## Advice for whoever plays, not for whoever watches.
func _unsaid(keys: Array[StringName]) -> void:
	var blank: Translation = Translation.new()
	blank.locale = TranslationServer.get_locale()
	for key: StringName in keys:
		blank.add_message(key, " ")
	var said: Translation = TranslationServer.get_translation_object(blank.locale)
	TranslationServer.remove_translation(said)
	TranslationServer.add_translation(blank)
	TranslationServer.add_translation(said)


## Every bar and line of text away, for as long as the shot lasts.
func _bars(shown: bool) -> void:
	_bars_off = not shown and not _args.has("still")


func _hide_bars(which: Array[String]) -> void:
	for id: String in which:
		var bar: CanvasItem = _main.find_child(id, true, false) as CanvasItem
		if bar != null:
			bar.self_modulate.a = 0.0
			bar.modulate.a = 0.0


func _aim() -> void:
	if is_instance_valid(_boss):
		_input.call(&"point_world", _boss.global_position + Vector2(0, -10))


## A point of the room of the fight, counted from its middle.
func _middle(x: float, y: float) -> Vector2:
	return _centre + Vector2(x, y)


func _run_to(at: Vector2) -> void:
	_guide = func() -> void:
		var way: Vector2 = at - _maren.global_position
		_input.call(&"move", way if way.length() > 4.0 else Vector2.ZERO)
		if way.length() <= 4.0:
			_guide = Callable()


## Every lantern of the clearing burns.
func _light_all() -> void:
	for node: Node in _level.find_children("*", "", true, false):
		if node is Lantern:
			(node as Lantern).light()


func _aim_at(who: Node2D) -> void:
	if is_instance_valid(who):
		_input.call(&"point_world", who.global_position + Vector2(0, -10))


func _nearest() -> Node2D:
	var best: Node2D = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and (best == null or enemy.global_position.distance_to(_maren.global_position) < best.global_position.distance_to(_maren.global_position)):
			best = enemy
	return best


func _call_up(kind: String, place: Vector2) -> void:
	(_level as Level).add_enemy((load("res://scenes/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy, _middle(place.x, place.y))


func _start_move(id: StringName) -> void:
	_boss.last_seen_position = _maren.global_position
	_boss.call("_change_state", Enemy.State.CHASE)
	_boss.moves.start(_boss.moves.get_move(id))


func _roll() -> void:
	_film.call(&"roll")


## Guard raised just before the blow of the move lands.
func _parry(id: StringName) -> void:
	_aim()
	_start_move(id)
	await _wait(_boss.moves.windup_time() - 0.08)
	_aim()
	_input.call(&"press", &"guard")
	await _wait(0.25)
	_input.call(&"release", &"guard")


func _swing(times: int, gap: float) -> void:
	for i: int in times:
		_aim()
		_input.call(&"tap", &"attack")
		await _wait(gap)


# --- The shots ----------------------------------------------------------------------------------

## The staff comes down, she turns it aside and answers.
func _shot_fore() -> void:
	await _go("foreman", Vector2(26, 0), Vector2(-26, 4), "smith_hammer")
	_look(_middle(0, -40), 3.0)
	_bars(false)
	await _wait(1.8)
	_roll()
	await _parry(&"staff")
	_input.call(&"tap", &"special")
	await _wait(0.9)
	await _swing(3, 0.5)
	await _wait(0.8)


## The chain cracks past her, she answers with a full combo.
func _shot_over() -> void:
	await _go("overseer", Vector2(40, 0), Vector2(-30, 6), "kitchen_cleaver")
	_look(_middle(0, -14), float(_args.get("near", "2")))
	_bars(_args.has("bars"))
	GameState.set_warmth(100)
	await _wait(0.8)
	_roll()
	await _parry(StringName(_args.get("move", "lash")))
	_input.call(&"tap", &"special")
	await _wait(0.7)
	_aim()
	_input.call(&"tap", &"skill_1")
	await _wait(0.9)
	_start_move(&"ring")
	await _wait(1.6)


## The antlers come straight at her: a step aside, then the axe.
func _shot_antler() -> void:
	await _go("antler", Vector2(80, 0), Vector2(-60, 0), "woodcutter_axe")
	_light_all()
	_look(_middle(0, 0))
	_bars(_args.has("bars"))
	await _wait(0.8)
	_roll()
	_aim()
	_start_move(&"charge")
	await _wait(_boss.moves.windup_time() + 0.05)
	_input.call(&"move", Vector2(0, 1))
	_input.call(&"tap", &"dodge")
	_pan(Vector2(0, 30), 0.45)
	await _wait(0.05)
	_input.call(&"move", Vector2.ZERO)
	await _wait(1.6)


## Husband and wife, bread shovel and rolling pin.
func _shot_bakers() -> void:
	await _go("bakers", Vector2(30, 10), Vector2(-30, 16), "smith_hammer")
	_look(_middle(0, -14))
	_bars(false)
	await _wait(0.8)
	_put(_boss, _middle(30, 10))
	_put(_maren, _middle(-30, 16))
	_roll()
	await _parry(StringName(_args.get("move", "peel_round")))
	_input.call(&"tap", &"special")
	await _wait(0.9)
	await _swing(2, 0.5)


func _shot_antler_sweep() -> void:
	await _go("antler", Vector2(30, 0), Vector2(-34, 4), "woodcutter_axe")
	_light_all()
	_look(_middle(0, -26))
	_bars(_args.has("bars"))
	await _wait(0.8)
	_roll()
	await _parry(&"sweep")
	await _swing(4, 0.36)
	_input.call(&"tap", &"special")
	await _wait(1.0)


func _shot_alpha() -> void:
	await _go("alpha", Vector2(34, 0), Vector2(-26, 6), "kitchen_cleaver")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy != _boss:
			enemy.queue_free()
	_look(_middle(0, -12))
	_bars(false)
	await _wait(0.8)
	_put(_boss, _middle(38, 0))
	_put(_maren, _middle(-18, 6))
	_roll()
	await _parry(&"jaws")
	await _wait(0.1)
	_input.call(&"tap", &"skill_1")
	await _wait(1.6)


func _shot_captain() -> void:
	await _go("captain", Vector2(26, 0), Vector2(-20, 4), "smith_hammer")
	_look(_middle(0, -18))
	_bars(false)
	await _wait(0.8)
	_roll()
	await _parry(&"thrust")
	_input.call(&"tap", &"special")
	await _wait(0.8)
	await _swing(3, 0.5)


## boss=<whose floor> room=<id> from=<x,y> to=<x,y> look=<x,y> pan=<x,y a second>: on her way through a room.
func _shot_walk() -> void:
	await _go(_args["boss"], Vector2(0, -400), Vector2.ZERO)
	_boss.remove_from_group(&"enemies")
	_boss.queue_free()
	var room: Rect2 = _level.rooms[_level.room_index_of(StringName(_args["room"]))]["rect"]
	_centre = _level.to_global(room.get_center())
	_put(_maren, _centre + _at("from"))
	_look(_centre + _at("look"), float(_args.get("near", "2")))
	_bars(false)
	await _wait(1.2)
	_put(_maren, _centre + _at("from"))
	_roll()
	_run_to(_centre + _at("to"))
	var start: Vector2 = _camera.global_position
	for i: int in 150:
		await get_tree().physics_frame
		_camera.global_position = start + _at("pan") * (i / 60.0)


func _at(name_of: String) -> Vector2:
	var parts: PackedStringArray = String(_args.get(name_of, "0,0")).split(",")
	return Vector2(float(parts[0]), float(parts[1]))


## The furnace man lowers his head and runs; she lets him past.
func _shot_charge() -> void:
	await _go("foreman", Vector2(90, 0), Vector2(-60, 0), "smith_hammer")
	_look(_middle(10, -12))
	_bars(false)
	await _wait(1.8)
	_roll()
	_aim()
	_start_move(&"charge")
	await _wait(_boss.moves.windup_time() + 0.02)
	_input.call(&"move", Vector2(0, 1))
	_input.call(&"tap", &"dodge")
	_pan(Vector2(0, 42), 0.45)
	await _wait(0.05)
	_input.call(&"move", Vector2.ZERO)
	await _wait(1.4)


## room=<id>: the same scene in another room of the floor, whoever lives there sent away.
func _other_room(maren_at: Vector2) -> void:
	if not _args.has("room"):
		return
	var room: Rect2 = _level.rooms[_level.room_index_of(StringName(_args["room"]))]["rect"]
	_centre = _level.to_global(room.get_center()) + _at("spot")
	_put(_maren, _centre + maren_at)
	await _wait(1.6)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.queue_free()


## A shift of Hollow miners and what comes with them, against her embers and her pickaxe.
func _shot_crowd() -> void:
	await _go(_args.get("boss", "overseer"), Vector2(0, -200), Vector2(0, 20))
	_boss.remove_from_group(&"enemies")
	_boss.queue_free()
	await _other_room(Vector2(0, 20))
	_put(_maren, _middle(0, 20) + _at("from"))
	var miners: Array[Vector2] = [Vector2(-84, 0), Vector2(84, 6), Vector2(-60, 54), Vector2(66, 60), Vector2(-20, -44)]
	var bats: Array[Vector2] = [Vector2(-110, -40), Vector2(110, -40), Vector2(0, -80)]
	if _args.has("still"):  # all of them on one side, so that she stands free
		miners = [Vector2(48, -20), Vector2(42, 40), Vector2(88, 14), Vector2(104, 56), Vector2(100, -40)]
		bats = [Vector2(50, -70), Vector2(130, -8), Vector2(-24, -62)]
	for place: Vector2 in miners:
		_call_up("hollow_miner", place)
	for place: Vector2 in bats:
		_call_up("ash_bat", place)
	if _args.get("wide", "0") == "0":
		_look(_middle(0, 0))
	_bars(_args.has("bars"))
	GameState.set_warmth(100)
	await _wait(0.4 if _args.has("still") else 1.0)
	_input.call(&"point_world", _middle(46, 12) if _args.has("still") else _nearest().global_position)
	await _wait(0.1)
	_roll()
	_input.call(&"tap", &"skill_1")
	await _wait(0.5)
	for i: int in (2 if _args.has("still") else 9):
		_aim_at(_nearest())
		_input.call(&"tap", &"attack")
		await _wait(0.3)
	_input.call(&"tap", &"special")
	await _wait(1.2)


## One of the named: the miner falls apart and a person is standing there.
func _shot_worker() -> void:
	await _go(_args.get("boss", "overseer"), Vector2(0, -200), Vector2(-22, 4))
	_boss.remove_from_group(&"enemies")
	_boss.queue_free()
	await _other_room(Vector2(-22, 4))
	var of: WorkerData = WorkerDb.get_worker(StringName(_args.get("who", "wenna")))
	GameState.world.set_flag(of.saved_flag(), 0)
	var worker: Enemy = NamedWorker.make(of)
	(_level as Level).add_enemy(worker, _middle(24, 0))
	_look(_middle(0, -42), 3.0)
	_bars(false)
	await _wait(0.5)
	_aim_at(worker)
	worker.set_physics_process(false)
	_put(worker, _middle(20, 0))
	_put(_maren, _middle(-26, 4))
	await _wait(0.1)
	_roll()
	await _wait(1.0)
	_input.call(&"tap", &"attack")
	await _wait(0.16)
	worker.crack.add(999.0)
	worker.set_physics_process(true)
	await _wait(0.9)
	_put(worker, _middle(20, 0))
	_input.call(&"tap", &"interact")
	await _wait(5.0)


## At the stove: one dish chosen, the pot on the fire.
func _shot_stove() -> void:
	_maren = _level_node().call(&"get_player") as Player
	_look(Vector2(556, 112), 3.0)
	_bars(false)
	GameState.stash.add(load("res://data/items/cave_mushroom.tres"), 6)
	_put(_maren, Vector2(596, 142))
	await _wait(0.6)
	_roll()
	_run_to(Vector2(541, 113))  # beside the stove, so that both are seen
	await _wait(1.0)
	_input.call(&"move", Vector2.LEFT)
	await _wait(0.1)
	_input.call(&"move", Vector2.ZERO)
	_input.call(&"tap", &"interact")
	await _wait(0.7)
	_input.call(&"tap", &"ui_accept")
	await _wait(0.5)
	_input.call(&"tap", &"ui_cancel")
	await _wait(1.6)


## The evening of the same day: every guest has eaten, those who came back sit round the fire.
func _shot_home() -> void:
	_maren = _level_node().call(&"get_player") as Player
	for id: String in String(_args.get("who", "harl,ilse,wenna,corr")).split(","):
		var of: WorkerData = WorkerDb.get_worker(StringName(id))
		GameState.world.set_flag(of.saved_flag())
		GameState.world.set_flag(of.thanked_flag())
	for node: Node in get_tree().get_nodes_in_group(&"tavern_customers"):
		GameState.customer_served_day[node.call(&"get_visit_id")] = GameState.day
		node.call(&"_refresh")
	(_level_node().find_child("TavernFolk", true, false) as TavernFolk).arrange()
	_look(Vector2(592, 128), float(_args.get("near", "2")))
	_bars(false)
	_put(_maren, Vector2(480, 140))
	await _wait(2.0)
	_roll()
	_run_to(Vector2(556, 150))  # clear of the ivy that hangs over the edge of the hearth stone
	await _wait(5.0)


## Noon in the full hall: guests at the tables, those who came back about the house.
func _shot_full() -> void:
	_maren = _level_node().call(&"get_player") as Player
	for id: String in String(_args.get("who", "harl,ilse,wenna,corr,tam")).split(","):
		var of: WorkerData = WorkerDb.get_worker(StringName(id))
		GameState.world.set_flag(of.saved_flag())
		GameState.world.set_flag(of.thanked_flag())
	(_level_node().find_child("TavernFolk", true, false) as TavernFolk).arrange()
	_look(Vector2(384, 180))
	_bars(false)
	_put(_maren, Vector2(520, 196))
	await _wait(3.0)
	_roll()
	_run_to(Vector2(448, 272))
	await _wait(5.0)


# --- At home --------------------------------------------------------------------------------------

## guest=<name of the node> from=<x,y beside them> : she walks up with their dish and puts it down.
func _shot_serve() -> void:
	_maren = _level_node().call(&"get_player") as Player
	var guest: Node2D = _level_node().find_child(_args["guest"], true, false) as Node2D
	if _args.has("whole"):
		_look(guest.global_position + Vector2(40, -60), 1.0)
		_bars(false)
		_roll()
		await _wait(0.5)
		return
	if _args.has("list"):
		for node: Node in _level_node().find_children("*", "", true, false):
			if node is Customer:
				print("GUEST %s %s %s present=%s talk=%s" % [node.name, (node as Node2D).global_position, node.get(&"data").id, node.call(&"is_present"), node.call(&"has_new_dialogue")])
	var from: PackedStringArray = String(_args.get("from", "-60,10")).split(",")
	var middle: PackedStringArray = String(_args.get("look", "0,-22")).split(",")
	_look(guest.global_position + Vector2(float(middle[0]), float(middle[1])), float(_args.get("near", "3")))
	_bars(false)
	var data: CustomerData = guest.get(&"data") as CustomerData
	GameState.stash.add(data.wanted_item, 3)
	for part: String in String(_args.get("told", "")).split("|", false):
		GameState.set_flag(StringName(part))
	_put(_maren, guest.global_position + Vector2(float(from[0]), float(from[1])))
	await _wait(0.6)
	_roll()
	var goal: PackedStringArray = String(_args.get("to", "-18,8")).split(",")
	_run_to(guest.global_position + Vector2(float(goal[0]), float(goal[1])))
	await _wait(float(_args.get("walk", "1.0")))
	_input.call(&"tap", &"interact")
	await _wait(3.0)


## He is on his knees; the lantern goes up, the light finds the cracks, a person gets to their feet.
func _shot_relight() -> void:
	await _go(_args.get("who", "overseer"), Vector2(24, 0), Vector2(-24, 4))
	_look(_middle(0, -40), 3.0)
	_bars(false)
	await _wait(0.8)
	_aim()
	_boss.get_health().take_damage(_boss.get_health().current_health)
	await _wait(1.2)
	_put(_maren, _middle(-24, 4))
	_input.call(&"move", Vector2.RIGHT)
	await _wait(0.05)
	_input.call(&"move", Vector2.ZERO)
	_roll()
	await _wait(1.0)
	_input.call(&"tap", &"interact")
	await _wait(9.0)
