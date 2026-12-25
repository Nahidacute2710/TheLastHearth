extends "res://tests/test_case.gd"
## S0: the forge in the tavern upgrades each weapon 3 levels for gold + Ember Coal. Replaces the
## L0 gold -> coal trade at the hearth.

const FORGE_POS: Vector2 = Vector2(592, 392)
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const COAL: String = "res://data/items/ember_coal.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _saves() -> Node:
	return tree.root.get_node("SaveManager")


func _panel() -> Node:
	return main.find_child("ForgePanel", true, false)


func _gold_text() -> String:
	return main.find_child("DayGoldDisplay", true, false).call("get_gold_text")


func _coal() -> int:
	return (_state().get("stash") as Inventory).count_of(load(COAL))


func _give(gold: int, coal: int, hearth: int) -> void:
	_state().call("add_gold", gold)
	(_state().get("stash") as Inventory).add(load(COAL), coal)
	_state().set("hearth_level", hearth)
	tree.root.get_node("EventBus").hearth_level_changed.emit(hearth)


func _use_forge() -> void:
	player().global_position = FORGE_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)


func test_each_weapon_has_three_rising_upgrades_that_fit_it() -> void:
	for path: String in [PICKAXE, CLEAVER, HAMMER]:
		var weapon: WeaponData = load(path)
		check_eq(weapon.max_forge_level(), 3, "%s: 3 forge levels" % weapon.id)
		for i: int in 3:
			var upgrade: WeaponUpgrade = weapon.get_upgrade(i)
			check_eq(upgrade.min_hearth_level, i + 3, "%s level %d needs hearth %d" % [weapon.id, i + 1, i + 3])
			check(tr(upgrade.description_key) != String(upgrade.description_key), "%s level %d has a text" % [weapon.id, i + 1])
			if i > 0:
				var before: WeaponUpgrade = weapon.get_upgrade(i - 1)
				check(upgrade.gold_cost > before.gold_cost and upgrade.coal_cost > before.coal_cost, "%s: costs rise" % weapon.id)
		check(weapon.get_upgrade(3) == null, "no 4th level")
		check_eq(weapon.crit_chance, 0.0, "%s: no crit before forging" % weapon.id)
	var pickaxe: WeaponData = _state().call("forged_weapon", load(PICKAXE), 3) as WeaponData
	check_eq([pickaxe.damage, pickaxe.charge_damage_bonus, pickaxe.mining_damage], [4, 2, 3], "pickaxe: balanced gains")
	check(is_equal_approx(pickaxe.timing_factor, 0.9), "pickaxe: a bit faster")
	var cleaver: WeaponData = _state().call("forged_weapon", load(CLEAVER), 3) as WeaponData
	check(is_equal_approx(cleaver.crit_chance, 0.35), "cleaver: crit 35%")
	check(is_equal_approx(cleaver.timing_factor, 0.85), "cleaver: faster")
	check_eq(cleaver.damage, 2, "cleaver: +1 damage")
	var hammer: WeaponData = _state().call("forged_weapon", load(HAMMER), 3) as WeaponData
	check_eq([hammer.damage, hammer.charge_damage_bonus], [6, 2], "hammer: damage")
	check(hammer.knockback_bonus > 0.0, "hammer: knockback")
	check_eq(hammer.crit_chance, 0.0, "hammer: no crit")
	# The base resources (depth-batch combat numbers) are never changed.
	check_eq([(load(PICKAXE) as WeaponData).damage, (load(CLEAVER) as WeaponData).damage, (load(HAMMER) as WeaponData).damage], [2, 1, 4], "base damage unchanged")
	TranslationServer.set_locale("vi")
	check_eq(tr(&"FORGE_TITLE"), "Lò Rèn", "Vietnamese title")
	check_eq(tr(&"FORGE_BUTTON"), "Nâng cấp", "Vietnamese button")


