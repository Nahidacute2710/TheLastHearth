class_name GameStateCodec
extends RefCounted
## GameState <-> save dictionary (split from game_state.gd, TECH-010). `gs` is the GameState
## autoload (no class_name: it is an autoload). Decoding expects a cleared session; GameState
## clears it before and notifies listeners after.

## Saved data (see SaveManager). Saves only happen in the tavern: the bag holds something there only
## when the stash was full, and then it is written too (BUG-044).
static func encode(gs: Node) -> Dictionary:
	var served: Dictionary = {}
	for customer_id: StringName in gs.customer_served_day:
		served[String(customer_id)] = gs.customer_served_day[customer_id]
	var state: Dictionary = {
		"combat_rules": 2,
		"day": gs.day,
		"gold": gs.gold,
		"equipped_weapon": String(gs.equipped_weapon.id) if gs.equipped_weapon != null else "",
		"second_weapon": String(gs.second_weapon.id) if gs.second_weapon != null else "",
		"lunchbox": gs.lunchbox.map(func(item: ItemData) -> String: return String(item.id)),
		"owned_weapons": gs.owned_weapons.map(func(id: StringName) -> String: return String(id)),
		"stash": gs.stash.to_array(),
		"customer_served_day": served,
		"max_health_buff": gs.max_health_buff,
		"food_buff": String(gs.food_buff.id) if gs.food_buff != null else "",
		"hearth_level": gs.hearth_level,
		"hearth_letters": gs.hearth_letters.map(func(key: StringName) -> String: return String(key)),
		"foreman_defeated": gs.foreman_defeated,
		"antler_defeated": gs.antler_defeated,
		"weapon_levels": _ids_to_dict(gs.weapon_levels),
		"weapon_branches": _branches_to_dict(gs.weapon_branches),
		"affinity": _ids_to_dict(gs.affinity),
		"quests": _ids_to_dict(gs.quest_states),
		"forge_discount_percent": gs.forge_discount_percent,
		"story_flags": gs.story_flags.map(func(flag: StringName) -> String: return String(flag)),
		"play_time": snappedf(gs.play_time, 0.1),
		"unlocked_areas": gs.unlocked_areas.map(func(id: StringName) -> String: return String(id)),
		"inn_rooms": gs.inn.to_save(),
		"staff": gs.staff.to_save(),
		"bonfire_warmth": gs.bonfire_warmth,
		"skills": gs.skills.to_save(),
		"world_flags": gs.world.to_save(),
		"difficulty": gs.difficulty,
	}
	if not gs.bag.is_empty():
		state["bag"] = gs.bag.to_array()
	return state


