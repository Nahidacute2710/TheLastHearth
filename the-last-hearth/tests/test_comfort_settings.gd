extends "res://tests/test_case.gd"
## Lô Hoàn Thiện P3: text size, reduced flashes, a separate interface volume and pausing when the
## window loses focus. All kept in settings.cfg, applied at once, shown in the settings menu.

const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"


func after_each() -> void:
	tree.root.get_node("SaveManager").call("reset_settings")
	await super.after_each()


func _settings() -> GameSettings:
	return tree.root.get_node("SaveManager").get("settings") as GameSettings


func _menu() -> SettingsMenu:
	return main.find_child("SettingsMenu", true, false) as SettingsMenu


func test_defaults_and_config_round_trip() -> void:
	var settings: GameSettings = GameSettings.new()
	check(not settings.large_text and not settings.reduced_flashes, "normal text, full flashes by default")
	check(settings.pause_on_focus_loss, "pause on focus loss on by default")
	check(GameSettings.BUSES.has(&"UI"), "interface volume")
	settings.large_text = true
	settings.reduced_flashes = true
	settings.pause_on_focus_loss = false
	settings.volumes[&"UI"] = 0.4
	var copy: GameSettings = GameSettings.new()
	copy.from_config(settings.to_config())
	check(copy.large_text and copy.reduced_flashes and not copy.pause_on_focus_loss, "saved and loaded")
	check(is_equal_approx(copy.volumes[&"UI"], 0.4), "UI volume saved")
	var junk: ConfigFile = ConfigFile.new()
	junk.set_value("display", "large_text", "yes")
	junk.set_value("display", "reduced_flashes", 3)
	junk.set_value("general", "pause_on_focus_loss", "no")
	copy.from_config(junk)
	check(not copy.large_text and not copy.reduced_flashes and copy.pause_on_focus_loss, "wrong types keep defaults")


func test_large_text_grows_the_hud_font_on_screen() -> void:
	await start_main()
	var day_label: Label = main.find_child("DayLabel", true, false) as Label
	check_eq(day_label.get_theme_font_size(&"font_size"), GameSettings.HUD_SIZE_NORMAL, "HUD text 10 px")
	var menu: SettingsMenu = _menu()
	menu.open()
	TranslationServer.set_locale("en")
	menu.press_text_size()
	await tree.process_frame
	check_eq(menu.get_text_size_text(), "Large", "menu shows Large")
	check_eq(day_label.get_theme_font_size(&"font_size"), GameSettings.HUD_SIZE_LARGE, "HUD text 12 px on screen")
	check_eq(day_label.get_theme_font(&"font"), GameSettings.HUD_FONT_LARGE, "HUD uses the main pixel font (native size)")
	check(_settings().large_text, "stored")
	menu.press_text_size()
	await tree.process_frame
	check_eq(day_label.get_theme_font_size(&"font_size"), GameSettings.HUD_SIZE_NORMAL, "back to normal")
	menu.close()


func test_reduced_flashes_soften_blinks_but_keep_the_glint() -> void:
	await start_main()
	var menu: SettingsMenu = _menu()
	menu.open()
	TranslationServer.set_locale("en")
	menu.press_flashes()
	check_eq(menu.get_flashes_text(), "Reduced", "menu shows Reduced")
	check(GameSettings.flashes_reduced, "effects read the setting")
	menu.close()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var miner: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(60, 0))
	await wait_physics(2)
	(miner.get_node("%Hurtbox") as HurtboxComponent).hurt.emit(1, Vector2(100, 0), player())
	await wait_physics(1)
	check_eq((miner.get_node("%Sprite") as CanvasItem).modulate, Enemy.HURT_FLASH_SOFT_COLOR, "soft hit tint, no white flash")
	var glint: AttackGlint = AttackGlint.new()
	level().add_child(glint)
	glint.flash()
	check(glint.is_showing() and glint.visible, "the attack warning still shows (as an outline)")
	check(_played().has(&"boss_ding"), "and still dings")
	glint.queue_free()
	var vignette: HurtVignette = main.find_child("HurtVignette", true, false) as HurtVignette
	EventBus.player_health_changed.emit(5, 5)
	EventBus.player_health_changed.emit(4, 5)
	check(vignette.get_edge_alpha() <= HurtVignette.FLASH_ALPHA * HurtVignette.REDUCED_FACTOR + 0.001, "softer red edge")
	check(vignette.get_edge_alpha() > 0.0, "but still there")


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func test_interface_sounds_have_their_own_volume() -> void:
	await start_main()
	var audio: AudioDirector = main.find_child("Audio", true, false) as AudioDirector
	check_eq(audio.get_bus_for(&"ui_click"), &"UI", "clicks on the UI bus")
	check_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(audio.get_bus_for(&"hit_pickaxe"))), &"SFX", "hits go through the SFX bus")
	check(AudioServer.get_bus_index(&"UI") >= 0, "UI bus exists")
	var menu: SettingsMenu = _menu()
	menu.open()
	menu.set_volume_slider(&"UI", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"UI")), "UI muted")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "effects still on")
	check_eq(menu.get_volume_text(&"UI"), "0%", "menu shows 0%")
	menu.close()


