extends "res://tests/test_case.gd"
## L3: three weapons that play differently, forged from blueprints (C4.1), carried from the tavern weapon rack and kept for good.

const RACK_POS: Vector2 = Vector2(708, 386)
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const COAL: String = "res://data/items/ember_coal.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _panel() -> Node:
	return main.find_child("WeaponPanel", true, false)


func _rack() -> Node:
	return level().find_child("WeaponRack", true, false)


func _gold_text() -> String:
	return main.find_child("DayGoldDisplay", true, false).call("get_gold_text")


func _use_rack() -> void:
	player().global_position = RACK_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)


func test_weapons_play_differently() -> void:
	var pickaxe: WeaponData = load(PICKAXE)
	var cleaver: WeaponData = load(CLEAVER)
	var hammer: WeaponData = load(HAMMER)
	check(cleaver.get_first_step_time() < pickaxe.get_first_step_time() and pickaxe.get_first_step_time() < hammer.get_first_step_time(), "cleaver fastest, hammer slowest")
	check(cleaver.get_reach() < pickaxe.get_reach(), "cleaver is short")
	check(hammer.combo[0].hit_radius > pickaxe.combo[0].hit_radius, "hammer is wide")
	check(cleaver.damage < pickaxe.damage and hammer.damage > pickaxe.damage, "cleaver light, hammer heavy hits")
	check(hammer.combo[0].knockback > pickaxe.combo[0].knockback and cleaver.combo[0].knockback < pickaxe.combo[0].knockback, "hammer knocks back most")
	check(cleaver.mining_damage < pickaxe.mining_damage and hammer.mining_damage > pickaxe.mining_damage, "cleaver mines slowly, hammer fast")
	check(cleaver.price > 0 and hammer.price > cleaver.price and pickaxe.price == 0, "pickaxe free, hammer dearest")
	var icons: Array = [pickaxe.icon.resource_path, cleaver.icon.resource_path, hammer.icon.resource_path]
	check(icons[0] != icons[1] and icons[1] != icons[2] and icons[0] != icons[2], "each weapon has its own icon")
	for weapon: WeaponData in [pickaxe, cleaver, hammer]:
		check(weapon.special_id != &"", "%s: has a special" % weapon.id)
		check(tr(weapon.description_key) != String(weapon.description_key), "%s: has a description" % weapon.id)
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ITEM_SMITH_HAMMER_NAME"), "Búa Thợ Rèn", "Vietnamese name")
	check_eq(tr(&"ITEM_KITCHEN_CLEAVER_NAME"), "Dao Phay Bếp", "Vietnamese name")


func test_mining_speed_depends_on_the_weapon() -> void:
	for pair: Array in [[CLEAVER, 6], [PICKAXE, 3], [HAMMER, 2]]:
		var vein: OreVein = (load("res://scenes/dungeon/ore_vein.tscn") as PackedScene).instantiate() as OreVein
		tree.root.add_child(vein)
		var weapon: WeaponData = load(pair[0])
		var hitbox: HitboxComponent = HitboxComponent.new()
		hitbox.damage = weapon.damage
		hitbox.mining_damage = weapon.mining_damage
		var hurtbox: HurtboxComponent = vein.get_node("%Hurtbox")
		var swings: int = 0
		while not vein.is_broken() and swings < 10:
			hurtbox.receive_hit(hitbox.mining_damage if hurtbox.takes_mining_damage else hitbox.damage, Vector2.ZERO, null)
			swings += 1
		check_eq(swings, pair[1], "%s breaks a vein in %d swings" % [weapon.id, pair[1]])
		hitbox.free()
		vein.queue_free()
	await wait_physics(1)


