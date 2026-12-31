extends "res://tests/test_case.gd"
## D7 part 3: the inn is alive, and none of it is a rule: guests walk in, sit, eat what they ordered and
## go; nobody walks through anybody; the staff works; the room mends with the Hearth Flame.

const LATE_SAVE: String = "res://tests/fixtures/saves/film_late.json"
## Bodies are about this wide: closer than that is walking through somebody.
const THROUGH: float = 7.0


func _gs() -> Node:
	return tree.root.get_node("GameState")


## The fullest hall there is: every guest, twelve people at home, three at work.
func _late_hall(on_foot: bool) -> void:
	write_save_text(FileAccess.get_file_as_string(LATE_SAVE))
	GuestVisit.on_foot = on_foot
	await boot_to_menu()
	main.call("continue_game")
	await wait(0.6)
	for role: StaffData.Role in [StaffData.Role.COOK, StaffData.Role.SERVER, StaffData.Role.PORTER]:
		GameState.hire_staff(GameState.STAFF_TABLE.get_role(role), true)
	await wait(0.1)


func _guests() -> Array[Customer]:
	var out: Array[Customer] = []
	for node: Node in tree.get_nodes_in_group(&"tavern_customers"):
		if (node as Customer).is_present():
			out.append(node as Customer)
	return out


func _people() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node: Node in tree.get_nodes_in_group(HallWalker.GROUP):
		var who: Node2D = node as Node2D
		if who.is_visible_in_tree() and who.modulate.a > 0.6 and not who.is_queued_for_deletion():
			out.append(who)
	return out


func _hud() -> String:
	var out: String = ""
	for label: Node in main.find_child("DayGoldDisplay", true, false).find_children("*", "Label", true, false):
		out += (label as Label).text + " "
	return out


## Watches the hall for `seconds`; returns the pairs that went through each other.
func _watch(seconds: float) -> Array[String]:
	var bad: Array[String] = []
	for i: int in roundi(seconds * 10.0):
		await wait(0.1)
		var people: Array[Node2D] = _people()
		for a: int in people.size():
			for b: int in range(a + 1, people.size()):
				var walks: bool = bool(people[a].call(&"is_walking")) if people[a].has_method(&"is_walking") else (GuestVisit.of(people[a]) != null and GuestVisit.of(people[a]).is_walking())
				walks = walks or (bool(people[b].call(&"is_walking")) if people[b].has_method(&"is_walking") else (GuestVisit.of(people[b]) != null and GuestVisit.of(people[b]).is_walking()))
				if walks and people[a].global_position.distance_to(people[b].global_position) < THROUGH:
					var pair: String = "%s / %s at %s" % [people[a].name, people[b].name, people[a].global_position.round()]
					bad.append(pair)
	return bad


func test_the_busiest_morning_nobody_walks_through_anybody() -> void:
	await _late_hall(true)
	check(_guests().size() >= 7, "a full day (%d guests)" % _guests().size())
	var seats: Dictionary = {}
	for guest: Customer in _guests():
		seats[guest] = guest.global_position
		check(GuestVisit.of(guest).seat.is_equal_approx(guest.position), "%s was seated already when the game goes on" % guest.name)
	HallWalker.squeezed = 0
	EventBus.day_changed.emit(GameState.day)
	await wait(0.1)
	for guest: Customer in _guests():
		check(guest.is_present(), "%s counts as here from the first moment" % guest.name)
		check(guest.global_position.distance_to(HallRoads.DOOR) < 40.0, "%s begins at the front door" % guest.name)
	var bad: Array[String] = await _watch(24.0)
	check(bad.is_empty(), "nobody through anybody: %s" % [bad.slice(0, 6)])
	check_eq(HallWalker.squeezed, 0, "nobody had to give up waiting")
	for guest: Customer in seats:
		if not guest.is_present():
			continue  # Pip was quick
		check(guest.global_position.is_equal_approx(seats[guest]), "%s sits in the usual place" % guest.name)
		check((guest.get_node(^"Interactable") as Interactable).enabled, "%s can be talked to" % guest.name)
		check(FolkPose.of(guest.get_node(^"Sprite")) in [FolkPose.SIT, FolkPose.CHAT], "%s is sitting" % guest.name)
	# Everybody eats and goes, the evening moves the residents: still nobody through anybody.
	for guest: Customer in _guests():
		(_gs().get("stash") as Inventory).add_ignoring_limit(guest.data.wanted_item, 1)
		guest.serve()
		await wait(0.4)
	bad = await _watch(26.0)
	check(bad.is_empty(), "nor on the way out: %s" % [bad.slice(0, 6)])
	check_eq(HallWalker.squeezed, 0, "nobody had to give up waiting (evening)")
	check(tree.get_nodes_in_group(&"tavern_folk").filter(func(n: Node) -> bool: return n is GuestFigure).is_empty(), "the guests are gone")


