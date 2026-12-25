extends "res://tests/test_case.gd"
## VFX batch V0 (owner 2026-12-23): screen shake is an OPTION (Settings: Off / Light / Strong,
## default Light), only for very heavy hits. Normal hits never shake; Off never shakes.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const HAMMER: String = "res://data/items/smith_hammer.tres"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _camera() -> Camera2D:
	return player().get_node("%Camera") as Camera2D


func _shaker() -> ScreenShake:
	return _camera().get_node("ScreenShake") as ScreenShake


func _room(weapon_path: String) -> void:
	await start_main()
	tree.root.get_node("GameState").call("equip_weapon", load(weapon_path))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = Vector2(120, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


## Largest camera offset seen over `seconds`.
func _max_offset(seconds: float) -> float:
	var biggest: float = 0.0
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await tree.process_frame
		biggest = maxf(biggest, maxf(absf(_camera().offset.x), absf(_camera().offset.y)))
	return biggest


func _set_level(level: int) -> void:
	_saves().call("set_screen_shake", level)


func test_setting_defaults_to_light_and_round_trips() -> void:
	var settings: GameSettings = _saves().get("settings") as GameSettings
	check_eq(settings.screen_shake, GameSettings.SHAKE_LIGHT, "default Light")
	check_eq(GameSettings.shake_level, GameSettings.SHAKE_LIGHT, "applied")
	_set_level(GameSettings.SHAKE_STRONG)
	_saves().call("reset_settings")
	_saves().call("load_settings")
	check_eq(settings.screen_shake, GameSettings.SHAKE_STRONG, "Strong restored from settings.cfg")
	check_eq(GameSettings.shake_level, GameSettings.SHAKE_STRONG, "and applied")
	var config: ConfigFile = ConfigFile.new()
	config.set_value("display", "screen_shake", 7)
	config.save(_saves().call("get_settings_path"))
	_saves().call("load_settings")
	check_eq(settings.screen_shake, GameSettings.SHAKE_LIGHT, "a wrong value gives the default")


func test_settings_menu_cycles_off_light_strong() -> void:
	await start_main()
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	TranslationServer.set_locale("vi")
	menu.open()
	check_eq(menu.get_shake_text(), "Nhẹ", "shows Nhẹ by default")
	menu.press_shake()
	await tree.process_frame
	check_eq(menu.get_shake_text(), "Mạnh", "then Mạnh")
	check_eq(GameSettings.shake_level, GameSettings.SHAKE_STRONG, "applied at once")
	menu.press_shake()
	await tree.process_frame
	check_eq(menu.get_shake_text(), "Tắt", "then Tắt")
	var config: ConfigFile = ConfigFile.new()
	config.load(_saves().call("get_settings_path"))
	check_eq(config.get_value("display", "screen_shake", -1), GameSettings.SHAKE_OFF, "saved in settings.cfg")
	menu.press_shake()
	await tree.process_frame
	check_eq(menu.get_shake_text(), "Nhẹ", "back to Nhẹ")
	menu.close()


func test_amplitude_follows_the_level() -> void:
	check_eq(ScreenShake.amplitude(GameSettings.SHAKE_OFF, 1.0), 0.0, "Off: nothing")
	check(ScreenShake.amplitude(GameSettings.SHAKE_LIGHT, 1.0) > 0.0, "Light moves")
	check(ScreenShake.amplitude(GameSettings.SHAKE_STRONG, 1.0) > ScreenShake.amplitude(GameSettings.SHAKE_LIGHT, 1.0), "Strong moves more")
	check(ScreenShake.amplitude(GameSettings.SHAKE_STRONG, 1.0) <= 4.0, "never more than 4 px")


func test_ground_slam_shakes_only_when_the_option_allows() -> void:
	await _room(HAMMER)
	var body: Player = player() as Player
	_set_level(GameSettings.SHAKE_OFF)
	check(body.use_special(Vector2.RIGHT), "slam starts")
	(body.get_node("WeaponPivot") as PlayerAttack).release_special()
	check_eq(await _max_offset(1.0), 0.0, "Off: the camera never moves")
	await wait(0.4)
	_attack_special_ready(body)
	_set_level(GameSettings.SHAKE_LIGHT)
	check(body.use_special(Vector2.RIGHT), "slam again")
	(body.get_node("WeaponPivot") as PlayerAttack).release_special()
	var light_offset: float = await _max_offset(1.0)
	var light: float = _shaker().peak_size
	check(light > 0.0 and light <= ScreenShake.amplitude(GameSettings.SHAKE_LIGHT, 1.0), "Light: a small shake (%s px)" % light)
	check(light_offset <= ScreenShake.amplitude(GameSettings.SHAKE_LIGHT, 1.0), "Light never moves past its size (%s px)" % light_offset)
	await wait(0.5)
	check_eq(_camera().offset, Vector2.ZERO, "camera back at rest")
	_attack_special_ready(body)
	_set_level(GameSettings.SHAKE_STRONG)
	check(body.use_special(Vector2.RIGHT), "slam a third time")
	(body.get_node("WeaponPivot") as PlayerAttack).release_special()
	await _max_offset(1.0)
	var strong: float = _shaker().peak_size
	check(strong > light, "Strong shakes more (%s > %s px)" % [strong, light])


func test_normal_hits_never_shake_even_on_strong() -> void:
	await _room(PICKAXE)
	_set_level(GameSettings.SHAKE_STRONG)
	var miner: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(14, 0))
	miner.set_target(null)
	await wait_physics(2)
	miner.get_health().max_health = 60  # it must outlive the combo
	miner.get_health().current_health = 60
	var hp: int = miner.get_health().current_health
	var biggest: float = 0.0
	for swing: int in 3:
		(player() as Player).attack_towards(Vector2.RIGHT)
		biggest = maxf(biggest, await _max_offset(0.5))
	check(miner.get_health().current_health < hp, "the swings hit")
	check_eq(biggest, 0.0, "a normal combo does not shake")
	check(not _shaker().is_shaking(), "nothing queued")


func test_hammer_shakes_only_at_charge_level_3() -> void:
	await _room(HAMMER)
	_set_level(GameSettings.SHAKE_LIGHT)
	var attack: PlayerAttack = player().get_node("WeaponPivot") as PlayerAttack
	check(attack.begin_charge(), "charge 1 starts")
	await wait_physics(1)
	check(attack.release_charge(Vector2.RIGHT), "released at level 0")
	check_eq(await _max_offset(0.8), 0.0, "an uncharged hammer swing does not shake")
	await wait(0.8)
	check(attack.begin_charge(), "charge 2 starts")
	for i: int in 240:
		if attack.get_charge_level() >= 3:
			break
		await tree.physics_frame
	check_eq(attack.get_charge_level(), 3, "reached level 3")
	attack.release_charge(Vector2.RIGHT)
	check(await _max_offset(0.8) > 0.0, "a level-3 hammer blow shakes")


func test_shake_stops_while_paused() -> void:
	await start_main()
	_set_level(GameSettings.SHAKE_STRONG)
	EventBus.screen_shake_requested.emit(1.0)
	check(_shaker().is_shaking(), "shaking")
	tree.paused = true
	await tree.process_frame
	await tree.process_frame
	check_eq(_camera().offset, Vector2.ZERO, "paused: camera at rest")
	tree.paused = false


func _attack_special_ready(body: Player) -> void:
	var special: WeaponSpecial = (body.get_node("WeaponPivot") as PlayerAttack).get_special()
	special.cooldown_left = 0.0
