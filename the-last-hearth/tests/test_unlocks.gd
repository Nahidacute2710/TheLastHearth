extends "res://tests/test_case.gd"
## C4.1 gradual unlocks (docs/redesign/UNLOCKS.md): day 1 shows only the stew and the pickaxe;
## recipe scrolls, blueprints and skills appear when found, with a sparkle on their tavern station.

const STOVE_POS: Vector2 = Vector2(520, 110)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stove() -> Node2D:
	return level().find_child("CookingStation", true, false) as Node2D


func _marker(station: Node) -> NewMarker:
	return station.find_child("NewMarker", false, false) as NewMarker


func test_day_one_knows_only_the_stew_and_the_pickaxe() -> void:
	await start_main()
	var recipes: Array = _stove().call("get_offered_recipes")
	check_eq(recipes.size(), 1, "one dish on day 1")
	check_eq((recipes[0] as RecipeData).result.id, &"mushroom_stew", "the Mushroom Stew")
	check(not level().find_child("Forge", true, false).visible, "no forge at hearth 1")
	check_eq((level().find_child("WeaponRack", true, false).call("get_offered_weapons") as Array).size(), 1, "rack: the pickaxe only")
	check(not (_state().get("skills") as SkillLoadout).has_any(), "no Tàn Lửa yet")
	for recipe_path: String in ["bat_wing_skewer", "glow_moss_tea", "moss_cake"]:
		var recipe: RecipeData = load("res://data/recipes/%s.tres" % recipe_path)
		check(recipe.unlock_flag != &"" and not recipe.is_offered(), "%s hidden until its scroll" % recipe_path)
	for weapon_path: String in ["kitchen_cleaver", "smith_hammer"]:
		var weapon: WeaponData = load("res://data/items/%s.tres" % weapon_path)
		check(weapon.blueprint_flag != &"" and not Unlocks.is_blueprint_known(weapon), "%s needs a blueprint" % weapon_path)


func test_recipe_scroll_sparkles_the_stove_until_opened() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var marker: NewMarker = _marker(_stove())
	check(marker != null and not marker.is_shown(), "no sparkle at first")
	WorldProp.give_grants(PackedStringArray(["recipe_bat_skewer"]))
	check(marker.is_shown(), "a found scroll sparkles the stove")
	check_eq((_stove().call("get_offered_recipes") as Array).size(), 2, "the skewer is on the stove")
	player().global_position = STOVE_POS
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	var panel: Node = main.find_child("CookPanel", true, false)
	check(panel.call("is_open"), "cook panel open")
	check_eq(panel.call("get_row_count"), 2, "panel lists stew + skewer")
	check(not marker.is_shown(), "opening the stove clears the sparkle")
	panel.call("close")


func test_hearth_two_teaches_coal_blast_and_shows_the_warmth_bar() -> void:
	await start_main()
	var altar: Node = level().find_child("FireAltar", true, false)
	var hud: Node = main.find_child("SkillHud", true, false)
	check(not _marker(altar).is_shown(), "altar quiet at first")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	check(hud.get("visible"), "skill HUD on an expedition (special slot)")
	check(not hud.call("is_warmth_shown"), "no Warmth bar before the first skill")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check(_state().call("kindle_hearth", true), "kindle to hearth 2")
	var skills: SkillLoadout = _state().get("skills")
	check(skills.has_any(), "hearth 2 teaches a skill")
	check(skills.unlocked.has(&"coal_blast"), "Coal Blast")
	altar = level().find_child("FireAltar", true, false)
	check(_marker(altar).is_shown(), "the Fire Altar sparkles")
	check(level().find_child("Forge", true, false).visible, "the forge stands at hearth 2")
	Unlocks.seen(Unlocks.NEW_SKILL)
	check(not _marker(altar).is_shown(), "seen clears it")
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	no_room_lock()
	check(hud.call("is_warmth_shown"), "the Warmth bar shows once a skill is known")


func test_sparkles_and_finds_survive_save_and_reset_on_new_game() -> void:
	await start_main()
	WorldProp.give_grants(PackedStringArray(["recipe_moss_tea", "blueprint_kitchen_cleaver"]))
	check(GameState.world.has(Unlocks.NEW_RECIPE) and GameState.world.has(Unlocks.NEW_BLUEPRINT), "two sparkles")
	var saves: Node = tree.root.get_node("SaveManager")
	check(saves.call("save_game"), "save")
	_state().call("start_new_game")
	check(not GameState.world.has(&"recipe_moss_tea"), "new game forgets the scroll")
	check_eq(saves.call("load_game"), 0, "load")
	check(GameState.world.has(&"recipe_moss_tea") and GameState.world.has(&"blueprint_kitchen_cleaver"), "finds kept")
	check(GameState.world.has(Unlocks.NEW_BLUEPRINT), "sparkle kept")
	check(Unlocks.is_recipe_known(load("res://data/recipes/glow_moss_tea.tres")), "tea known after load")
