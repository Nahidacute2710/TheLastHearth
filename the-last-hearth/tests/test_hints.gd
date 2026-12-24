extends "res://tests/test_case.gd"
## S4: first-play hints (once each per save, queued, hidden while paused, setting toggle).


func _state() -> Node:
	return tree.root.get_node("GameState")


func _banner() -> Node:
	return main.find_child("HintBanner", true, false)


func _settings_menu() -> Node:
	return main.find_child("SettingsMenu", true, false)


func test_take_weapon_hint_shows_once_with_the_bound_key() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	await tree.process_frame
	check_eq(_banner().call("get_current"), &"take_weapon", "no weapon in the tavern: take weapon hint")
	check(_banner().call("is_showing"), "banner visible")
	var key: String = HintBanner.key_label(&"interact")
	check(String(_banner().call("get_text")).contains("(%s)" % key), "names the interact key")
	check(_state().call("has_flag", &"hint_take_weapon"), "flag set when shown")
	check(not _banner().call("request", &"take_weapon"), "never queued twice")
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	check(_banner().call("get_queue").has(&"go_down"), "weapon taken: go down hint queued")
	await wait(HintBanner.SHOW_TIME + 0.3)
	check_eq(_banner().call("get_current"), &"go_down", "next hint after the first one")
	TranslationServer.set_locale("vi")
	await tree.process_frame
	check(String(_banner().call("get_text")).begins_with("Thang"), "translated live")


func test_hints_hidden_while_paused_and_saved_per_game() -> void:
	await start_main()
	await tree.process_frame
	check(_banner().call("is_showing"), "showing")
	tree.paused = true
	await tree.process_frame
	check(not _banner().call("is_showing"), "hidden under menus and dialogue")
	tree.paused = false
	await tree.process_frame
	check(_banner().call("is_showing"), "back after unpause")
	var saves: Node = tree.root.get_node("SaveManager")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check(not _state().call("has_flag", &"hint_take_weapon"), "new game shows hints again")
	check_eq(saves.call("load_game"), 0, "load")
	check(_state().call("has_flag", &"hint_take_weapon"), "seen hints come back from the save")


func test_each_trigger_queues_its_hint() -> void:
	await start_main()
	var banner: Node = _banner()
	banner.call("clear")
	_state().call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	_state().set("gold", 9999)
	_state().get("stash").call("add", load("res://data/items/ember_coal.tres"), 20)
	EventBus.gold_changed.emit(9999)
	EventBus.items_stored.emit(load("res://data/items/cave_mushroom.tres"), 2)
	var queue: Array = banner.call("get_queue")
	for id: StringName in [&"go_down", &"kindle", &"cook"]:
		check(queue.has(id) or banner.call("get_current") == id, "%s queued in the tavern" % id)
	banner.call("clear")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	queue = banner.call("get_queue")
	check(queue.has(&"pick_up") or banner.call("get_current") == &"pick_up", "pick up hint in the mine")
	_state().get("bag").call("add", load("res://data/items/cave_mushroom.tres"), 1)
	EventBus.enemy_died.emit(load("res://data/enemies/ash_bat.tres"), player().global_position + Vector2(60, 0))
	player().call("get_health").call("take_damage", 1)
	await tree.process_frame
	var all: Array = banner.call("get_queue")
	all.append(banner.call("get_current"))
	for id: StringName in [&"return", &"special", &"dodge"]:
		check(all.has(id), "%s queued in the mine" % id)
	for id: StringName in GameState.HINT_IDS:
		check(tr(StringName("HINT_" + String(id).to_upper())) != "HINT_" + String(id).to_upper(), "%s has text" % id)


func test_setting_turns_hints_off_and_is_saved() -> void:
	await start_main()
	await tree.process_frame
	check(_banner().call("is_showing"), "hint showing")
	_settings_menu().call("open", null)
	check(_settings_menu().call("is_hints_checked"), "toggle on by default")
	_settings_menu().call("set_hints_check", false)
	_settings_menu().call("close")
	await tree.process_frame
	check(not _banner().call("is_showing"), "off: current hint gone")
	check(not _banner().call("request", &"dodge"), "off: nothing queued")
	var config: ConfigFile = ConfigFile.new()
	config.load(tree.root.get_node("SaveManager").call("get_settings_path"))
	check_eq(config.get_value("general", "show_hints"), false, "saved to settings.cfg")
	_settings_menu().call("open", null)
	_settings_menu().call("set_hints_check", true)
	_settings_menu().call("close")
	check(_banner().call("request", &"dodge"), "on again: hints come back")
