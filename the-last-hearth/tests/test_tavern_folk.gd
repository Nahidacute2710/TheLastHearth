extends "res://tests/test_case.gd"
## D3: the inn fills up. People relit in the three areas stand about in twos and talk to each other;
## the bakers and Halden come as guests; the three dishes of Vael.

const TALKS: TavernTalkTable = preload("res://data/story/tavern_talks.tres")


func _gs() -> Node:
	return tree.root.get_node("GameState")


func _world() -> WorldFlags:
	return _gs().get("world") as WorldFlags


func _folk() -> TavernFolk:
	return level().find_child("TavernFolk", true, false) as TavernFolk


func _bring_home(ids: Array) -> void:
	for id: StringName in ids:
		_world().set_flag(StringName("worker_%s" % id))
		_world().set_flag(StringName("worker_%s_thanked" % id))


func test_the_hall_fills_up_as_people_come_home() -> void:
	await start_main()
	check_eq(_folk().get_folk().size(), 0, "an empty hall at first")
	var last: int = 0
	for ids: Array in [[&"harl", &"wenna", &"tam"], [&"runa", &"osk", &"linnet"], [&"ilse", &"corr", &"edda", &"joss", &"pell", &"anselm"]]:
		_bring_home(ids)
		_gs().call("advance_day")
		await wait(0.2)
		var now: int = _folk().get_folk().size()
		check(now >= last and now > 1, "no fewer people than before (%d)" % now)
		check(now <= TavernFolk.MOST, "never a crowd (%d)" % now)
		last = now
	check(last >= 6, "a full room (%d)" % last)
	var seen: Array[StringName] = []
	var guest: StringName = WorkerDb.guest_of(_gs().get("day")).id
	for figure: FolkFigure in _folk().get_folk():
		check(not seen.has(figure.id) and figure.id != guest, "%s is here once" % figure.id)
		seen.append(figure.id)
		check(figure.find_children("*", "CollisionObject2D", true, false).is_empty(), "%s blocks nobody" % figure.id)


## Everyone stands clear of stations, doors and guests, so no prompt is hidden behind them.
func test_nobody_stands_where_maren_works() -> void:
	await start_main()
	var spots: Array[Vector2] = TavernFolk.GUEST_SPOTS.values()
	spots.append(TavernFolk.ADVISOR_SPOT)
	for place: Dictionary in TavernFolk.PLACES:
		for spot: Array in place[&"spots"]:
			spots.append(spot[0])
	for node: Node in level().find_children("*", "Interactable", true, false):
		var at: Vector2 = (node.get_parent() as Node2D).global_position
		for spot: Vector2 in spots:
			check(spot.distance_to(at) >= 20.0, "%s keeps clear of %s" % [spot, node.get_parent().name])


## D4: no two stand in the same spot, nobody in a row of three on one line, and the doors stay free.
func test_groups_not_a_queue() -> void:
	await start_main()
	var folk_at: Vector2 = _folk().position
	for part: int in TavernFolk.Part.values():
		var spots: Array[Vector2] = []
		for place: Dictionary in TavernFolk.PLACES:
			if (place[&"parts"] as Array).has(part):
				for spot: Array in place[&"spots"]:
					spots.append(spot[0])
		check(spots.size() >= TavernFolk.MOST, "room for everybody (%d)" % spots.size())
		for i: int in spots.size():
			for j: int in i:
				check(spots[i].distance_to(spots[j]) >= 24.0, "%s and %s do not overlap" % [spots[i], spots[j]])
				for k: int in j:
					var level_line: bool = absf(spots[i].y - spots[j].y) < 3.0 and absf(spots[j].y - spots[k].y) < 3.0
					check(not level_line, "no row of three at y %d" % int(spots[i].y))
			for door: StringName in [&"default", &"cellar_door", &"front_door"]:
				var marker: Node2D = level().get_node("Spawns").get_node_or_null(NodePath(door)) as Node2D
				check(marker == null or marker.position.distance_to(spots[i] + folk_at * 0.0) > 30.0, "%s leaves %s free" % [spots[i], door])


## D4: when the last guest has eaten they gather elsewhere, on foot, round the furniture.
func test_the_evening_moves_people() -> void:
	await start_main()
	_bring_home(WorkerDb.IDS)
	_gs().call("advance_day")
	await wait(0.3)
	check_eq(TavernFolk.part_now(tree), TavernFolk.Part.AFTERNOON, "guests are waiting")
	var before: Dictionary[StringName, Vector2] = {}
	for figure: FolkFigure in _folk().get_folk():
		before[figure.id] = figure.position
	for customer: Node in tree.get_nodes_in_group(&"tavern_customers"):
		if (customer as Node2D).visible:
			_gs().call("mark_customer_served", customer.call("get_visit_id"))
			customer.call("_refresh")
	check_eq(TavernFolk.part_now(tree), TavernFolk.Part.EVENING, "everybody has eaten")
	await wait(2.0)
	check(_folk().get_folk().any(func(figure: FolkFigure) -> bool: return figure.is_walking()), "somebody gets up")
	await wait(16.0)
	var moved: int = 0
	var by_the_fire: int = 0
	for figure: FolkFigure in _folk().get_folk():
		check(not figure.is_walking(), "%s has arrived" % figure.id)
		if not before.has(figure.id) or before[figure.id].distance_to(figure.position) > 20.0:
			moved += 1
		if figure.position.distance_to(Vector2(636, 170)) < 70.0:
			by_the_fire += 1
	check(moved >= 3, "%d sit somewhere else now" % moved)
	check_eq(by_the_fire, 3, "a group round the fire")
	check(_folk().get_folk().size() <= TavernFolk.MOST, "and it is no crowd")


