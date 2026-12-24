extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §2.4–2.5): two carried weapons and the link blow; the lunch box. The HUD slots
## and the inventory panel are checked with the data (BUG-001).

const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const STEW: String = "res://data/items/mushroom_stew.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _body() -> Player:
	return player() as Player


func _hud() -> Dictionary:
	return main.find_child("SkillHud", true, false).call("get_item_slots") as Dictionary


func _stash() -> Inventory:
	return _state().get("stash") as Inventory


func _go_down() -> void:
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)


func test_swap_keeps_both_weapons_links_a_combo_and_shows_on_the_hud() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	check(not _body().swap_weapon(), "one weapon: nothing to swap")
	_state().call("equip_weapon", load(CLEAVER))
	check_eq((_state().get("second_weapon") as WeaponData).id, &"rusty_pickaxe", "the old weapon goes on her back")
	await _go_down()
	check_eq(_hud()["second"], &"rusty_pickaxe", "HUD shows the weapon on her back")
	var attack: PlayerAttack = _body().get_attack()
	check(_body().swap_weapon(), "swap")
	check_eq((_state().get("equipped_weapon") as WeaponData).id, &"rusty_pickaxe", "in hand")
	check(not attack.has_opening(PlayerAttack.OPEN_SWAP), "no link outside a combo")
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.15)
	check(_body().swap_weapon(), "swap in the middle of a blow")
	check(attack.has_opening(PlayerAttack.OPEN_SWAP), "linked")
	check(_body().attack_towards(Vector2.RIGHT), "strikes at once")
	check_eq(attack.last_opening, PlayerAttack.OPEN_SWAP, "the link blow")
	check_eq(_hud()["second"], &"rusty_pickaxe", "HUD follows")


func test_each_weapon_keeps_its_own_special_cooldown() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	_state().call("equip_weapon", load(HAMMER))
	await _go_down()
	_body().get_attack().get_special().cooldown_left = 5.0
	_body().swap_weapon()
	check_eq(_body().get_attack().get_special().cooldown_left, 0.0, "the pickaxe is ready")
	await wait(0.5)
	_body().swap_weapon()
	var left: float = _body().get_attack().get_special().cooldown_left
	check(left > 4.0 and left < 4.8, "the hammer's went on on her back (%.1f)" % left)


func test_rack_panel_sets_hand_and_back() -> void:
	await start_main()
	for path: String in [PICKAXE, CLEAVER, HAMMER]:
		_state().call("equip_weapon", load(path))
	var panel: WeaponPanel = main.find_child("WeaponPanel", true, false) as WeaponPanel
	var weapons: Array[WeaponData] = [load(PICKAXE), load(CLEAVER), load(HAMMER)]
	panel.open(weapons)
	panel.press_back_button(1)
	check_eq((_state().get("second_weapon") as WeaponData).id, &"kitchen_cleaver", "cleaver on her back")
	panel.press_button(1)
	check_eq((_state().get("equipped_weapon") as WeaponData).id, &"kitchen_cleaver", "in hand")
	check_eq((_state().get("second_weapon") as WeaponData).id, &"smith_hammer", "the two traded places")
	check(not panel.is_button_enabled(1), "its place is marked")
	panel.close()


func test_lunch_is_packed_eaten_replaces_the_meal_and_survives_a_save() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	var stew: ItemData = load(STEW)
	_stash().add(stew, 4)
	var panel: Control = main.find_child("InventoryPanel", true, false) as Control
	panel.call("open")
	panel.call("select_slot", &"stash", 0)
	check(bool(panel.call("is_pack_button_enabled")), "can pack")
	panel.call("press_pack_button")
	panel.call("press_pack_button")
	check(not bool(panel.call("is_pack_button_enabled")), "two at most")
	check_eq(panel.call("get_lunch_ids"), [&"mushroom_stew", &"mushroom_stew"] as Array[StringName], "shown")
	panel.call("select_lunch", 1)
	panel.call("press_pack_button")
	check_eq(_stash().count_of(stew), 3, "taken out again")
	panel.call("close")
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state().call("to_dict")))
	_state().call("from_dict", data)
	check_eq((_state().get("lunchbox") as Array).size(), 1, "kept by the save")
	await _go_down()
	check_eq(_hud()["lunch_count"], 1, "HUD shows the box")
	var health: HealthComponent = _body().get_health()
	health.take_damage(3)
	var before: int = health.current_health
	check(_body().eat_lunch(), "eating")
	await wait(0.4)
	_body().get_hurtbox().receive_hit(1, Vector2.ZERO, null)
	await wait(0.9)
	check_eq((_state().get("lunchbox") as Array).size(), 1, "a hit interrupts, the dish stays")
	check(_body().eat_lunch(), "again")
	await wait(1.1)
	check((_state().get("lunchbox") as Array).is_empty(), "eaten")
	check_eq((_state().get("food_buff") as ItemData).id, &"mushroom_stew", "its buff runs")
	check_eq(health.max_health, 5 + stew.buff_max_health, "more health")
	check_eq(health.current_health, before - 1 + stew.buff_max_health + PlayerLunch.HEAL, "+2 and the new hearts, not a full heal")
	check_eq(_hud()["lunch"], &"", "the slot is gone")


func test_uneaten_lunch_comes_home_and_is_lost_on_death() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	var stew: ItemData = load(STEW)
	_stash().add(stew, 2)
	_state().call("pack_lunch", stew)
	await _go_down()
	router().call("go_to", &"tavern", &"from_dungeon")
	await wait(0.8)
	check_eq(_stash().count_of(stew), 2, "back on the shelf")
	_state().call("pack_lunch", stew)
	await _go_down()
	_body().get_health().take_damage(99)
	await wait_physics(2)
	check((_state().get("lunchbox") as Array).is_empty(), "lost with the bag")