func test_losing_focus_pauses_only_when_on() -> void:
	await start_main()
	var pause_menu: Control = main.find_child("PauseMenu", true, false) as Control
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await tree.process_frame
	check(tree.paused and pause_menu.visible, "focus lost: the pause menu opens")
	pause_menu.call("close")
	tree.root.get_node("SaveManager").call("set_pause_on_focus_loss", false)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await tree.process_frame
	check(not tree.paused and not pause_menu.visible, "setting off: keeps running")
	var menu: SettingsMenu = _menu()
	menu.open()
	menu.set_focus_pause_check(true)
	check(_settings().pause_on_focus_loss, "switch in the menu")
	menu.close()


## D6: the danger zones carry a pattern when the player asks for it; the setting is kept.
func test_clearer_warnings_add_a_pattern_to_every_zone() -> void:
	await start_main()
	var menu: SettingsMenu = _menu()
	menu.open()
	TranslationServer.set_locale("en")
	check(not WarningPattern.on(), "off by default")
	menu.press_warnings()
	check_eq(menu.get_warnings_text(), "Clearer", "menu shows Clearer")
	check(WarningPattern.on(), "the zones read the setting")
	menu.close()
	var saves: Node = tree.root.get_node("SaveManager")
	saves.call("load_settings")
	check(WarningPattern.on(), "still on after a restart")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	var miner: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", miner, player().global_position + Vector2(18, 0))
	await wait_physics(2)
	(player() as Player).set_god_mode(true)
	miner.set_target(player())
	miner.moves.start(miner.moves.moves[0])
	await wait_physics(4)
	check(miner.moves.telegraph.is_showing(), "winding up")
	LaneStrike.across(miner, player().global_position, Vector2.RIGHT, 80.0, 0.2)
	RootBurst.at(miner, player().global_position, 20.0, 0.2)
	LandingZone.make(miner, 24.0).track(player().global_position, 0.5, true)
	await wait(0.5)


## D6: a weak graphics card can do without the halo round fire; the setting is kept.
func test_soft_glow_can_be_switched_off_for_weak_machines() -> void:
	await start_main()
	var glow: GlowEnvironment = main.find_child("GlowEnvironment", true, false) as GlowEnvironment
	var menu: SettingsMenu = _menu()
	menu.open()
	TranslationServer.set_locale("en")
	check_eq(menu.get_glow_text(), "On", "on by default")
	check(glow.is_glowing(), "glowing")
	menu.press_glow()
	await tree.process_frame
	await tree.process_frame
	check_eq(menu.get_glow_text(), "Off (faster)", "the menu says so")
	check(not glow.is_glowing(), "no halo is drawn")
	menu.close()
	tree.root.get_node("SaveManager").call("load_settings")
	check(not GameSettings.glow_on, "still off after a restart")
	menu.open()
	menu.press_glow()
	await tree.process_frame
	await tree.process_frame
	check(glow.is_glowing(), "back on")
	menu.close()
