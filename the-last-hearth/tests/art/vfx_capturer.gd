extends Node
## Drives tests/art/capture_vfx.gd: plays each review scene with "Tạm" then "Mới" and saves frames.

const SCENES: Array[String] = ["combo", "coal_blast", "fire_parry", "foreman_phase", "miniboss_death", "maren", "miner"]
const WEAPONS: Array[String] = ["res://data/items/rusty_pickaxe.tres", "res://data/items/kitchen_cleaver.tres",
		"res://data/items/smith_hammer.tres", "res://data/items/woodcutter_axe.tres"]
const MINER: String = "res://scenes/enemies/hollow_miner.tscn"
const BAT: String = "res://scenes/enemies/ash_bat.tscn"
const FOREMAN: String = "res://scenes/enemies/hollow_foreman.tscn"
const OVERSEER: String = "res://scenes/enemies/minibosses/chain_overseer.tscn"

var out_dir: String = "user://vfx_shots"
var only: String = "all"
## Styles to record, in order: tam (placeholders), v1, v2 (Phong cách v2). "moi" = the latest.
var styles: PackedStringArray = ["tam", "moi"]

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
		if only == "all" and scene in ["maren", "miner"]:
			continue
		for style: String in styles:
			ArtStyle.set_version(1 if style == "v1" else ArtStyle.LATEST_VERSION)
			settings.call(&"set_new_art", style != "tam")
			await call("_scene_" + scene, scene + "_" + style)
	ArtStyle.set_version(ArtStyle.LATEST_VERSION)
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
		if miner.state == Enemy.State.WINDUP and float(miner.call(&"_current_windup")) - float(miner.get(&"_state_time")) <= 0.1:
			break
		await get_tree().physics_frame
	player.use_skill(parry.slot)
	await _wait(1.6)
	_stop()


func _scene_foreman_phase(take: String) -> void:
	# The Foreman is spawned in the test room (same as test_vfx): the phase change is what matters.
	var level: Node = await _room()
	var player: Player = _player(level)
	player.global_position = Vector2(260, 170)
	player.reset_physics_interpolation()
	var boss: BossEnemy = _enemy(level, FOREMAN, Vector2(70, 0), true) as BossEnemy
	await _wait(1.0)
	_record(take)
	await _wait(0.4)
	var data: BossData = boss.data as BossData
	var ratio: float = data.phases[1].from_ratio if not data.phases.is_empty() else data.phase2_health_ratio
	var health: HealthComponent = boss.get_health()
	health.take_damage(health.current_health - int(health.max_health * ratio))
	await _wait(2.4)
	_stop()


## Phong cách v2: Maren walks, swings the full pickaxe combo, then rolls.
func _scene_maren(take: String) -> void:
	var level: Node = await _room()
	var player: Player = _player(level)
	_state.call(&"equip_weapon", load(WEAPONS[0]))
	player.global_position = Vector2(200, 180)
	player.reset_physics_interpolation()
	await _frames(2)
	_record(take)
	await _hold(&"movement_right", 1.0)
	await _hold(&"movement_down", 0.5)
	await _hold(&"movement_left", 0.6)
	var attack: PlayerAttack = player.get_node("WeaponPivot") as PlayerAttack
	for i: int in 3:
		attack.attack_towards(player.global_position + Vector2(40, 0))
		await _wait(0.42)
	await _wait(0.3)
	Input.action_press(&"movement_right")
	await _frames(2)
	Input.action_press(&"dodge")
	await _frames(2)
	Input.action_release(&"dodge")
	await _wait(0.5)
	Input.action_release(&"movement_right")
	await _wait(0.4)
	_stop()


## Phong cách v2: a Hollow Miner winds up, swings at Maren, then dies.
func _scene_miner(take: String) -> void:
	var level: Node = await _room()
	var player: Player = _player(level)
	player.global_position = Vector2(260, 180)
	player.reset_physics_interpolation()
	player.set(&"invulnerable", true)
	var miner: Enemy = _enemy(level, MINER, Vector2(30, 0), false)
	await _frames(2)
	_record(take)
	for i: int in 300:
		if miner.state == Enemy.State.ATTACK:
			break
		await get_tree().physics_frame
	await _wait(0.6)
	miner.get_health().take_damage(9999)
	await _wait(1.4)
	_stop()


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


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