func test_upgrade_pays_gold_and_coal_and_reports_why_it_cannot() -> void:
	await start_main()
	var pickaxe: WeaponData = load(PICKAXE)
	check_eq(_state().call("get_upgrade_block", pickaxe), &"not_owned", "not owned yet")
	_state().call("equip_weapon", pickaxe)
	check_eq(_state().call("get_upgrade_block", pickaxe), &"need_hearth", "hearth 1 is too cold")
	_state().set("hearth_level", 3)
	check_eq(_state().call("get_upgrade_block", pickaxe), &"need_gold", "no gold")
	_state().call("add_gold", 100)
	check_eq(_state().call("get_upgrade_block", pickaxe), &"need_ember", "no coal")
	(_state().get("stash") as Inventory).add(load(COAL), 12)
	check_eq(_state().call("get_upgrade_block", pickaxe), &"", "can upgrade")
	check(_state().call("upgrade_weapon", pickaxe), "upgraded")
	check_eq(_state().call("get_weapon_level", &"rusty_pickaxe"), 1, "level 1")
	check_eq(_state().get("gold"), 55, "paid 45 gold")
	check_eq(_coal(), 2, "paid 10 coal")
	check_eq(_state().call("get_upgrade_block", pickaxe), &"need_hearth", "level 2 needs hearth 4")
	check(not _state().call("upgrade_weapon", pickaxe), "blocked upgrade changes nothing")
	check_eq(_state().get("gold"), 55, "gold kept")
	check(_state().call("upgrade_weapon", pickaxe, true), "free (debug) upgrade ignores cost and hearth")
	check(_state().call("upgrade_weapon", pickaxe, true), "to level 3")
	check_eq(_state().call("get_upgrade_block", pickaxe), &"max_level", "max level")
	check(not _state().call("upgrade_weapon", pickaxe, true), "no 4th level, even free")
	check(not _state().call("upgrade_weapon", load(HAMMER), true), "cannot forge a weapon not owned")


func test_combat_uses_the_forged_weapon_and_crits_roll() -> void:
	await start_main()
	var pickaxe: WeaponData = load(PICKAXE)
	_state().call("equip_weapon", pickaxe)
	var attack: PlayerAttack = player().find_child("WeaponPivot") as PlayerAttack
	var hitbox: HitboxComponent = attack.get_node("Hitbox") as HitboxComponent
	check(_state().call("get_active_weapon") == pickaxe, "level 0: the plain resource")
	check(attack.attack_towards(Vector2.RIGHT), "swing")
	await wait(0.13)
	check_eq(hitbox.damage, 2, "base damage")
	_state().call("upgrade_weapon", pickaxe, true)
	var active: WeaponData = _state().call("get_active_weapon")
	check(active != pickaxe and active.damage == 3, "forged copy")
	check(_state().call("get_active_weapon") == active, "copy is cached")
	check(_state().get("equipped_weapon") == pickaxe, "the carried weapon stays the resource")
	await wait(0.5)
	check(attack.attack_towards(Vector2.RIGHT), "swing again")
	await wait(0.13)
	check_eq(hitbox.damage, 3, "forged damage")
	check(not attack.last_swing_crit, "pickaxe never crits")
	# Cleaver level 3: 35% crit, damage 2 -> 4 on a crit.
	var cleaver: WeaponData = load(CLEAVER)
	_state().call("equip_weapon", cleaver)
	for i: int in 3:
		_state().call("upgrade_weapon", cleaver, true)
	attack.crit_rng.seed = 7
	var crits: int = 0
	await wait(0.6)
	var forged: WeaponData = _state().call("get_active_weapon")
	for i: int in 200:
		attack.call("_start_step", forged, forged.combo[0], 0, Vector2.RIGHT, 0)
		if attack.get_phase() == PlayerAttack.Phase.STARTUP:
			attack.call("_advance_phase")
		attack.call("_end_step")
		if attack.last_swing_crit:
			crits += 1
			check_eq(hitbox.damage, 4, "crit doubles")
		else:
			check_eq(hitbox.damage, 2, "normal hit")
	check(crits > 40 and crits < 100, "about 35%% crits (got %d)" % crits)


