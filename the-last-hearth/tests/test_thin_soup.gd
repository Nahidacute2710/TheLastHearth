extends "res://tests/test_case.gd"
## D2.1 (BUG-022): the free bowl on a morning when nothing can be cooked. Data and what is shown.

const MUSHROOM: String = "res://data/items/cave_mushroom.tres"


func _state() -> Node:
	return tree.root.get_node("GameState")


func _stash() -> Inventory:
	return _state().get(&"stash") as Inventory


func _soup() -> ItemData:
	return load("res://data/items/thin_soup.tres") as ItemData


func test_it_knows_every_dish_of_the_stove() -> void:
	await start_main()
	var stove: Node = level().find_child("CookingStation", true, false)
	var listed: Array[RecipeData] = []
	listed.assign(stove.get(&"recipes") as Array)
	check_eq(listed.size(), ThinSoup.RECIPES.size(), "as many dishes")
	for recipe: RecipeData in listed:
		check(ThinSoup.RECIPES.has(recipe), "knows %s" % recipe.id)


func test_one_bowl_when_nothing_can_be_cooked() -> void:
	await start_main()
	_stash().clear()
	_state().call(&"advance_day")
	check_eq(_stash().count_of(_soup()), 1, "one bowl in the morning")
	var toasts: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check(toasts.has(tr(&"TOAST_THIN_SOUP")), "and a word about it")
	_state().call(&"advance_day")
	check_eq(_stash().count_of(_soup()), 1, "never a second one")
	_stash().remove(_soup(), 1)
	_stash().add(load(MUSHROOM) as ItemData, 1)
	_state().call(&"advance_day")
	check_eq(_stash().count_of(_soup()), 1, "one mushroom makes no stew")


func test_none_when_there_is_something_to_cook() -> void:
	await start_main()
	_stash().clear()
	_stash().add(load(MUSHROOM) as ItemData, 2)
	_state().call(&"advance_day")
	check_eq(_stash().count_of(_soup()), 0, "two mushrooms are a stew")


func test_it_helps_a_little_and_the_hud_shows_it() -> void:
	await start_main()
	_stash().clear()
	var hud: Node = main.find_child("HUD", true, false)
	var before: int = player().call("get_max_health")
	_state().call(&"advance_day")
	check(_state().call(&"eat_from_stash", _soup()), "she eats it")
	check_eq(player().call("get_max_health"), before + 1, "one heart, a stew gives two")
	await wait_physics(2)
	check_eq(hud.call("get_food_icon_id"), &"thin_soup", "the HUD shows the bowl")
	check(_soup().buff_max_health < (load("res://data/items/mushroom_stew.tres") as ItemData).buff_max_health, "weaker than a stew")


func test_no_customer_is_offered_it() -> void:
	await start_main()
	_stash().clear()
	_state().call(&"advance_day")
	check_eq(_soup().sell_price, 0, "worth nothing")
	var asked: int = 0
	for customer: Node in tree.get_nodes_in_group(&"customers") + level().find_children("*", "Customer", true, false):
		asked += 1
		check(customer.call(&"get_other_dish") == null, "nobody takes it instead of a dish")
	check(asked > 0, "there was somebody to ask")


func test_the_shelf_after_a_death_with_nothing() -> void:
	await start_main()
	_stash().clear()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	player().get_health().take_damage(9999)
	await wait(0.5)
	for i: int in 60:
		if router().get(&"current_level_id") == &"tavern" and not router().call("is_transitioning"):
			break
		await wait(0.1)
	check_eq(_stash().count_of(_soup()), 1, "she wakes up to a bowl")