func test_two_people_talk_when_maren_is_near_and_only_once_new() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_bring_home([&"harl", &"wenna", &"tam"])
	_gs().set("day", 2)
	_folk().arrange()
	var folk: Array[FolkFigure] = _folk().get_folk()
	check_eq(folk.size(), 2, "two of them, the third is at the bar")
	player().global_position = Vector2(700, 440)
	await wait(4.0)
	check(_folk().get_talk() == null, "too far away to hear")
	player().global_position = folk[0].global_position + Vector2(0, 40)
	await wait(1.5)
	var talk: TavernTalk = _folk().get_talk()
	check(talk != null, "they talk")
	if talk == null:
		return
	check(tree.get_nodes_in_group(&"world_texts").size() > 0, "words over their heads")
	await wait(14.0)
	check(_folk().get_talk() == null, "it ends")
	check(_world().has(TavernFolk.talk_flag(talk.id)), "and is remembered as heard")


## BUG-002 rule: the speaker leaves in the middle (a new day starts).
func test_a_new_day_in_the_middle_of_a_talk() -> void:
	await start_main()
	_bring_home([&"harl", &"wenna", &"tam", &"corr"])
	_folk().arrange()
	player().global_position = _folk().get_folk()[0].global_position + Vector2(0, 40)
	await wait(3.2)
	_gs().call("advance_day")
	await wait(0.5)
	for figure: FolkFigure in _folk().get_folk():
		check(is_instance_valid(figure), "a fresh room")


func test_every_talk_is_between_people_who_can_meet() -> void:
	var ids: Array[StringName] = []
	for talk: TavernTalk in TALKS.talks:
		check(not ids.has(talk.id), "%s once" % talk.id)
		ids.append(talk.id)
		check_eq(talk.who.size(), 2, "%s: two people" % talk.id)
		for who: StringName in talk.who:
			check(WorkerDb.IDS.has(who) or TavernFolk.GUEST_SPOTS.has(who), "%s: %s exists" % [talk.id, who])
		for key: StringName in talk.lines:
			for locale: String in ["en", "vi"]:
				var text: String = TranslationServer.get_translation_object(locale).get_message(key)
				check(text != "" and text.length() <= 60, "%s %s: a short line (%d)" % [key, locale, text.length()])
	for worker: StringName in WorkerDb.IDS:
		check(TALKS.talks.any(func(talk: TavernTalk) -> bool: return talk.who.has(worker)), "%s has someone to talk to" % worker)


func test_bakers_and_torchbearer_come_after_they_were_relit() -> void:
	await start_main()
	_gs().set("hearth_level", 7)
	_gs().call("unlock_area", GameState.RUINS_AREA, false)
	var maeve: Node2D = level().find_child("Maeve", true, false) as Node2D
	var dorrin: Node2D = level().find_child("Dorrin", true, false) as Node2D
	var halden: Node2D = level().find_child("Halden", true, false) as Node2D
	_gs().call("advance_day")
	check(not maeve.visible and not dorrin.visible and not halden.visible, "nobody from Vael yet")
	_world().set_flag(&"miniboss_v2_12")
	_world().set_flag(&"miniboss_t3_06")
	_gs().call("advance_day")
	await wait(0.2)
	check(maeve.visible and dorrin.visible and halden.visible, "they come")
	var bread: ItemData = ItemDB.get_item(&"lantern_bread")
	var gold: int = _gs().get("gold")
	(_gs().get("stash") as Inventory).add(bread, 1)
	maeve.call("serve")
	await wait(0.2)
	check_eq(_gs().get("gold"), gold + 55, "Maeve pays for the bread")
	check((main.find_child("DayGoldDisplay", true, false).call("get_gold_text") as String).contains(str(gold + 55)), "HUD shows the gold")
	check(not maeve.visible and not dorrin.visible, "and they leave together")
	check_eq(_gs().call("get_bond_level", maeve.get("data")), 1, "first bond")
	check(maeve.call("open_bond_dialogue"), "which has its own words")


func test_the_dishes_of_vael() -> void:
	await start_main()
	_gs().call("unlock_area", GameState.RUINS_AREA, false)
	var stash: Inventory = _gs().get("stash")
	for id: StringName in [&"lantern_bread", &"honey_wine", &"name_soup"]:
		var recipe: RecipeData = load("res://data/recipes/%s.tres" % id)
		check(not recipe.is_offered(), "%s: unknown before its scroll" % id)
		_world().set_flag(recipe.unlock_flag)
		check(recipe.is_offered(), "%s: offered after it" % id)
		for ingredient: RecipeIngredient in recipe.ingredients:
			stash.add(ingredient.item, ingredient.count)
		check(recipe.take_ingredients(stash), "%s: cooked from its ingredients" % id)
		check(recipe.result.is_food() and recipe.result.get_buff_text() != "", "%s: good for something" % id)
	stash.add(ItemDB.get_item(&"name_soup"), 1)
	check(_gs().call("eat_from_stash", ItemDB.get_item(&"name_soup")), "ate the soup")
	check_eq(main.find_child("HUD", true, false).call("get_food_icon_id"), &"name_soup", "HUD shows it")
	check_eq(_gs().call("get_food_crack_factor"), 1.25, "everything cracks more")
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().add_child(miner)
	await tree.process_frame
	var before: float = miner.crack.value
	miner.add_crack(10.0)
	check_eq(snappedf(miner.crack.value - before, 0.1), 12.5, "12.5 instead of 10")


## The cook prepares for who really comes, not for people still lost.
func test_the_cook_knows_who_comes() -> void:
	await start_main()
	var stew: ItemData = ItemDB.get_item(&"mushroom_stew")
	var wanted: Array[ItemData] = StaffWork.wanted_dishes(_gs())
	check_eq(wanted.count(stew), 1, "one stew for the Weary Traveler, none for the lost")