func test_forge_panel_in_the_tavern() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var forge: Node = level().find_child("Forge", true, false)
	check(forge != null, "forge in the tavern")
	check_eq(forge.call("get_prompt_key"), &"PROMPT_FORGE", "prompt")
	_state().call("equip_weapon", load(PICKAXE))
	_give(100, 25, 3)
	await _use_forge()
	check(_panel().call("is_open"), "panel opens")
	check(tree.paused, "world paused")
	check_eq(_panel().call("get_row_count"), 1, "C4.1: only the owned pickaxe (no blueprint found yet)")
	check_eq(_panel().call("get_level_text", 0), "Pickaxe · level 0/3", "level text")
	check_eq(_panel().call("get_next_text", 0), "Next: +1 damage", "next upgrade")
	check_eq(_panel().call("get_cost_text", 0), "45 gold + 10 Ember Coal (have 25)", "cost text")
	check_eq(_panel().call("get_button_text", 0), "Upgrade", "can upgrade")
	_panel().call("press_upgrade", 0)
	check_eq(_panel().call("get_level_text", 0), "Pickaxe · level 1/3", "level shown")
	check_eq(_panel().call("get_cost_text", 0), "90 gold + 18 Ember Coal (have 15) + 3 Bat Wing (have 0)", "next cost")
	check_eq(_panel().call("get_button_text", 0), "Hearth level 4", "needs a hotter hearth")
	check_eq(_panel().call("get_gold_text"), "You have 55 gold", "panel gold")
	check_eq(_gold_text(), "55 gold", "HUD gold")
	_state().set("hearth_level", 4)
	_panel().call("close")
	await _use_forge()
	check_eq(_panel().call("get_button_text", 0), "Not enough gold", "short of gold")
	_state().call("add_gold", 100)
	(_state().get("stash") as Inventory).remove(load(COAL), 10)
	check_eq(_panel().call("get_button_text", 0), "Not enough coal", "short of coal (live refresh)")
	_state().call("upgrade_weapon", load(PICKAXE), true)
	_state().call("upgrade_weapon", load(PICKAXE), true)
	check_eq(_panel().call("get_next_text", 0), "Choose what it becomes (free)", "max text: a branch to choose")
	check((_panel().call("get_branch_text", 0, 0) as String).contains(":"), "the two ways are on the row")
	_panel().call("press_branch", 0, 1)
	check_eq(_state().call("get_weapon_branch", load(PICKAXE)), &"anchor", "chosen in the panel")
	check((_panel().call("get_branch_text", 0, 1) as String).begins_with("»"), "and marked")
	check_eq(_panel().call("get_button_text", 0), "Max", "max button")
	TranslationServer.set_locale("vi")
	await tree.process_frame
	check_eq(_panel().call("get_button_text", 0), "Tối đa", "Vietnamese")
	await tap(&"pause")
	check(not _panel().call("is_open"), "Esc closes")
	check(not tree.paused, "world runs again")


func test_forge_stands_from_hearth_2_and_forges_found_blueprints() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var forge: Node2D = level().find_child("Forge", true, false)
	check(not forge.visible and not forge.call("is_available"), "C4.1: no forge at hearth 1")
	_state().call("equip_weapon", load(PICKAXE))
	await _use_forge()
	check(not _panel().call("is_open"), "a hidden forge cannot be used")
	_give(130, 20, 2)
	check(forge.visible, "the forge stands at hearth 2")
	var marker: NewMarker = forge.find_child("NewMarker", false, false) as NewMarker
	check(not marker.is_shown(), "no sparkle without news")
	# A mini-boss / chest grant: the blueprint flag + the forge sparkle.
	WorldProp.give_grants(PackedStringArray(["blueprint_smith_hammer"]))
	check(GameState.world.has(&"blueprint_smith_hammer"), "blueprint found")
	check(marker.is_shown(), "the forge sparkles for the new blueprint")
	await _use_forge()
	check(not marker.is_shown(), "opening the forge clears the sparkle")
	check_eq(_panel().call("get_row_count"), 2, "pickaxe + hammer blueprint")
	check_eq(_panel().call("get_level_text", 1), "Blueprint: Smith Hammer", "blueprint row")
	check_eq(_panel().call("get_cost_text", 1), "120 gold + 12 Ember Coal (have 20)", "craft cost")
	check_eq(_panel().call("get_button_text", 1), "Forge", "can forge")
	_panel().call("press_upgrade", 1)
	check(_state().call("owns_weapon", &"smith_hammer"), "hammer forged")
	check_eq(_state().get("equipped_weapon"), load(HAMMER), "and carried")
	check_eq(_state().get("gold"), 10, "paid 120 gold")
	check_eq(_coal(), 8, "paid 12 coal")
	check_eq(_gold_text(), "10 gold", "HUD gold")
	check_eq(_panel().call("get_level_text", 1), "Smith Hammer · level 0/3", "now an upgrade row")
	_panel().call("close")
	await wait_physics(2)
	check_eq((level().find_child("WeaponRack", true, false).call("get_offered_weapons") as Array).size(), 2, "the rack now offers both weapons")