func test_served_on_the_way_in_they_sit_down_first() -> void:
	await start_main()
	GuestVisit.on_foot = true
	EventBus.day_changed.emit(GameState.day)
	await wait(1.6)
	var guest: Customer = _guests()[0]
	var seat: Vector2 = GuestVisit.of(guest).seat
	check(GuestVisit.of(guest).is_walking(), "still walking")
	var gold: int = GameState.gold
	GameState.stash.add(guest.data.wanted_item, 1)
	check(guest.serve(), "can be served already")
	await wait(0.1)
	check(GameState.gold > gold, "pays at once, as ever")
	check(_hud().contains(str(GameState.gold)), "and the HUD shows it (%s)" % _hud())
	var figure: GuestFigure = tree.get_nodes_in_group(&"tavern_folk").filter(func(n: Node) -> bool: return n is GuestFigure)[0]
	check(figure.is_walking() and not figure.is_leaving(), "goes on to the table")
	check(figure.get_dish() == null, "no plate in the air")
	for i: int in 100:
		if figure.seated:
			break
		await wait(0.1)
	check(figure.position.is_equal_approx(seat), "sits in the right place")
	await wait(1.2)
	var dish: TableDish = figure.get_dish()
	check(dish != null and dish.item == guest.data.wanted_item, "with what was ordered in front")
	check(dish != null and dish.is_steaming(), "still hot")
	check_eq(FolkPose.of(figure.sprite()), FolkPose.EAT, "eating")
	check((figure.sprite().get_node(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator).animation == &"eat", "and it shows")
	await wait(GuestFigure.LINGER)
	check(is_instance_valid(dish) and dish.state == TableDish.State.EMPTY, "the bowl is empty")
	check(not is_instance_valid(figure) or figure.is_leaving(), "and they are off")
	await wait(TableDish.CLEARED_AFTER)
	check(not is_instance_valid(dish), "the table is cleared")


func test_nobody_shuts_a_door_or_a_station() -> void:
	await _late_hall(false)
	for who: Node2D in _people():
		check(who is Player or who.find_children("*", "CollisionObject2D", true, false).all(func(n: Node) -> bool: return n is Interactable), "%s has no body" % who.name)
		check(who.global_position.distance_to(HallRoads.DOOR_INSIDE) > 24.0, "%s leaves the front door free" % who.name)


func test_the_room_mends_with_the_fire() -> void:
	await start_main()
	var layers: Array[Node] = level().find_children("*", "TavernDecor", true, false)
	var names_at: Dictionary = {}
	for fire: int in range(1, 9):
		GameState.hearth_level = fire
		EventBus.hearth_level_changed.emit(fire)
		await wait(0.1)
		var shown: Array[String] = []
		for layer: TavernDecor in layers:
			for piece: Sprite2D in layer.get_pieces():
				if piece.visible:
					shown.append("%s %s" % [piece.texture.resource_path.get_file(), piece.position])
			for light: PointLight2D in layer.get_lights():
				check(not light.visible or (light.get_meta(&"piece") as Sprite2D).visible, "level %d: no light without its lamp" % fire)
		names_at[fire] = shown
	for fire: int in range(2, 9):
		var fresh: Array = names_at[fire].filter(func(id: String) -> bool: return not names_at[fire - 1].has(id))
		check(not fresh.is_empty(), "level %d brings something new to see (%d pieces)" % [fire, fresh.size()])
	for worn: String in ["cobweb", "dust", "boards", "bucket"]:
		check(names_at[1].any(func(id: String) -> bool: return id.contains(worn)), "%s at the beginning" % worn)
		check(not names_at[3].any(func(id: String) -> bool: return id.contains(worn)), "%s is gone by level 3" % worn)


## D7.1: the first evening and the last cannot be mistaken for each other, even as thumbnails, and only
## pictures and light tell them apart.
func test_level_one_and_level_eight_are_two_different_inns() -> void:
	await start_main()
	var art: TavernHallArt = level().find_child("HallArt", true, false) as TavernHallArt
	var small: Array[Image] = []
	var light: Array[float] = []
	var bodies: Array[String] = []
	for fire: int in range(1, 9):
		GameState.hearth_level = fire
		EventBus.hearth_level_changed.emit(fire)
		await wait(TavernHallArt.CHANGES_IN + 0.1)
		check_eq(art.get_picture().resource_path, TavernHallArt.picture_path(fire), "level %d shows its own hall" % fire)
		check_eq(art.get_children().filter(func(n: Node) -> bool: return n is Sprite2D).size(), 3, "and the one before is gone")
		var image: Image = art.get_picture().get_image()
		image.decompress()
		image.convert(Image.FORMAT_RGB8)
		image.resize(48, 30, Image.INTERPOLATE_TRILINEAR)
		small.append(image)
		light.append(art.total_light())
		bodies.append(str(art.get_node("PaintedSolids").get_children().map(func(n: Node) -> String: return "%s %s" % [(n as Node2D).position, ((n as CollisionShape2D).shape as RectangleShape2D).size])))
		check(TavernDayNight.room_light(fire, 0.0).get_luminance() > TavernDayNight.room_light(fire - 1, 0.0).get_luminance() or fire == 1, "level %d: a lighter day" % fire)
		check(TavernDayNight.room_light(fire, 1.0).get_luminance() > TavernDayNight.room_light(fire - 1, 1.0).get_luminance() or fire == 1, "level %d: a lighter evening" % fire)
		check(is_equal_approx(SceneLight.current.room_ambient.get_luminance(), TavernDayNight.room_light(fire, 0.0).get_luminance()), "level %d: and the room shows it" % fire)
	for i: int in range(1, 8):
		check(_apart(small[i], small[i - 1]) > 0.008, "level %d has a change to see from far (%.4f)" % [i + 1, _apart(small[i], small[i - 1])])
		check_eq(bodies[i], bodies[0], "level %d: everything solid where it was" % (i + 1))
	check(_apart(small[7], small[0]) > 0.12, "one and eight are far apart (%.3f)" % _apart(small[7], small[0]))
	check(light[0] < light[1] and light[5] < light[6] and light[6] < light[7], "more lamps burn (%s)" % [light])
	check(TavernDayNight.room_light(1, 0.0).b > TavernDayNight.room_light(1, 0.0).r, "level 1 is cold")
	check(TavernDayNight.room_light(8, 0.0).r > TavernDayNight.room_light(8, 0.0).b, "level 8 is warm")


## Mean difference of two small pictures, 0..1.
func _apart(a: Image, b: Image) -> float:
	var one: PackedByteArray = a.get_data()
	var two: PackedByteArray = b.get_data()
	var sum: int = 0
	for i: int in one.size():
		sum += absi(one[i] - two[i])
	return sum / (255.0 * one.size())


func test_a_sheet_comes_off_the_table_somebody_sits_at() -> void:
	await start_main()
	var standing: TavernDecor = level().find_child("DecorStanding", true, false) as TavernDecor
	var sheets: Array[Sprite2D] = standing.get_pieces().filter(func(piece: Sprite2D) -> bool: return piece.get_meta(&"id") == TavernDecor.SHEET)
	check_eq(sheets.filter(func(piece: Sprite2D) -> bool: return piece.visible).size(), 3, "three tables are covered on the first day")
	standing.use_places([Vector2(248, 397)] as Array[Vector2])
	check_eq(sheets.filter(func(piece: Sprite2D) -> bool: return piece.visible).size(), 2, "one is wanted")
	GameState.hearth_level = 2
	EventBus.hearth_level_changed.emit(2)
	check(not sheets.any(func(piece: Sprite2D) -> bool: return piece.visible), "none from level 2 on")


func test_the_staff_works_and_orders_come_first() -> void:
	await _late_hall(false)
	for guest: Customer in _guests():
		guest.visible = false
	var server: StaffServer = level().find_child("StaffServer", true, false) as StaffServer
	var seen: Array[StringName] = []
	for i: int in 160:
		await wait(0.1)
		if not seen.has(server.call("_art_action")):
			seen.append(server.call("_art_action"))
	check(seen.has(&"wipe"), "wipes a table when nobody is waiting (%s)" % [seen])
	for i: int in 200:
		if server.state == StaffServer.State.TO_WIPE or server.state == StaffServer.State.WIPING:
			break
		await wait(0.1)
	var guest: Customer = level().find_child("WearyTraveler", true, false) as Customer
	guest.visible = true
	(_gs().get("stash") as Inventory).add_ignoring_limit(guest.data.wanted_item, 1)
	server.set("_wait", 0.0)
	await wait(0.2)
	check_eq(server.state, StaffServer.State.TO_TABLE, "drops the cloth for an order")
	var stove: Node2D = level().find_child("CookingStation", true, false) as Node2D
	var life: StoveLife = stove.get_node(^"StoveLife") as StoveLife
	var recipe: RecipeData = (stove.call("get_offered_recipes") as Array)[0]
	for part: RecipeIngredient in recipe.ingredients:
		(_gs().get("stash") as Inventory).add_ignoring_limit(part.item, part.count)
	check(stove.call("cook", recipe), "cooking")
	await wait(1.0)
	check(life.is_boiling() and life.get_heat() > 0.9, "the pot boils")
	var cook: StaffMember = level().find_child("StaffCook", true, false) as StaffMember
	check(cook.call("_art_action") in [&"stir", &"taste"], "the cook is at the pot")
	await wait(StoveLife.BOILS_ON + 1.5)
	check(not life.is_boiling(), "and it calms down")


func test_people_who_came_home_have_their_ways() -> void:
	await _late_hall(false)
	var folk: TavernFolk = level().find_child("TavernFolk", true, false) as TavernFolk
	var figure: FolkFigure = folk.get_folk().filter(func(f: FolkFigure) -> bool: return not f.seated)[0]
	figure.set("_habit_in", 0.05)
	await wait(0.3)
	var art: SpriteAnimator = figure.sprite().get_node(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator
	check_eq(art.animation, &"habit", "%s does what only they do" % figure.id)
	figure.speak(1.0)
	await wait(0.2)
	check_eq(art.animation, &"talk", "and talks with their hands")


## BUG-041 (bots, D7): Maren standing in the front door kept every guest outside, where nobody can serve them.
func test_maren_in_the_doorway_does_not_keep_the_guests_out() -> void:
	await _late_hall(true)
	player().global_position = Vector2(455, 464)
	player().reset_physics_interpolation()
	HallWalker.squeezed = 0
	EventBus.day_changed.emit(GameState.day)
	await wait(24.0)
	for guest: Customer in _guests():
		check(not GuestVisit.of(guest).is_walking(), "%s has come in past her" % guest.name)
		check((guest.get_node(^"Interactable") as Interactable).enabled, "%s can be served" % guest.name)
	check_eq(HallWalker.squeezed, 0, "past her, not through each other")


## BUG-042 (bots, D7): the hall is built before the new day begins, with Maeve still "served today":
## Dorrin said goodbye to a hall that was not there yet, and the figure was lost.
func test_dorrin_does_not_take_leave_of_a_hall_that_is_being_built() -> void:
	await _late_hall(false)
	GameState.mark_customer_served(&"maeve", true)
	var before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	router().call("go_to", &"dungeon", &"entrance")
	await wait(1.0)
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(1.0)
	check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= before, "nobody is lost")
	check(level().find_children("DorrinLeaving*", "", true, false).is_empty(), "and nobody takes leave")