func test_first_use_takes_the_free_pickaxe_then_opens_the_panel() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	check_eq(_rack().call("get_prompt_key"), &"PROMPT_TAKE_PICKAXE", "first prompt: take the pickaxe")
	check(not _rack().call("is_on_rack", &"smith_hammer"), "C4.1: unforged weapons do not hang at all")
	await _use_rack()
	check_eq(_state().get("equipped_weapon"), load(PICKAXE), "pickaxe taken")
	check(not _panel().call("is_open"), "no panel the first time")
	await _use_rack()
	check(_panel().call("is_open"), "the panel opens after that")
	check(tree.paused, "the world is paused")
	check_eq(_panel().call("get_row_count"), 1, "C4.1: only the owned pickaxe is listed")
	check_eq(_panel().call("get_button_text", 0), "In hand", "pickaxe is carried")
	check(not _panel().call("is_button_enabled", 0), "cannot pick the carried one")
	await tap(&"pause")
	check(not _panel().call("is_open"), "Esc closes the panel")
	check(not tree.paused, "the world runs again")


func test_forged_weapon_hangs_on_the_rack_and_switches() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("equip_weapon", load(PICKAXE))
	_state().call("add_gold", 100)
	(_state().get("stash") as Inventory).add(load(COAL), 6)
	var cleaver: WeaponData = load(CLEAVER)
	check_eq(_state().call("get_craft_block", cleaver), GameState.CRAFT_NO_BLUEPRINT, "no blueprint yet")
	check(not _state().call("craft_weapon", cleaver), "cannot forge without the blueprint")
	GameState.world.set_flag(cleaver.blueprint_flag)
	check(_state().call("craft_weapon", cleaver), "forged from the blueprint")
	check_eq(_state().get("gold"), 40, "paid 60 gold")
	check_eq((_state().get("stash") as Inventory).count_of(load(COAL)), 0, "paid 6 Ember Coal")
	check_eq(_gold_text(), "40 gold", "HUD gold updated")
	check_eq(_state().get("equipped_weapon"), load(CLEAVER), "forging carries the cleaver")
	check(not _state().call("craft_weapon", cleaver), "cannot forge twice")
	await wait_physics(2)
	check(not _rack().call("is_on_rack", &"rusty_pickaxe") and not _rack().call("is_on_rack", &"kitchen_cleaver"), "both are carried (D1): the rack is empty")
	await _use_rack()
	check_eq(_panel().call("get_row_count"), 2, "two owned weapons")
	check_eq(_panel().call("get_button_text", 0), "Take in hand", "pickaxe can be carried again")
	check_eq(_panel().call("get_button_text", 1), "In hand", "cleaver carried")
	_panel().call("press_button", 0)
	check_eq(_state().get("equipped_weapon"), load(PICKAXE), "switch back for free")
	check_eq(_state().get("gold"), 40, "switching costs nothing")
	check(not _rack().call("is_on_rack", &"kitchen_cleaver"), "the cleaver is on her back")
	_panel().call("close")


func test_owned_weapons_survive_death_save_and_reset_on_new_game() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	GameState.world.set_flag((load(HAMMER) as WeaponData).blueprint_flag)
	check(_state().call("craft_weapon", load(HAMMER), true), "forge the hammer (free)")
	check(not _state().call("craft_weapon", load(HAMMER), true), "cannot forge twice")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	player().call("get_health").call("take_damage", 99)
	await wait(2.5)
	check_eq(_state().get("equipped_weapon"), load(HAMMER), "death keeps the carried weapon")
	check(_state().call("owns_weapon", &"rusty_pickaxe"), "and the others")
	check(_saves().call("save_game"), "save")
	_state().call("start_new_game")
	check((_state().get("owned_weapons") as Array).is_empty(), "new game: nothing owned")
	check(_state().get("equipped_weapon") == null, "new game: nothing carried")
	check_eq(_saves().call("load_game"), 0, "load")
	check_eq(_state().get("owned_weapons"), [&"rusty_pickaxe", &"smith_hammer"] as Array[StringName], "owned weapons from the save")
	check_eq(_state().get("equipped_weapon"), load(HAMMER), "carried weapon from the save")


func test_old_save_owns_its_equipped_weapon() -> void:
	await start_main()
	var data: Dictionary = _state().call("to_dict")
	data.erase("owned_weapons")
	data["equipped_weapon"] = "kitchen_cleaver"
	_state().call("from_dict", data)
	check_eq(_state().get("owned_weapons"), [&"kitchen_cleaver"] as Array[StringName], "the equipped weapon counts as owned")