func test_levels_save_load_and_reset_on_new_game() -> void:
	await start_main()
	_state().call("equip_weapon", load(PICKAXE))
	GameState.world.set_flag((load(HAMMER) as WeaponData).blueprint_flag)
	_state().call("craft_weapon", load(HAMMER), true)
	_state().call("upgrade_weapon", load(HAMMER), true)
	_state().call("upgrade_weapon", load(HAMMER), true)
	_state().call("upgrade_weapon", load(PICKAXE), true)
	check(_saves().call("save_game"), "save")
	_state().call("start_new_game")
	check((_state().get("weapon_levels") as Dictionary).is_empty(), "new game: no forge levels")
	check(_state().call("get_active_weapon") == null, "new game: nothing carried")
	check_eq(_saves().call("load_game"), 0, "load")
	check_eq(_state().call("get_weapon_level", &"smith_hammer"), 2, "hammer level from the save")
	check_eq(_state().call("get_weapon_level", &"rusty_pickaxe"), 1, "pickaxe level from the save")
	check_eq((_state().call("get_active_weapon") as WeaponData).damage, 5, "hammer forged after load")
	# Old saves (before S0) have no forge levels; odd values are clamped, unknown weapons dropped.
	var data: Dictionary = _state().call("to_dict")
	data.erase("weapon_levels")
	data["ember_trade_day"] = 3
	data["ember_trade_count"] = 2
	_state().call("from_dict", data)
	check((_state().get("weapon_levels") as Dictionary).is_empty(), "old save: nothing forged")
	data["weapon_levels"] = {"smith_hammer": 9, "rusty_pickaxe": -2, "no_such_weapon": 2}
	_state().call("from_dict", data)
	check_eq(_state().get("weapon_levels"), {&"smith_hammer": 3} as Dictionary[StringName, int], "clamped and cleaned")


func test_bad_forge_field_is_corrupt_and_old_trade_fields_still_load() -> void:
	await start_main()
	var data: Dictionary = _state().call("to_dict")
	data["weapon_levels"] = "lots"
	write_save_text(JSON.stringify({"save_version": _saves().get("SAVE_VERSION"), "game_state": data}))
	check_eq(_saves().call("load_game"), 2, "bad field: CORRUPT")
	data["weapon_levels"] = {"rusty_pickaxe": 1}
	data["ember_trade_day"] = 4
	data["ember_trade_count"] = 1
	write_save_text(JSON.stringify({"save_version": _saves().get("SAVE_VERSION"), "game_state": data}))
	check_eq(_saves().call("load_game"), 0, "save with the old trade fields loads")
	check_eq(_state().call("get_weapon_level", &"rusty_pickaxe"), 1, "level read")


func test_hearth_panel_has_no_trade_any_more() -> void:
	await start_main()
	var panel: Node = main.find_child("HearthPanel", true, false)
	check(panel.find_child("TradeButton", true, false) == null, "trade button removed")
	check(not panel.has_method("press_trade"), "trade API removed")
	check(not _state().has_method("buy_ember"), "trade removed from GameState")
	check(tr(&"HEARTH_TRADE") == "HEARTH_TRADE", "trade text removed")
