extends Node
## Drives tests/art/capture_vfx.gd: plays each review scene with "Tạm" then "Mới" and saves frames.

const SCENES: Array[String] = ["combo", "coal_blast", "fire_parry", "foreman_phase", "miniboss_death"]
const WEAPONS: Array[String] = ["res://data/items/rusty_pickaxe.tres", "res://data/items/kitchen_cleaver.tres",
		"res://data/items/smith_hammer.tres", "res://data/items/woodcutter_axe.tres"]
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BAT: String = "res://scenes/enemies/ash_bat.tscn"
const OVERSEER: String = "res://scenes/enemies/minibosses/chain_overseer.tscn"

var out_dir: String = "user://vfx_shots"
var only: String = "all"

var _recording: String = ""
var _frame: int = 0
var _tick: int = 0
var _router: Node = null
var _state: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	_router = get_tree().root.get_node("SceneRouter")
	_state = get_tree().root.get_node("GameState")
	var settings: Node = get_tree().root.get_node("SaveManager")
	settings.call(&"set_show_hints", false)
	settings.call(&"set_screen_shake", 1)
	await _wait(1.0)
	for scene: String in SCENES:
		if only != "all" and only != scene:
			continue
		for use_new: bool in [false, true]:
			settings.call(&"set_new_art", use_new)
			await call("_scene_" + scene, scene + ("_moi" if use_new else "_tam"))
	settings.call(&"set_new_art", true)
	print("VFX_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


func _physics_process(_delta: float) -> void:
	if _recording == "":
		return
	_tick += 1
	if _tick % 2 == 0:
		var image: Image = get_viewport().get_texture().get_image()
		image.save_png(out_dir.path_join(_recording).path_join("%04d.png" % _frame))
		_frame += 1


func _record(take: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir.path_join(take))
	_frame = 0
	_tick = 0
	_recording = take


func _stop() -> void:
	_recording = ""


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _room() -> Node:
	_router.call(&"go_to", &"test_room", &"default")
	await _wait(1.2)
	var level: Node = _router.call(&"get_current_level")
	var help: CanvasItem = level.find_child("Help", true, false) as CanvasItem
	if help != null:
		help.visible = false
	level.call(&"clear_enemies")
	var dummy: Node = level.get(&"dummy")
	if dummy != null and is_instance_valid(dummy):
		dummy.queue_free()
	await _frames(4)
	return level


func _player(level: Node) -> Player:
	return level.find_child("Player", true, false) as Player


func _enemy(level: Node, path: String, offset: Vector2, frozen: bool) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level.call(&"add_enemy", enemy, _player(level).global_position + offset)
	if frozen:
		enemy.set_target(null)
	return enemy


func _scene_combo(take: String) -> void:
	for path: String in WEAPONS:
		var level: Node = await _room()
		var player: Player = _player(level)
		_state.call(&"equip_weapon", load(path))
		player.global_position = Vector2(220, 160)
		player.reset_physics_interpolation()
		for i: int in 2:
			_enemy(level, MINER, Vector2(20 + i * 6, -6 + i * 12), true)
		await _frames(6)
		_record(take + "_" + path.get_file().get_basename())
		var attack: PlayerAttack = player.get_node("WeaponPivot") as PlayerAttack
		if (load(path) as WeaponData).can_charge():
			attack.begin_charge()
			await _wait(1.3)
			attack.release_charge(Vector2.RIGHT)
			await _wait(0.9)
		else:
			for press: int in 8:
				attack.press_attack(Vector2.RIGHT)
				attack.release_attack(Vector2.RIGHT)
				await _wait(0.2)
			await _wait(0.5)
		_stop()


func _scene_coal_blast(take: String) -> void:
	var level: Node = await _room()
	var player: Player = _player(level)
	level.call(&"unlock_everything")
	var blast: SkillData = SkillDB.get_skill(&"coal_blast")
	_state.call(&"equip_skill", blast.slot, &"coal_blast")
	player.global_position = Vector2(300, 170)
	player.reset_physics_interpolation()
	for i: int in 6:
		_enemy(level, MINER, Vector2.from_angle(TAU * i / 6.0) * 26.0, false)
	await _wait(0.5)
	_record(take)
	await _wait(0.2)
	player.use_skill(blast.slot)
	await _wait(1.8)
	_stop()


func _scene_fire_parry(take: String) -> void:
	var level: Node = await _room()
	var player: Player = _player(level)
	level.call(&"unlock_everything")
	var parry: SkillData = SkillDB.get_skill(&"fire_parry")
	_state.call(&"equip_skill", parry.slot, &"fire_parry")
	_state.call(&"equip_weapon", load(WEAPONS[0]))
	player.global_position = Vector2(300, 170)
	player.reset_physics_interpolation()
	var miner: Enemy = _enemy(level, MINER, Vector2(18, 0), false)
	await _frames(2)
	_record(take)
	# Parry just before the miner's real swing lands (the glint shows 0.35 s before).
	for i: int in 400:
		if miner.state == Enemy.State.WINDUP and miner.call(&"get_windup_left") <= 0.12 if miner.has_method(&"get_windup_left") else miner.state == Enemy.State.ATTACK:
			break
		await get_tree().physics_frame
	player.use_skill(parry.slot)
	await _wait(1.6)
	_stop()


func _scene_foreman_phase(take: String) -> void:
	_router.call(&"go_to", &"dungeon", &"default")
	await _wait(1.0)
	var debug: Node = get_tree().root.find_child("DebugTools", true, false)
	debug.call(&"go_to_boss_gate") if debug.has_method(&"go_to_boss_gate") else null
	await _wait(1.5)
	var level: Node = _router.call(&"get_current_level")
	var boss: BossEnemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node is BossEnemy:
			boss = node as BossEnemy
	if boss == null:
		push_warning("VFX capture: no boss found")
		return
	var player: Player = _player(level)
	player.global_position = boss.global_position + Vector2(-50, 10)
	player.reset_physics_interpolation()
	await _wait(0.8)
	_record(take)
	var health: HealthComponent = boss.get_health()
	var phase_two: int = int(health.max_health * 0.66)
	health.take_damage(health.current_health - phase_two)
	await _wait(2.4)
	_stop()


func _scene_miniboss_death(take: String) -> void:
	var level: Node = await _room()
	var player: Player = _player(level)
	_state.call(&"equip_weapon", load(WEAPONS[2]))
	player.global_position = Vector2(300, 170)
	player.reset_physics_interpolation()
	var boss: Enemy = _enemy(level, OVERSEER, Vector2(24, 0), true)
	await _wait(0.6)
	boss.get_health().take_damage(boss.get_health().current_health - 1)
	await _wait(1.2)
	_record(take)
	var attack: PlayerAttack = player.get_node("WeaponPivot") as PlayerAttack
	attack.begin_charge()
	await _frames(2)
	attack.release_charge(Vector2.RIGHT)
	await _wait(2.4)
	_stop()
