extends RefCounted
## The states a bot game can start from, shared by bot_runner.gd (measuring) and watch/bot_watch.gd
## (watching). Called on reaching the tavern of a new game. Loaded at run time: it names autoloads.


## A typical demo-end state (from bot runs: Hearth 5, Foreman down, Smith Hammer forged once, a little
## gold and coal) so forest runs are measured without the demo before.
static func forest(bot: Node) -> void:
	GameState.mark_intro_seen(false)
	while GameState.hearth_level < 5 and GameState.kindle_hearth(true):
		pass
	GameState.record_foreman_kill(&"LETTER_FOREMAN")
	GameState.set_flag(GameState.DEMO_END_FLAG)
	GameState.unlock_area(GameState.FOREST_AREA)
	# C5: the forest opens after the Foreman, so the Mine's first mini-boss fights, keys and lift are done.
	for flag: StringName in [&"miniboss_1_10", &"miniboss_2_11", &"miniboss_3_06", &"key_copper", &"key_iron", &"lift_2", &"lift_3",
			&"puzzle_1_04", &"chest_2_08_1", &"doc_vael_decree", &"chest_3_09_1"]:
		GameState.world.set_flag(flag)
	GameState.pay_owed_skills(false)
	var hammer: WeaponData = load("res://data/items/smith_hammer.tres")
	for id: StringName in [&"smith_hammer", &"rusty_pickaxe"]:
		if not GameState.owned_weapons.has(id):
			GameState.owned_weapons.append(id)
	# D2: the hammer is slow against wolves; most players come with the pickaxe they know.
	var pickaxe: WeaponData = load("res://data/items/rusty_pickaxe.tres")
	(bot.get(&"weapon_order") as Array).push_front(&"rusty_pickaxe")
	GameState.equip_weapon(pickaxe)
	GameState.upgrade_weapon(hammer, true)
	for i: int in 2:
		GameState.upgrade_weapon(pickaxe, true)
	GameState.add_gold(150)
	# D2: whoever beat the Foreman has cooked for weeks: a larder, not only coal.
	_stock({&"ember_coal": 20, &"cave_mushroom": 14, &"bat_wing": 6, &"mushroom_stew": 3})
	bot.set(&"forest_mode", true)
	SaveManager.save_game()


## Lô Nhân Viên economy check: the late game (Hearth 7, Mine and forest bosses down, Mine recipes
## known, Iron Key held) with some gold and goods; `hires` applicants are hired by the bot itself.
static func staff(bot: Node, hires: int) -> void:
	forest(bot)
	bot.set(&"forest_mode", false)
	while GameState.hearth_level < 7 and GameState.kindle_hearth(true):
		pass
	GameState.record_antler_kill(&"LETTER_ANTLER")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_cake", &"recipe_moss_tea", &"recipe_sap_glazed"]:
		GameState.world.set_flag(flag)
	GameState.pay_owed_skills(false)
	GameState.add_gold(150)
	_stock({&"ash_wood": 10})
	bot.set(&"staff_target", hires)
	SaveManager.save_game()


## C6.6: the state a player has when the Ruins open: Hearth 7, both bosses down, the Mine and forest
## chests and keys taken, the Pickaxe forged to the end, some food in the stash.
static func ruins(bot: Node) -> void:
	staff(bot, 0)
	bot.set(&"ruins_mode", true)
	# The Pickaxe breaks armor: what the first Shield Guard teaches her to bring.
	var pickaxe: WeaponData = load("res://data/items/rusty_pickaxe.tres")
	GameState.equip_weapon(pickaxe)
	for i: int in 3:
		GameState.upgrade_weapon(pickaxe, true)
	_stock({&"cave_mushroom": 16, &"night_berry": 8, &"ash_wolf_meat": 4, &"tree_sap": 4})
	GameState.open_ruins_if_ready(false)
	SaveManager.save_game()


## D4: the Celebrant relit, the wall touched, the hearth at 8 and four people home: the Cellar is open.
static func cellar(bot: Node) -> void:
	ruins(bot)
	GameState.world.set_flag(GameState.CELEBRANT_FLAG)
	GameState.world.set_flag(&"root_coal_shard")
	GameState.world.set_flag(CellarCrack.SEEN_WALL)
	while GameState.hearth_level < 8 and GameState.kindle_hearth(true):
		pass
	for id: StringName in [&"harl", &"tam", &"runa", &"edda"]:
		GameState.world.set_flag(StringName("worker_%s" % id))
		GameState.world.set_flag(WorkerDb.get_worker(id).thanked_flag())
	_stock({&"mushroom_stew": 2, &"moss_cake": 1})
	bot.call(&"play_story")
	SaveManager.save_game()


static func _stock(goods: Dictionary) -> void:
	for id: StringName in goods:
		GameState.stash.add(load("res://data/items/%s.tres" % id), int(goods[id]))