## Applies data that SaveManager already validated. Replaces the whole session: nothing from the
## game that was running is kept.
static func decode(gs: Node, data: Dictionary) -> void:
	gs.day = maxi(int(data["day"]), 1)
	# Saves from before D5 have none: Normal is the game they were played on.
	gs.set_difficulty(int(data.get("difficulty", Difficulty.Level.NORMAL)))
	gs.gold = maxi(int(data["gold"]), 0)
	var weapon_id: StringName = StringName(str(data["equipped_weapon"]))
	gs.equipped_weapon = ItemDB.get_item(weapon_id) as WeaponData if weapon_id != &"" else null
	# Saves from before L3 have no owned list: the equipped weapon is the only one owned.
	for id: Variant in data.get("owned_weapons", []) as Array:
		var owned_id: StringName = StringName(str(id))
		if ItemDB.get_item(owned_id) is WeaponData and not gs.owned_weapons.has(owned_id):
			gs.owned_weapons.append(owned_id)
	if gs.equipped_weapon != null and not gs.owned_weapons.has(gs.equipped_weapon.id):
		gs.owned_weapons.append(gs.equipped_weapon.id)
	# Saves from before D1 have no second weapon: the first other one Maren owns.
	var second_id: StringName = StringName(str(data.get("second_weapon", "")))
	if not data.has("second_weapon"):
		for id: StringName in gs.owned_weapons:
			if gs.equipped_weapon != null and id != gs.equipped_weapon.id and second_id == &"":
				second_id = id
	if second_id != &"" and second_id != weapon_id and gs.owned_weapons.has(second_id):
		gs.second_weapon = ItemDB.get_item(second_id) as WeaponData
	for id: Variant in data.get("lunchbox", []) as Array:
		var dish: ItemData = ItemDB.get_item(StringName(str(id))) if ItemDB.has_item(StringName(str(id))) else null
		if dish != null and dish.is_food() and gs.lunchbox.size() < gs.LUNCH_SLOTS:
			gs.lunchbox.append(dish)
	gs.stash.load_array(data["stash"] as Array)
	gs.bag.load_array(data.get("bag", []) as Array)
	var served: Dictionary = data.get("customer_served_day", {}) as Dictionary
	for customer_id: Variant in served:
		gs.customer_served_day[StringName(str(customer_id))] = int(served[customer_id])
	gs.max_health_buff = maxi(int(data.get("max_health_buff", 0)), 0)
	# Saves from before L5 only have max_health_buff: that was always the Mushroom Stew.
	var food_id: StringName = StringName(str(data.get("food_buff", "")))
	if food_id == &"" and gs.max_health_buff > 0:
		food_id = &"mushroom_stew"
	gs.food_buff = ItemDB.get_item(food_id) if food_id != &"" else null
	gs.max_health_buff = gs.food_buff.buff_max_health if gs.food_buff != null else 0
	# Saves from before VS-E1 have no hearth fields: level 1, no letters.
	gs.hearth_level = clampi(int(data.get("hearth_level", 1)), 1, gs.HEARTH_TABLE.max_level())
	for key: Variant in data.get("hearth_letters", []) as Array:
		var letter: StringName = StringName(str(key))
		if not gs.hearth_letters.has(letter):
			gs.hearth_letters.append(letter)
	# ember_trade_day / ember_trade_count (L0 trade, removed in S0) in old saves are ignored.
	# Saves from before S0 have no forge levels: nothing upgraded. Unknown weapons are dropped.
	var levels: Dictionary = data.get("weapon_levels", {}) as Dictionary
	for key: Variant in levels:
		var weapon: WeaponData = ItemDB.get_item(StringName(str(key))) as WeaponData
		if weapon != null:
			var level: int = clampi(int(levels[key]), 0, weapon.max_forge_level())
			if level > 0:
				gs.weapon_levels[weapon.id] = level
	# Saves from before D2 have no branches: a fully forged weapon may choose one for free.
	var branches: Dictionary = data.get("weapon_branches", {}) as Dictionary
	for key: Variant in branches:
		var owner_weapon: WeaponData = ItemDB.get_item(StringName(str(key))) as WeaponData
		if owner_weapon != null and owner_weapon.branches.has(StringName(str(branches[key]))):
			gs.weapon_branches[owner_weapon.id] = StringName(str(branches[key]))
	gs.foreman_defeated = bool(data.get("foreman_defeated", false))
	gs.antler_defeated = bool(data.get("antler_defeated", false))
	# Saves from before R0 have no area list: beating the Foreman is what opens the forest.
	for id: Variant in data.get("unlocked_areas", []) as Array:
		gs.unlock_area(StringName(str(id)), false)
	if gs.foreman_defeated:
		gs.unlock_area(gs.FOREST_AREA, false)
	# Saves from before R5 have no inn: empty rooms for the Hearth level.
	gs.inn.from_save(data.get("inn_rooms", []))
	# Saves from before Lô Nhân Viên have no staff: nobody hired.
	gs.staff.from_save(data.get("staff"), gs.STAFF_TABLE)
	gs.bonfire_warmth = bool(data.get("bonfire_warmth", false))
	gs.skills.from_save(data.get("skills", {}))
	gs.world.from_save(data.get("world_flags", {}))
	# Saves from before S5 have no play time.
	gs.play_time = maxf(float(data.get("play_time", 0.0)), 0.0)
	# Saves from before S3 have no quests. Unknown quest ids are dropped.
	var quests: Dictionary = data.get("quests", {}) as Dictionary
	for key: Variant in quests:
		var quest: QuestData = QuestBook.get_quest(StringName(str(key)))
		if quest != null:
			gs.quest_states[quest.id] = clampi(int(quests[key]), QuestData.State.NONE, QuestData.State.DONE)
	# Saves from before S2 have no affinity.
	var bonds: Dictionary = data.get("affinity", {}) as Dictionary
	for key: Variant in bonds:
		gs.affinity[StringName(str(key))] = maxi(int(bonds[key]), 0)
	gs.forge_discount_percent = clampi(int(data.get("forge_discount_percent", 0)), 0, 50)
	# Saves from before S1 have no story flags.
	for flag: Variant in data.get("story_flags", []) as Array:
		gs.set_flag(StringName(str(flag)))
	# Saves from before S4 never saw the intro or the hints: the fire is already lit.
	if not gs.has_flag(gs.INTRO_SEEN_FLAG):
		gs.mark_intro_seen(false)
		for hint: StringName in gs.HINT_IDS:
			gs.set_flag(StringName("hint_" + String(hint)))
	# Every level reached reveals its letter part, even if the saved list missed it.
	for letter: StringName in gs.HEARTH_TABLE.letters_up_to(gs.hearth_level):
		if not gs.hearth_letters.has(letter):
			gs.hearth_letters.append(letter)
	# Saves from before C6 may already meet the Ruins' conditions.
	gs.open_ruins_if_ready(false)


static func _ids_to_dict(values: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for id: Variant in values:
		result[String(id)] = values[id]
	return result


static func _branches_to_dict(branches: Dictionary[StringName, StringName]) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in branches:
		out[String(id)] = String(branches[id])
	return out
